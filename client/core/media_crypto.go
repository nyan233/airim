package core

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/binary"
	"errors"
	"github.com/nyan233/airim/client/pb"
)

const MediaPlainChunk = (192 << 10) - 16

func GenerateMediaKey() (*pb.MediaKey, error) {
	k := &pb.MediaKey{Key: make([]byte, 32), NoncePrefix: make([]byte, 8), ContextId: make([]byte, 16)}
	for _, b := range [][]byte{k.Key, k.NoncePrefix, k.ContextId} {
		if _, err := rand.Read(b); err != nil {
			return nil, err
		}
	}
	return k, nil
}

// Each file has a fresh key and nonce prefix. Authenticate file size, context and
// chunk position so a recipient rejects truncation, reordering and splicing.
func TransformMediaChunk(req *pb.MediaChunkRequest) (*pb.MediaChunkResponse, error) {
	k := req.GetKey()
	size := req.GetPlaintextSize()
	index := int64(req.GetIndex())
	if len(k.GetKey()) != 32 || len(k.GetNoncePrefix()) != 8 || len(k.GetContextId()) != 16 || size <= 0 || size > 100<<20 || index*MediaPlainChunk >= size {
		return nil, errors.New("invalid media encryption parameters")
	}
	expected := min(int64(MediaPlainChunk), size-index*MediaPlainChunk)
	data := req.GetData()
	actual := int64(len(data))
	if req.GetDecrypt() {
		actual -= 16
	}
	if actual != expected {
		return nil, errors.New("invalid media chunk length")
	}
	block, err := aes.NewCipher(k.Key)
	if err != nil {
		return nil, err
	}
	aead, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	nonce := append([]byte{}, k.NoncePrefix...)
	nonce = binary.BigEndian.AppendUint32(nonce, req.Index)
	aad := append([]byte("airim-media-aesgcm-v1\x00"), k.ContextId...)
	aad = binary.BigEndian.AppendUint64(aad, uint64(size))
	aad = binary.BigEndian.AppendUint32(aad, req.Index)
	if req.Decrypt {
		data, err = aead.Open(nil, nonce, data, aad)
	} else {
		data = aead.Seal(nil, nonce, data, aad)
	}
	if err != nil {
		return nil, errors.New("media authentication failed")
	}
	return &pb.MediaChunkResponse{Data: data}, nil
}
