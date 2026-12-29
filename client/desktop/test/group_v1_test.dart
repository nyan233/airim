import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/ui/mention_draft.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';
import 'social_features_test.dart' show Fixture, home, tap, owner;

class RoomCore extends Fixture {
  final room = group.Group(
    groupId: 'team',
    name: '小组讨论',
    revision: Int64.ONE,
    profileVersion: Int64.ONE,
    memberCount: Int64(3),
    canSend: true,
    newMemberHistoryLimit: 100,
    self: group.Member(
      userId: owner,
      card: '群主',
      role: group.Role.ROLE_OWNER,
      version: Int64.ONE,
      joinedRevision: Int64.ONE,
    ),
  );
  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    switch (route) {
      case 'group/Get':
        return group.GroupResponse(group: room).writeToBuffer();
      case 'group/SearchMembers':
        return group.MembersResponse(
          members: [
            for (final id in [3406, 1208])
              group.Member(
                userId: Int64(id),
                card: '林夏',
                role: group.Role.ROLE_MEMBER,
                version: Int64.ONE,
              ),
          ],
        ).writeToBuffer();
      case 'group/Update':
        final r = input as group.UpdateRequest;
        expect(r.expectedVersion, Int64.ONE);
        expect(r.hasNewMemberHistoryLimit(), true);
        room.newMemberHistoryLimit = r.newMemberHistoryLimit;
        return group.GroupResponse(group: room).writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

void main() {
  test('structured draft preserves identities and removes whole tokens', () {
    final draft = MentionDraft();
    addTearDown(draft.dispose);
    void type(String text) => draft.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    type('a@b.cn');
    expect(draft.query, isNull);
    type('😊 @林');
    expect(draft.choose(draft.query!, Int64(3406), '林夏'), true);
    type('${draft.text}和 @林');
    draft.choose(draft.query!, Int64(1208), '林夏');
    expect(
      draft
          .nodes()
          .where((n) => n.mentionUserId > Int64.ZERO)
          .map((e) => e.mentionUserId),
      [Int64(3406), Int64(1208)],
    );
    type(draft.text.substring(0, draft.text.length - 1));
    type(draft.text.substring(0, draft.text.length - 1));
    expect(draft.text, '😊 @林夏 和 ');
    expect(draft.nodes()[1].mentionUserId, Int64(3406));
  });
  for (final mobile in [false, true]) {
    testWidgets(
      'group picker sends one selected ID on ${mobile ? 'phone' : 'desktop'}',
      (t) async {
        final core = RoomCore();
        core.snapshot.conversations.add(ConversationState(groupId: 'team'));
        await home(
          t,
          core,
          selected: mobile ? null : 'g:team',
          size: mobile ? const Size(320, 640) : const Size(1040, 760),
        );
        if (mobile) {
          await tap(t, find.text('小组讨论'));
          t.view.viewInsets = const FakeViewPadding(bottom: 250);
          addTearDown(t.view.resetViewInsets);
        }
        await t.enterText(find.byKey(const ValueKey('message-input')), '明早 @林');
        await t.pump(const Duration(milliseconds: 160));
        await t.pumpAndSettle();
        expect(find.text('林夏'), findsNWidgets(2));
        await tap(t, find.textContaining('3406').first);
        await tap(t, find.byKey(const ValueKey('send-message')));
        expect(core.sends.single.kind, msg.Kind.KIND_RICH_TEXT);
        expect(
          core.sends.single.content.richText.nodes[1].mentionUserId,
          Int64(3406),
        );
      },
      variant: TargetPlatformVariant.only(
        mobile ? TargetPlatform.android : TargetPlatform.windows,
      ),
    );
  }
  testWidgets('group settings preserve explicit zero history', (t) async {
    final core = RoomCore();
    await home(t, core, selected: 'g:team');
    await tap(t, find.byTooltip('群详情'));
    await tap(t, find.text('新成员可见历史消息'));
    await tap(t, find.text('0'));
    await tap(t, find.text('确认'));
    expect(core.room.newMemberHistoryLimit, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
