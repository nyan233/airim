import 'dart:async';
import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/core/social.dart';
import 'package:airim_desktop/generated/bot/api.pb.dart' as bot;
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/contact_camera.dart';
import 'package:airim_desktop/ui/profile_card.dart';
import 'package:airim_desktop/ui/profile_background.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

final owner = Int64(7), friend = Int64(8), other = Int64(12), robot = Int64(33);
final profiles = {
  friend: user.Profile(id: friend, name: '许杉'),
  other: user.Profile(id: other, name: '苏木', signature: '周末去看海'),
  robot: user.Profile(id: robot, name: '翻译助手', isBot: true),
};
final assistant = bot.Bot(
  botId: 'translator',
  username: 'translate',
  name: '翻译助手',
  description: '翻译会话中的文字，支持多种语言。',
  merchant: '青屿工作室',
  category: '效率',
  listed: true,
  canReadAll: true,
  canSendMessage: true,
);

contact.Contact accepted(Int64 id) => contact.Contact(
  peerId: id,
  state: contact.State.STATE_ACCEPTED,
  applicationVersion: Int64.ONE,
);

class Fixture extends FakeCore {
  final calls = <String, List<GeneratedMessage>>{};
  user.Profile? profileOverride;
  final installs = <bot.Installation>[];
  bool failInstall = false;
  Fixture() {
    snapshot = RuntimeState(
      ownerId: owner,
      session: user.AuthResponse(
        sessionToken: 'fixture',
        profile: user.Profile(id: owner, name: '林叶'),
      ),
      contacts: [accepted(friend)],
    );
  }
  void install({String groupId = ''}) {
    installs.add(
      bot.Installation(
        installationId: 'test-install',
        bot: assistant,
        peerId: robot,
        groupId: groupId,
        receiveMode: bot.ReceiveMode.MENTION,
      ),
    );
    if (groupId.isEmpty) snapshot.contacts.add(accepted(robot));
  }

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    (calls[route] ??= []).add(input.deepCopy());
    switch (route) {
      case 'runtime/ContactProfile':
        final id = (input as RuntimeContactTarget).peerId;
        return RuntimeContactPreview(
          profile: profileOverride ?? profiles[id],
          contact: [
            ...snapshot.contacts,
            ...snapshot.applications,
          ].where((c) => c.peerId == id).firstOrNull,
        ).writeToBuffer();
      case 'user/SearchProfiles':
        return user.SearchProfilesResponse(
          profiles: [profiles[other]!],
        ).writeToBuffer();
      case 'runtime/ApplyContact':
        final row = contact.Contact(
          peerId: other,
          requestedBy: owner,
          state: contact.State.STATE_PENDING,
        );
        snapshot.applications.add(row);
        return contact.ContactResponse(contact: row).writeToBuffer();
      case 'runtime/OpenPrivateChat':
        snapshot.greetings.clear();
        return [];
      case 'user/GetProfile':
        return user.ProfileResponse(
          profile: profiles[(input as user.GetProfileRequest).userId],
        ).writeToBuffer();
      case 'group/ListMyGroups':
        return group.GroupsResponse(
          groups: [group.Group(groupId: 'team', name: '小组讨论')],
        ).writeToBuffer();
      case 'bot/ListMarket':
        return bot.BotsResponse(bots: [assistant]).writeToBuffer();
      case 'bot/ListInstallations':
        return bot.InstallationsResponse(
          installations: installs.where(
            (i) => i.groupId == (input as bot.InstallRequest).groupId,
          ),
        ).writeToBuffer();
      case 'bot/GetBot':
      case 'bot/PreviewInvitation':
        return bot.BotResponse(bot: assistant).writeToBuffer();
      case 'bot/InstallBot':
        if (failInstall) {
          failInstall = false;
          throw const CoreException('gateway', -1, '响应超时');
        }
        install(groupId: (input as bot.InstallRequest).groupId);
        return bot.InstallationResponse(
          installation: installs.single,
        ).writeToBuffer();
      case 'bot/UpdatePermissions':
        installs.single.receiveMode = (input as bot.InstallRequest).receiveMode;
        installs.single.canSendMessage = input.canSendMessage;
        return bot.InstallationResponse(
          installation: installs.single,
        ).writeToBuffer();
      case 'bot/RemoveBot':
        installs.clear();
        return [];
      case 'bot/GetInteractions':
        return bot.MenuResponse(
          commands: [bot.Command(name: 'translate', description: '输入要翻译的内容')],
          menu: [bot.Button(title: '帮助', value: 'show_help')],
        ).writeToBuffer();
      case 'message/CancelStream':
        snapshot.conversations.single.blocks.add(
          msg.Block(msgId: Int64(20), blockId: Int64(2), type: 'end'),
        );
        return [];
      case 'runtime/ReadBlocks':
        return msg.BlocksResponse(
          blocks: snapshot.conversations.single.blocks,
        ).writeToBuffer();
      default:
        return super.invoke(route, input);
    }
  }
}

Future<ChatModel> home(
  WidgetTester tester,
  Fixture core, {
  String? selected,
  Size size = const Size(940, 670),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final model = ChatModel(core, secretStore: TestSecrets())
    ..state = core.snapshot.deepCopy()
    ..contacts = [...core.snapshot.contacts, ...core.snapshot.applications]
    ..profiles.addAll({for (final p in profiles.values) '${p.id}': p})
    ..groups = [group.Group(groupId: 'team', name: '小组讨论')]
    ..selected = selected;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(model.shutdown);
    model.dispose();
  });
  if (Platform.environment['AIRIM_SOCIAL_SCREENSHOTS'] == '1') {
    await tester.runAsync(loadFonts);
  }
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('capture'),
      child: AirimApp(model: model, locale: const Locale('zh')),
    ),
  );
  await tester.pumpAndSettle();
  return model;
}

Future<void> shot(WidgetTester t, String name) async {
  if (Platform.environment['AIRIM_SOCIAL_SCREENSHOTS'] == '1') {
    await capture(t, 'social-$name');
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void desktopTest(String description, WidgetTesterCallback test) => testWidgets(
  description,
  test,
  variant: const TargetPlatformVariant({
    TargetPlatform.macOS,
    TargetPlatform.windows,
  }),
);

void main() {
  const camera = MethodChannel('airim/contact_camera');
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(camera, null));

  for (final size in [const Size(320, 640), const Size(760, 560)]) {
    testWidgets('camera permission, retry and cancel at $size', (t) async {
      final core = Fixture();
      final model = await home(t, core, size: size);
      final lateFrame = Completer<Uint8List>();
      int attempts = 0, stops = 0;
      messenger.setMockMethodCallHandler(camera, (call) async {
        if (call.method == 'start' && attempts++ == 0) {
          throw PlatformException(code: 'permission');
        }
        if (call.method == 'stop') stops++;
        if (call.method == 'frame') return lateFrame.future;
        return null;
      });
      final result = scanContactCamera(
        t.element(find.byType(Scaffold).last),
        SocialSession(model),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('未获得摄像头权限'), findsOneWidget);
      await t.tap(find.text('重试'));
      await t.pump();
      await t.tap(find.byTooltip('关闭扫码'));
      await t.pumpAndSettle();
      expect(await result, isNull);
      lateFrame.complete(Uint8List(1));
      await t.pumpAndSettle();
      expect(stops, 2);
      expect(core.calls['runtime/ScanContactFrame'], isNull);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('cancelled document or account change never exports QR bytes', (
    t,
  ) async {
    final core = Fixture();
    final model = await home(t, core);
    final api = SocialSession(model);
    var changed = false;
    messenger.setMockMethodCallHandler(camera, (call) async {
      expect(call.method, 'chooseDestination');
      if (changed) model.state.session.sessionToken = 'next-session';
      return changed;
    });
    expect(await saveContactQR(api, Uint8List(1)), isFalse);
    changed = true;
    await expectLater(
      saveContactQR(api, Uint8List(1)),
      throwsA(ClientIssue.accountSwitched),
    );
  });

  testWidgets(
    'Android greeting and contact card use the selected conversation',
    (t) async {
      final core = Fixture();
      core.snapshot.contacts.add(accepted(other));
      core.snapshot.conversations.add(ConversationState(peerId: friend));
      core.snapshot.greetings.add(
        Greeting(peerId: friend, name: '许杉', acceptedAtMs: Int64(12345678)),
      );
      await home(t, core, size: const Size(320, 640));
      await tap(t, find.text('已通过你的好友申请，打个招呼吧'));
      expect(core.sends, isEmpty);
      await tap(t, find.byKey(const ValueKey('media-menu')));
      await tap(t, find.text('个人名片'));
      await tap(t, find.text('苏木').last);
      await tap(t, find.text('发送名片'));
      expect(core.sends.single.peerId, friend);
      expect(core.sends.single.content.contactCard.contactId, other);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('Android group menu sends a structured bot mention', (t) async {
    final core = Fixture()..install(groupId: 'team');
    core.snapshot.conversations.add(ConversationState(groupId: 'team'));
    await home(t, core, size: const Size(390, 844));
    await tap(t, find.text('小组讨论'));
    await tap(t, find.byTooltip('会话操作'));
    await tap(t, find.text('机器人菜单'));
    await tap(t, find.text('@ 机器人'));
    await t.enterText(find.byKey(const ValueKey('message-input')), '翻译');
    await t.pump();
    await tap(t, find.byKey(const ValueKey('send-message')));
    expect(core.sends.single.groupId, 'team');
    expect(core.sends.single.content.richText.nodes.first.mentionUserId, robot);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('market and search at 320 logical pixels with a keyboard', (
    tester,
  ) async {
    final core = Fixture();
    await home(tester, core, size: const Size(320, 640));
    addTearDown(tester.view.resetViewInsets);
    await tap(tester, find.byTooltip('添加朋友或创建群聊'));
    await tap(tester, find.text('机器人'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 284);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tap(tester, find.text('查看'));
    expect(core.calls['bot/GetBot'], hasLength(1));
    await tap(tester, find.text('确认添加'));
    expect(
      (core.calls['bot/InstallBot']!.single as bot.InstallRequest).botId,
      'translator',
    );
    expect(find.byKey(const ValueKey('message-input')), findsOneWidget);
  });
  desktopTest('mixed blocks reuse the link bubble and stop rendering at end', (
    tester,
  ) async {
    final core = Fixture()..install();
    core.snapshot.conversations.add(
      ConversationState(
        peerId: robot,
        ownRead: msg.ReadState(readThrough: Int64.ONE),
        messages: [
          msg.Entry(
            msgId: Int64.ONE,
            senderId: robot,
            kind: msg.Kind.KIND_MULTI_BLOCK,
          ),
        ],
        blocks: [
          msg.Block(
            msgId: Int64.ONE,
            type: 'content',
            kind: msg.Kind.KIND_TEXT,
            content: msg.MessageContent(text: msg.TextContent(text: '点此查看')),
          ),
          msg.Block(
            msgId: Int64.ONE,
            blockId: Int64.ONE,
            type: 'content',
            kind: msg.Kind.KIND_LINK,
            content: msg.MessageContent(
              link: msg.LinkContent(title: '产品说明', url: 'https://example.org/'),
            ),
          ),
          msg.Block(msgId: Int64.ONE, blockId: Int64(2), type: 'end'),
        ],
      ),
    );
    await home(tester, core, selected: 'p:33');
    expect(find.text('点此查看'), findsOneWidget);
    expect(find.text('产品说明'), findsOneWidget);
    expect(find.text('停止生成'), findsNothing);
    expect(core.calls['runtime/ReadBlocks'], isNull);
  });
  desktopTest('search and preview precede an explicit application', (
    tester,
  ) async {
    final core = Fixture();
    await home(tester, core);
    await tap(tester, find.byTooltip('添加朋友或创建群聊'));
    await tap(tester, find.text('添加朋友'));
    expect(find.text('对方的用户 ID'), findsNothing);
    expect(find.text('我的二维码'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '苏木');
    await tap(tester, find.text('搜索'));
    await shot(tester, 'discovery');
    await tap(tester, find.text('苏木').last);
    expect(core.calls['runtime/ApplyContact'], isNull);
    expect(find.text('周末去看海'), findsWidgets);
    await tap(tester, find.text('发送好友申请'));
    expect(
      (core.calls['runtime/ApplyContact']!.single as RuntimeContactTarget)
          .peerId,
      other,
    );
    expect(find.text('等待对方通过'), findsOneWidget);
    expect(find.text('发送好友申请'), findsNothing);
  });
  desktopTest(
    'The contact pane follows the current chat across desktop widths',
    (t) async {
      final core = Fixture();
      core.snapshot.conversations.add(ConversationState(peerId: friend));
      core.profileOverride = user.Profile(
        id: friend,
        name: '许杉',
        signature: '周末去看海',
        background: user.ProfileBackground(palette: 'blue', pattern: 'stars'),
      );
      await home(t, core, selected: 'p:8', size: const Size(1366, 768));
      final input = find.byKey(const ValueKey('message-input'));
      await t.enterText(input, '仍在原会话');
      await tap(t, find.text('许杉').last);
      expect(find.byType(Dialog), findsNothing);
      final card = find.byType(ProfileCard);
      expect(card, findsOneWidget);
      expect(
        t.getTopLeft(card).dx,
        greaterThanOrEqualTo(t.getTopRight(input).dx),
      );
      final photo = find.descendant(of: card, matching: find.byType(Avatar));
      expect(
        t.getTopLeft(photo).dy - t.getBottomLeft(find.byType(ProfileBanner)).dy,
        16,
      );
      await shot(t, 'peer-wide');
      t.view.physicalSize = const Size(760, 560);
      await t.pumpAndSettle();
      expect(card, findsOneWidget);
      await tap(t, find.byTooltip('关闭'));
      expect(t.widget<TextField>(input).controller!.text, '仍在原会话');
      expect(t.takeException(), isNull);
    },
  );
  desktopTest('opening and refreshing a profile updates the visible chat', (
    tester,
  ) async {
    final core = Fixture();
    core.snapshot.conversations.add(
      ConversationState(
        peerId: friend,
        ownRead: msg.ReadState(readThrough: Int64.ONE),
        messages: [
          msg.Entry(
            msgId: Int64.ONE,
            senderId: friend,
            kind: msg.Kind.KIND_TEXT,
            content: msg.MessageContent(text: msg.TextContent(text: '你好')),
          ),
        ],
      ),
    );
    final model = await home(tester, core, selected: 'p:8');
    Finder portraits(String name, String url) => find.byWidgetPredicate(
      (w) => w is Avatar && w.name == name && w.url == url,
    );
    core.profileOverride = user.Profile(
      id: friend,
      name: '新昵称',
      avatarUrl: 'new-avatar',
    );
    final header = find
        .byWidgetPredicate((w) => w is Avatar && w.name == '许杉' && w.size == 44)
        .first;
    await tap(tester, header);
    // List, header and incoming message must change behind the open dialog.
    expect(portraits('新昵称', 'new-avatar'), findsNWidgets(4));
    core.profileOverride = user.Profile(id: friend, name: '改名后');
    await tap(tester, find.byTooltip('更多资料'));
    await tap(tester, find.text('刷新资料'));
    expect(portraits('改名后', ''), findsNWidgets(4));
    await tap(tester, find.byTooltip('关闭'));
    await model.refresh();
    await tester.pumpAndSettle();
    expect(portraits('改名后', ''), findsNWidgets(3));
    expect(find.text('许杉'), findsNothing);
    expect(core.calls['runtime/ContactProfile'], hasLength(2));
    expect(model.selected, 'p:8');
    await tap(tester, find.byTooltip('通讯录'));
    expect(find.text('改名后'), findsWidgets);
    expect(find.text('许杉'), findsNothing);
  });
  testWidgets(
    'late profiles cannot roll back a newer profile or cross logins',
    (tester) async {
      final core = Fixture();
      final model = await home(tester, core);
      final api = SocialSession(model);
      core.profileOverride = user.Profile(
        id: friend,
        name: '新版',
        updatedAt: Int64(10),
      );
      await api.profile(friend);
      core.profileOverride = user.Profile(
        id: friend,
        name: '旧版',
        updatedAt: Int64(9),
      );
      expect((await api.profile(friend)).profile.name, '新版');
      expect(model.profiles['$friend']!.name, '新版');
      core.profileOverride = user.Profile(
        id: friend,
        name: '上次登录',
        updatedAt: Int64(11),
      );
      final pending = api.profile(friend);
      model.state.session.sessionToken = 'replacement';
      await expectLater(pending, throwsA(ClientIssue.accountSwitched));
      expect(model.profiles['$friend']!.name, '新版');
    },
  );
  desktopTest('a live profile takes precedence over a saved greeting', (
    tester,
  ) async {
    final core = Fixture();
    core.snapshot.greetings.add(
      Greeting(peerId: friend, name: '旧名字', avatarUrl: 'old-avatar'),
    );
    core.snapshot.contacts.single.remark = '好友备注';
    final model = await home(tester, core);
    core.profileOverride = user.Profile(
      id: friend,
      name: '新昵称',
      avatarUrl: 'new-avatar',
    );
    await SocialSession(model).profile(friend);
    await tester.pumpAndSettle();
    expect(find.text('好友备注'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Avatar && w.url == 'new-avatar'),
      findsOneWidget,
    );
  });
  desktopTest('one greeting opens the existing chat and sends no message', (
    tester,
  ) async {
    final core = Fixture();
    core.snapshot.greetings.add(
      Greeting(peerId: friend, name: '许杉', acceptedAtMs: Int64(12345678)),
    );
    core.snapshot.conversations.add(ConversationState(peerId: friend));
    core.snapshot.applications.add(
      contact.Contact(
        peerId: other,
        state: contact.State.STATE_PENDING,
        requestedBy: other,
        expiresAtMs: Int64.ONE,
      ),
    );
    final model = await home(tester, core);
    expect(model.totalUnread, 0);
    expect(model.pendingApplications, 0);
    await tap(tester, find.text('已通过你的好友申请，打个招呼吧'));
    expect(find.text('已通过你的好友申请，打个招呼吧'), findsNothing);
    expect(model.active!.peerId, friend);
    expect(core.calls['runtime/OpenPrivateChat'], hasLength(1));
    expect(core.sends, isEmpty);
  });
  desktopTest(
    'contact card uses server snapshot, preview loads current signature, revoke removes action',
    (tester) async {
      final core = Fixture();
      core.snapshot.contacts.add(accepted(other));
      final chat = ConversationState(peerId: friend);
      core.snapshot.conversations.add(chat);
      final model = await home(tester, core, selected: 'p:8');
      await tap(tester, find.byKey(const ValueKey('media-menu')));
      await tap(tester, find.text('个人名片'));
      await tap(tester, find.text('苏木').last);
      await tap(tester, find.text('发送名片'));
      expect(core.sends.single.content.contactCard.contactId, other);
      expect(core.sends.single.content.contactCard.userName, isEmpty);
      chat.messages.add(
        msg.Entry(
          msgId: Int64.ONE,
          kind: msg.Kind.KIND_CONTACT_CARD,
          senderId: owner,
          content: msg.MessageContent(
            contactCard: msg.ContactCardContent(
              contactId: other,
              userName: '小苏',
              userSign: '过去的签名',
            ),
          ),
        ),
      );
      await model.refresh();
      await tester.pumpAndSettle();
      await tap(tester, find.text('过去的签名'));
      expect(find.text('周末去看海'), findsOneWidget);
      await tap(tester, find.byTooltip('关闭'));
      chat.messages.single.revokedAtMs = Int64.ONE;
      await model.refresh();
      await tester.pumpAndSettle();
      expect(find.text('过去的签名'), findsNothing);
    },
  );

  desktopTest(
    'invitation is previewed, retry preserves id and chat opens after install',
    (tester) async {
      final core = Fixture()..failInstall = true;
      final model = await home(tester, core, size: const Size(760, 560));
      await tap(tester, find.byTooltip('机器人'));
      await shot(tester, 'market');
      await tap(tester, find.text('邀请码'));
      await tester.enterText(find.byType(TextField).last, 'fake-code');
      await tap(tester, find.text('预览机器人'));
      expect(core.calls['bot/InstallBot'], isNull);
      expect(find.text('仅在 @ 时接收'), findsOneWidget);
      await shot(tester, 'permissions');
      await tap(tester, find.text('确认添加'));
      expect(find.text('响应超时'), findsNothing);
      expect(find.text('服务暂时不可用，请稍后重试。'), findsOneWidget);
      await tap(tester, find.text('确认添加'));
      final requests = core.calls['bot/InstallBot']!.cast<bot.InstallRequest>();
      expect(requests, hasLength(2));
      expect(requests.first.requestId, isNotEmpty);
      expect(requests.first.requestId, requests.last.requestId);
      expect(requests.last.receiveMode, bot.ReceiveMode.MENTION);
      expect(requests.last.canSendMessage, isFalse);
      expect(model.active?.peerId, robot);
    },
  );
  desktopTest(
    'bot commands, buttons and permission updates use the chosen installation',
    (tester) async {
      final core = Fixture()..install();
      await home(tester, core, selected: 'p:33');
      await tap(tester, find.byTooltip('机器人菜单'));
      await tap(tester, find.text('/translate'));
      await tester.enterText(find.byType(TextField).last, '晴天');
      await tap(tester, find.text('执行'));
      final request =
          core.calls['bot/InvokeCommand']!.single as bot.InteractionRequest;
      expect(request.installationId, 'test-install');
      expect(request.arguments, '晴天');
      await tap(tester, find.text('帮助'));
      expect(
        (core.calls['bot/InvokeCallback']!.single as bot.InteractionRequest)
            .name,
        'show_help',
      );
      expect(core.sends, isEmpty);
      await tap(tester, find.byTooltip('管理机器人'));
      await tap(tester, find.text('修改权限'));
      await tap(tester, find.text('读取全部普通消息'));
      await tap(tester, find.text('允许主动发送消息'));
      await tap(tester, find.text('保存权限'));
      final permission =
          core.calls['bot/UpdatePermissions']!.single as bot.InstallRequest;
      expect(permission.receiveMode, bot.ReceiveMode.ALL);
      expect(permission.canSendMessage, isTrue);
      await tap(tester, find.byTooltip('管理机器人'));
      await tap(tester, find.text('移除机器人'));
      expect(core.calls['bot/RemoveBot'], isNull);
      await tap(tester, find.text('移除'));
      expect(core.calls['bot/RemoveBot'], hasLength(1));
    },
  );
  desktopTest('group mention uses a structured rich text node', (tester) async {
    final core = Fixture()..install(groupId: 'team');
    await home(tester, core, selected: 'g:team');
    await tap(tester, find.byTooltip('机器人菜单'));
    await tap(tester, find.text('@ 机器人'));
    expect(find.text('@translate'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('message-input')), '帮忙翻译');
    await tester.pump();
    await tap(tester, find.byKey(const ValueKey('send-message')));
    final sent = core.sends.single;
    expect(sent.groupId, 'team');
    expect(sent.kind, msg.Kind.KIND_RICH_TEXT);
    expect(sent.content.richText.nodes.first.mentionUserId, robot);
    expect(sent.content.richText.nodes.last.text, ' 帮忙翻译');
  });
  desktopTest(
    'SSE merges only matching blocks, preserves newlines and stops at end',
    (tester) async {
      final core = Fixture()..install();
      final chat = ConversationState(
        peerId: robot,
        messages: [
          msg.Entry(
            msgId: Int64(20),
            senderId: robot,
            kind: msg.Kind.KIND_MULTI_BLOCK,
          ),
        ],
        ownRead: msg.ReadState(readThrough: Int64(20)),
      );
      msg.Block text(int id, int n, String value) => msg.Block(
        msgId: Int64(id),
        blockId: Int64(n),
        type: 'content',
        kind: msg.Kind.KIND_TEXT,
        content: msg.MessageContent(text: msg.TextContent(text: value)),
      );
      chat.blocks.addAll([text(20, 0, '你好'), text(21, 0, '其他回复')]);
      core.snapshot.conversations.add(chat);
      final model = await home(tester, core, selected: 'p:33');
      expect(find.text('停止生成'), findsOneWidget);
      chat.blocks.add(text(20, 1, '，朋友\n第二行'));
      core.controller.add(RuntimeEvent(kind: EventKind.MESSAGE_BLOCK_WRITTEN));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('你好，朋友\n第二行'), findsOneWidget);
      expect(find.textContaining('其他回复'), findsNothing);
      await shot(tester, 'stream');
      await tap(tester, find.text('停止生成'));
      expect(find.text('停止生成'), findsNothing);
      expect(
        (core.calls['message/CancelStream']!.single as msg.MessageRequest)
            .msgId,
        Int64(20),
      );
      chat.messages.single.revokedAtMs = Int64.ONE;
      await model.refresh();
      await tester.pumpAndSettle();
      expect(find.textContaining('第二行'), findsNothing);
      expect(find.text('对方撤回了一条消息'), findsOneWidget);
    },
  );
  testWidgets('a stale account cannot use a picker and mobile discovery fits', (
    tester,
  ) async {
    final core = Fixture();
    final model = await home(tester, core, size: const Size(370, 690));
    await tap(tester, find.byTooltip('添加朋友或创建群聊'));
    await tap(tester, find.text('添加朋友'));
    expect(find.text('识别图片'), findsOneWidget);
    final api = SocialSession(model);
    model.state.session.sessionToken = 'different';
    await expectLater(api.apply(other), throwsA(ClientIssue.accountSwitched));
    expect(core.calls['runtime/ApplyContact'], isNull);
  });
}
