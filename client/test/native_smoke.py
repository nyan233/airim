"""Exercise the exported ABI using only the host Python standard library."""

import ctypes as c
import sys
import tempfile
from pathlib import Path


def check_library(path):
    lib = c.CDLL(str(path.resolve()))
    buf = c.c_void_p
    size = c.c_size_t
    handle = c.c_uint64
    output = [c.POINTER(buf), c.POINTER(size)]
    lib.AirimOpen.argtypes = [c.c_char_p, c.c_char_p, c.POINTER(handle), *output]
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
    with tempfile.TemporaryDirectory() as work:
        state = str(Path(work, "device.pb")).encode()
        for attempt in range(2):
            instance = handle()
            invoke(lib.AirimOpen, b"http://127.0.0.1:8080", state, c.byref(instance))
            try:
                reply = invoke(lib.AirimCall, instance, request, len(request))
                assert b"type.googleapis.com/airim.client.RuntimeState" in reply
                if attempt == 0:
                    initial = reply
                else:
                    assert reply == initial, "reopening lost the persisted device"
                invoke(lib.AirimNextEvent, instance, 0)
            finally:
                invoke(lib.AirimClose, instance)
            invoke(lib.AirimCall, instance, request, len(request), expected=-1)


if __name__ == "__main__":
    check_library(Path(sys.argv[1]))
