import 'dart:async';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/conversation_pane.dart';
import 'package:airim_desktop/ui/progress_ring.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, loadFonts, capture;

class DelayedCore extends FakeCore {
  final gate = Completer<void>();
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    if (route != 'runtime/Send') return super.invoke(route, request);
    final b = request as msg.SendRequest;
    sends.add(b);
    final id = Int64(sends.length);
    if (sends.length == 1) await gate.future;
    final rows = snapshot.conversations.single.messages;
    rows.add(
      msg.Entry(
        clientMsgId: b.clientMsgId,
        msgId: id,
        kind: b.kind,
        senderId: Int64(7),
        content: b.content,
        sentAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    rows.sort((a, b) => a.msgId.compareTo(b.msgId));
    return [];
  }
}

void main() {
  for (final mobile in [true, false]) {
    testWidgets(
      'immediate echo, concurrent sends and late ACK on ${mobile ? 'mobile' : 'desktop'}',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(mobile ? 320 : 760, 640);
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.runAsync(loadFonts);
        final source = await t.runAsync(
          () => ChatFile.inspect('assets/airim.png', asFile: true),
        );
        final core = DelayedCore();
        core.snapshot = RuntimeState(
          session: user.AuthResponse(
            sessionToken: 'fixture',
            profile: user.Profile(id: Int64(7), name: '沈言'),
          ),
          conversations: [ConversationState(peerId: Int64(9))],
        );
        final model = ChatModel(core, secretStore: TestSecrets())
          ..state = core.snapshot
          ..selected = 'p:9';
        model.profiles['9'] = user.Profile(id: Int64(9), name: '林夏');
        addTearDown(() async {
          await t.pumpWidget(const SizedBox.shrink());
          await t.runAsync(model.shutdown);
          model.dispose();
        });
        await t.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('capture'),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: airimTheme(),
              home: Scaffold(
                body: ListenableBuilder(
                  listenable: model,
                  builder: (_, _) => ConversationPane(
                    model: model,
                    conversation: model.active!,
                    onInvite: () {},
                    mobile: mobile,
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final hold = Completer<void>();
        model.outbox.enqueue(
          model.active!,
          msg.Entry(clientMsgId: 'attachment', kind: msg.Kind.KIND_FILE),
          (job) async {
            model.outbox.stage(job, SendStage.uploading);
            job.progress.value = .5;
            await hold.future;
          },
          file: source!,
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 220));
        expect(find.byType(UploadRing), findsOneWidget);
        expect(t.widget<UploadRing>(find.byType(UploadRing)).value, .5);
        expect(
          t
              .widget<CircularProgressIndicator>(
                find.descendant(
                  of: find.byType(UploadRing),
                  matching: find.byType(CircularProgressIndicator),
                ),
              )
              .value,
          .5,
        );
        expect(find.textContaining('%'), findsNothing);
        final editor = find.byKey(const ValueKey('message-input'));
        Future<void> send(String text) async {
          await t.enterText(editor, text);
          await t.pump();
          await t.tap(find.byKey(const ValueKey('send-message')));
          await t.pump();
          expect(t.widget<TextField>(editor).controller!.text, isEmpty);
          expect(find.text(text), findsOneWidget);
        }

        await send('到南门了');
        expect(core.gate.isCompleted, isFalse);
        expect(model.active!.messages, isEmpty);
        final first = core.sends.single.clientMsgId;
        final key = ValueKey(('p:9', first));
        final initial = t.element(find.byKey(key));
        await send('我穿着白色外套');
        await t.enterText(editor, '草稿');
        await t.pump();
        expect(core.sends, hasLength(2));
        expect(model.totalUnread, 0);
        expect(model.chatRows(model.active!).map((r) => r.entry.clientMsgId), [
          'attachment',
          first,
          core.sends.last.clientMsgId,
        ]);
        await capture(t, mobile ? 'outbox-phone' : 'outbox-desktop');
        core.gate.complete();
        await t.pump();
        await t.pump();
        expect(t.element(find.byKey(key)), same(initial));
        expect(t.widget<TextField>(editor).controller!.text, '草稿');
        expect(model.chatRows(model.active!), hasLength(3));
        expect(find.byType(UploadRing), findsOneWidget);
        hold.complete();
        await t.pumpAndSettle();
        expect(model.outbox.items, isEmpty);
        expect(model.active!.messages.map((e) => e.msgId.toInt()), [1, 2]);
        expect(t.takeException(), isNull);
      },
    );
  }
}
