import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'package:fixnum/fixnum.dart' as fix;
import '../core/failed_messages.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/client/storage.pb.dart';
import 'device_database.dart';
import 'private_storage.dart';

typedef StateCallback = Void Function(UintPtr, Uint64, Pointer<Uint8>, Size);

/// SQLite runs outside both the UI isolate and the blocking protocol worker.
/// In particular, the worker can be waiting inside AirimCall for our ack.
abstract interface class MessagePages {
  bool get incremental;
  Future<(int, bool, List<List<Object?>>)> summaries(int owner, int after);
  Future<(int, bool, bool, ConversationState)> window(
    int owner,
    ConversationState c, {
    int anchor = 0,
    int direction = -1,
    int count = 50,
    int budget = 512 * 1024,
  });
  Future<List<Uint8List?>> previews(int owner, List<(int, String, int)> keys);
  Future<List<(int, int)>> candidates(
    int owner,
    StoreChat target,
    int after,
    int through,
  );
  Future<StoreReply> read(int owner, StoreRequest request);
}

class StateHost implements MessagePages, PrivateStorage {
  final SendPort _port;
  bool _closed = false;
  final bool paged;
  @override
  final bool incremental;
  StateHost._(this._port, this.paged, this.incremental);

  static Future<(StateHost, int, Uint8List)> open(
    String library,
    String path, {
    String? pagedGateway,
  }) async {
    final ready = ReceivePort();
    try {
      await Isolate.spawn(_serve, [
        ready.sendPort,
        library,
        path,
        pagedGateway,
      ]);
      final message = await ready.first;
      if (message is String) throw StateError(message);
      final (port, address, initial, paged, incremental) =
          message as (SendPort, int, Uint8List, bool, bool);
      return (StateHost._(port, paged, incremental), address, initial);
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
  Future<(int, bool, List<List<Object?>>)> summaries(
    int owner,
    int after,
  ) async =>
      await _ask('summaries', [owner, after])
          as (int, bool, List<List<Object?>>);

  @override
  Future<(int, bool, bool, ConversationState)> window(
    int owner,
    ConversationState c, {
    int anchor = 0,
    int direction = -1,
    int count = 50,
    int budget = 512 * 1024,
  }) async {
    final target = StoreChat(
      peerId: c.peerId,
      groupId: c.groupId,
      joinedRevision: c.joinedRevision,
    );
    final (rev, more, newer, bytes) =
        await _ask('window', [
              owner,
              target.writeToBuffer(),
              anchor,
              direction,
              count,
              budget,
            ])
            as (int, bool, bool, Uint8List);
    return (rev, more, newer, ConversationState.fromBuffer(bytes));
  }

  @override
  Future<List<Uint8List?>> previews(
    int owner,
    List<(int, String, int)> keys,
  ) async => await _ask('previews', [owner, keys]) as List<Uint8List?>;

  @override
  Future<List<(int, int)>> candidates(
    int owner,
    StoreChat target,
    int after,
    int through,
  ) async =>
      await _ask('candidates', [owner, target.writeToBuffer(), after, through])
          as List<(int, int)>;

  @override
  Future<StoreReply> read(int owner, StoreRequest request) async {
    final bytes =
        await _ask('query', [owner, request.writeToBuffer()]) as Uint8List;
    return StoreReply.fromBuffer(bytes);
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

void _serve(List<Object?> args) {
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
    final gateway = args[3] as String?;
    final supports =
        lib.providesSymbol('AirimOpenPaged') &&
        lib.providesSymbol('AirimReplyStore');
    final store = gateway != null && supports
        ? db.openPaged(
            Uri.parse(gateway).toString().replaceFirst(RegExp(r'/+$'), ''),
          )
        : null;
    final replyStore = store == null
        ? null
        : lib.lookupFunction<
            Int32 Function(Uint64, Pointer<Uint8>, Size),
            int Function(int, Pointer<Uint8>, int)
          >('AirimReplyStore');
    final incremental =
        store != null &&
        lib.providesSymbol('AirimPagedFeatures') &&
        lib.lookupFunction<Uint32 Function(), int Function()>(
                  'AirimPagedFeatures',
                )() &
                1 !=
            0;
    final initial = store?.bootstrap().writeToBuffer() ?? db.initialState();
    final callback = NativeCallable<StateCallback>.listener((
      int tag,
      int ticket,
      Pointer<Uint8> data,
      int size,
    ) {
      if (store != null) {
        Pointer<Uint8> out = nullptr;
        int length = 0;
        try {
          Uint8List reply;
          try {
            final bytes = Uint8List.fromList(data.asTypedList(size));
            reply = store
                .handle(StoreRequest.fromBuffer(bytes), bytes)
                .writeToBuffer();
          } catch (_) {
            reply = StoreReply(rejected: true).writeToBuffer();
          }
          out = calloc<Uint8>(reply.length);
          out.asTypedList(reply.length).setAll(0, reply);
          length = reply.length;
        } finally {
          free(data);
          replyStore!(ticket, out, length);
          if (out != nullptr) calloc.free(out);
        }
        return;
      }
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
          case 'previews':
            reply.send(
              store!.previews(m[2] as int, m[3] as List<(int, String, int)>),
            );
          case 'candidates':
            reply.send(
              store!.candidates(
                m[2] as int,
                StoreChat.fromBuffer(m[3] as Uint8List),
                m[4] as int,
                m[5] as int,
              ),
            );
          case 'summaries':
            reply.send(store!.summaries(m[2] as int, m[3] as int));
          case 'window':
            reply.send(
              store!.window(
                m[2] as int,
                StoreChat.fromBuffer(m[3] as Uint8List),
                m[4] as int,
                m[5] as int,
                m[6] as int,
                m[7] as int,
              ),
            );
          case 'query':
            reply.send(
              store!
                  .query(
                    m[2] as int,
                    StoreRequest.fromBuffer(m[3] as Uint8List),
                  )
                  .writeToBuffer(),
            );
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
    ready.send((
      commands.sendPort,
      callback.nativeFunction.address,
      initial,
      store != null,
      incremental,
    ));
  } catch (e) {
    opened?.close();
    ready.send(e.toString());
  }
}
