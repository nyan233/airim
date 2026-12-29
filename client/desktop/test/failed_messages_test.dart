import 'dart:async';

import 'package:airim_desktop/core/failed_messages.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'social_features_test.dart'
    show Fixture, home, tap, shot, owner, friend, other, desktopTest;

const reason = '你已拉黑对方，解除拉黑后可重试';
final input = find.byKey(const ValueKey('message-input'));
final submit = find.byKey(const ValueKey('send-message'));

class BlockedCore extends Fixture implements FailedMessageSource {
  final failed = <FailedSend>[];
  @override
  Future<List<FailedSend>> failedFor(RuntimeState state) async =>
      List.of(failed);

  bool blocked = true;
  Completer<void>? gate;
  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (route == 'local/OpenText') {
      final envelope = (input as OpenTextRequest).envelope;
      if (envelope.recipientDeviceId != 'this-device') {
        throw StateError('wrong device');
      }
      return OpenTextResponse(
        text: '本机解密 ${envelope.clientMsgId}',
      ).writeToBuffer();
    }
    if (route != 'runtime/Send' && route != 'runtime/SendOnce') {
      return super.invoke(route, input);
    }
    final request = input as msg.SendRequest;
    sends.add(request.deepCopy());
    await gate?.future;
    final id = request.clientMsgId;
    final pending = PendingSend(
      clientMsgId: id,
      peerId: request.peerId,
      groupId: request.groupId,
      kind: request.kind,
      content: request.content,
    );
    if (blocked) {
      final status = ServiceError(
        source: 'message',
        code: msg.ErrorCode.MESSAGE_FORBIDDEN.value,
        message: 'permission denied',
      );
      if (!failed.any((f) => f.send.clientMsgId == id)) {
        failed.add(
          FailedSend(
            send: pending,
            createdAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
            blockedByMe: true,
            error: status,
          ),
        );
      }
      throw CoreException.fromStatus(status);
    }
    failed.removeWhere((f) => f.send.clientMsgId == id);
    snapshot.conversations.add(
      ConversationState(
        peerId: request.peerId,
        messages: [
          msg.Entry(
            msgId: Int64(29),
            clientMsgId: id,
            senderId: owner,
            kind: request.kind,
            content: request.content,
            sentAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
          ),
        ],
      ),
    );
    return [];
  }
}

Future<void> send(WidgetTester t, String text) async {
  await t.enterText(input, text);
  await t.pump();
  await tap(t, submit);
}

void main() {
  testWidgets(
    'private failures open the sender copy only and retry identical envelopes',
    (t) async {
      final core = BlockedCore();
      core.snapshot.session.deviceId = 'this-device';
      final model = await home(t, core, selected: 'p:8');
      for (final id in ['a', 'b']) {
        await model.submit(
          msg.SendRequest(
            peerId: friend,
            clientMsgId: id,
            kind: msg.Kind.KIND_ENCRYPTED,
            content: msg.MessageContent(
              encrypted: msg.EncryptedContent(
                protocol: 'airim-sealed-text-v1',
                envelopes: [
                  for (final device in ['recipient', 'this-device'])
                    msg.DeviceEnvelope(
                      deviceId: device,
                      ciphertext: SealedEnvelope(
                        clientMsgId: id,
                        recipientDeviceId: device,
                        ciphertext: [1, 2, 3],
                      ).writeToBuffer(),
                    ),
                ],
              ),
            ),
          ),
        );
      }
      await t.pumpAndSettle();
      final chat = model.active!;
      expect(
        model
            .chatRows(chat)
            .map((row) => model.displayText(chat, row.entry, defaultStrings)),
        ['本机解密 a', '本机解密 b'],
      );
      expect(find.text('[发送失败] [私密消息]'), findsOneWidget);
      expect(find.byIcon(LucideIcons.lockKeyhole), findsNWidgets(2));
      expect(find.byIcon(LucideIcons.check), findsNothing);
      expect(find.byIcon(LucideIcons.checkCheck), findsNothing);
      await model.retry(model.failedSends.first);
      expect(core.sends.last.clientMsgId, 'a');
      expect(core.sends.last.content, core.sends.first.content);
      expect(core.sends.last.content.encrypted.envelopes, hasLength(2));
      expect(model.error, isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );
  desktopTest(
    'blocked chat persists inline, retries once with the same ID and replaces the bubble',
    (t) async {
      final core = BlockedCore();
      final model = await home(t, core, selected: 'p:8');
      const text = '明天见，记得带上相机。';
      await send(t, text);
      final id = core.sends.single.clientMsgId;
      expect(id, isNotEmpty);
      final retry = find.byKey(ValueKey('retry-$id'));
      expect(retry, findsOneWidget);
      expect(find.text(reason), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(find.byIcon(LucideIcons.checkCheck), findsNothing);
      expect(find.byIcon(LucideIcons.check), findsNothing);
      expect(find.textContaining('permission denied'), findsNothing);
      expect(model.error, isNull);
      expect(model.totalUnread, 0);
      expect(model.messages(model.active!), isEmpty);
      expect(t.widget<TextField>(input).controller!.text, isEmpty);
      expect(t.getCenter(retry).dx, lessThan(t.getCenter(find.text(text)).dx));
      expect(
        t.getTopLeft(find.text(reason)).dy,
        greaterThan(t.getBottomRight(find.text(text)).dy),
      );
      await shot(t, 'failed-send');
      // Open the message menu on the bubble padding. The text itself
      // has a separate platform selection menu.
      await t.tapAt(
        t.getTopLeft(find.text(text)) + const Offset(-5, 6),
        buttons: kSecondaryMouseButton,
      );
      await t.pumpAndSettle();
      expect(find.text('复制'), findsOneWidget);
      expect(find.text('撤回'), findsNothing);
      await t.tapAt(const Offset(12, 12));
      await t.pumpAndSettle();
      await tap(t, retry);
      expect(core.sends, hasLength(2));
      expect(core.sends.last.clientMsgId, id);
      expect(find.text(reason), findsOneWidget);
      expect(model.error, isNull);
      await t.enterText(input, '下一条草稿');
      await t.pump();
      core.blocked = false;
      core.gate = Completer<void>();
      await t.tap(retry);
      await t.pump();
      expect(find.text('重试中'), findsOneWidget);
      await model.retry(model.failedSends.single);
      expect(core.sends, hasLength(3));
      core.gate!.complete();
      await t.pumpAndSettle();
      expect(core.sends.last.clientMsgId, id);
      expect(core.sends.last.content, core.sends.first.content);
      expect(core.sends.last.sessionToken, 'fixture');
      expect(
        find.descendant(
          of: find.byType(SelectableText),
          matching: find.text(text),
        ),
        findsOneWidget,
      );
      expect(model.chatRows(model.active!), hasLength(1));
      expect(retry, findsNothing);
      expect(find.text(reason), findsNothing);
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
      expect(t.widget<TextField>(input).controller!.text, '下一条草稿');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'failed bubbles survive reopening on a 320dp phone',
    (t) async {
      final core = BlockedCore();
      final model = await home(t, core, size: const Size(320, 690));
      await tap(t, find.text('许杉'));
      await send(t, '这是一条未能发出的较长消息，应该自动换行，而且不会和重试按钮重叠。');
      await send(t, '第二条');
      expect(find.text(reason), findsNWidgets(2));
      expect(model.totalUnread, 0);
      expect(model.chatRows(ConversationState(peerId: other)), isEmpty);
      await shot(t, 'failed-send-phone');
      await tap(t, find.byTooltip('返回会话列表'));
      expect(find.text('[发送失败] 第二条'), findsOneWidget);
      await tap(t, find.text('许杉'));
      expect(find.text(reason), findsNWidgets(2));
      await t.longPress(find.text('第二条'));
      await t.pumpAndSettle();
      expect(find.text('复制'), findsOneWidget);
      expect(find.text('撤回'), findsNothing);
      expect(t.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
  test('a generic refusal does not disclose the other party’s blacklist', () {
    final failed = FailedSend(
      send: PendingSend(peerId: friend),
      error: ServiceError(
        source: 'message',
        code: msg.ErrorCode.MESSAGE_FORBIDDEN.value,
      ),
    );
    expect(defaultStrings.failedSendReason(failed), contains('聊天权限'));
    failed.send
      ..clearPeerId()
      ..groupId = 'team';
    expect(defaultStrings.failedSendReason(failed), contains('发言权限'));
  });
}
