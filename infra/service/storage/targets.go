package main

import (
	"bytes"
	"context"
	"crypto/cipher"
	"errors"
	"net/url"
	"os"
	"regexp"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/filetransfer"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	kv "github.com/nyan233/airim/infra/service/metakv/client/pb"
	storage "github.com/nyan233/airim/infra/service/storage/client"
	"github.com/nyan233/airim/infra/service/storage/client/pb"
	json "github.com/nyan233/jjs-go"
)

type ObjectStorageConfig struct {
	Routes  map[string]string `json:"routes"`
	Targets map[string]target `json:"targets"`
}
type credentials struct {
	Version string `json:"key_version,omitempty"`
	Sealed  string `json:"sealed,omitempty"`
}
type target struct {
	Scope       string      `json:"scope"`
	Provider    string      `json:"provider"`
	Region      string      `json:"region"`
	Endpoint    string      `json:"endpoint,omitempty"`
	Bucket      string      `json:"bucket"`
	Credentials credentials `json:"credentials,omitempty"`
	Access      string      `json:"access_key,omitempty"`
	Secret      string      `json:"secret_key,omitempty"`
}

var label = regexp.MustCompile("^[a-z0-9][a-z0-9-]{0,61}[a-z0-9]$")

func (t target) identity(id string) string {
	return strings.Join([]string{"target", id, t.Scope, t.Provider, t.Region, t.Endpoint, t.Bucket}, "/")
}
func (t target) valid() bool {
	if (t.Scope != "im" && t.Scope != "admin") || t.Bucket == publicBucket() || !label.MatchString(t.Bucket) || !label.MatchString(t.Region) {
		return false
	}
	switch t.Provider {
	case "s3":
		return t.Endpoint == ""
	case "oss":
		return t.Endpoint == "https://s3.oss-"+t.Region+".aliyuncs.com"
	case "cos":
		return t.Endpoint == "https://cos."+t.Region+".myqcloud.com"
	case "seaweedfs":
		u, err := url.Parse(t.Endpoint)
		if err != nil || u.Host == "" || u.User != nil || u.Path != "" || u.RawQuery != "" || u.Fragment != "" || (u.Scheme != "http" && u.Scheme != "https") {
			return false
		}
		endpoints := os.Getenv("AIRIM_STORAGE_ENDPOINTS")
		if endpoints == "" {
			endpoints = "http://seaweedfs:8333"
		}
		for _, s := range strings.Split(endpoints, ",") {
			if strings.TrimSpace(s) == t.Endpoint {
				return true
			}
		}
	}
	return false
}
func (t target) key(id string, a cipher.AEAD) (string, string, error) {
	b, e := filetransfer.Open(a, t.identity(id), t.Credentials.Sealed)
	k, v, ok := bytes.Cut(b, []byte{0})
	if e != nil || !ok || len(k) == 0 || len(v) == 0 {
		return "", "", errors.New("invalid object storage credential")
	}
	return string(k), string(v), nil
}

var invalidConfig = errors.New("invalid storage configuration")

func (c ObjectStorageConfig) validate(a cipher.AEAD) error {
	if len(c.Routes) != 2 || len(c.Targets) > 128 {
		return invalidConfig
	}
	for _, scope := range []string{"im", "admin"} {
		if c.Targets[c.Routes[scope]].Scope != scope {
			return invalidConfig
		}
	}
	buckets := map[string]string{}
	for id, t := range c.Targets {
		if !label.MatchString(id) || !t.valid() || t.Access != "" || t.Secret != "" || t.Credentials.Version != "k1" {
			return invalidConfig
		}
		if _, _, e := t.key(id, a); e != nil {
			return invalidConfig
		}
		name := t.Provider + "/" + t.Bucket
		if old := buckets[name]; old != "" && old != t.Scope {
			return invalidConfig
		}
		buckets[name] = t.Scope
	}
	return nil
}

func (c ObjectStorageConfig) public() (string, error) {
	safe := ObjectStorageConfig{Routes: c.Routes, Targets: make(map[string]target)}
	for id, t := range c.Targets {
		t.Secret = ""
		t.Access = ""
		t.Credentials = credentials{Version: "configured"}
		safe.Targets[id] = t
	}
	b, err := json.Marshal(safe)
	return string(b), err
}

// Target IDs are append-only. A route change cannot replace credentials or
// redirect reads of assets that already reference an older target.
func (c ObjectStorageConfig) prepare(previous ObjectStorageConfig, a cipher.AEAD) error {
	if c.Targets == nil {
		return invalidConfig
	}
	for id, old := range previous.Targets {
		if item, ok := c.Targets[id]; ok && (item.identity(id) != old.identity(id) || item.Access != "" || item.Secret != "" || item.Credentials.Sealed != "") {
			return invalidConfig
		}
		c.Targets[id] = old
	}
	for id, t := range c.Targets {
		if _, ok := previous.Targets[id]; ok {
			continue
		}
		if t.Access == "" || t.Secret == "" || len(t.Access) > 512 || len(t.Secret) > 4096 || strings.ContainsRune(t.Access, 0) || t.Credentials.Sealed != "" {
			return invalidConfig
		}
		if t.Endpoint == "" {
			switch t.Provider {
			case "cos":
				t.Endpoint = "https://cos." + t.Region + ".myqcloud.com"
			case "oss":
				t.Endpoint = "https://s3.oss-" + t.Region + ".aliyuncs.com"
			}
		}
		t.Credentials = credentials{"k1", filetransfer.Seal(a, t.identity(id), []byte(t.Access+"\x00"+t.Secret))}
		t.Secret = ""
		t.Access = ""
		c.Targets[id] = t
	}
	return c.validate(a)
}

func (s *Server) ManageStorage(ctx context.Context, r *pb.ConfigRequest) (*pb.ConfigResponse, error) {
	if r == nil || !storage.Authorized(s.adminSecret, r.Action, r.Version, r.Json, time.Now().Unix()/60, r.Authorization) {
		return nil, reject(pb.ErrorCode_STORAGE_FORBIDDEN, "management authorization required")
	}
	snap := s.snapshot()
	c := snap.Value
	version := snap.Version
	switch r.Action {
	case "version":
		return &pb.ConfigResponse{Version: version}, nil
	case "get":
	case "save", "test":
		if version != r.Version {
			return nil, reject(pb.ErrorCode_STORAGE_CONFLICT, "reload the current configuration")
		}
		var next ObjectStorageConfig
		b := []byte(r.Json)
		if config.ValidateJSON(b) != nil || json.Unmarshal(b, &next) != nil || next.prepare(c, s.envelope) != nil {
			return nil, reject(pb.ErrorCode_STORAGE_INVALID, "invalid target, route or credentials")
		}
		for id, t := range next.Targets {
			if _, exists := c.Targets[id]; exists && !(next.Routes[t.Scope] == id && (r.Action == "test" || c.Routes[t.Scope] != id)) {
				continue
			}
			if err := s.probe(ctx, id, t); err != nil {
				return nil, reject(pb.ErrorCode_STORAGE_UNAVAILABLE, "storage probe failed")
			}
		}
		c = next
		if r.Action == "save" {
			b, err := json.Marshal(c)
			if err != nil || config.ValidateJSON(b) != nil {
				return nil, invalidConfig
			}
			version++
			out, err := metakv.NewClient("").Put(ctx, &kv.PutRequest{Key: "config/storage/object_storage", Value: b, Version: &version})
			if err != nil {
				return nil, err
			}
			if out.Conflict {
				return nil, reject(pb.ErrorCode_STORAGE_CONFLICT, "configuration version changed")
			}
			version = out.Version
		}
	default:
		return nil, reject(pb.ErrorCode_STORAGE_INVALID, "unknown action")
	}
	safe, err := c.public()
	return &pb.ConfigResponse{Version: version, Json: safe}, err
}
