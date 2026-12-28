"""Exercise the exported ABI using only the host Python standard library."""

import ctypes as c
import sys
from pathlib import Path


def check_library(path):
    lib = c.CDLL(str(path.resolve()))
    buf = c.c_void_p
    size = c.c_size_t
    handle = c.c_uint64
    output = [c.POINTER(buf), c.POINTER(size)]
    lib.AirimOpen.argtypes = [c.c_char_p, c.c_char_p, c.POINTER(handle), *output]
    callback = c.CFUNCTYPE(None, size, handle, buf, size)
    lib.AirimOpenWithState.argtypes = [c.c_char_p, buf, size, callback, size, c.POINTER(handle), *output]
    lib.AirimOpenWithNetwork.argtypes = [c.c_char_p, c.c_char_p, *lib.AirimOpenWithState.argtypes]
    lib.AirimOpenWithDoH.argtypes = lib.AirimOpenWithNetwork.argtypes
    lib.AirimAckState.argtypes = [handle, c.c_int]
    lib.AirimCall.argtypes = [handle, c.c_char_p, size, *output]
    lib.AirimNextEvent.argtypes = [handle, c.c_uint32, *output]
    lib.AirimClose.argtypes = [handle, *output]
    lib.AirimFree.argtypes = [buf]
    lib.AirimFree.restype = None

    def invoke(fn, *args, expected=0):
        ptr, length = buf(), size()
        code = fn(*args, c.byref(ptr), c.byref(length))
        try:
            result = c.string_at(ptr, length.value) if length.value else b""
            assert code == expected, (fn.__name__, code, result)
            return result
        finally:
            lib.AirimFree(ptr)

    # Protobuf fixture: InvokeRequest("runtime/Snapshot", Any(Empty{})).
    def string_field(tag, value):
        assert len(value) < 128
        return bytes([tag, len(value)]) + value

    payload = string_field(10, b"type.googleapis.com/google.protobuf.Empty")
    request = string_field(10, b"runtime/Snapshot") + string_field(18, payload)
    # Act as a host without a filesystem. StateChange.state is field 1.
    accepted = []
    @callback
    def observe(tag, ticket, ptr, length):
        change = c.string_at(ptr, length)
        lib.AirimFree(ptr)
        assert tag == 71 and change[0] == 10 and change[1] < 128
        accepted.append(change[2:2 + change[1]])
        assert lib.AirimAckState(ticket, 1) == 0
        assert lib.AirimAckState(ticket, 1) == -1

    gateway = b"http://127.0.0.1:8080"
    for attempt in range(2):
        instance = handle()
        state = accepted[-1] if accepted else b""
        invoke(lib.AirimOpenWithState, gateway, state, len(state), observe, 71, c.byref(instance))
        try:
            reply = invoke(lib.AirimCall, instance, request, len(request))
            assert b"type.googleapis.com/airim.client.RuntimeState" in reply
            if attempt == 0:
                initial = reply
            else:
                assert reply == initial, "reopening lost the host-supplied state"
            invoke(lib.AirimNextEvent, instance, 0)
        finally:
            invoke(lib.AirimClose, instance)
        invoke(lib.AirimCall, instance, request, len(request), expected=-1)
    assert len(accepted) == 1
    invoke(lib.AirimOpen, gateway, b"old-file.pb", c.byref(instance), expected=-1)
    invoke(lib.AirimOpen, gateway, None, c.byref(instance))
    invoke(lib.AirimClose, instance)

    # Opening offline should neither query the resolver nor persist its configuration.
    for open_network, setting in [
        (lib.AirimOpenWithNetwork, None),
        (lib.AirimOpenWithNetwork, b"fixture-only"),
        (lib.AirimOpenWithDoH, None),
        (lib.AirimOpenWithDoH, b"https://fixture-only.example.org/dns-query"),
    ]:
        origin = invoke(open_network, b"https://im.example.com", None, setting,
                        None, 0, observe, 71, c.byref(instance))
        try:
            assert origin == (b"https://objects.example.com" if setting else b"")
            assert b"fixture-only" not in accepted[-1]
            assert b"fixture-only" not in invoke(lib.AirimCall, instance, request, len(request))
        finally:
            invoke(lib.AirimClose, instance)

    changes = len(accepted)
    err = invoke(lib.AirimOpenWithDoH, b"https://im.example.com", None, b"http://fixture-only.example.org",
                 None, 0, observe, 71, c.byref(instance), expected=-1)
    assert instance.value == 0 and len(accepted) == changes and b"fixture-only" not in err

    @callback
    def reject(tag, ticket, ptr, length):
        lib.AirimFree(ptr)
        lib.AirimAckState(ticket, 0)

    invoke(lib.AirimOpenWithState, gateway, None, 0, reject, 0, c.byref(instance), expected=-1)
    assert instance.value == 0


if __name__ == "__main__":
    check_library(Path(sys.argv[1]))
