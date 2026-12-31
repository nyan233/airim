//go:build cgo

// airim-c exposes the shared client runtime as a C ABI.
package main

/*
#include <stdint.h>
#include <stdlib.h>

// The host owns data (AirimFree) and acknowledges each ticket exactly once.
// Delivery may occur on a background thread, including during open.
typedef void (*AirimStateCallback)(uintptr_t context, uint64_t ticket, uint8_t *data, size_t size);
static inline void airimNotify(AirimStateCallback cb, uintptr_t context, uint64_t ticket, uint8_t *data, size_t size) {
    cb(context, ticket, data, size);
}
*/
import "C"

import (
	"errors"
	"sync"
	"sync/atomic"
	"time"
	"unsafe"

	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/internal/binding"
	clientpb "github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

var clients binding.Handles

//export AirimOpen
func AirimOpen(gatewayURL, statePath *C.char, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	// Preserve the ABI shape for existing in-memory callers. Never silently
	// start a new device when an old caller passes a file path.
	if statePath != nil && *statePath != 0 {
		if !initOutput(output, outputSize) || handle == nil {
			return -1
		}
		*handle = 0
		return result(nil, errors.New("state paths are host-owned; use AirimOpenWithState"), output, outputSize)
	}
	return AirimOpenWithState(gatewayURL, nil, 0, nil, 0, handle, output, outputSize)
}

var tickets atomic.Uint64
var pending sync.Map        // ticket -> chan int
var storageTickets sync.Map // ticket -> chan []byte

//export AirimReplyStore
func AirimReplyStore(ticket C.uint64_t, data *C.uint8_t, size C.size_t) C.int {
	ch, ok := storageTickets.LoadAndDelete(uint64(ticket))
	if !ok {
		return -1
	}
	var result []byte
	if data != nil && size > 0 && size <= 1<<30 {
		result = C.GoBytes(unsafe.Pointer(data), C.int(size))
	}
	ch.(chan []byte) <- result
	return 0
}

func storageCall(callback C.AirimStateCallback, tag C.uintptr_t, req *clientpb.StoreRequest) (*clientpb.StoreReply, error) {
	b, err := proto.MarshalOptions{Deterministic: true}.Marshal(req)
	if err != nil {
		return nil, err
	}
	id := tickets.Add(1)
	ch := make(chan []byte, 1)
	storageTickets.Store(id, ch)
	defer storageTickets.Delete(id)
	C.airimNotify(callback, tag, C.uint64_t(id), (*C.uint8_t)(C.CBytes(b)), C.size_t(len(b)))
	select {
	case raw := <-ch:
		if len(raw) == 0 {
			return nil, errors.New("host storage reply missing")
		}
		result := new(clientpb.StoreReply)
		if err := proto.Unmarshal(raw, result); err != nil {
			return nil, err
		}
		return result, nil
	case <-time.After(30 * time.Second):
		return nil, errors.New("host storage reply timed out")
	}
}

// Bit 0: runtime/Metadata, read-event reconciliation and durable MarkRead replies.
//
//export AirimPagedFeatures
func AirimPagedFeatures() C.uint32_t { return 1 }

//export AirimOpenPaged
func AirimOpenPaged(gatewayURL *C.char, initial *C.uint8_t, initialSize C.size_t, callback C.AirimStateCallback, tag C.uintptr_t, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	if !initOutput(output, outputSize) || handle == nil {
		return -1
	}
	*handle = 0
	var config clientpb.PagedOpen
	if callback == nil || initial == nil || initialSize == 0 || initialSize > 1<<30 ||
		proto.Unmarshal(unsafe.Slice((*byte)(unsafe.Pointer(initial)), int(initialSize)), &config) != nil ||
		config.Version != 2 || config.Header == nil {
		return result(nil, errors.New("incompatible paged storage"), output, outputSize)
	}
	opts := &core.RuntimeOptions{}
	opts.ProxyAddress = config.ProxyAddress
	opts.DoHURL = config.DohUrl
	opts.TencentHTTPDNSToken = config.HttpdnsToken
	opts.Initial = config.Header
	opts.Paged = &core.PagedStore{Epoch: config.Epoch, Revision: config.Revision, Exchange: func(req *clientpb.StoreRequest) (*clientpb.StoreReply, error) {
		return storageCall(callback, tag, req)
	}}
	return openWithOptions(opts, gatewayURL, nil, nil, 0, nil, tag, handle, output, outputSize)
}

//export AirimAckState
func AirimAckState(ticket C.uint64_t, accepted C.int) C.int {
	ch, ok := pending.LoadAndDelete(uint64(ticket))
	if !ok {
		return -1
	}
	ch.(chan int) <- int(accepted)
	return 0
}

func notifyHost(callback C.AirimStateCallback, tag C.uintptr_t, change *clientpb.StateChange) (bool, error) {
	bytes, err := proto.Marshal(change)
	if err != nil {
		return false, err
	}
	id := tickets.Add(1)
	ack := make(chan int, 1)
	pending.Store(id, ack)
	defer pending.Delete(id)
	C.airimNotify(callback, tag, C.uint64_t(id), (*C.uint8_t)(C.CBytes(bytes)), C.size_t(len(bytes)))
	select {
	case accepted := <-ack:
		if accepted == 0 {
			return false, errors.New("state not accepted by host")
		}
		// 1 retains the original snapshot contract. 2 additionally confirms
		// that the host took ownership of private message envelopes.
		return accepted == 2, nil
	case <-time.After(30 * time.Second):
		return false, errors.New("host state acknowledgement timed out")
	}
}

//export AirimOpenWithState
func AirimOpenWithState(gatewayURL *C.char, initial *C.uint8_t, initialSize C.size_t, callback C.AirimStateCallback, tag C.uintptr_t, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	return AirimOpenWithProxy(gatewayURL, nil, initial, initialSize, callback, tag, handle, output, outputSize)
}

//export AirimOpenWithProxy
func AirimOpenWithProxy(gatewayURL, proxyAddress *C.char, initial *C.uint8_t, initialSize C.size_t, callback C.AirimStateCallback, tag C.uintptr_t, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	return AirimOpenWithNetwork(gatewayURL, proxyAddress, nil, initial, initialSize, callback, tag, handle, output, outputSize)
}

// AirimOpenWithNetwork returns the optional UTF-8 public image origin in output.
//
//export AirimOpenWithNetwork
func AirimOpenWithNetwork(gatewayURL, proxyAddress, tencentHTTPDNSToken *C.char, initial *C.uint8_t, initialSize C.size_t, callback C.AirimStateCallback, tag C.uintptr_t, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	opts := &core.RuntimeOptions{}
	if tencentHTTPDNSToken != nil {
		opts.TencentHTTPDNSToken = C.GoString(tencentHTTPDNSToken)
	}
	return openWithOptions(opts, gatewayURL, proxyAddress, initial, initialSize, callback, tag, handle, output, outputSize)
}

// AirimOpenWithDoH accepts an RFC 8484 endpoint in place of a Tencent token.
//
//export AirimOpenWithDoH
func AirimOpenWithDoH(gatewayURL, proxyAddress, dohURL *C.char, initial *C.uint8_t, initialSize C.size_t, callback C.AirimStateCallback, tag C.uintptr_t, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	opts := &core.RuntimeOptions{}
	if dohURL != nil {
		opts.DoHURL = C.GoString(dohURL)
	}
	return openWithOptions(opts, gatewayURL, proxyAddress, initial, initialSize, callback, tag, handle, output, outputSize)
}

func openWithOptions(opts *core.RuntimeOptions, gatewayURL, proxyAddress *C.char, initial *C.uint8_t, initialSize C.size_t, callback C.AirimStateCallback, tag C.uintptr_t, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	if !initOutput(output, outputSize) || handle == nil {
		return -1
	}
	*handle = 0
	if gatewayURL == nil {
		return result(nil, errors.New("gateway URL is required"), output, outputSize)
	}
	if proxyAddress != nil {
		opts.ProxyAddress = C.GoString(proxyAddress)
	}
	if initialSize > 0 {
		if initial == nil || initialSize > 1<<31-1 {
			return result(nil, errors.New("invalid initial state size"), output, outputSize)
		}
		opts.Initial = new(clientpb.RuntimeState)
		if err := proto.Unmarshal(unsafe.Slice((*byte)(unsafe.Pointer(initial)), int(initialSize)), opts.Initial); err != nil {
			return result(nil, err, output, outputSize)
		}
	}
	if callback != nil {
		opts.StoreState = func(change *clientpb.StateChange) (bool, error) { return notifyHost(callback, tag, change) }
	}
	client, err := binding.Open(C.GoString(gatewayURL), opts)
	if err != nil {
		return result(nil, err, output, outputSize)
	}
	*handle = C.uint64_t(clients.Add(client))
	return result([]byte(client.HTTPDNSImageOrigin()), nil, output, outputSize)
}

//export AirimCall
func AirimCall(handle C.uint64_t, request *C.uint8_t, requestSize C.size_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	if !initOutput(output, outputSize) {
		return -1
	}
	if request == nil || requestSize == 0 || requestSize > binding.MaxRequestBytes {
		return result(nil, errors.New("request must contain between 1 byte and 16 MiB"), output, outputSize)
	}
	client, err := clients.Get(uint64(handle))
	if err != nil {
		return result(nil, err, output, outputSize)
	}
	data, err := client.Call(C.GoBytes(unsafe.Pointer(request), C.int(requestSize)))
	return result(data, err, output, outputSize)
}

//export AirimNextEvent
func AirimNextEvent(handle C.uint64_t, timeoutMS C.uint32_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	if !initOutput(output, outputSize) {
		return -1
	}
	if timeoutMS > 60000 {
		return result(nil, errors.New("event timeout exceeds 60000 ms"), output, outputSize)
	}
	client, err := clients.Get(uint64(handle))
	if err != nil {
		return result(nil, err, output, outputSize)
	}
	data, err := client.NextEvent(time.Duration(timeoutMS) * time.Millisecond)
	return result(data, err, output, outputSize)
}

//export AirimClose
func AirimClose(handle C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	if !initOutput(output, outputSize) {
		return -1
	}
	return result(nil, clients.Close(uint64(handle)), output, outputSize)
}

//export AirimFree
func AirimFree(buffer *C.uint8_t) {
	C.free(unsafe.Pointer(buffer))
}

func initOutput(output **C.uint8_t, size *C.size_t) bool {
	if output == nil || size == nil {
		return false
	}
	*output, *size = nil, 0
	return true
}

func result(data []byte, err error, output **C.uint8_t, size *C.size_t) C.int {
	var code C.int
	if err != nil {
		data = []byte(err.Error())
		code = -1
	}
	if len(data) != 0 {
		*output = (*C.uint8_t)(C.CBytes(data))
		*size = C.size_t(len(data))
	}
	return code
}

func main() {}
