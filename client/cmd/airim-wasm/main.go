//go:build js && wasm

// airim-wasm makes the shared client runtime available to browser JavaScript.
package main

import (
	"encoding/base64"
	"errors"
	"fmt"
	"math"
	"syscall/js"
	"time"

	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/internal/binding"
	clientpb "github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

var clients binding.Handles

func main() {
	api := js.Global().Get("Object").New()
	api.Set("open", js.FuncOf(open))
	api.Set("call", js.FuncOf(call))
	api.Set("nextEvent", js.FuncOf(nextEvent))
	api.Set("close", js.FuncOf(closeClient))
	js.Global().Set("airim", api)
	select {}
}

func open(_ js.Value, args []js.Value) any {
	if len(args) < 1 || len(args) > 2 || args[0].Type() != js.TypeString {
		return rejected(errors.New("open expects a gateway URL and optional host state"))
	}
	url := args[0].String()
	var host js.Value
	if len(args) == 2 {
		host = args[1]
	}
	opts, err := browserOptions(host)
	if err != nil {
		return rejected(err)
	}
	return promise(func() (any, error) {
		client, err := binding.Open(url, opts)
		if err != nil {
			return nil, err
		}
		return float64(clients.Add(client)), nil
	})
}

func call(_ js.Value, args []js.Value) any {
	client, err := clientArg(args, 2)
	if err != nil {
		return rejected(err)
	}
	input := args[1]
	if input.Type() != js.TypeObject || !input.InstanceOf(js.Global().Get("Uint8Array")) {
		return rejected(errors.New("call expects a Uint8Array"))
	}
	size := input.Get("byteLength").Int()
	if size <= 0 || size > binding.MaxRequestBytes {
		return rejected(errors.New("request must contain between 1 byte and 16 MiB"))
	}
	// Copy before returning control to the caller, which may reuse the input.
	data := make([]byte, size)
	if js.CopyBytesToGo(data, input) != size {
		return rejected(errors.New("could not copy request bytes"))
	}
	return promise(func() (any, error) {
		response, err := client.Call(data)
		return bytesResult(response, err)
	})
}

func nextEvent(_ js.Value, args []js.Value) any {
	client, err := clientArg(args, 2)
	if err != nil {
		return rejected(err)
	}
	timeout, err := integer(args[1], 0, 60000)
	if err != nil {
		return rejected(fmt.Errorf("event timeout: %w", err))
	}
	return promise(func() (any, error) {
		event, err := client.NextEvent(time.Duration(timeout) * time.Millisecond)
		return bytesResult(event, err)
	})
}

func closeClient(_ js.Value, args []js.Value) any {
	id, err := handleArg(args, 1)
	if err != nil {
		return rejected(err)
	}
	return promise(func() (any, error) { return nil, clients.Close(id) })
}

func clientArg(args []js.Value, count int) (*binding.Client, error) {
	id, err := handleArg(args, count)
	if err != nil {
		return nil, err
	}
	return clients.Get(id)
}

func handleArg(args []js.Value, count int) (uint64, error) {
	if len(args) != count {
		return 0, fmt.Errorf("expected %d arguments", count)
	}
	return integer(args[0], 1, 1<<53-1)
}

func integer(value js.Value, min, max float64) (uint64, error) {
	if value.Type() == js.TypeNumber {
		number := value.Float()
		if number >= min && number <= max && math.Trunc(number) == number {
			return uint64(number), nil
		}
	}
	return 0, fmt.Errorf("expected an integer in [%g, %g]", min, max)
}

func bytesResult(data []byte, err error) (any, error) {
	if err != nil || data == nil {
		return nil, err
	}
	output := js.Global().Get("Uint8Array").New(len(data))
	js.CopyBytesToJS(output, data)
	return output, nil
}

func rejected(err error) js.Value {
	return js.Global().Get("Promise").Call("reject", js.Global().Get("Error").New(err.Error()))
}

func promise(work func() (any, error)) js.Value {
	executor := js.FuncOf(func(_ js.Value, args []js.Value) any {
		resolve, reject := args[0], args[1]
		go func() {
			result, err := work()
			if err != nil {
				reject.Invoke(js.Global().Get("Error").New(err.Error()))
				return
			}
			resolve.Invoke(result)
		}()
		return nil
	})
	defer executor.Release()
	return js.Global().Get("Promise").New(executor)
}

// Strings keep the original browser adapter. An options object gives JS
// full control, including asynchronous IndexedDB transactions.
func browserOptions(host js.Value) (opts *core.RuntimeOptions, err error) {
	defer storageError(&err)
	var initial []byte
	opts = &core.RuntimeOptions{}
	switch host.Type() {
	case js.TypeUndefined, js.TypeNull:
		return nil, nil
	case js.TypeString:
		if host.String() == "" {
			return nil, nil
		}
		key := "airim:" + host.String()
		storage := js.Global().Get("localStorage")
		if raw := storage.Call("getItem", key); !raw.IsNull() {
			initial, err = base64.StdEncoding.DecodeString(raw.String())
			if err != nil {
				return nil, err
			}
		}
		opts.OnState = func(change *clientpb.StateChange) (err error) {
			defer storageError(&err)
			b, err := proto.Marshal(change.State)
			if err != nil {
				return err
			}
			storage.Call("setItem", key, base64.StdEncoding.EncodeToString(b))
			return nil
		}
	case js.TypeObject:
		if origin := host.Get("objectOrigin"); origin.Type() == js.TypeString {
			opts.ObjectOrigin = origin.String()
		}
		if raw := host.Get("initialState"); !raw.IsUndefined() && !raw.IsNull() {
			if !raw.InstanceOf(js.Global().Get("Uint8Array")) {
				return nil, errors.New("initialState must be a Uint8Array")
			}
			initial = make([]byte, raw.Get("byteLength").Int())
			js.CopyBytesToGo(initial, raw)
		}
		if accept := host.Get("onState"); !accept.IsUndefined() {
			if accept.Type() != js.TypeFunction {
				return nil, errors.New("onState must be a function")
			}
			opts.OnState = func(change *clientpb.StateChange) (err error) {
				defer storageError(&err)
				state, err := bytesResult(proto.Marshal(change.State))
				if err != nil {
					return err
				}
				event, err := bytesResult(proto.Marshal(change.Event))
				if err != nil {
					return err
				}
				return acknowledge(accept.Invoke(state, event))
			}
		}
	default:
		return nil, errors.New("expected host options or a storage key")
	}
	if len(initial) > 0 {
		opts.Initial = new(clientpb.RuntimeState)
		if err := proto.Unmarshal(initial, opts.Initial); err != nil {
			return nil, err
		}
	}
	return opts, nil
}

func acknowledge(value js.Value) error {
	done := make(chan bool, 1)
	success := js.FuncOf(func(_ js.Value, args []js.Value) any {
		done <- len(args) == 0 || args[0].Type() != js.TypeBoolean || args[0].Bool()
		return nil
	})
	failure := js.FuncOf(func(_ js.Value, _ []js.Value) any { done <- false; return nil })
	defer success.Release()
	defer failure.Release()
	js.Global().Get("Promise").Call("resolve", value).Call("then", success, failure)
	if !<-done {
		return errors.New("browser host declined state")
	}
	return nil
}

func storageError(err *error) {
	if failure := recover(); failure != nil {
		*err = fmt.Errorf("browser storage: %v", failure)
	}
}
