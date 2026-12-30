import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/core/media_cache.dart';
import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/chat_image_viewer.dart';
import 'package:airim_desktop/ui/chat_thumbnail.dart';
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
final _preview = find.byWidgetPredicate(
  (w) => w is Image && w.image is ChatThumbnail,
);
const _chunk = MediaTransfers.chunkSize - 16;
const _limit = 5 * 1024 * 1024;

class _ImageCore extends FakeCore {
  _ImageCore(int size, {this.privateImage = false})
    : original = Uint8List(
        size + (privateImage ? ((size + _chunk - 1) ~/ _chunk) * 16 : 0),
      ) {
    original.setAll(0, File('assets/airim.png').readAsBytesSync());
  }
  final Uint8List original;
  late final digest = sha256.convert(original).toString();
  int requests = 0;
  int chunks = 0;
  bool failDownload = false;
  final bool privateImage;
  final secondChunk = Completer<void>();
  bool hold = false;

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
          fileSha256: digest,
          chunkSize: Int64(privateImage ? MediaTransfers.chunkSize : _chunk),
          thumbnailUrl: _thumbnail.url,
          mode: privateImage
              ? media.Mode.MODE_CLIENT_ENCRYPTED
              : media.Mode.MODE_SERVER_ENCRYPTED,
          ready: true,
        ),
      ).writeToBuffer();
    }
    if (route == 'local/TransformMediaChunk' && privateImage) {
      final frame = (input as MediaChunkRequest).data;
      return MediaChunkResponse(
        data: frame.sublist(0, frame.length - 16),
      ).writeToBuffer();
    }
    if (route == 'media/DownloadChunk') {
      final i = (input as media.DownloadChunkRequest).index.toInt();
      chunks++;
      if (hold && i == 1) await secondChunk.future;
      final chunk = privateImage ? MediaTransfers.chunkSize : _chunk;
      final end = ((i + 1) * chunk).clamp(0, original.length);
      return media.ChunkResponse(
        data: Uint8List.sublistView(original, i * chunk, end),
      ).writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

Future<void> _pumpUntil(WidgetTester t, bool Function() ready) async {
  for (var i = 0; i < 250 && !ready(); i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await t.pump(const Duration(milliseconds: 16));
  }
  expect(ready(), isTrue);
}

Future<_ImageCore> _mount(
  WidgetTester t, {
  bool mobile = false,
  bool private = false,
  int sizeInBytes = _limit,
  bool hold = false,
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

  final dir = Directory.systemTemp.createTempSync('airim-photo-test-');
  addTearDown(() => dir.deleteSync(recursive: true));
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => dir.path,
  );
  final core = _ImageCore(sizeInBytes, privateImage: private)..hold = hold;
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
  final key = ChatThumbnail(
    model.media.cache,
    _thumbnail,
    Uri.parse(_thumbnail.url),
  ).key;
  imageCache.putIfAbsent(
    key,
    () => OneFrameImageStreamCompleter(Future.value(ImageInfo(image: thumb))),
  );
  addTearDown(() => imageCache.evict(key));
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
    final attachment = Attachment(
      resourceId: _resource,
      filename: 'private.png',
      mime: 'image/png',
      size: sizeInBytes,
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
  if (private && sizeInBytes < _limit) {
    await _pumpUntil(t, () => find.byType(ProgressRing).evaluate().isEmpty);
  } else if (!private) {
    await _pumpUntil(
      t,
      () => hold ? core.chunks == 2 : _preview.evaluate().isNotEmpty,
    );
  }
  await t.pumpAndSettle();
  return core;
}

void main() {
  final photo = _preview;
  final message = find.ancestor(of: photo, matching: find.byType(RichMessage));
  testWidgets(
    'clearing originals falls back to disk previews until those are cleared too',
    (t) async {
      final core = await _mount(t, sizeInBytes: 2 * _chunk, hold: true);
      final provider = t.widget<Image>(photo).image as ChatThumbnail;
      final cache = provider.cache;
      await t.runAsync(
        () => cache.saveThumbnail(
          _thumbnail.url,
          File('assets/airim.png').readAsBytesSync(),
          cache.version(CacheKind.thumbnail),
        ),
      );
      core.secondChunk.complete();
      await _pumpUntil(t, () => photo.evaluate().isEmpty);
      await t.pumpAndSettle();
      imageCache.evict(provider.key);
      Future<void> clear(CacheKind kind) async {
        final failed = await t.runAsync(
          () => cache.clear({
            kind,
          }, onRemoved: (file, type) => evictChatImage(cache, file, type)),
        );
        expect(failed, 0);
        await t.pump();
      }

      await clear(CacheKind.image);
      await _pumpUntil(
        t,
        () => imageCache.statusForKey(provider.key).keepAlive,
      );
      expect(photo, findsOneWidget);
      await clear(CacheKind.thumbnail);
      expect(photo, findsNothing);
      expect(imageCache.containsKey(provider.key), isFalse);
      expect(core.requests, 1);
      expect(core.chunks, 2);
    },
  );

  testWidgets(
    'Closing a photo releases the full decode but keeps the bubble and file',
    (t) async {
      final core = await _mount(t, sizeInBytes: 2 * _chunk, hold: true);
      core.secondChunk.complete();
      await _pumpUntil(t, () => photo.evaluate().isEmpty);
      final bubble = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is ResizeImage &&
            (w.image as ResizeImage).imageProvider is FileImage,
      );
      final preview = t.widget<Image>(bubble).image as ResizeImage;
      final key = await preview.obtainKey(ImageConfiguration.empty);
      final source = preview.imageProvider as FileImage;
      await _pumpUntil(t, () => imageCache.statusForKey(key).keepAlive);
      for (var i = 0; i < 2; i++) {
        await t.tap(bubble);
        await t.pumpAndSettle();
        await _pumpUntil(
          t,
          () =>
              imageCache.statusForKey(source).live &&
              !imageCache.statusForKey(source).pending,
        );
        await t.tap(find.byTooltip('关闭'));
        await t.pumpAndSettle();
        expect(imageCache.statusForKey(source).untracked, isTrue);
        expect(imageCache.statusForKey(key).keepAlive, isTrue);
        expect(source.file.existsSync(), isTrue);
      }
      expect(core.requests, 1);
      expect(core.chunks, 2);
    },
  );

  testWidgets(
    'An outgoing photo keeps only its bounded preview after viewing',
    (t) async {
      final model = ChatModel(FakeCore(), secretStore: TestSecrets());
      final file = (await t.runAsync(
        () => ChatFile.inspect('assets/airim.png'),
      ))!;
      final job = Outgoing(
        ConversationState(peerId: Int64(9)),
        msg.Entry(kind: msg.Kind.KIND_IMAGE),
        'fixture',
        Int64.ZERO,
        SendStage.sending,
        file: file,
      );
      addTearDown(() async {
        job.progress.dispose();
        await model.shutdown();
        model.dispose();
      });
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OutgoingAttachment(model: model, job: job, mobile: false),
          ),
        ),
      );
      final source = FileImage(File(file.path));
      final key = await chatPhoto(source).obtainKey(ImageConfiguration.empty);
      await _pumpUntil(t, () => imageCache.statusForKey(key).keepAlive);
      await t.tap(find.byType(Image));
      await t.pumpAndSettle();
      await _pumpUntil(t, () => imageCache.statusForKey(source).keepAlive);
      await t.tap(find.byType(InteractiveViewer));
      await t.pumpAndSettle();
      expect(imageCache.statusForKey(source).untracked, isTrue);
      expect(imageCache.statusForKey(key).keepAlive, isTrue);
    },
  );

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
      'Chat keeps the $layout thumbnail under the automatic download ring',
      (t) async {
        final core = await _mount(
          t,
          mobile: mobile,
          sizeInBytes: 2 * _chunk,
          hold: true,
        );
        final ring = find.byType(CircularProgressIndicator);
        expect(t.widget<CircularProgressIndicator>(ring).value, .5);
        expect(t.getCenter(ring), t.getCenter(photo));
        expect(t.getRect(message), t.getRect(photo));
        expect(find.text('50%'), findsOneWidget);
        await capture(t, 'chat-auto-download-$layout');
        core.secondChunk.complete();
        await _pumpUntil(t, () => ring.evaluate().isEmpty);
        final original = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is ResizeImage &&
              (widget.image as ResizeImage).imageProvider is FileImage,
        );
        expect(original, findsOneWidget);
        expect(photo, findsNothing);
        await _pumpUntil(t, () => !t.getSize(original).isEmpty);
        await t.tap(original);
        await t.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsOneWidget);
        expect(find.text('查看原图'), findsNothing);
        expect(core.requests, 1);
        expect(core.chunks, 2);
      },
    );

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
              preview: t.widget<Image>(photo).image,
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

  testWidgets(
    'Failed automatic download keeps the preview and retries in place',
    (t) async {
      final core = await _mount(t, sizeInBytes: 2 * _chunk, hold: true);
      core.secondChunk.completeError(ClientIssue.downloadIncomplete);
      await _pumpUntil(t, () => find.text('附件下载不完整').evaluate().isNotEmpty);
      expect(photo, findsOneWidget);
      expect(find.byType(ProgressRing), findsNothing);
      core.hold = false;
      await t.tap(find.text('重试'));
      await _pumpUntil(t, () => photo.evaluate().isEmpty);
      expect(find.text('附件下载不完整'), findsNothing);
      expect(find.byType(ProgressRing), findsNothing);
      expect(core.chunks, 4);
    },
  );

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
    await _pumpUntil(t, () => find.text('附件下载不完整').evaluate().isNotEmpty);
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
    await _pumpUntil(t, () => find.text('附件下载不完整').evaluate().isNotEmpty);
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
    expect(sha256.convert(output.readAsBytesSync()).toString(), core.digest);
    expect(find.text('查看原图'), findsNothing);
    await t.tap(find.byTooltip('关闭'));
    await t.pumpAndSettle();
    expect(photo, findsNothing);
    expect(core.chunks, (_limit / _chunk).ceil());
    expect(t.takeException(), isNull);
  });

  testWidgets('Closing a private conversation releases its in-memory preview', (
    t,
  ) async {
    final core = await _mount(
      t,
      private: true,
      sizeInBytes: File('assets/airim.png').lengthSync(),
    );
    final bubble = find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is ResizeImage &&
          (w.image as ResizeImage).imageProvider is MemoryImage,
    );
    await _pumpUntil(t, () => bubble.evaluate().isNotEmpty);
    final preview = t.widget<Image>(bubble).image;
    final key = await preview.obtainKey(ImageConfiguration.empty);
    await _pumpUntil(t, () => imageCache.statusForKey(key).keepAlive);
    expect(core.chunks, 1);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    expect(imageCache.statusForKey(key).untracked, isTrue);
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
