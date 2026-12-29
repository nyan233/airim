import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/app.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import '../test/widget_test.dart' show FakeCore, TestSecrets;

const _myName = '苏曼';
const _peerName = '林舟';
const _draft = '下午三点见，记得带设计稿';
const _softwareKeyboard = bool.fromEnvironment(
  'AIRIM_TEST_SOFTWARE_KEYBOARD',
  defaultValue: true,
);
final _input = find.byKey(const ValueKey('message-input'));

class _FixtureCore extends FakeCore {
  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) {
    if (route == 'user/GetMyProfile') {
      return Future.value(
        user.MyProfileResponse(
          account: 'airim_ui_fixture',
          profile: snapshot.session.profile,
        ).writeToBuffer(),
      );
    }
    return super.invoke(route, input);
  }
}

ChatModel _fixture() {
  final self = Int64(7);
  final peer = Int64(9);
  final other = Int64(12);
  final now = DateTime.now();
  msg.Entry message(int id, Int64 sender, int minutesAgo, String text) =>
      msg.Entry(
        msgId: Int64(id),
        senderId: sender,
        kind: msg.Kind.KIND_TEXT,
        sentAtMs: Int64(
          now.subtract(Duration(minutes: minutesAgo)).millisecondsSinceEpoch,
        ),
        content: msg.MessageContent(text: msg.TextContent(text: text)),
      );

  final core = _FixtureCore()
    ..snapshot = RuntimeState(
      session: user.AuthResponse(
        sessionToken: 'fixture-only',
        profile: user.Profile(
          id: self,
          name: _myName,
          signature: '把日常交流做得更顺手。',
          mood: '下午开会',
        ),
      ),
      conversations: [
        ConversationState(
          peerId: peer,
          ownRead: msg.ReadState(readThrough: Int64(2)),
          messages: [
            message(1, self, 18, '下午有空一起看一下新版吗？'),
            message(2, peer, 15, '可以，那我们会议室见。'),
          ],
        ),
        ConversationState(
          peerId: other,
          ownRead: msg.ReadState(readThrough: Int64(1)),
          messages: [message(1, other, 45, '我已经把会议记录整理好了。')],
        ),
      ],
    );
  final model = ChatModel(core, secretStore: TestSecrets())
    ..state = core.snapshot
    ..online = true;
  model.profiles.addAll({
    '$peer': user.Profile(id: peer, name: _peerName),
    '$other': user.Profile(id: other, name: '陈晓'),
  });
  return model;
}

Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 80),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 6),
);

Future<void> _waitForKeyboard(WidgetTester tester) async {
  for (var i = 0; i < 50 && tester.view.viewInsets.bottom == 0; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    tester.view.viewInsets.bottom,
    greaterThan(0),
    reason: 'Enable the on-screen keyboard on the device or simulator.',
  );
  await _settle(tester);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Native mobile layout, ${_softwareKeyboard ? 'software' : 'hardware'} keyboard, emoji and profile',
    (tester) async {
      final model = _fixture();

      Future<void> screenshot(String name) async {
        expect(tester.takeException(), isNull);
        await binding.takeScreenshot(name);
      }

      try {
        await tester.pumpWidget(
          AirimApp(model: model, locale: const Locale('zh')),
        );
        await _settle(tester);
        if (Platform.isAndroid) {
          await binding.convertFlutterSurfaceToImage();
          await tester.pump();
        }
        expect(find.byType(NavigationBar), findsOneWidget);
        await screenshot('01-conversations');

        await tester.tap(find.text(_peerName));
        await _settle(tester);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.text('可以，那我们会议室见。'), findsOneWidget);
        await screenshot('02-conversation');

        await tester.tap(_input);
        if (_softwareKeyboard) await _waitForKeyboard(tester);
        final draft = tester.widget<TextField>(_input).controller!;
        draft.value = TextEditingValue(
          text: _draft,
          selection: TextSelection.collapsed(offset: _draft.length),
        );
        await _settle(tester);
        if (_softwareKeyboard) {
          final send = find.byKey(const ValueKey('send-message'));
          final scale = tester.view.devicePixelRatio;
          final keyboardTop =
              (tester.view.physicalSize.height -
                  tester.view.viewInsets.bottom) /
              scale;
          expect(tester.getBottomLeft(send).dy, lessThanOrEqualTo(keyboardTop));
          await screenshot('03-keyboard');
        }

        await tester.tap(find.byTooltip('表情'));
        await _settle(tester);
        expect(find.byKey(const ValueKey('emoji-grid')), findsOneWidget);
        final smile = find.widgetWithText(InkWell, '😀');
        expect(tester.getSize(smile).shortestSide, greaterThanOrEqualTo(44));
        await screenshot('04-emoji');

        await tester.tap(smile);
        await _settle(tester);
        expect(draft.text, '$_draft😀');
        await tester.tap(find.byTooltip('返回会话列表'));
        await _settle(tester);
        expect(find.byType(NavigationBar), findsOneWidget);

        await tester.tap(find.text(_peerName));
        await _settle(tester);
        expect(tester.widget<TextField>(_input).controller!.text, '$_draft😀');
        await tester.tap(find.byTooltip('返回会话列表'));
        await _settle(tester);

        await tester.tap(find.widgetWithText(NavigationDestination, '我'));
        await _settle(tester);
        await tester.tap(find.text(_myName));
        await _settle(tester);
        expect(find.text('我的资料'), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        await screenshot('05-profile');
        await tester.tap(find.text('编辑'));
        await _settle(tester);
        expect(find.text('账号：airim_ui_fixture'), findsOneWidget);
        final profile = find.byKey(const ValueKey('profile-name'));
        expect(tester.widget<TextField>(profile).controller!.text, _myName);
        await screenshot('06-profile-edit');
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await model.shutdown();
        model.dispose();
      }
    },
    skip: !Platform.isAndroid && !Platform.isIOS,
  );
}
