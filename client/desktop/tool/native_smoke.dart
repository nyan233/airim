// Opt-in check: creates two test accounts and retains their data.
import 'dart:async';
import 'dart:io';
import 'package:protobuf/protobuf.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';

Future<T> call<T>(
  ClientCore c,
  String route,
  GeneratedMessage r,
  T Function(List<int>) decode,
) async => decode(await c.invoke(route, r));
void check(bool v, String label) {
  if (!v) throw StateError(label);
}

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    throw ArgumentError(
      'Pass the absolute native library path and optionally gateway URL',
    );
  }
  final directory = await Directory.systemTemp.createTemp('airim-desktop-e2e-');
  final url = args.length > 1 ? args[1] : 'http://localhost:8080';
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final a = await NativeCore.open(args[0], url, '${directory.path}/a.pb');
  ClientCore? b;
  StreamSubscription<RuntimeEvent>? subscription;
  try {
    b = await NativeCore.open(args[0], url, '${directory.path}/b.pb');
    await a.invoke(
      'runtime/Register',
      RuntimeCredentials(
        account: 'desktop_a_$stamp',
        password: 'Desktop-test-$stamp',
        name: '桌面测试 A',
      ),
    );
    await b.invoke(
      'runtime/Register',
      RuntimeCredentials(
        account: 'desktop_b_$stamp',
        password: 'Desktop-test-$stamp',
        name: '桌面测试 B',
      ),
    );
    final sa = await call(
      a,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    final sb = await call(
      b,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    final aid = sa.session.profile.id, bid = sb.session.profile.id;
    await a.invoke('contact/Apply', contact.PeerRequest(peerId: bid));
    final pending = await call(
      b,
      'contact/List',
      contact.ListRequest(state: contact.State.STATE_PENDING),
      contact.ListResponse.fromBuffer,
    );
    await b.invoke(
      'contact/Respond',
      contact.RespondRequest(
        peerId: aid,
        applicationVersion: pending.contacts.single.applicationVersion,
        accept: true,
      ),
    );
    final received = Completer<void>();
    subscription = b.events.listen((e) {
      if (e.kind == EventKind.MESSAGE_NEW && !received.isCompleted) {
        received.complete();
      }
    });
    final request = msg.SendRequest(
      peerId: bid,
      clientMsgId: 'desktop-smoke-$stamp',
      kind: msg.Kind.KIND_TEXT,
      content: msg.MessageContent(
        text: msg.TextContent(text: 'Flutter → Go：你好 👋'),
      ),
    );
    final sent = await call(
      a,
      'runtime/Send',
      request,
      msg.MessageResponse.fromBuffer,
    );
    await received.future.timeout(const Duration(seconds: 20));
    await b.invoke('runtime/Sync', Empty());
    var snapshot = await call(
      b,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    check(
      snapshot.conversations.single.messages.single.content.text.text ==
          'Flutter → Go：你好 👋',
      'UTF-8 event delivery',
    );
    final duplicate = await call(
      a,
      'runtime/Send',
      request,
      msg.MessageResponse.fromBuffer,
    );
    check(sent.message.msgId == duplicate.message.msgId, 'idempotent send');
    await a.invoke(
      'user/SetConversationPreferences',
      user.SetConversationPreferencesRequest(
        peerId: bid,
        shareReadReceipts: true,
      ),
    );
    await b.invoke(
      'user/SetConversationPreferences',
      user.SetConversationPreferencesRequest(
        peerId: aid,
        shareReadReceipts: true,
      ),
    );
    await b.invoke(
      'message/MarkRead',
      msg.MarkReadRequest(peerId: aid, readThrough: sent.message.msgId),
    );
    final read = await call(
      a,
      'message/GetReadState',
      msg.ConversationRequest(peerId: bid),
      msg.ReadResponse.fromBuffer,
    );
    check(read.peer.readThrough >= sent.message.msgId, 'read state');
    await a.invoke(
      'message/Revoke',
      msg.MessageRequest(peerId: bid, msgId: sent.message.msgId),
    );
    await b.invoke('runtime/Sync', Empty());
    snapshot = await call(
      b,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    check(
      snapshot.conversations.single.messages.single.revokedAtMs.toInt() > 0,
      'revoke placeholder',
    );
    final g = await call(
      a,
      'group/Create',
      group.CreateRequest(name: '桌面集成测试', requestId: 'desktop-group-$stamp'),
      group.GroupResponse.fromBuffer,
    );
    await a.invoke(
      'group/AddMember',
      group.MemberRequest(groupId: g.group.groupId, userId: bid),
    );
    await a.invoke(
      'runtime/SendText',
      RuntimeSendText(groupId: g.group.groupId, text: '群聊已连接'),
    );
    await subscription.cancel();
    subscription = null;
    await b.close();
    b = null;
    await a.invoke(
      'runtime/SendText',
      RuntimeSendText(peerId: bid, text: '离线恢复测试'),
    );
    b = await NativeCore.open(args[0], url, '${directory.path}/b.pb');
    await b.invoke('runtime/Sync', Empty());
    snapshot = await call(
      b,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    check(snapshot.session.profile.id == bid, 'session restoration');
    final direct = snapshot.conversations.singleWhere((c) => c.peerId == aid);
    check(
      direct.messages.length == 2 &&
          direct.messages.last.content.text.text == '离线恢复测试',
      'offline recovery without duplicates',
    );
    check(
      snapshot.conversations.any(
        (c) =>
            c.groupId == g.group.groupId &&
            c.messages.single.content.text.text == '群聊已连接',
      ),
      'group sync',
    );
    try {
      await b.invoke(
        'message/Revoke',
        msg.MessageRequest(peerId: aid, msgId: direct.messages.last.msgId),
      );
      throw StateError('Expected typed error');
    } on CoreException catch (e) {
      check(e.source == 'message' && e.code == 10002, 'typed service error');
    }
    stdout.writeln(
      'PASS: FFI, register, contacts, realtime UTF-8, idempotency, read, revoke, groups, restart/offline recovery, typed errors.',
    );
    stdout.writeln('Test state retained at ${directory.path}');
  } finally {
    await subscription?.cancel();
    await b?.close();
    await a.close();
  }
}
