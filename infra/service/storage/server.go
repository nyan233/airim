package main

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"mime"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/service/storage/client/pb"
	json "github.com/nyan233/jjs-go"
)

const (
	maxUploadSize  = 100 << 20
	uploadLifetime = 15 * time.Minute
)

type Server struct {
	channels        string
	objects         string
	publicURL       *url.URL
	applyToken      *[sha256.Size]byte
	active          sync.Map
	uploadsInFlight atomic.Int64
	uploadBytes     atomic.Uint64
}

type uploadChannel struct {
	Size      int64  `json:"size"`
	MediaType string `json:"media_type"`
	ExpiresAt int64  `json:"expires_at"`
	URL       string `json:"url"`
}

func newServer(dir, publicURL string, applyToken string) (*Server, error) {
	base, err := url.Parse(publicURL)
	if err != nil || base.Hostname() == "" || (base.Scheme != "https" && base.Scheme != "http") || base.User != nil || base.RawQuery != "" || base.ForceQuery || base.Fragment != "" {
		return nil, errors.New("AIRIM_STORAGE_PUBLIC_URL must be an HTTP or HTTPS base URL")
	}
	base.Path = strings.TrimRight(base.Path, "/")
	s := &Server{channels: filepath.Join(dir, "channels"), objects: filepath.Join(dir, "objects"), publicURL: base}
	if applyToken != "" {
		hash := sha256.Sum256([]byte(applyToken))
		s.applyToken = &hash
	}
	for _, path := range []string{s.channels, s.objects} {
		if err := os.MkdirAll(path, 0700); err != nil {
			return nil, err
		}
		entries, err := os.ReadDir(path)
		if err != nil {
			return nil, err
		}
		for _, entry := range entries {
			if !entry.IsDir() && strings.HasPrefix(entry.Name(), ".upload-") {
				if err := os.Remove(filepath.Join(path, entry.Name())); err != nil {
					return nil, err
				}
			}
		}
	}
	if err := syncDir(dir); err != nil {
		return nil, err
	}
	if err := s.expireUnused(time.Now()); err != nil {
		return nil, err
	}
	return s, nil
}

func (s *Server) expireUnused(now time.Time) error {
	entries, err := os.ReadDir(s.channels)
	if err != nil {
		return err
	}
	removed := false
	for _, entry := range entries {
		id, ok := strings.CutSuffix(entry.Name(), ".json")
		if !entry.Type().IsRegular() || !ok || !validObjectID(id) {
			continue
		}
		if _, err := os.Stat(filepath.Join(s.objects, id)); err == nil {
			continue
		} else if !errors.Is(err, os.ErrNotExist) {
			return err
		}
		channel, err := s.channel(id)
		if err != nil {
			return err
		}
		if channel.ExpiresAt <= now.Unix() {
			if err := os.Remove(filepath.Join(s.channels, entry.Name())); err != nil {
				return err
			}
			removed = true
		}
	}
	if removed {
		return syncDir(s.channels)
	}
	return nil
}

func (s *Server) ApplyUpload(ctx context.Context, req *pb.ApplyUploadRequest) (*pb.ApplyUploadResponse, error) {
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	credential := sha256.Sum256([]byte(req.GetApplyToken()))
	if s.applyToken == nil || subtle.ConstantTimeCompare(s.applyToken[:], credential[:]) != 1 {
		return nil, errors.New("upload channel permission denied")
	}
	if req == nil || req.GetSize() < 0 || req.GetSize() > maxUploadSize {
		return nil, fmt.Errorf("upload size must be between 0 and %d bytes", maxUploadSize)
	}
	if len(req.GetMediaType()) > 256 {
		return nil, errors.New("media_type exceeds 256 bytes")
	}
	mediaType, _, err := mime.ParseMediaType(req.GetMediaType())
	if err != nil {
		return nil, fmt.Errorf("invalid media_type: %w", err)
	}
	var token [32]byte
	if _, err := rand.Read(token[:]); err != nil {
		return nil, err
	}
	id := objectID(token[:])
	channel := uploadChannel{
		Size:      req.GetSize(),
		MediaType: mediaType,
		ExpiresAt: time.Now().Add(uploadLifetime).Unix(),
		URL:       s.publicURL.JoinPath("objects", id).String(),
	}
	data, err := json.Marshal(channel)
	if err != nil {
		return nil, err
	}
	if err := commitFile(s.channels, id+".json", func(file *os.File) error {
		_, err := file.Write(data)
		return err
	}); err != nil {
		return nil, err
	}
	return &pb.ApplyUploadResponse{
		UploadUrl: s.publicURL.JoinPath("uploads", hex.EncodeToString(token[:])).String(),
		ExpiresAt: channel.ExpiresAt,
	}, nil
}

func (s *Server) routes() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("POST "+s.publicURL.EscapedPath()+"/uploads/{token}", s.upload)
	mux.HandleFunc("GET "+s.publicURL.EscapedPath()+"/objects/{id}", s.readObject)
	return mux
}

func (s *Server) upload(w http.ResponseWriter, r *http.Request) {
	credential := r.PathValue("token")
	if len(credential) != 2*sha256.Size {
		http.NotFound(w, r)
		return
	}
	token, err := hex.DecodeString(credential)
	if err != nil {
		http.NotFound(w, r)
		return
	}
	id := objectID(token)
	channel, err := s.channel(id)
	if !checkRead(w, r, err) {
		return
	}
	if time.Now().Unix() >= channel.ExpiresAt {
		http.Error(w, "upload channel expired", http.StatusGone)
		return
	}
	if _, busy := s.active.LoadOrStore(id, struct{}{}); busy {
		http.Error(w, "upload already in progress", http.StatusConflict)
		return
	}
	defer s.active.Delete(id)
	s.uploadsInFlight.Add(1)
	defer s.uploadsInFlight.Add(-1)
	response := struct {
		URL string `json:"url"`
	}{URL: channel.URL}
	if _, err := os.Stat(filepath.Join(s.objects, id)); err == nil {
		if !checkRead(w, r, syncDir(s.objects)) {
			return
		}
		writeJSON(w, http.StatusOK, response)
		return
	} else if !errors.Is(err, os.ErrNotExist) {
		checkRead(w, r, err)
		return
	}
	if r.ContentLength >= 0 && r.ContentLength != channel.Size {
		http.Error(w, "content length differs from declared size", http.StatusBadRequest)
		return
	}
	err = commitFile(s.objects, id, func(file *os.File) error {
		return copyUpload(r, file, channel)
	})
	var failure *uploadError
	if errors.As(err, &failure) {
		http.Error(w, failure.message, failure.status)
		return
	}
	if checkRead(w, r, err) {
		s.uploadBytes.Add(uint64(channel.Size))
		writeJSON(w, http.StatusCreated, response)
	}
}

type uploadError struct {
	status  int
	message string
}

func (e *uploadError) Error() string { return e.message }

func copyUpload(r *http.Request, file *os.File, channel uploadChannel) error {
	// Read up to the announced length, then probe for an extra byte without writing it.
	written, err := io.Copy(file, io.LimitReader(r.Body, channel.Size))
	if err != nil {
		var fileErr *os.PathError
		if errors.As(err, &fileErr) {
			return err
		}
		return &uploadError{http.StatusBadRequest, "upload interrupted"}
	}
	if written != channel.Size {
		return &uploadError{http.StatusBadRequest, "received fewer bytes than declared"}
	}
	var extra [1]byte
	if remaining, err := io.ReadFull(r.Body, extra[:]); remaining > 0 {
		return &uploadError{http.StatusRequestEntityTooLarge, "received more bytes than declared"}
	} else if !errors.Is(err, io.EOF) || r.Context().Err() != nil {
		return &uploadError{http.StatusBadRequest, "upload interrupted"}
	}
	if time.Now().Unix() >= channel.ExpiresAt {
		return &uploadError{http.StatusGone, "upload channel expired"}
	}
	return nil
}

func (s *Server) readObject(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !validObjectID(id) {
		http.NotFound(w, r)
		return
	}
	file, err := os.Open(filepath.Join(s.objects, id))
	if !checkRead(w, r, err) {
		return
	}
	defer file.Close()
	channel, err := s.channel(id)
	if !checkRead(w, r, err) {
		return
	}
	info, err := file.Stat()
	if !checkRead(w, r, err) {
		return
	}
	w.Header().Set("Content-Type", channel.MediaType)
	w.Header().Set("Content-Disposition", "attachment")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	http.ServeContent(w, r, id, info.ModTime(), file)
}

func (s *Server) channel(id string) (uploadChannel, error) {
	data, err := os.ReadFile(filepath.Join(s.channels, id+".json"))
	if err != nil {
		return uploadChannel{}, err
	}
	var channel uploadChannel
	if err := json.Unmarshal(data, &channel); err != nil {
		return uploadChannel{}, err
	}
	return channel, nil
}

func objectID(token []byte) string {
	hash := sha256.Sum256(token)
	return hex.EncodeToString(hash[:])
}

func validObjectID(id string) bool {
	if len(id) != 2*sha256.Size || id != strings.ToLower(id) {
		return false
	}
	_, err := hex.DecodeString(id)
	return err == nil
}

func commitFile(dir, name string, write func(*os.File) error) error {
	file, err := os.CreateTemp(dir, ".upload-*")
	if err != nil {
		return err
	}
	defer os.Remove(file.Name())
	defer file.Close()
	if err := write(file); err != nil {
		return err
	}
	if err := file.Sync(); err != nil {
		return err
	}
	if err := file.Close(); err != nil {
		return err
	}
	if err := os.Rename(file.Name(), filepath.Join(dir, name)); err != nil {
		return err
	}
	return syncDir(dir)
}

func syncDir(path string) error {
	if runtime.GOOS == "windows" {
		return nil // Windows cannot flush directory handles through os.File.Sync.
	}
	dir, err := os.Open(path)
	if err != nil {
		return err
	}
	defer dir.Close()
	return dir.Sync()
}

func checkRead(w http.ResponseWriter, r *http.Request, err error) bool {
	switch {
	case err == nil:
		return true
	case errors.Is(err, os.ErrNotExist):
		http.NotFound(w, r)
	default:
		http.Error(w, "storage unavailable", http.StatusInternalServerError)
	}
	return false
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	data, err := json.Marshal(value)
	if err != nil {
		http.Error(w, "cannot encode response", http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_, _ = w.Write(data)
}
