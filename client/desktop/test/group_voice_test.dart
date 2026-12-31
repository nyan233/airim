import 'dart:async';
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/group_voice.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/call/api.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/group_voice.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

const group = 'g_11111111111111111111111111111111';
GroupVoiceResponse view(int count) => GroupVoiceResponse(
  capacity: 50,
  canSpeak: true,
  room: GroupVoice(
    groupId: group,
    callId: 'current',
    groupName: '周末骑行群与非常非常长的群名称测试',
    members: [
      for (int i = 0; i < count; i++)
        VoiceMember(
          userId: Int64(i + 1),
          name: '成员 $i 的一个很长很长很长的群名片',
          identity: 'speaker$i',
          connected: true,
        ),
    ],
  ),
);

class _Core implements ClientCore {
  final routes = <String>[];
  GroupVoiceResponse response = view(50);
  @override
  Stream<RuntimeEvent> get events => const Stream.empty();
  @override
  Future<void> close() async {}
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    if (route == 'user/ListBlockedUsers') {
      return user.BlockedUsersResponse().writeToBuffer();
    }
    routes.add(route);
    if (route == 'call/JoinGroupVoice') {
      final q = request as GroupVoiceRequest;
      expect(q.callId, 'current');
      expect(q.groupId, group);
      expect(q.mic, isFalse);
      expect(q.requestId.length, 32);
      throw CoreException('call', ErrorCode.CALL_ROOM_FULL.value, 'full');
    }
    return response.writeToBuffer();
  }
}

void main() {
  testWidgets(
    'other devices clear a pending reminder and stale replies cannot restore it',
    (tester) async {
      final core = _Core();
      final model = ChatModel(core);
      final v = model.voice;
      core.response = view(
        2,
      )..reminderUntilMs = Int64(DateTime.now().millisecondsSinceEpoch + 30000);
      Future<void> refresh() =>
          v.hint(group.codeUnits, (_) => true, () async => []);
      await refresh();
      expect(v.invitation, isNotNull);
      final delayed = Completer<List<Int64>>();
      final stale = v.hint(group.codeUnits, (_) => true, () => delayed.future);
      await tester.pump();
      core.response.clearReminderUntilMs();
      await refresh();
      delayed.complete([]);
      await stale;
      expect(v.invitation, isNull);
      expect(core.routes, everyElement('call/GetGroupVoice'));
      model.dispose();
    },
  );
  testWidgets(
    'group call admission handles a full room and a race for the last seat',
    (tester) async {
      final core = _Core();
      final model = ChatModel(core);
      model.state.session = user.AuthResponse(
        sessionToken: 'fixture',
        profile: user.Profile(id: Int64(70)),
      );
      model.voice.bind(model.myId, 'fixture');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GroupVoiceBar(model: model, groupId: group),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('50/50'), findsOneWidget);
      await tester.tap(find.text(defaultStrings.gvFull));
      expect(core.routes, ['call/GetGroupVoice']);
      core.response = view(49);
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      await tester.tap(find.text(defaultStrings.gvJoin));
      await tester.pumpAndSettle();
      expect(find.text(defaultStrings.gvIntro), findsOneWidget);
      expect(core.routes.contains('call/JoinGroupVoice'), isFalse);
      await tester.tap(
        find.widgetWithText(FilledButton, defaultStrings.gvJoin),
      );
      await tester.pumpAndSettle();
      expect(model.voice.issue, VoiceIssue.full);
      expect(model.voice.busy, isFalse);
      expect(model.voice.mic, isFalse);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    },
  );
  testWidgets(
    '50 members, listen-only, collapse and explicit admin end on small screens',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 560);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final core = _Core();
      final model = ChatModel(core);
      final voice = model.voice;
      voice.active = view(50)
        ..canSpeak = false
        ..canEnd = true;
      voice.connected = true;
      voice.speaking = {'speaker1'};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GroupVoiceOverlay(model: model, child: const Text('chat')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(defaultStrings.gvSpeaking), findsOneWidget);
      expect(find.text(defaultStrings.gvListen), findsOneWidget);
      await tester.tap(find.byTooltip(defaultStrings.gvHide));
      await tester.pumpAndSettle();
      await tester.tap(find.text(defaultStrings.callReturn));
      await tester.pumpAndSettle();
      await tester.tap(find.text(defaultStrings.gvEnd));
      await tester.pumpAndSettle();
      expect(core.routes, isEmpty);
      expect(find.text(defaultStrings.gvEndConfirm), findsOneWidget);
      await tester.tap(find.text(defaultStrings.gvEnd));
      await tester.pumpAndSettle();
      expect(core.routes, ['call/EndGroupVoice']);
      expect(voice.busy, isFalse);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    },
  );
}
