import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/chat_image_viewer.dart';
import 'package:airim_desktop/ui/conversation_pane.dart';
import 'package:airim_desktop/ui/media_bubble.dart';
import 'package:airim_desktop/ui/progress_ring.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

const _resource = 'a_0123456789abcdef0123456789abcdef';
const _thumbnail = NetworkImage('https://example.test/thumbnail.jpg');

class _ImageCore extends FakeCore {
  final original = File('assets/airim.png').readAsBytesSync();
  int requests = 0;
  bool failDownload = false;

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (route == 'media/Get') {
      requests++;
      if (failDownload) throw ClientIssue.downloadIncomplete;
      return media.AssetResponse(
        asset: media.Asset(
          fileId: _resource,
          filename: '山间日落.png',
          fileContentType: 'image/png',
          fileSize: Int64(original.length),
          fileSha256: sha256.convert(original).toString(),
          chunkSize: Int64(MediaTransfers.chunkSize - 16),
          thumbnailUrl: _thumbnail.url,
          mode: media.Mode.MODE_SERVER_ENCRYPTED,
          ready: true,
        ),
      ).writeToBuffer();
    }
    if (route == 'media/DownloadChunk') {
      return media.ChunkResponse(data: original).writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

Future<_ImageCore> _mount(
  WidgetTester t, {
  bool mobile = false,
  bool private = false,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = mobile ? const Size(320, 640) : const Size(760, 680);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.runAsync(loadFonts);
  final size = mobile ? const Size(480, 240) : const Size(90, 192);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final area = Offset.zero & size;
  canvas.drawRect(
    area,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff799cbb), Color(0xffffd0a0), Color(0xff818ab1)],
      ).createShader(area),
  );
  canvas.drawCircle(area.center, 14, Paint()..color = const Color(0xfffff2cc));
  for (var i = 0; i < 3; i++) {
    canvas.drawCircle(
      Offset(i.isEven ? 0 : size.width, size.height * (1.02 + .12 * i)),
      size.height * .5,
      Paint()
        ..color = Color.lerp(
          const Color(0xff766389),
          const Color(0xff21324f),
          i / 2,
        )!,
    );
  }
  final picture = recorder.endRecording();
  final thumb = picture.toImageSync(size.width.toInt(), size.height.toInt());
  picture.dispose();
  imageCache.putIfAbsent(
    _thumbnail,
    () => OneFrameImageStreamCompleter(Future.value(ImageInfo(image: thumb))),
  );
  addTearDown(() => imageCache.evict(_thumbnail));

  final core = _ImageCore();
  final me = Int64(7), other = Int64(42);
  final chat = ConversationState(
    groupId: 'travel',
    messages: [
      msg.Entry(
        msgId: Int64.ONE,
        senderId: other,
        kind: msg.Kind.KIND_TEXT,
        content: msg.MessageContent(text: msg.TextContent(text: '昨天拍的日落')),
      ),
      msg.Entry(
        msgId: Int64(2),
        senderId: mobile ? me : other,
        kind: msg.Kind.KIND_IMAGE,
        content: msg.MessageContent(
          media: msg.MediaContent(resourceId: _resource),
        ),
      ),
    ],
  );
  core.snapshot = RuntimeState(
    session: user.AuthResponse(
      profile: user.Profile(id: me, name: '小雨'),
    ),
    conversations: [chat],
  );
  final model = ChatModel(core, secretStore: TestSecrets())
    ..state = core.snapshot
    ..groups = [group.Group(groupId: 'travel', name: '周末出游')];
  model.profiles['42'] = user.Profile(id: other, name: '林间');
  if (private) {
    chat
      ..groupId = ''
      ..peerId = other;
    final entry = chat.messages.last
      ..kind = msg.Kind.KIND_ENCRYPTED
      ..content = msg.MessageContent(
        encrypted: msg.EncryptedContent(
          protocol: 'airim-sealed-media-v1',
          resourceIds: [_resource],
        ),
      );
    // Larger than the automatic download limit, with no public thumbnail.
    final attachment = Attachment(
      resourceId: _resource,
      filename: 'private.png',
      mime: 'image/png',
      size: 21 * 1048576,
      kind: msg.Kind.KIND_IMAGE,
      key: MediaKey(
        key: List.filled(32, 0),
        noncePrefix: List.filled(8, 0),
        contextId: List.filled(16, 0),
      ),
    );
    model.privacy.cleartext[model.privacy.cacheKey(chat, entry)] = jsonEncode(
      attachment.toJson(),
    );
  }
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
          body: ConversationPane(
            model: model,
            conversation: chat,
            mobile: mobile,
            onInvite: () {},
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return core;
}

void main() {
  final photo = find.image(_thumbnail);
  final message = find.ancestor(of: photo, matching: find.byType(RichMessage));
  testWidgets('Reduced motion uses the measured value without spinning', (
    t,
  ) async {
    Future<void> show(double? value) => t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [ProgressRing(label: '附件下载进度', value: value)],
          ),
        ),
      ),
    );
    await show(null);
    expect(find.byIcon(Icons.pending_outlined), findsOneWidget);
    await show(.25);
    await t.pumpAndSettle();
    final ring = find.byType(CircularProgressIndicator);
    expect(t.getSize(ring), const Size.square(20));
    await show(.75);
    expect(t.widget<CircularProgressIndicator>(ring).value, .75);
  });

  for (final mobile in [false, true]) {
    final layout = mobile ? 'mobile' : 'desktop';
    testWidgets(
      'Original download fills a ring without moving the $layout preview',
      (t) async {
        await _mount(t, mobile: mobile);
        late ValueChanged<double> report;
        late Completer<File> pending;
        unawaited(
          showDialog<void>(
            context: t.element(photo),
            builder: (_) => ChatImageViewer(
              attachment: Attachment(
                resourceId: _resource,
                filename: '山间日落.png',
                mime: 'image/png',
                size: 1258291,
                kind: msg.Kind.KIND_IMAGE,
              ),
              preview: _thumbnail,
              showOriginal: false,
              download: (onProgress) {
                report = onProgress;
                pending = Completer<File>();
                return pending.future;
              },
            ),
          ),
        );
        await t.pumpAndSettle();
        final viewer = find.byType(InteractiveViewer);
        final frame = t.getRect(viewer);
        final button = find.text('查看原图');
        final toolbar = t.getRect(button);
        final ring = find.descendant(
          of: find.byType(ChatImageViewer),
          matching: find.byType(CircularProgressIndicator),
        );
        CircularProgressIndicator indicator() => t.widget(ring);
        await t.tap(button);
        await t.pump();
        expect(indicator().value, isNull);
        report(.5);
        await t.pump();
        await t.pump(const Duration(milliseconds: 80));
        expect(indicator().value, allOf(greaterThan(0), lessThan(.5)));
        await t.pump(const Duration(milliseconds: 100));
        expect(indicator().value, .5);
        expect(indicator().semanticsValue, '50%');
        expect(find.text('50%'), findsOneWidget);
        expect(t.getCenter(ring), frame.center);
        expect(t.getRect(viewer), frame);
        expect(t.getRect(button), toolbar);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        await capture(t, 'chat-image-progress-$layout');
        pending.completeError(ClientIssue.downloadIncomplete);
        await t.pumpAndSettle();
        expect(ring, findsNothing);
        expect(find.text('附件下载不完整'), findsOneWidget);
        await t.tap(button);
        await t.pump();
        expect(indicator().value, isNull);
        expect(find.text('50%'), findsNothing);
        await t.tap(find.byTooltip('关闭'));
        await t.pumpAndSettle();
        report(.9);
        pending.completeError(ClientIssue.chatClosed);
        await t.pump();
        expect(ring, findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('Portrait hugs the image; preview and menu defer the original', (
    t,
  ) async {
    final core = await _mount(t);
    expect(t.getSize(photo), const Size(90, 192));
    expect(t.getRect(message), t.getRect(photo));
    expect(find.text('查看原图'), findsNothing);
    expect(find.text('另存为'), findsNothing);
    expect(find.text(fileSize(core.original.length)), findsNothing);
    await capture(t, 'chat-image');
    await t.tap(photo);
    await t.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('另存为'), findsOneWidget);
    expect(core.requests, 1);
    await capture(t, 'chat-image-viewer');
    core.failDownload = true;
    await t.tap(find.text('查看原图'));
    await t.pumpAndSettle();
    expect(find.text('附件下载不完整'), findsOneWidget);
    expect(find.text('查看原图'), findsOneWidget);
    await t.tap(find.byTooltip('关闭'));
    await t.pumpAndSettle();
    await t.tap(photo, buttons: kSecondaryMouseButton);
    await t.pumpAndSettle();
    expect(find.text('另存为'), findsOneWidget);
    expect(find.text('撤回'), findsNothing);
    await capture(t, 'chat-image-menu');
    await t.tap(find.text('查看原图'));
    await t.pumpAndSettle();
    expect(find.text('附件下载不完整'), findsOneWidget);
    expect(core.requests, 3);
  });

  testWidgets(
    'Narrow outgoing image keeps its aspect ratio and long-press actions',
    (t) async {
      final core = await _mount(t, mobile: true);
      final size = t.getSize(photo);
      expect(size.aspectRatio, closeTo(2, .01));
      expect(size.width, lessThan(320));
      expect(t.getRect(message), t.getRect(photo));
      await capture(t, 'chat-image-mobile');
      await t.longPress(photo);
      await t.pumpAndSettle();
      expect(find.text('查看原图'), findsOneWidget);
      expect(find.text('撤回'), findsOneWidget);
      const picker = MethodChannel('plugins.flutter.io/file_selector');
      String? suggested;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(picker, (
        call,
      ) async {
        suggested = call.arguments['suggestedName'] as String;
        return null;
      });
      await t.tap(find.text('另存为'));
      await t.pumpAndSettle();
      expect(suggested, '山间日落.png');
      expect(core.requests, 1);
      expect(photo, findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Saving from preview exports the original bytes', (t) async {
    final core = await _mount(t);
    final dir = Directory.systemTemp.createTempSync('airim-export-test-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final output = File('${dir.path}/saved.png');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/file_selector'),
      (_) async => output.path,
    );
    await t.tap(photo);
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('另存为'));
      for (var i = 0; i < 100 && find.text('文件已保存').evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await t.pump();
      }
    });
    expect(find.text('文件已保存'), findsOneWidget);
    expect(output.readAsBytesSync(), core.original);
    expect(find.text('查看原图'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('Private photo export can be cancelled before any download', (
    t,
  ) async {
    final core = await _mount(t, private: true);
    expect(find.text('private.png'), findsNothing);
    expect(find.text('另存为'), findsNothing);
    final placeholder = find.byIcon(Icons.image_outlined);
    await t.tap(placeholder, buttons: kSecondaryMouseButton);
    await t.pumpAndSettle();
    expect(find.text('查看原图'), findsOneWidget);
    await t.tap(find.text('另存为'));
    // The pending export indicator animates while the confirmation is open.
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('未加密的副本'), findsOneWidget);
    await t.tap(find.text('取消'));
    await t.pumpAndSettle();
    expect(placeholder, findsOneWidget);
    expect(core.requests, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('A new message keeps the viewer open and recall dismisses it', (
    t,
  ) async {
    final core = await _mount(t);
    final messages = core.snapshot.conversations.single.messages;
    final pane = t.element(find.byType(ConversationPane));
    await t.tap(photo);
    await t.pumpAndSettle();
    messages.add(
      msg.Entry(
        msgId: Int64(3),
        senderId: Int64(42),
        kind: msg.Kind.KIND_TEXT,
        content: msg.MessageContent(text: msg.TextContent(text: '刚发的照片')),
      ),
    );
    pane.markNeedsBuild();
    await t.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    messages[1].revokedAtMs = Int64(1234);
    pane.markNeedsBuild();
    await t.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(photo, findsNothing);
    expect(t.takeException(), isNull);
  });
}
