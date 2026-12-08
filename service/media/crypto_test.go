package media

import (
	"bytes"
	"crypto/aes"
	"crypto/cipher"
	"testing"

	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

func TestServerEncryptedChunkIsBoundToAssetAndIndex(t *testing.T) {
	block, err := aes.NewCipher(make([]byte, 32))
	if err != nil {
		t.Fatal(err)
	}
	aead, err := cipher.NewGCMWithRandomNonce(block)
	if err != nil {
		t.Fatal(err)
	}
	store := &Server{cipher: aead, keyID: "test"}
	asset := &model.Asset{Mode: int64(pb.Mode_MODE_SERVER_ENCRYPTED), KeyId: "test"}
	plain := []byte("fixture content")
	id := chunkKey("asset-a", 0)
	chunk := &model.Chunk{Key: id, Data: aead.Seal(nil, nil, plain, []byte(id))}
	result, err := store.open(asset, chunk)
	if err != nil || !bytes.Equal(result, plain) {
		t.Fatalf("round trip failed: %v", err)
	}
	chunk.Key = chunkKey("asset-b", 0)
	if _, err := store.open(asset, chunk); err == nil {
		t.Fatal("relocated chunk passed authentication")
	}
}
