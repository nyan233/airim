import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart' as fix;
import '../core/failed_messages.dart';
import '../generated/client/runtime.pb.dart';
import 'device_database.dart';
import 'private_storage.dart';

typedef StateCallback = Void Function(UintPtr, Uint64, Pointer<Uint8>, Size);

/// SQLite runs outside both the UI isolate and the blocking protocol worker.
/// In particular, the worker can be waiting inside AirimCall for our ack.
class StateHost implements PrivateStorage {
  final SendPort _port;
  bool _closed = false;
  StateHost._(this._port);

  static Future<(StateHost, int, Uint8List)> open(
    String library,
    String path,
  ) async {
    final ready = ReceivePort();
    try {
      await Isolate.spawn(_serve, [ready.sendPort, library, path]);
      final message = await ready.first;
      if (message is String) throw StateError(message);
      final (port, address, initial) = message as (SendPort, int, Uint8List);
      return (StateHost._(port), address, initial);
    } finally {
      ready.close();
    }
  }

  Future<Object?> _ask(String action, [List<Object> args = const []]) async {
    if (_closed) throw StateError('本地会话已关闭');
    if (action == 'close') _closed = true;
    final result = ReceivePort();
    try {
      _port.send([result.sendPort, action, ...args]);
      final value = await result.first;
      if (value is String) throw StateError(value);
      return value;
    } finally {
      result.close();
    }
  }

  Future<void> close() async {
    await _ask('close');
  }

  @override
  Future<T> privateQuery<T>(PrivateQuery<T> query) async =>
      await _ask('private', [query]) as T;

  Future<List<FailedSend>> failedFor(
    RuntimeState state,
    Future<bool> Function(fix.Int64) isBlocked,
  ) async {
    if (state.session.sessionToken.isEmpty ||
        state.ownerId != state.session.profile.id) {
      return [];
    }
    final scope = <Object>[state.gatewayEndpoint, state.ownerId.toInt()];
    final rows = await _ask('read', scope) as List<Map<String, Object?>>;
    final peers = <int, bool>{};
    for (final row in rows) {
      if (row['blocked_by_me'] != -1) continue;
      final peer = row['peer_id'] as int;
      if (!peers.containsKey(peer)) {
        final blocked = await isBlocked(fix.Int64(peer));
        peers[peer] = blocked;
        await _ask('blocked', [...scope, peer, blocked]);
      }
      row['blocked_by_me'] = peers[peer]! ? 1 : 0;
    }
    return rows.map(DeviceDatabase.decode).toList();
  }
}

void _serve(List<Object> args) {
  final ready = args[0] as SendPort;
  DeviceDatabase? opened;
  try {
    final path = args[1] as String;
    final lib = path.isEmpty
        ? DynamicLibrary.process()
        : DynamicLibrary.open(path);
    final ack = lib
        .lookupFunction<Int32 Function(Uint64, Int32), int Function(int, int)>(
          'AirimAckState',
        );
    final free = lib
        .lookupFunction<
          Void Function(Pointer<Uint8>),
          void Function(Pointer<Uint8>)
        >('AirimFree');
    final db = opened = DeviceDatabase.open(args[2] as String);
    final initial = db.initialState();
    final callback = NativeCallable<StateCallback>.listener((
      int tag,
      int ticket,
      Pointer<Uint8> data,
      int size,
    ) {
      var accepted = 0;
      try {
        final change = StateChange.fromBuffer(data.asTypedList(size));
        db.save(change);
        // Ack 2 lets Go discard delivered envelopes. SQLite owns them now.
        accepted = change.state.session.deviceId.isEmpty ? 1 : 2;
      } catch (_) {
        // A failed transaction must never advance a protocol cursor.
      } finally {
        free(data);
        ack(ticket, accepted);
      }
    });
    final commands = ReceivePort();
    commands.listen((dynamic message) {
      final m = message as List;
      final reply = m[0] as SendPort;
      try {
        switch (m[1]) {
          case 'private':
            reply.send(db.query(m[2] as PrivateQuery));
          case 'read':
            reply.send(db.failures(m[2] as String, m[3] as int));
          case 'blocked':
            db.resolveBlocked(
              m[2] as String,
              m[3] as int,
              m[4] as int,
              m[5] as bool,
            );
            reply.send(null);
          case 'close':
            commands.close();
            callback.close();
            db.close();
            reply.send(null);
        }
      } catch (e) {
        // SQL errors can contain parameters, including local chat bodies.
        reply.send(m[1] == 'private' ? 'private storage failed' : e.toString());
      }
    });
    ready.send((commands.sendPort, callback.nativeFunction.address, initial));
  } catch (e) {
    opened?.close();
    ready.send(e.toString());
  }
}
