import 'dart:async';
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/group_voice.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/call/api.pb.dart';
import 'package:airim_desktop/generated/group/api.pb.dart' as gp;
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
  final photos = <gp.LookupRequest>[];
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
    if (route == 'group/LookupMembers') {
      photos.add(request as gp.LookupRequest);
      return gp.MembersResponse().writeToBuffer();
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

class _MobileVoice extends GroupVoiceController {
  _MobileVoice(super.core, super.settings)
    : super(
        friends: (_) async => [
          gp.Member(userId: Int64(1), name: '已在场'),
          gp.Member(userId: Int64(80), name: '机器人', isBot: true),
          gp.Member(userId: Int64(81), name: '周野'),
          gp.Member(userId: Int64(82), name: '小满', card: '阿满'),
        ],
      );
  @override
  bool get mobile => true;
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
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(defaultStrings.gvJoin),
        ),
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
      await tester.tap(find.byTooltip(defaultStrings.callReturn));
      await tester.pumpAndSettle();
      await tester.tap(find.text(defaultStrings.gvEnd));
      await tester.pumpAndSettle();
      expect(core.routes, isEmpty);
      expect(find.text(defaultStrings.gvEndConfirm), findsOneWidget);
      expect(find.text(defaultStrings.gvEndDetail(50)), findsOneWidget);
      await tester.tap(find.text(defaultStrings.cancel));
      await tester.pumpAndSettle();
      expect(core.routes, isEmpty);
      await tester.tap(find.text(defaultStrings.gvEnd));
      await tester.pumpAndSettle();
      await tester.tap(find.text(defaultStrings.gvConfirmEnd));
      await tester.pumpAndSettle();
      expect(core.routes, ['call/EndGroupVoice']);
      expect(voice.busy, isFalse);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    },
  );
  testWidgets(
    'automatic roster, manual layout and inline restore across room updates',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 720);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final core = _Core();
      final model = ChatModel(core);
      final v = model.voice;
      v.active = view(9);
      v.connected = true;
      final l = defaultStrings;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              GroupVoiceOverlay(model: model, child: child!),
          home: Scaffold(
            body: Column(
              children: [
                GroupVoiceBar(model: model, groupId: group),
                const Text('chat'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('voice-grid')), findsOneWidget);
      expect(core.photos.single.userIds, hasLength(9));
      v.speaking = {'speaker2'};
      v.collapse(false);
      await tester.pumpAndSettle();
      expect(find.textContaining(l.gvSpeaking), findsOneWidget);
      expect(core.photos, hasLength(1));
      v.active = view(10);
      v.collapse(false);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('voice-list')), findsOneWidget);
      await tester.tap(find.byTooltip(l.gvGrid));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l.gvHide));
      await tester.pumpAndSettle();
      expect(find.byTooltip(l.callReturn), findsOneWidget);
      expect(find.byTooltip(l.gvLeave), findsOneWidget);
      await tester.tap(find.byTooltip(l.callReturn));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('voice-grid')), findsOneWidget);
      await tester.tap(find.text(l.gvLeave));
      await tester.pumpAndSettle();
      expect(v.listMode, isNull);
      expect(core.routes, ['call/LeaveGroupVoice']);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    },
  );
  testWidgets(
    'mobile reminder picker filters room, bots and submitted targets in a short viewport',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 560);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final core = _Core();
      final model = ChatModel(core);
      final v = _MobileVoice(core, model.calls.settings);
      final l = defaultStrings;
      core.response = view(1)
        ..canRemind = true
        ..canEnd = true;
      v.active = core.response;
      v.connected = true;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => Overlay.wrap(
            child: Material(
              child: GroupVoicePanel(controller: v, canHide: true),
            ),
          ),
          home: const SizedBox(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.gvAlone), findsOneWidget);
      expect(find.text(l.gvEarpiece), findsOneWidget);
      await tester.tap(find.text(l.gvReminder));
      await tester.pumpAndSettle();
      expect(find.text('已在场'), findsNothing);
      expect(find.text('机器人'), findsNothing);
      expect(find.text('周野'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '小满');
      await tester.pumpAndSettle();
      expect(find.text('周野'), findsNothing);
      expect(find.text('阿满'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(l.gvReminder),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.gvSentCount(1)), findsOneWidget);
      expect(v.reminded, {Int64(82)});
      expect(core.routes, ['call/RemindGroupVoice']);
      await tester.tap(find.text(l.gvDone));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
      v.dispose();
      model.dispose();
    },
  );

  testWidgets(
    'large text keeps voice controls and confirmation reachable in landscape',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(560, 320);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final core = _Core();
      final model = ChatModel(core);
      final v = _MobileVoice(core, model.calls.settings);
      final l = defaultStrings;
      v.active = view(10)
        ..canRemind = true
        ..canEnd = true;
      v.connected = true;
      v.issue = VoiceIssue.mic;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.8)),
            child: Overlay.wrap(
              child: Material(
                child: GroupVoicePanel(controller: v, canHide: true),
              ),
            ),
          ),
          home: const SizedBox(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.gvLeave).hitTestable(), findsOneWidget);
      await tester.tap(find.text(l.gvEnd));
      await tester.pumpAndSettle();
      expect(find.text(l.gvConfirmEnd).hitTestable(), findsOneWidget);
      await tester.tap(find.text(l.cancel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.gvReminder));
      await tester.pumpAndSettle();
      expect(find.text(l.gvDone).hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      v.dispose();
      model.dispose();
    },
  );
}
