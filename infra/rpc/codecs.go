package rpc

import (
	"bytes"
	"fmt"

	jsoncodec "github.com/nyan233/jjs-go"
	"github.com/nyan233/littlerpc/core/middle/codec"
	"google.golang.org/protobuf/encoding/protowire"
	"google.golang.org/protobuf/proto"
)

type protobufCodec struct{}

var emptyMessagePayload = protowire.AppendVarint(
	protowire.AppendTag(nil, protowire.FirstReservedNumber, protowire.VarintType), 0,
)

func (protobufCodec) Scheme() string { return "pb" }

func (protobufCodec) Marshal(value any) ([]byte, error) {
	msg, ok := value.(proto.Message)
	if !ok || !msg.ProtoReflect().IsValid() {
		return nil, fmt.Errorf("PB codec requires a protobuf message, got %T", value)
	}
	data, err := proto.Marshal(msg)
	if err == nil && len(data) == 0 {
		// littlerpc reserves a zero-byte payload for a nil argument.
		// A valid unknown field preserves a non-nil empty protobuf message.
		data = bytes.Clone(emptyMessagePayload)
	}
	return data, err
}

func (protobufCodec) Unmarshal(data []byte, value any) error {
	msg, ok := value.(proto.Message)
	if !ok {
		return fmt.Errorf("PB codec requires a protobuf message, got %T", value)
	}
	if bytes.Equal(data, emptyMessagePayload) {
		data = nil
	}
	return proto.Unmarshal(data, msg)
}

type jjsCodec struct{}

func (jjsCodec) Scheme() string { return "json" }

func (jjsCodec) Marshal(value any) ([]byte, error) {
	return jsoncodec.Marshal(value)
}

func (jjsCodec) Unmarshal(data []byte, value any) error {
	return jsoncodec.Unmarshal(data, value)
}

func init() {
	codec.Register(protobufCodec{})
	codec.Register(jjsCodec{})
}
