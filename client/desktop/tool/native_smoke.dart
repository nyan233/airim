// Opt-in check: creates two test accounts and retains their data.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/core/privacy.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:protobuf/protobuf.dart';
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';

class MemorySecrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

Future<T> call<T>(
  ClientCore c,
  String route,
  GeneratedMessage r,
  T Function(List<int>) decode,
) async => decode(await c.invoke(route, r));
void check(bool v, String label) {
  if (!v) throw StateError(label);
}

List<String> testInvitationCodes(int count, {int offset = 0}) {
  const configured = String.fromEnvironment('AIRIM_TEST_INVITATION_CODES');
  final raw = configured.isNotEmpty
      ? configured
      : Platform.environment['AIRIM_TEST_INVITATION_CODES'] ?? '';
  final codes = raw.trim().isEmpty
      ? <String>[]
      : raw.split(',').map((code) => code.trim().toLowerCase()).toList();
  final requiredCount = offset + count;
  final invitationPattern = RegExp(r'^[0-9a-f]{16}$');
  if (codes.length < requiredCount ||
      codes.toSet().length != codes.length ||
      codes.any((code) => !invitationPattern.hasMatch(code))) {
    throw StateError(
      'Set AIRIM_TEST_INVITATION_CODES to at least $requiredCount fresh, '
      'distinct, comma-separated 16-character hexadecimal invitation codes.',
    );
  }
  return codes.sublist(offset, requiredCount);
}

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    throw ArgumentError(
      'Pass the absolute native library path and optionally gateway URL',
    );
  }
  final codes = testInvitationCodes(2);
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
        invitationCode: codes[0],
      ),
    );
    await b.invoke(
      'runtime/Register',
      RuntimeCredentials(
        account: 'desktop_b_$stamp',
        password: 'Desktop-test-$stamp',
        name: '桌面测试 B',
        invitationCode: codes[1],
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
    // Blacklist is independent of friendship and scoped to the authenticated user.
    await a.invoke(
      'user/SetConversationPreferences',
      user.SetConversationPreferencesRequest(peerId: bid, blocked: true),
    );
    final blocked = await call(
      a,
      'user/ListBlockedUsers',
      user.ListBlockedUsersRequest(limit: 1),
      user.BlockedUsersResponse.fromBuffer,
    );
    check(
      blocked.userIds.single == bid && blocked.nextPeerId == 0,
      'non-friend blacklist listing',
    );
    final otherBlocked = await call(
      b,
      'user/ListBlockedUsers',
      user.ListBlockedUsersRequest(),
      user.BlockedUsersResponse.fromBuffer,
    );
    check(otherBlocked.userIds.isEmpty, 'blacklist account isolation');
    await a.invoke(
      'user/SetConversationPreferences',
      user.SetConversationPreferencesRequest(peerId: bid, blocked: false),
    );
    final unblocked = await call(
      a,
      'user/ListBlockedUsers',
      user.ListBlockedUsersRequest(),
      user.BlockedUsersResponse.fromBuffer,
    );
    check(unblocked.userIds.isEmpty, 'unblock persists');
    await a.invoke(
      'user/UpdateProfile',
      user.UpdateProfileRequest(
        name: '桌面资料测试 A',
        signature: 'profile check',
        mood: '测试',
      ),
    );
    final updatedState = await call(
      a,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    check(
      updatedState.session.profile.name == '桌面资料测试 A' &&
          updatedState.session.profile.signature == 'profile check',
      'profile snapshot updated',
    );

    final contactEvent = Completer<void>();
    final contactSubscription = b.events.listen((event) {
      if (event.notification.eventType == 'contact.changed' &&
          !contactEvent.isCompleted) {
        contactEvent.complete();
      }
    });
    await a.invoke('contact/Apply', contact.PeerRequest(peerId: bid));
    await contactEvent.future.timeout(const Duration(seconds: 15));
    await contactSubscription.cancel();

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
    final secretsA = MemorySecrets(), secretsB = MemorySecrets();
    final privacyA = PrivacyController(a, secretsA),
        privacyB = PrivacyController(b, secretsB);
    await privacyA.initialize(sa);
    await privacyB.initialize(sb);
    final devices = await privacyA.devices(sa, bid);
    final chosen = devices
        .where((device) => device.deviceId == sb.session.deviceId)
        .single;
    final reverse = (await privacyB.devices(
      sb,
      aid,
    )).singleWhere((device) => device.deviceId == sa.session.deviceId);
    check(
      privacyA.securityCode(chosen) == privacyB.securityCode(reverse),
      'symmetric safety code',
    );
    await privacyA.trust(chosen, true);
    await privacyB.trust(reverse, true);
    final encrypted = await privacyA.seal(
      sa,
      bid,
      'private-$stamp',
      '这条消息只有两台设备能解密 🔐',
      {chosen.deviceId},
    );
    final retried = await privacyA.seal(
      sa,
      bid,
      'private-$stamp',
      '这条消息只有两台设备能解密 🔐',
      {chosen.deviceId},
    );
    check(
      base64Encode(encrypted.writeToBuffer()) ==
          base64Encode(retried.writeToBuffer()),
      'private retries preserve bytes and recipients',
    );
    final sealedResponse = await call(
      a,
      'runtime/Send',
      encrypted,
      msg.MessageResponse.fromBuffer,
    );
    check(
      sealedResponse.message.kind == msg.Kind.KIND_ENCRYPTED &&
          !sealedResponse.message.content.hasText(),
      'wire payload is encrypted',
    );
    await b.invoke('runtime/Sync', Empty());
    final encryptedState = await call(
      b,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    final encryptedConversation = encryptedState.conversations.singleWhere(
      (c) => c.peerId == aid,
    );
    await privacyB.decrypt(
      encryptedState,
      encryptedConversation,
      encryptedConversation.messages,
    );
    check(
      privacyB.cleartext.values.contains('这条消息只有两台设备能解密 🔐'),
      'private recipient decrypts',
    );
    await privacyA.trust(
      chosen.deepCopy()..fingerprint = List.filled(32, 0),
      true,
    );
    try {
      await privacyA.seal(sa, bid, 'changed-$stamp', 'blocked', {
        chosen.deviceId,
      });
      throw StateError('identity change accepted');
    } on ClientIssue catch (e) {
      check(
        e == ClientIssue.verifyAgain,
        'changed identity blocks private send',
      );
    }
    await privacyA.trust(chosen, true);
    await subscription.cancel();
    subscription = null;
    await b.close();
    b = null;
    var offline = false;
    for (var retry = 0; retry < 20; retry++) {
      final current = await privacyA.devices(sa, bid);
      if (current.any(
        (device) => device.deviceId == chosen.deviceId && !device.online,
      )) {
        offline = true;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    check(offline, 'phone must be registered and disconnected');
    final offlineRequest = await privacyA.seal(
      sa,
      bid,
      'offline-$stamp',
      '离线密信',
      {chosen.deviceId},
    );
    final receipt = await call(
      a,
      'runtime/Send',
      offlineRequest,
      msg.MessageResponse.fromBuffer,
    );
    final again = await call(
      a,
      'runtime/Send',
      offlineRequest,
      msg.MessageResponse.fromBuffer,
    );
    check(again.message.msgId == receipt.message.msgId, 'offline idempotency');

    await a.invoke(
      'runtime/SendText',
      RuntimeSendText(peerId: bid, text: '离线恢复测试'),
    );
    await a.close();
    b = await NativeCore.open(args[0], url, '${directory.path}/b.pb');
    await b.invoke('runtime/Sync', Empty());
    snapshot = await call(
      b,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    check(snapshot.session.profile.id == bid, 'session restoration');
    final restoredPrivacy = PrivacyController(b, secretsB);
    final privateConversation = snapshot.conversations.singleWhere(
      (c) => c.peerId == aid,
    );
    await restoredPrivacy.decrypt(
      snapshot,
      privateConversation,
      privateConversation.messages,
    );
    check(
      restoredPrivacy.cleartext.values.contains('这条消息只有两台设备能解密 🔐'),
      'already opened plaintext history survives a restart',
    );
    check(
      restoredPrivacy.cleartext.values.contains('离线密信'),
      'receiver decrypted offline delivery after sender closed',
    );

    final direct = snapshot.conversations.singleWhere((c) => c.peerId == aid);
    check(
      direct.messages.length == 4 &&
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
      'PASS: FFI, contact push, text, read, revoke, groups, authenticated E2EE, safety codes, identity-change blocking, encrypted retries and restart recovery.',
    );
    stdout.writeln('Test state retained at ${directory.path}');
  } finally {
    await subscription?.cancel();
    await b?.close();
    await a.close();
  }
}
