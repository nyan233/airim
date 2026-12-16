import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/ui/group_invite_dialog.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

class InviteModel extends ChatModel {
  InviteModel() : super(FakeCore(), secretStore: TestSecrets()) {
    contacts = [
      contact.Contact(
        peerId: Int64(2),
        remark: '已在群内',
        state: contact.State.STATE_ACCEPTED,
      ),
      contact.Contact(
        peerId: Int64(3),
        remark: '小雨',
        state: contact.State.STATE_ACCEPTED,
      ),
      contact.Contact(
        peerId: Int64(4),
        remark: '小鹿',
        state: contact.State.STATE_ACCEPTED,
      ),
      contact.Contact(
        peerId: Int64(5),
        remark: '待接受',
        state: contact.State.STATE_PENDING,
      ),
    ];
  }
  final invited = <String>[];
  bool fail = true;
  @override
  Future<void> refresh({bool directory = false}) async {}
  @override
  Future<Set<Int64>> groupMemberIds(String groupId) async => {Int64(2)};
  @override
  Future<void> invite(
    ConversationState c,
    String id, {
    bool refreshAfter = true,
  }) async {
    invited.add(id);
    if (id == '4' && fail) throw StateError('测试邀请失败');
  }
}

void main() {
  testWidgets(
    'Friend picker filters members, searches and retains only failed invitations',
    (tester) async {
      final model = InviteModel();
      addTearDown(model.shutdown);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => GroupInviteDialog(
                    model: model,
                    conversation: ConversationState(groupId: 'test'),
                  ),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(find.text('已在群内'), findsNothing);
      expect(find.text('待接受'), findsNothing);
      await tester.enterText(find.byType(TextField), '小雨');
      await tester.pump();
      expect(find.text('小鹿'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('invite-friend-3')));
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('invite-friend-4')));
      await tester.pump();
      await tester.tap(find.text('邀请（2）'));
      await tester.pumpAndSettle();
      expect(find.text('小雨'), findsNothing);
      expect(find.textContaining('操作未完成'), findsOneWidget);
      expect(find.textContaining('测试邀请失败'), findsNothing);
      expect(find.text('邀请（1）'), findsOneWidget);
      model.fail = false;
      await tester.tap(find.text('邀请（1）'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupInviteDialog), findsNothing);
      expect(model.invited.where((id) => id == '3').length, 1);
      expect(model.invited.where((id) => id == '4').length, 2);
    },
  );
}
