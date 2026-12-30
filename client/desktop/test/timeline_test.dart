import 'dart:async';
import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/core/timeline_api.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/timeline/api.pb.dart' as pb;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/app.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show TestSecrets, FakeCore, loadFonts, capture;

class _Core extends FakeCore {
  final peer = Int64(9);
  final published = <pb.PublishPostRequest>[];
  final reads = <Int64>[];
  final comments = <String>[];
  bool visible = true, liked = false, allowed = true;
  bool timeout = false, revoked = false;
  int settingsReads = 0, settingsWrites = 0;
  final videoChunk = Completer<List<int>>();
  Uint8List? photo;
  int feedCalls = 0;
  Completer<List<int>>? delayed;
  late final post = pb.Post(
    postId: 'morning',
    authorId: peer,
    publishedAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
    content: pb.PostContent(imageText: pb.ImageText(text: '雨停了，今天沿着河边走了很久。')),
  );
  late final link = pb.Post(
    postId: 'link',
    authorId: Int64(7),
    publishedAtMs: post.publishedAtMs,
    content: pb.PostContent(
      link: pb.Link(
        caption: '周末的展览，分享给大家。',
        url: 'https://example.org/art',
        title: '春日摄影展',
        description: '城市与自然 · 周六上午十点开放',
      ),
    ),
  );
  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    switch (route) {
      case 'timeline/ListFeed':
      case 'timeline/ListUserPosts':
        feedCalls++;
        if (delayed != null) return delayed!.future;
        return pb.FeedResponse(
          posts: visible ? [post, if (!revoked) link] : [],
          serverNowMs: post.publishedAtMs,
        ).writeToBuffer();
      case 'timeline/PublishPost':
        published.add(input as pb.PublishPostRequest);
        if (timeout) {
          timeout = false;
          throw TimeoutException('network');
        }
        return pb.PostResponse(post: post).writeToBuffer();
      case 'timeline/GetPost':
        if (!visible) {
          throw const CoreException('timeline', 10001, 'unavailable');
        }
        return pb.PostResponse(
          post: post,
          serverNowMs: post.publishedAtMs,
        ).writeToBuffer();
      case 'timeline/SetLike':
        liked = (input as pb.SetLikeRequest).liked;
        post.liked = liked;
        return pb.InteractionResponse(liked: liked).writeToBuffer();
      case 'timeline/AddComment':
        comments.add((input as pb.AddCommentRequest).text);
        return pb.InteractionResponse().writeToBuffer();
      case 'timeline/ListComments':
        return pb.InteractionsResponse(
          items: [
            for (final t in comments) pb.Interaction(actorId: peer, text: t),
          ],
        ).writeToBuffer();
      case 'timeline/CheckVisibility':
        return pb.VisibilityResponse(
          serverNowMs: Int64(500),
          posts: [
            pb.Visibility(
              id: post.postId,
              visible: true,
              visibleUntilMs: Int64(3500),
            ),
          ],
        ).writeToBuffer();
      case 'timeline/RevokePost':
        final r = input as pb.RevokePostRequest;
        expect(r.postId, link.postId);
        expect(r.requestId, isNotEmpty);
        revoked = true;
        return pb.PostResponse().writeToBuffer();
      case 'timeline/GetSettings':
        settingsReads++;
        return pb.SettingsResponse(
          version: Int64(settingsReads),
          visibilityWindow: pb.VisibilityWindow.WINDOW_3_DAYS,
        ).writeToBuffer();
      case 'timeline/SetSettings':
        final r = input as pb.SetSettingsRequest;
        expect(r.expectedVersion, Int64(settingsReads));
        expect(r.visibilityWindow, pb.VisibilityWindow.WINDOW_7_DAYS);
        settingsWrites++;
        if (settingsWrites == 1) {
          throw CoreException(
            'timeline',
            pb.ErrorCode.TIMELINE_VERSION_CONFLICT.value,
            'conflict',
          );
        }
        return pb.SettingsResponse().writeToBuffer();
      case 'timeline/GetPeerPermission':
        return pb.PermissionResponse(
          peerId: peer,
          version: Int64(3),
          allowView: allowed,
        ).writeToBuffer();
      case 'timeline/SetPeerPermission':
        final change = input as pb.SetPeerPermissionRequest;
        expect(change.expectedVersion, Int64(3));
        expect(change.hasAllowView(), isTrue);
        allowed = change.allowView;
        return pb.PermissionResponse(allowView: allowed).writeToBuffer();
      case 'timeline/ListNotifications':
        return pb.NotificationsResponse(
          latestSeq: Int64(42),
          unreadCount: Int64.ONE,
          notifications: [
            pb.Notification(
              actorId: peer,
              postId: post.postId,
              eventType: 'timeline.liked',
              seq: Int64(42),
            ),
          ],
        ).writeToBuffer();
      case 'timeline/MarkNotificationsRead':
        reads.add((input as pb.MarkNotificationsReadRequest).throughSeq);
        return pb.NotificationsResponse(
          readThrough: reads.last,
        ).writeToBuffer();
      case 'media/Get':
        expect((input as media.DownloadRequest).postId, post.postId);
        return media.AssetResponse(
          asset: media.Asset(
            resourceId: 'image',
            fileId: 'image',
            ready: true,
            mode: media.Mode.MODE_SERVER_ENCRYPTED,
            fileSize: Int64(photo?.length ?? 4),
            size: Int64(photo?.length ?? 4),
            chunkSize: Int64(photo?.length ?? 2),
          ),
        ).writeToBuffer();
      case 'media/DownloadChunk':
        final r = input as media.DownloadChunkRequest;
        expect(r.resource.postId, post.postId);
        if (post.content.hasVideo()) return videoChunk.future;
        if (photo != null) {
          return media.ChunkResponse(data: photo).writeToBuffer();
        }
        if (!r.index.isZero) {
          throw const CoreException('timeline', 10001, 'revoked');
        }
        return media.ChunkResponse(data: [1, 2]).writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

Future<ChatModel> _start(WidgetTester tester, _Core core, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  core.snapshot = RuntimeState(
    session: user.AuthResponse(
      sessionToken: 'test',
      profile: user.Profile(id: Int64(7), name: '林夕'),
    ),
    timeline: TimelineState(unreadCount: Int64(2)),
  );
  final model = ChatModel(core, secretStore: TestSecrets())
    ..state = core.snapshot.deepCopy()
    ..contacts = [
      contact.Contact(peerId: core.peer, state: contact.State.STATE_ACCEPTED),
    ];
  model.profiles['9'] = user.Profile(id: core.peer, name: '陈青');
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('capture'),
      child: AirimApp(model: model, locale: const Locale('zh')),
    ),
  );
  await tester.pumpAndSettle();
  return model;
}

Future<void> settle(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 200));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await loadFonts();
    if (Platform.isWindows) {
      final font = File(r'C:\Windows\Fonts\arial.ttf');
      if (await font.exists()) {
        for (final family in ['Roboto', 'Segoe UI']) {
          final loader = FontLoader(family)
            ..addFont(
              font.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
            );
          await loader.load();
        }
      }
    }
  });
  testWidgets('Timeline releases photo bytes when the viewer and feed close', (
    t,
  ) async {
    final core = _Core()..photo = File('assets/airim.png').readAsBytesSync();
    core.post.content.imageText.imageIds.add('image');
    await _start(t, core, const Size(1120, 760));
    await t.tap(find.byTooltip('朋友圈'));
    await settle(t);
    final thumbnail = find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is ResizeImage &&
          (w.image as ResizeImage).imageProvider is MemoryImage,
    );
    final preview = t.widget<Image>(thumbnail).image as ResizeImage;
    final key = await preview.obtainKey(ImageConfiguration.empty);
    final source = preview.imageProvider as MemoryImage;
    Future<void> decoded(Object key) async {
      for (int i = 0; i < 100 && !imageCache.statusForKey(key).keepAlive; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await t.pump();
      }
      expect(imageCache.statusForKey(key).keepAlive, isTrue);
    }

    await decoded(key);
    await t.tap(thumbnail);
    await settle(t);
    await decoded(source);
    await t.tap(find.byTooltip('关闭'));
    await settle(t);
    expect(imageCache.statusForKey(source).untracked, isTrue);
    expect(imageCache.statusForKey(key).live, isTrue);
    await t.tap(find.byTooltip('聊天'));
    await settle(t);
    expect(imageCache.statusForKey(key).untracked, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(760, 560),
    const Size(1120, 760),
  ]) {
    testWidgets(
      'timeline feed and interactions $size',
      (t) async {
        final core = _Core();
        final model = await _start(t, core, size);
        expect(
          find.byKey(const ValueKey('timeline-unread-badge')),
          findsOneWidget,
        );
        await t.tap(find.byKey(const ValueKey('timeline-unread-badge')));
        await t.pumpAndSettle();
        expect(find.text('雨停了，今天沿着河边走了很久。'), findsOneWidget);
        expect(find.text('example.org'), findsOneWidget);
        expect(core.reads, isEmpty);
        final platform = Theme.of(t.element(find.byType(ChatShell))).platform;
        await capture(t, 'timeline-${platform.name}-${size.width.toInt()}');
        await t.tap(find.text('赞').first);
        await settle(t);
        expect(core.liked, isTrue);
        await t.tap(find.text('评论').first);
        await settle(t);
        await t.enterText(find.byType(TextField), '收到');
        if (size.width < 500) {
          t.view.viewInsets = const FakeViewPadding(bottom: 260);
          addTearDown(t.view.resetViewInsets);
          await t.pumpAndSettle();
        }
        await t.tap(find.text('发送'));
        await settle(t);
        expect(core.comments, ['收到']);
        core.visible = false;
        model.invalidateTimeline();
        await settle(t);
        expect(find.text('该动态已不可见'), findsOneWidget);
        expect(find.text('收到'), findsNothing);
        expect(t.takeException(), isNull);
      },
      variant: size.width < 500
          ? TargetPlatformVariant.only(TargetPlatform.android)
          : const TargetPlatformVariant({
              TargetPlatform.windows,
              TargetPlatform.macOS,
            }),
    );
  }
  testWidgets(
    'desktop timeline opens the publish menu at the button and keeps chat drafts',
    (t) async {
      final core = _Core();
      final model = await _start(t, core, const Size(760, 560));
      final first = ConversationState(peerId: core.peer);
      final second = ConversationState(peerId: Int64(19));
      model.state.conversations.addAll([first, second]);
      await model.select(first, markAsRead: false);
      await settle(t);
      final editor = find.byKey(const ValueKey('message-input'));
      await t.enterText(editor, '聊到这里，稍后继续');
      await t.tap(find.byTooltip('朋友圈'));
      await settle(t);
      final publish = find.byTooltip('发布动态');
      expect(find.text('发布动态'), findsOneWidget);
      final button = t.getRect(publish);
      await t.tap(publish);
      await settle(t);
      expect(find.text('分享链接'), findsOneWidget);
      expect(find.text('视频'), findsOneWidget);
      final photo = find.text('图文');
      expect(t.getCenter(photo).dy - button.bottom, inInclusiveRange(0, 80));
      await t.tapAt(const Offset(130, 180));
      await settle(t);
      expect(photo, findsNothing);
      expect(core.published, isEmpty);
      await t.tap(find.byTooltip('聊天'));
      await settle(t);
      expect(t.widget<TextField>(editor).controller!.text, '聊到这里，稍后继续');
      await model.select(second, markAsRead: false);
      await settle(t);
      expect(t.widget<TextField>(editor).controller!.text, isEmpty);
      await model.select(first, markAsRead: false);
      await settle(t);
      expect(t.widget<TextField>(editor).controller!.text, '聊到这里，稍后继续');

      // A new session can have the same selected conversation.
      core.snapshot = model.state.deepCopy()
        ..session.sessionToken = 'next-session';
      await model.refresh();
      await settle(t);
      expect(t.widget<TextField>(editor).controller!.text, isEmpty);
      expect(core.sends, isEmpty);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );
  testWidgets('permission deadline stops a pending video download', (t) async {
    final core = _Core();
    core.post.content = pb.PostContent(video: pb.Video(videoId: 'image'));
    await _start(t, core, const Size(390, 844));
    await t.tap(find.byKey(const ValueKey('timeline-unread-badge')));
    await settle(t);
    await t.tap(find.byIcon(Icons.play_circle_fill_rounded));
    await settle(t);
    await t.pump(const Duration(seconds: 3));
    await settle(t);
    expect(find.text('该动态已不可见'), findsOneWidget);
    core.videoChunk.complete(media.ChunkResponse(data: [1, 2]).writeToBuffer());
    await settle(t);
    expect(find.text('该动态已不可见'), findsOneWidget);
  });
  testWidgets('only author can confirm revocation', (t) async {
    final core = _Core();
    await _start(t, core, const Size(760, 560));
    await t.tap(find.byKey(const ValueKey('timeline-unread-badge')));
    await settle(t);
    await t.tap(find.byTooltip('动态操作'));
    await settle(t);
    await t.tap(find.text('撤回'));
    await settle(t);
    expect(core.revoked, isFalse);
    await t.tap(find.text('撤回'));
    await settle(t);
    expect(core.revoked, isTrue);
    expect(find.text('example.org'), findsNothing);
  });
  testWidgets(
    'expansion requires confirmation again after a conflicting update',
    (t) async {
      final core = _Core();
      await _start(t, core, const Size(390, 844));
      await t.tap(find.byKey(const ValueKey('timeline-unread-badge')));
      await settle(t);
      await t.tap(find.byTooltip('朋友圈设置'));
      await settle(t);
      await t.tap(find.text('允许朋友查看的范围'));
      await settle(t);
      for (var i = 0; i < 2; i++) {
        await t.tap(find.text('最近 7 天'));
        await settle(t);
        expect(core.settingsWrites, i);
        await t.tap(find.text('确认扩大'));
        await settle(t);
        if (i == 0) {
          expect(find.textContaining('其他设备修改'), findsOneWidget);
          await t.tap(find.text('重新加载'));
          await settle(t);
        }
      }
      expect(core.settingsReads, 2);
      expect(core.settingsWrites, 2);
      expect(find.text('允许朋友查看的范围'), findsNothing);
    },
  );
  testWidgets('publish retries with original content and id', (t) async {
    final core = _Core()..timeout = true;
    await _start(t, core, const Size(390, 844));
    await t.tap(find.byKey(const ValueKey('timeline-unread-badge')));
    await settle(t);
    await t.tap(find.byTooltip('发布动态'));
    await settle(t);
    await t.tap(find.text('图文'));
    await settle(t);
    await t.enterText(find.byType(TextField), '发布一次');
    await t.tap(find.text('发布'));
    await settle(t);
    await t.tap(find.text('重试'));
    await settle(t);
    expect(core.published.length, 2);
    expect(core.published.first.requestId, isNotEmpty);
    expect(core.published.first, core.published.last);
    expect(core.published.first.content.imageText.text, '发布一次');
  });
  testWidgets('inbox acknowledges only the loaded bound', (t) async {
    final core = _Core();
    await _start(t, core, const Size(760, 560));
    await t.tap(find.byKey(const ValueKey('timeline-unread-badge')));
    await settle(t);
    await t.tap(find.byTooltip('互动消息'));
    await settle(t);
    expect(find.text('赞了你的动态'), findsOneWidget);
    expect(core.reads, [Int64(42)]);
  });
  testWidgets('contact permission carries explicit false and version', (
    t,
  ) async {
    final core = _Core();
    await _start(t, core, const Size(320, 640));
    await t.tap(find.text('通讯录').last);
    await settle(t);
    await t.tap(find.byTooltip('查看朋友圈与权限'));
    await settle(t);
    await t.tap(find.byTooltip('朋友圈权限'));
    await settle(t);
    await t.tap(find.byType(Switch));
    await settle(t);
    expect(core.allowed, isFalse);
  });
  testWidgets(
    'lost access interrupts a download and stale pages cannot return',
    (t) async {
      final core = _Core();
      final model = await _start(t, core, const Size(390, 844));
      await expectLater(
        TimelineApi(model).download(core.post.postId, 'image', () => true),
        throwsA(isA<CoreException>()),
      );
      final wait = core.delayed = Completer<List<int>>();
      await t.tap(find.byKey(const ValueKey('timeline-unread-badge')));
      await t.pump();
      core.delayed = null;
      core.visible = false;
      model.invalidateTimeline();
      await settle(t);
      wait.complete(pb.FeedResponse(posts: [core.post]).writeToBuffer());
      await settle(t);
      expect(find.text('雨停了，今天沿着河边走了很久。'), findsNothing);
      expect(find.text('还没有动态'), findsOneWidget);
    },
  );
}
