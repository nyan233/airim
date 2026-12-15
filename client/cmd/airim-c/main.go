//go:build cgo

// airim-c exposes the shared client runtime as a C ABI.
package main

/*
#include <stdint.h>
#include <stdlib.h>
*/
import "C"

import (
	"errors"
	"time"
	"unsafe"

	"github.com/nyan233/airim/client/internal/binding"
	"github.com/nyan233/airim/client/internal/statefile"
)

var clients binding.Handles

//export AirimOpen
func AirimOpen(gatewayURL, statePath *C.char, handle *C.uint64_t, output **C.uint8_t, outputSize *C.size_t) C.int {
	if !initOutput(output, outputSize) || handle == nil {
		return -1
	}
	*handle = 0
	if gatewayURL == nil {
		return result(nil, errors.New("gateway URL is required"), output, outputSize)
	}
	opts, err := statefile.Open(C.GoString(statePath))
	if err != nil {
		return result(nil, err, output, outputSize)
	}
	client, err := binding.Open(C.GoString(gatewayURL), opts)
	if err != nil {
		return result(nil, err, output, outputSize)
	}
	*handle = C.uint64_t(clients.Add(client))
	return 0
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
