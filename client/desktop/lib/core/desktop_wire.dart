import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';
import '../generated/client/desktop_ipc.pb.dart';
import '../generated/client/protocol.pb.dart';
import 'native_core.dart';

/// Stream decoder used for the inherited bootstrap pipe and all socket roles.
/// Check each length before allocating the body, including on fragmented input.
Stream<DesktopFrame> desktopFrames(Stream<List<int>> source, int limit) async* {
  final header = ByteData(4);
  var bytes = header.buffer.asUint8List();
  var offset = 0;
  var prefix = true;
  await for (final chunk in source) {
    var pos = 0;
    while (pos < chunk.length) {
      final n = min(chunk.length - pos, bytes.length - offset);
      bytes.setRange(offset, offset + n, chunk, pos);
      offset += n;
      pos += n;
      if (offset != bytes.length) continue;
      offset = 0;
      if (prefix) {
        final size = header.getUint32(0);
        if (size == 0 || size > limit) {
          throw const FormatException('Invalid IPC length');
        }
        bytes = Uint8List(size);
      } else {
        final v = DesktopFrame.fromBuffer(bytes);
        if (v.major != 1) {
          throw const FormatException('Desktop protocol version mismatch');
        }
        yield v;
        bytes = header.buffer.asUint8List();
      }
      prefix = !prefix;
    }
  }
  if (!prefix || offset != 0) {
    throw const FormatException('Truncated IPC frame');
  }
}

class DesktopWire {
  DesktopWire._(this.socket, this.scope, this.limit);
  final Socket socket;
  final DesktopFrame scope;
  final int limit;
  final _pending = <Int64, Completer<List<int>>>{};
  final _waiters = Queue<Completer<void>>();
  final _events = StreamController<DesktopFrame>.broadcast();
  Stream<DesktopFrame> get events => _events.stream;
  final _hello = Completer<DesktopHello>();
  final _closed = Completer<void>();
  Future<void> get done => _closed.future;
  bool get closed => _closed.isCompleted;
  var _next = Int64.ZERO;
  late final DesktopHello welcome;

  static Future<DesktopWire> connect(
    DesktopFrame bootstrap,
    DesktopHello hello,
  ) async {
    if (bootstrap.kind != DesktopFrame_Kind.HELLO ||
        hello.endpoint.isEmpty ||
        hello.proof.length != 32) {
      throw const FormatException('Invalid desktop bootstrap');
    }
    final socket = await Socket.connect(
      InternetAddress(hello.endpoint, type: InternetAddressType.unix),
      0,
      timeout: const Duration(seconds: 2),
    );
    final w = DesktopWire._(
      socket,
      bootstrap,
      hello.role == DesktopHello_Role.DATA ? 1 << 20 : 64 << 10,
    );
    unawaited(w._listen());
    unawaited(socket.done.then<void>((_) {}, onError: (Object e) => w.close()));
    try {
      w._send(
        DesktopFrame_Kind.HELLO,
        Int64.ZERO,
        DesktopMethod.DESKTOP_UNSPECIFIED,
        hello.writeToBuffer(),
      );
      w.welcome = await w._hello.future.timeout(const Duration(seconds: 2));
      if (w.welcome.role != hello.role) throw StateError('Unexpected IPC role');
      return w;
    } catch (_) {
      w.close();
      rethrow;
    }
  }

  Future<void> _listen() async {
    BytesBuilder? chunks;
    Int64? assembling;
    try {
      await for (final f in desktopFrames(socket, limit)) {
        if (f.hostEpoch != scope.hostEpoch ||
            f.sessionEpoch != scope.sessionEpoch ||
            f.peerEpoch != scope.peerEpoch) {
          throw StateError('Stale desktop frame');
        }
        if (!_hello.isCompleted) {
          if (f.kind != DesktopFrame_Kind.WELCOME ||
              f.payload.length > 4096 ||
              f.more) {
            throw StateError('Desktop handshake failed');
          }
          _hello.complete(DesktopHello.fromBuffer(f.payload));
          continue;
        }
        if (f.kind == DesktopFrame_Kind.EVENT &&
            f.requestId == Int64.ZERO &&
            !f.more) {
          _events.add(f);
          continue;
        }
        if (f.kind != DesktopFrame_Kind.RESPONSE &&
            f.kind != DesktopFrame_Kind.ERROR) {
          throw const FormatException('Unexpected IPC response');
        }
        if (assembling != null && assembling != f.requestId) {
          throw const FormatException('Invalid IPC continuation');
        }
        List<int> data = f.payload;
        if (f.more || chunks != null) {
          assembling = f.requestId;
          (chunks ??= BytesBuilder(copy: false)).add(data);
          if (chunks.length > 16 << 20) {
            throw const FormatException('IPC response too large');
          }
          if (f.more) continue;
          data = chunks.takeBytes();
          chunks = null;
          assembling = null;
        }
        final c = _pending[f.requestId];
        if (c == null || c.isCompleted) continue;
        if (f.kind == DesktopFrame_Kind.ERROR) {
          c.completeError(
            CoreException.fromStatus(ServiceError.fromBuffer(data)),
          );
        } else {
          c.complete(data);
        }
      }
    } catch (_) {
      // Do not expose peer data or bootstrap material in exception logs.
    } finally {
      close();
    }
  }

  void _send(
    DesktopFrame_Kind kind,
    Int64 id,
    DesktopMethod method,
    Uint8List data, {
    int timeout = 30000,
  }) {
    if (closed) throw StateError('Desktop channel closed');
    if (data.length > 16 << 20) {
      throw ArgumentError('Desktop request too large');
    }
    var pos = 0;
    do {
      final end = min(data.length, pos + limit - 128);
      final encoded = DesktopFrame(
        major: 1,
        kind: kind,
        requestId: id,
        hostEpoch: scope.hostEpoch,
        sessionEpoch: scope.sessionEpoch,
        peerEpoch: scope.peerEpoch,
        methodId: method,
        timeoutMs: timeout,
        payload: Uint8List.sublistView(data, pos, end),
        more: end < data.length,
      ).writeToBuffer();
      final packet = Uint8List(4 + encoded.length);
      ByteData.sublistView(packet).setUint32(0, encoded.length);
      packet.setRange(4, packet.length, encoded);
      socket.add(packet);
      pos = end;
    } while (pos < data.length);
  }

  Future<List<int>> request(
    DesktopMethod m,
    GeneratedMessage v, {
    int seconds = 30,
  }) async {
    while (_pending.length >= 32 && !closed) {
      final c = Completer<void>();
      _waiters.add(c);
      await c.future;
    }
    if (closed) throw StateError('Desktop channel closed');
    final id = _next += Int64.ONE;
    final c = Completer<List<int>>();
    _pending[id] = c;
    try {
      _send(
        DesktopFrame_Kind.REQUEST,
        id,
        m,
        v.writeToBuffer(),
        timeout: seconds * 1000,
      );
      return await c.future.timeout(
        Duration(seconds: seconds),
        onTimeout: () {
          if (!closed) _send(DesktopFrame_Kind.CANCEL, id, m, Uint8List(0));
          throw TimeoutException('Desktop request timed out');
        },
      );
    } finally {
      _pending.remove(id);
      if (_waiters.isNotEmpty) _waiters.removeFirst().complete();
    }
  }

  void close() {
    if (closed) return;
    _closed.complete();
    socket.destroy();
    final error = StateError('Desktop channel closed');
    if (!_hello.isCompleted) _hello.completeError(error);
    for (final v in _pending.values) {
      if (!v.isCompleted) v.completeError(error);
    }
    for (final waiter in _waiters) {
      waiter.complete();
    }
    _waiters.clear();
    unawaited(_events.close());
  }
}
