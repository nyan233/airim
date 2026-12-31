import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';
import 'package:protobuf/well_known_types/google/protobuf/any.pb.dart';

import '../generated/client/bindings.pb.dart';
import '../generated/client/desktop_ipc.pb.dart';
import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/client/storage.pb.dart';
import '../generated/user/api.pb.dart' as user;
import '../storage/device_database.dart';
import '../storage/state_host.dart';
import '../storage/private_storage.dart';
import 'desktop_wire.dart';
import 'failed_messages.dart';
import 'native_core.dart';

/// One authenticated role per renderer, assigned by the parent through
/// inherited stdin. No socket location or secret is accepted from argv.
class DesktopCore implements PagedCore, MessagePages, PrivateStorage {
  DesktopCore._(this.control, this._data, this.isCall) {
    unawaited(
      control.done.then((_) {
        if (!_closing) onDisconnect?.call();
      }),
    );
    if (!isCall) {
      unawaited(
        _data.done.then((_) {
          if (!_closing) control.close();
        }),
      );
    }
  }
  final DesktopWire control, _data;
  final bool isCall;
  bool _closing = false;
  void Function()? onDisconnect;
  String mediaRoot = '';
  bool get tray => control.welcome.tray;
  @override
  String httpDNSImageOrigin = '';
  @override
  MessagePages get pages => this;
  @override
  bool get incremental => true;
  @override
  Stream<RuntimeEvent> get events => control.events
      .where((e) => e.methodId == DesktopMethod.RUNTIME_EVENT)
      .map((e) => RuntimeEvent.fromBuffer(e.payload));
  Stream<DesktopWindow> get windows => control.events
      .where((e) => e.methodId == DesktopMethod.WINDOW)
      .map((e) => DesktopWindow.fromBuffer(e.payload));
  Stream<DesktopCall> get calls => control.events
      .where((e) => e.methodId == DesktopMethod.CALL)
      .map((e) => DesktopCall.fromBuffer(e.payload));
  Stream<RuntimeEvent> get signals => control.events
      .where((e) => e.methodId == DesktopMethod.CALL_EVENT)
      .map((e) => RuntimeEvent.fromBuffer(e.payload));

  static Future<DesktopCore> connect() async {
    final bootstrap = await desktopFrames(
      stdin,
      4096,
    ).first.timeout(const Duration(seconds: 5));
    final hello = DesktopHello.fromBuffer(bootstrap.payload);
    final control = await DesktopWire.connect(bootstrap, hello);
    final call = hello.role == DesktopHello_Role.CALL_CONTROL;
    final data = call
        ? control
        : await DesktopWire.connect(
            bootstrap,
            DesktopHello(
              role: DesktopHello_Role.DATA,
              endpoint: hello.endpoint,
              proof: control.welcome.proof,
            ),
          );
    bootstrap.clearPayload();
    control.welcome.clearProof();
    return DesktopCore._(control, data, call);
  }

  Future<void> attach(DesktopAttach options, String path) async {
    Future<DesktopAttach> open() async => DesktopAttach.fromBuffer(
      await control.request(DesktopMethod.ATTACH, options),
    );
    var reply = await open();
    if (reply.migrate) {
      // Only the legacy offline converter can touch v0. The Go host has
      // released .writer and has not started the runtime or MQTT yet.
      final device = DeviceDatabase.open(path);
      try {
        device.openPaged(options.gateway);
      } finally {
        device.close();
      }
      reply = await open();
      if (reply.migrate) throw StateError('Device migration did not finish');
    }
    httpDNSImageOrigin = reply.imageOrigin;
    mediaRoot = reply.mediaRoot;
  }

  Future<void> lifecycle(
    DesktopWindow_Action action, {
    bool active = false,
  }) async {
    await control.request(
      DesktopMethod.WINDOW,
      DesktopWindow(action: action, active: active),
    );
  }

  Future<StoreChat?> ready() async {
    final r = DesktopWindow.fromBuffer(
      await control.request(
        DesktopMethod.WINDOW,
        DesktopWindow(action: DesktopWindow_Action.READY),
      ),
    );
    return r.hasChat() ? r.chat : null;
  }

  Future<void> hide(ConversationState? c) async {
    await control.request(
      DesktopMethod.WINDOW,
      DesktopWindow(
        action: DesktopWindow_Action.HIDDEN,
        chat: c == null
            ? null
            : StoreChat(
                peerId: c.peerId,
                groupId: c.groupId,
                joinedRevision: c.joinedRevision,
              ),
      ),
    );
  }

  @override
  Future<T> privateQuery<T>(PrivateQuery<T> query) async {
    final request = switch (query) {
      ReadPrivateBodies q => DesktopPrivate(
        operation: DesktopPrivate_Operation.READ_BODIES,
        scope: q.scope,
        peer: Int64(q.peer),
        rows: q.entries.map((e) => DesktopPrivateRow(id: Int64(e.id))),
      ),
      OpenPrivateBody q => DesktopPrivate(
        operation: DesktopPrivate_Operation.OPEN_BODY,
        scope: q.scope,
        peer: Int64(q.peer),
        rows: [
          DesktopPrivateRow(
            id: Int64(q.id),
            sender: Int64(q.sender),
            envelope: q.original,
            plaintext: q.text,
            protectedMediaKey: q.mediaKey,
          ),
        ],
      ),
      ReadPrivateRecord q => DesktopPrivate(
        operation: DesktopPrivate_Operation.READ_RECORD,
        scope: q.scope,
        name: q.name,
      ),
      WritePrivateRecord q => DesktopPrivate(
        operation: DesktopPrivate_Operation.WRITE_RECORD,
        scope: q.scope,
        name: q.name,
        value: q.value,
      ),
      FindSeal q => DesktopPrivate(
        operation: DesktopPrivate_Operation.FIND_SEAL,
        scope: q.scope,
        peer: Int64(q.peer),
        name: q.id,
        inputHash: q.insert?.input,
        value: q.insert?.request,
      ),
      ForgetSeal q => DesktopPrivate(
        operation: DesktopPrivate_Operation.FORGET_SEAL,
        scope: q.scope,
        peer: Int64(q.peer),
        name: q.id,
      ),
    };
    final reply = DesktopPrivate.fromBuffer(
      await _data.request(DesktopMethod.PRIVATE_STORAGE, request),
    );
    final Object? result = switch (query) {
      ReadPrivateBodies _ => <int, PrivateBody>{
        for (final row in reply.rows)
          row.id.toInt(): (
            sender: row.sender.toInt(),
            revoked: row.revoked.toInt(),
            envelope: row.envelope.isEmpty
                ? null
                : Uint8List.fromList(row.envelope),
            text: row.hasPlaintext() ? row.plaintext : null,
            mediaKey: row.protectedMediaKey.isEmpty
                ? null
                : Uint8List.fromList(row.protectedMediaKey),
          ),
      },
      OpenPrivateBody _ => reply.updated,
      ReadPrivateRecord _ =>
        reply.hasValue() ? Uint8List.fromList(reply.value) : null,
      FindSeal _ =>
        reply.hasValue()
            ? (input: reply.inputHash, request: Uint8List.fromList(reply.value))
            : null,
      WritePrivateRecord _ || ForgetSeal _ => null,
    };
    return result as T;
  }

  Future<DesktopCall> call(DesktopCall q) async =>
      DesktopCall.fromBuffer(await control.request(DesktopMethod.CALL, q));
  Future<DesktopMedia> media(DesktopMedia q) async => DesktopMedia.fromBuffer(
    await _data.request(DesktopMethod.CACHE, q, seconds: 90),
  );
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    if (route == 'runtime/SetRealtimeMode' && request is RuntimeRealtimeMode) {
      await lifecycle(
        DesktopWindow_Action.VISIBLE,
        active: request.mode == RealtimeMode.FOREGROUND,
      );
      return const [];
    }
    final q = InvokeRequest(
      route: route,
      request: Any(
        typeUrl: 'type.googleapis.com/${request.info_.qualifiedMessageName}',
        value: request.writeToBuffer(),
      ),
    );
    final r = InvokeResponse.fromBuffer(
      await _data.request(
        DesktopMethod.INVOKE,
        q,
        seconds: route == 'media/UploadChunk' ? 90 : 30,
      ),
    );
    if (r.hasError()) throw CoreException.fromStatus(r.error);
    if (!r.hasResponse()) throw StateError('Empty desktop response');
    return r.response.value;
  }

  Future<DesktopPage> _page(DesktopQuery q) async =>
      DesktopPage.fromBuffer(await _data.request(DesktopMethod.PAGE, q));

  @override
  Future<(int, bool, List<List<Object?>>)> summaries(
    int owner,
    int after,
  ) async {
    final p = await _page(
      DesktopQuery(
        kind: DesktopQuery_Kind.SUMMARIES,
        owner: Int64(owner),
        after: Int64(after),
      ),
    );
    return (
      p.revision.toInt(),
      p.reset,
      [
        for (final r in p.rows)
          [
            r.chat.peerId.toInt(),
            r.chat.groupId,
            Uint8List.fromList(r.progress),
            r.unread.toInt(),
            r.mentions.toInt(),
            r.progress.isEmpty ? null : r.version.toInt(),
            r.latest.toInt(),
            r.activity.toInt(),
            r.chat.joinedRevision.toInt(),
            r.firstMention.toInt(),
          ],
      ],
    );
  }

  @override
  Future<(int, bool, bool, ConversationState)> window(
    int owner,
    ConversationState c, {
    int anchor = 0,
    int direction = -1,
    int count = 50,
    int budget = 512 * 1024,
  }) async {
    final p = await _page(
      DesktopQuery(
        kind: DesktopQuery_Kind.WINDOW,
        owner: Int64(owner),
        after: Int64(anchor),
        direction: direction,
        count: count,
        budget: budget,
        chats: [
          StoreChat(
            peerId: c.peerId,
            groupId: c.groupId,
            joinedRevision: c.joinedRevision,
          ),
        ],
      ),
    );
    return (p.revision.toInt(), p.earlier, p.later, p.window);
  }

  @override
  Future<List<Uint8List?>> previews(
    int owner,
    List<(int, String, int)> keys,
  ) async {
    final p = await _page(
      DesktopQuery(
        kind: DesktopQuery_Kind.PREVIEWS,
        owner: Int64(owner),
        chats: [
          for (final k in keys)
            StoreChat(
              peerId: Int64(k.$1),
              groupId: k.$2,
              joinedRevision: Int64(k.$3),
            ),
        ],
      ),
    );
    return [
      for (final b in p.previews) b.isEmpty ? null : Uint8List.fromList(b),
    ];
  }

  @override
  Future<List<(int, int)>> candidates(
    int owner,
    StoreChat target,
    int after,
    int through,
  ) async {
    final p = await _page(
      DesktopQuery(
        kind: DesktopQuery_Kind.CANDIDATES,
        owner: Int64(owner),
        chats: [target],
        after: Int64(after),
        through: Int64(through),
      ),
    );
    return [
      for (var i = 0; i < p.candidates.length; i += 2)
        (p.candidates[i].toInt(), p.candidates[i + 1].toInt()),
    ];
  }

  @override
  Future<StoreReply> read(int owner, StoreRequest request) async =>
      (await _page(
        DesktopQuery(
          kind: DesktopQuery_Kind.READ,
          owner: Int64(owner),
          read: request,
        ),
      )).result;

  @override
  Future<List<FailedSend>> failedFor(RuntimeState state) async {
    final p = await _page(
      DesktopQuery(kind: DesktopQuery_Kind.FAILED, owner: state.ownerId),
    );
    final blocked = <Int64, bool>{};
    for (final row in p.rows.where((r) => r.blocked < 0)) {
      final peer = row.failed.peerId;
      if (blocked.containsKey(peer)) continue;
      try {
        final data = await invoke(
          'user/GetConversationPreferences',
          user.GetConversationPreferencesRequest(
            peerId: peer,
            sessionToken: state.session.sessionToken,
          ),
        ).timeout(const Duration(seconds: 2));
        blocked[peer] = user.PreferencesResponse.fromBuffer(
          data,
        ).preferences.blocked;
        await _page(
          DesktopQuery(
            kind: DesktopQuery_Kind.BLOCKED,
            owner: state.ownerId,
            chats: [StoreChat(peerId: peer)],
            blocked: blocked[peer],
          ),
        );
      } catch (_) {
        blocked[peer] = false;
      }
    }
    return [
      for (final row in p.rows)
        FailedSend(
          send: row.failed,
          error: row.error,
          createdAtMs: row.activity,
          blockedByMe:
              row.blocked == 1 ||
              row.blocked < 0 && blocked[row.failed.peerId] == true,
        ),
    ];
  }

  @override
  Future<void> close() async {
    _closing = true;
    _data.close();
    control.close();
  }
}
