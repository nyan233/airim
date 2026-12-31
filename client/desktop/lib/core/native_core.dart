import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:protobuf/protobuf.dart';
import 'package:protobuf/well_known_types/google/protobuf/any.pb.dart';

import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/client/storage.pb.dart';
import '../generated/user/api.pb.dart' as user;
import '../storage/state_host.dart';
import '../storage/private_storage.dart';
import 'failed_messages.dart';

abstract class ClientCore {
  Stream<RuntimeEvent> get events;
  Future<List<int>> invoke(String route, GeneratedMessage request);
  Future<void> close();
}

class CoreException implements Exception {
  final String source;
  final int code;
  final String message;
  final int httpStatus;
  final String requestId;
  final String retryAfter;

  const CoreException(
    this.source,
    this.code,
    this.message, {
    this.httpStatus = 0,
    this.requestId = '',
    this.retryAfter = '',
  });

  CoreException.fromStatus(ServiceError error)
    : this(
        error.source,
        error.code,
        error.message,
        httpStatus: error.httpStatus,
        requestId: error.requestId,
        retryAfter: error.retryAfter,
      );
  @override
  String toString() => '$message ($source / $code)';
}

/// The protocol worker never opens the device database.
abstract interface class PagedCore implements ClientCore, FailedMessageSource {
  MessagePages? get pages;
  String get httpDNSImageOrigin;
}

class NativeCore implements PagedCore, PrivateStorage {
  final StateHost _host;
  @override
  StateHost? get pages => _host.paged ? _host : null;
  final String _library;
  late final int _handle;
  @override
  late final String httpDNSImageOrigin;
  NativeCore._(this._host, this._library);

  @override
  Future<T> privateQuery<T>(PrivateQuery<T> query) => _host.privateQuery(query);

  @override
  Future<List<FailedSend>> failedFor(RuntimeState state) =>
      _host.failedFor(state, (peer) async {
        // The service also returns FORBIDDEN for non-contacts. Only our own
        // preference can establish that this was a local block.
        try {
          final bytes = await invoke(
            'user/GetConversationPreferences',
            user.GetConversationPreferencesRequest(
              peerId: peer,
              sessionToken: state.session.sessionToken,
            ),
          ).timeout(const Duration(seconds: 2));
          return user.PreferencesResponse.fromBuffer(bytes).preferences.blocked;
        } catch (_) {
          return false;
        }
      });

  final ReceivePort _receive = ReceivePort();
  final _events = StreamController<RuntimeEvent>.broadcast();
  final Map<int, Completer<Object?>> _pending = {};
  late SendPort _worker;
  late Isolate _isolate;
  Isolate? _eventWorker;
  int _sequence = 0;
  bool _closed = false;
  @override
  Stream<RuntimeEvent> get events => _events.stream;

  /// Pass an empty library name when the C ABI is linked into the executable.
  static Future<NativeCore> open(
    String library,
    String gateway,
    String state, {
    String proxyAddress = '',
    String tencentHTTPDNSToken = '',
    String dohUrl = '',
    bool paged = false,
  }) async {
    if (proxyAddress.contains('\u0000') ||
        tencentHTTPDNSToken.contains('\u0000') ||
        dohUrl.contains('\u0000')) {
      throw const FormatException();
    }
    final endpoint = dohUrl.trim();
    final token = tencentHTTPDNSToken.trim();
    if (endpoint.isNotEmpty && token.isNotEmpty) {
      throw const FormatException(
        'Configure only one of DoH and Tencent HTTPDNS',
      );
    }
    final (host, callback, initial) = await StateHost.open(
      library,
      state,
      pagedGateway: paged ? gateway : null,
    );
    final core = NativeCore._(host, library);
    final ready = Completer<void>();
    core._receive.listen((dynamic message) {
      final m = message as List;
      if (m[0] == 'ready') {
        core._worker = m[1] as SendPort;
        core._handle = m[2] as int;
        core.httpDNSImageOrigin = m[3] as String;
        ready.complete();
      } else if (m[0] == 'openError') {
        ready.completeError(StateError(m[1] as String));
      } else if (m[0] == 'event') {
        core._events.add(RuntimeEvent.fromBuffer(m[1] as List<int>));
      } else {
        final pending = core._pending.remove(m[1]);
        if (m[0] == 'error') {
          pending?.completeError(StateError(m[2] as String));
        } else {
          final value = m[2];
          pending?.complete(
            value is TransferableTypedData
                ? value.materialize().asUint8List()
                : value,
          );
        }
      }
    });
    Isolate? worker;
    try {
      worker = core._isolate = await Isolate.spawn(_nativeWorker, [
        core._receive.sendPort,
        library,
        gateway,
        initial,
        callback,
        proxyAddress,
        token,
        endpoint,
        host.paged,
      ]);
      await ready.future;
      // A slow history or upload invocation must not block incoming calls.
      core._eventWorker = await Isolate.spawn(_pollEvents, (
        core._receive.sendPort,
        library,
        core._handle,
      ));
      return core;
    } catch (_) {
      core._receive.close();
      worker?.kill();
      await host.close();
      await core._events.close();
      rethrow;
    }
  }

  Future<Object?> _send(String operation, [Object? payload, SendPort? worker]) {
    final id = ++_sequence;
    final c = Completer<Object?>();
    _pending[id] = c;
    (worker ?? _worker).send([operation, id, payload]);
    return c.future;
  }

  // A worker blocks in AirimCall. Uploads, messages and cancellation must not
  // queue behind each other or behind a slow directory refresh.
  late final _uploads = _CallPool(this, 3);
  late final _sends = _CallPool(this, 4);
  late final _controls = _CallPool(this, 1);

  // Bound concurrent avatar isolates when scrolling a long list of contacts.
  late final _avatarSlots = List.filled(4, Future<void>.value());
  int _nextAvatar = 0;

  Future<Uint8List> _avatarCall(Uint8List data) async {
    final slot = _nextAvatar++ % _avatarSlots.length;
    final before = _avatarSlots[slot];
    final done = Completer<void>();
    _avatarSlots[slot] = done.future;
    try {
      await before;
      if (_closed) throw StateError('客户端已关闭');
      return await _independentCall(_library, _handle, data);
    } finally {
      done.complete();
    }
  }

  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    if (_closed) throw StateError('客户端已关闭');
    final input = InvokeRequest(
      route: route,
      request: Any(
        typeUrl: 'type.googleapis.com/${request.info_.qualifiedMessageName}',
        value: request.writeToBuffer(),
      ),
    );
    // Public avatar reads and connection probes can wait on a slow proxy.
    // Run them off the ordered protocol worker so they cannot block sends,
    // event polling or disabling a broken proxy.
    final data = input.writeToBuffer();
    final bytes = switch (route) {
      'media/PreUpload' ||
      'media/UploadChunk' ||
      'media/CompleteUpload' ||
      'local/TransformMediaChunk' => await _uploads.run(data),
      'runtime/Send' || 'runtime/SendOnce' => await _sends.run(data),
      'runtime/ControlUpload' => await _controls.run(data),
      _ when route.startsWith('call/') => await _independentCall(
        _library,
        _handle,
        data,
      ),
      'runtime/ProxyAvatar' || 'runtime/PublicImage' => await _avatarCall(data),
      'runtime/TestProxy' ||
      'runtime/SetProxy' => await _independentCall(_library, _handle, data),
      _ => await _send('call', data) as List<int>,
    };
    final response = InvokeResponse.fromBuffer(bytes);
    if (response.hasError()) {
      throw CoreException.fromStatus(response.error);
    }
    if (!response.hasResponse()) throw StateError('核心库返回了空响应');
    return response.response.value;
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _eventWorker?.kill();
    _uploads.close();
    _sends.close();
    _controls.close();
    try {
      await _send('close');
    } finally {
      for (final call in _pending.values) {
        call.completeError(StateError('客户端已关闭'));
      }
      _pending.clear();
      _receive.close();
      _isolate.kill();
      await _host.close();
      await _events.close();
    }
  }
}

class _CallPool {
  final NativeCore core;
  final int limit;
  _CallPool(this.core, this.limit);
  int count = 0;
  final idle = <SendPort>[];
  final waiting = Queue<Completer<SendPort>>();

  Future<SendPort> acquire() async {
    if (idle.isNotEmpty) return idle.removeLast();
    if (count >= limit) {
      final next = Completer<SendPort>();
      waiting.add(next);
      return next.future;
    }
    count++;
    final ready = ReceivePort();
    try {
      await Isolate.spawn(_callWorker, (
        ready.sendPort,
        core._receive.sendPort,
        core._library,
        core._handle,
      ));
      final result = await ready.first;
      if (result is! SendPort) throw StateError(result.toString());
      return result;
    } catch (e) {
      count--;
      if (waiting.isNotEmpty) waiting.removeFirst().completeError(e);
      rethrow;
    } finally {
      ready.close();
    }
  }

  Future<List<int>> run(Uint8List data) async {
    final port = await acquire();
    try {
      if (core._closed) throw StateError('客户端已关闭');
      return await core._send('call', data, port) as List<int>;
    } finally {
      if (core._closed) {
        port.send(null);
      } else if (waiting.isNotEmpty) {
        waiting.removeFirst().complete(port);
      } else {
        idle.add(port);
      }
    }
  }

  void close() {
    for (final port in idle) {
      port.send(null);
    }
    for (final next in waiting) {
      next.completeError(StateError('客户端已关闭'));
    }
    idle.clear();
    waiting.clear();
  }
}

void _callWorker((SendPort, SendPort, String, int) args) {
  final (ready, parent, library, handle) = args;
  try {
    final lib = library.isEmpty
        ? DynamicLibrary.process()
        : DynamicLibrary.open(library);
    final call = lib.lookupFunction<_CallN, _CallD>('AirimCall');
    final output = _outputFor(lib, _workerBytes);
    final commands = ReceivePort();
    commands.listen((dynamic message) {
      if (message == null) {
        commands.close();
        if (library.isNotEmpty) lib.close();
        return;
      }
      final m = message as List;
      try {
        parent.send([
          'result',
          m[1],
          _request(call, output, handle, m[2] as Uint8List),
        ]);
      } catch (e) {
        parent.send(['error', m[1], e.toString()]);
      }
    });
    ready.send(commands.sendPort);
  } catch (e) {
    ready.send(e.toString());
  }
}

typedef _OpenN =
    Int32 Function(
      Pointer<Utf8>,
      Pointer<Uint8>,
      Size,
      Pointer<NativeFunction<StateCallback>>,
      UintPtr,
      Pointer<Uint64>,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _OpenD =
    int Function(
      Pointer<Utf8>,
      Pointer<Uint8>,
      int,
      Pointer<NativeFunction<StateCallback>>,
      int,
      Pointer<Uint64>,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _ProxyOpenN =
    Int32 Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Uint8>,
      Size,
      Pointer<NativeFunction<StateCallback>>,
      UintPtr,
      Pointer<Uint64>,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _ProxyOpenD =
    int Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Uint8>,
      int,
      Pointer<NativeFunction<StateCallback>>,
      int,
      Pointer<Uint64>,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _NetworkOpenN =
    Int32 Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Uint8>,
      Size,
      Pointer<NativeFunction<StateCallback>>,
      UintPtr,
      Pointer<Uint64>,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _NetworkOpenD =
    int Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Uint8>,
      int,
      Pointer<NativeFunction<StateCallback>>,
      int,
      Pointer<Uint64>,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _CallN =
    Int32 Function(
      Uint64,
      Pointer<Uint8>,
      Size,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _CallD =
    int Function(
      int,
      Pointer<Uint8>,
      int,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>,
    );
typedef _NextN =
    Int32 Function(Uint64, Uint32, Pointer<Pointer<Uint8>>, Pointer<Size>);
typedef _NextD = int Function(int, int, Pointer<Pointer<Uint8>>, Pointer<Size>);
typedef _CloseN =
    Int32 Function(Uint64, Pointer<Pointer<Uint8>>, Pointer<Size>);
typedef _CloseD = int Function(int, Pointer<Pointer<Uint8>>, Pointer<Size>);

typedef _NativeOperation = int Function(Pointer<Pointer<Uint8>>, Pointer<Size>);

// The native buffer expires at AirimFree. For large replies copy it straight
// into transferable storage instead of copying it again on SendPort.send.
Object _workerBytes(Uint8List bytes) => bytes.length >= 64 * 1024
    ? TransferableTypedData.fromList([bytes])
    : Uint8List.fromList(bytes);

T Function(_NativeOperation) _outputFor<T>(
  DynamicLibrary lib,
  T Function(Uint8List) copy,
) {
  final free = lib
      .lookupFunction<
        Void Function(Pointer<Uint8>),
        void Function(Pointer<Uint8>)
      >('AirimFree');
  T output(_NativeOperation run) {
    final out = calloc<Pointer<Uint8>>();
    final size = calloc<Size>();
    try {
      final code = run(out, size);
      final bytes = out.value == nullptr
          ? Uint8List(0)
          : out.value.asTypedList(size.value);
      if (code != 0) {
        throw StateError(utf8.decode(bytes, allowMalformed: true));
      }
      return copy(bytes);
    } finally {
      if (out.value != nullptr) free(out.value);
      calloc.free(out);
      calloc.free(size);
    }
  }

  return output;
}

T _request<T>(
  _CallD call,
  T Function(_NativeOperation) output,
  int handle,
  Uint8List bytes,
) {
  final input = calloc<Uint8>(bytes.length);
  try {
    input.asTypedList(bytes.length).setAll(0, bytes);
    return output((out, size) => call(handle, input, bytes.length, out, size));
  } finally {
    calloc.free(input);
  }
}

Future<Uint8List> _independentCall(
  String library,
  int handle,
  Uint8List bytes,
) => Isolate.run(() {
  final lib = library.isEmpty
      ? DynamicLibrary.process()
      : DynamicLibrary.open(library);
  try {
    return _request(
      lib.lookupFunction<_CallN, _CallD>('AirimCall'),
      _outputFor(lib, Uint8List.fromList),
      handle,
      bytes,
    );
  } finally {
    if (library.isNotEmpty) lib.close();
  }
});

void _pollEvents((SendPort, String, int) args) {
  final (parent, library, handle) = args;
  final lib = library.isEmpty
      ? DynamicLibrary.process()
      : DynamicLibrary.open(library);
  final output = _outputFor(lib, Uint8List.fromList);
  final next = lib.lookupFunction<_NextN, _NextD>('AirimNextEvent');
  try {
    while (true) {
      final bytes = output((out, size) => next(handle, 500, out, size));
      if (bytes.isNotEmpty) parent.send(['event', bytes]);
    }
  } catch (e) {
    parent.send([
      'event',
      RuntimeEvent(kind: EventKind.ERROR, detail: e.toString()).writeToBuffer(),
    ]);
  } finally {
    if (library.isNotEmpty) lib.close();
  }
}

void _nativeWorker(List<Object> args) {
  final parent = args[0] as SendPort;
  try {
    final library = args[1] as String;
    final lib = library.isEmpty
        ? DynamicLibrary.process()
        : DynamicLibrary.open(library);
    final paged = args[8] as bool;
    final open = lib.lookupFunction<_OpenN, _OpenD>(
      paged ? 'AirimOpenPaged' : 'AirimOpenWithState',
    );
    final call = lib.lookupFunction<_CallN, _CallD>('AirimCall');
    final close = lib.lookupFunction<_CloseN, _CloseD>('AirimClose');
    final output = _outputFor(lib, Uint8List.fromList);
    final reply = _outputFor(lib, _workerBytes);
    final proxyAddress = args[5] as String;
    final proxy = proxyAddress.isEmpty
        ? nullptr.cast<Utf8>()
        : proxyAddress.toNativeUtf8();
    final dohUrl = args[7] as String;
    final resolver = dohUrl.isNotEmpty ? dohUrl : args[6] as String;
    final dnsConfig = resolver.isEmpty
        ? nullptr.cast<Utf8>()
        : resolver.toNativeUtf8();
    final gateway = (args[2] as String).toNativeUtf8();
    var initial = args[3] as Uint8List;
    if (paged) {
      initial =
          (PagedOpen.fromBuffer(initial)
                ..proxyAddress = proxyAddress
                ..dohUrl = dohUrl
                ..httpdnsToken = args[6] as String)
              .writeToBuffer();
    }
    final state = initial.isEmpty
        ? nullptr.cast<Uint8>()
        : calloc<Uint8>(initial.length);
    if (initial.isNotEmpty) {
      state.asTypedList(initial.length).setAll(0, initial);
    }
    final callback = Pointer<NativeFunction<StateCallback>>.fromAddress(
      args[4] as int,
    );
    final handlePointer = calloc<Uint64>();
    late int handle;
    late String imageOrigin;
    try {
      final response = output((out, size) {
        if (!paged && dnsConfig != nullptr) {
          return lib.lookupFunction<_NetworkOpenN, _NetworkOpenD>(
            dohUrl.isNotEmpty ? 'AirimOpenWithDoH' : 'AirimOpenWithNetwork',
          )(
            gateway,
            proxy,
            dnsConfig,
            state,
            initial.length,
            callback,
            0,
            handlePointer,
            out,
            size,
          );
        }
        return paged || proxy == nullptr
            ? open(
                gateway,
                state,
                initial.length,
                callback,
                0,
                handlePointer,
                out,
                size,
              )
            : lib.lookupFunction<_ProxyOpenN, _ProxyOpenD>(
                'AirimOpenWithProxy',
              )(
                gateway,
                proxy,
                state,
                initial.length,
                callback,
                0,
                handlePointer,
                out,
                size,
              );
      });
      imageOrigin = utf8.decode(response);
      handle = handlePointer.value;
    } finally {
      calloc.free(gateway);
      if (proxy != nullptr) calloc.free(proxy);
      if (dnsConfig != nullptr) calloc.free(dnsConfig);
      if (state != nullptr) {
        calloc.free(state);
      }
      calloc.free(handlePointer);
    }
    final commands = ReceivePort();
    commands.listen((dynamic message) {
      final m = message as List;
      try {
        if (m[0] == 'close') {
          output((out, size) => close(handle, out, size));
          commands.close();
          parent.send(['result', m[1], null]);
          return;
        }
        parent.send([
          'result',
          m[1],
          _request(call, reply, handle, m[2] as Uint8List),
        ]);
      } catch (e) {
        parent.send(['error', m[1], e.toString()]);
      }
    });
    parent.send(['ready', commands.sendPort, handle, imageOrigin]);
  } catch (e) {
    parent.send(['openError', e.toString()]);
  }
}
