import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/ui/group_details.dart';
import 'package:airim_desktop/ui/mention_draft.dart';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';
import 'avatar_editor_test.dart' show pumpAvatar;
import 'social_features_test.dart' show Fixture, home, tap, owner;

class RoomCore extends Fixture {
  final readIds = <Int64>{};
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
      case 'message/MarkRead':
        final request = input as msg.MarkReadRequest;
        final state = snapshot.conversations.single;
        for (final r in request.ranges) {
          for (int i = r.first.toInt(); i <= r.last.toInt(); i++) {
            readIds.add(Int64(i));
          }
          state.ownRead.extra.add(r);
        }
        return msg.ReadResponse(own: state.ownRead).writeToBuffer();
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

class _RoomPhotoCore extends RoomCore {
  final png = File('assets/airim.png').readAsBytesSync();
  int downloads = 0;

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (route == 'media/Get') {
      final request = input as media.DownloadRequest;
      expect(request.avatarGroupId, room.groupId);
      expect(request.resourceId, room.avatarFileId);
      downloads++;
      return media.AssetResponse(
        asset: media.Asset(
          purpose: 'group_avatar',
          ready: true,
          size: Int64(png.length),
          chunkSize: Int64(png.length),
          fileSha256: sha256.convert(png).toString(),
        ),
      ).writeToBuffer();
    }
    if (route == 'media/DownloadChunk') {
      return media.ChunkResponse(data: png).writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

void main() {
  testWidgets(
    'Room photos share a decode without pinning the source after eviction',
    (t) async {
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.resetDevicePixelRatio);
      final core = _RoomPhotoCore()..room.avatarFileId = 'team-photo';
      final model = ChatModel(core)
        ..state = core.snapshot
        ..groups = [core.room];
      addTearDown(() async {
        await model.shutdown();
        model.dispose();
      });
      Future<void> show() async {
        await pumpAvatar(
          t,
          Row(
            children: [
              RoomAvatar(model, 'team', size: 36),
              RoomAvatar(model, 'team', size: 44),
            ],
          ),
        );
        final images = t.widgetList<RawImage>(find.byType(RawImage));
        expect(images, hasLength(2));
        expect(images.first.image!.isCloneOf(images.last.image!), isTrue);
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
      }

      await show();
      await show();
      expect(core.downloads, 1);
      imageCache.clear();
      await show();
      expect(core.downloads, 2);
      core.room.self.joinedRevision = Int64(2);
      await show();
      expect(core.downloads, 3);
      core.room.avatarFileId = 'replacement';
      await show();
      expect(core.downloads, 4);
    },
  );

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

  testWidgets('jumping to an old group mention preserves the unread gap', (
    t,
  ) async {
    final core = RoomCore();
    final state = ConversationState(
      groupId: 'team',
      joinedRevision: Int64.ONE,
      ownRead: msg.ReadState(),
      messages: [
        for (int i = 1; i <= 100; i++)
          msg.Entry(
            msgId: Int64(i),
            senderId: Int64(3406),
            sentAtMs: Int64(2000 * i),
            kind: i == 3 ? msg.Kind.KIND_RICH_TEXT : msg.Kind.KIND_TEXT,
            content: i == 3
                ? msg.MessageContent(
                    richText: msg.RichTextContent(
                      mentionRevision: Int64.ONE,
                      nodes: [
                        msg.RichTextNode(text: '@顾远', mentionUserId: owner),
                      ],
                    ),
                  )
                : msg.MessageContent(text: msg.TextContent(text: '骑行记录 $i')),
          ),
      ],
    );
    core.snapshot.conversations.add(state);
    final model = await home(t, core, selected: 'g:team');
    model.groups = [core.room];
    await model.refresh();
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(core.readIds, contains(Int64(100)));
    expect(core.readIds, isNot(contains(Int64(3))));
    await tap(t, find.byKey(const ValueKey('jump-mention')));
    await t.pump(const Duration(milliseconds: 450));
    await t.pumpAndSettle();
    expect(core.readIds, contains(Int64(3)));
    expect(core.readIds, isNot(contains(Int64(50))));
    expect(find.byKey(const ValueKey('jump-mention')), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
