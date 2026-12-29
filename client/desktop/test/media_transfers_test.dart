import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/core/media_cache.dart';
import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';

const fileId = 'a_1234567890abcdef1234567890abcdef';

class MediaCore implements ClientCore {
  int gets = 0;
  bool corrupt = false;
  final reservations = <media.BeginUploadRequest>[];
  final frames = <int>[];
  int next = 0;
  bool fail = false;
  String? completed;
  late media.Asset asset;
  media.UploadResponse grant() => media.UploadResponse(
    asset: asset,
    uploadId: 'task',
    nextChunk: Int64(next),
    uploadDeadline: Int64(4102444800),
  );

  int reads = 0;
  bool authorized = true;
  Uint8List content = Uint8List.fromList([1, 2, 3]);
  @override
  Stream<RuntimeEvent> get events => const Stream.empty();
  @override
  Future<void> close() async {}
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    if (route == 'media/Get') gets++;
    if (!authorized) throw CoreException('media', 10002, 'forbidden');
    if (route == 'media/PreUpload') {
      final r = request as media.BeginUploadRequest;
      reservations.add(r);
      asset = media.Asset(
        resourceId: fileId,
        fileId: fileId,
        fileSize: r.size,
        size: r.size,
        mode: r.mode,
        chunkSize: Int64(MediaTransfers.chunkSize - 16),
        fileSha256: r.fileSha256,
      );
      return grant().writeToBuffer();
    }
    if (route == 'media/UploadChunk') {
      final r = request as media.UploadChunkRequest;
      expect(r.resourceId, fileId);
      expect(r.index.toInt(), next);
      if (fail && next == 1) {
        throw CoreException('storage', 10004, 'interrupted');
      }
      frames.add(next++);
      return grant().writeToBuffer();
    }
    if (route == 'media/CompleteUpload') {
      final r = request as media.CompleteUploadRequest;
      completed = r.uploadId;
      asset.ready = true;
      return grant().writeToBuffer();
    }
    if (route == 'media/Get') {
      return media.AssetResponse(
        asset: media.Asset(
          resourceId: fileId,
          fileId: fileId,
          fileSize: Int64(content.length),
          fileSha256: sha256.convert(content).toString(),
          size: Int64(content.length),
          thumbnailUrl: 'https://example.test/preview.jpg',
          chunkSize: Int64(MediaTransfers.chunkSize - 16),
          ready: true,
          mode: media.Mode.MODE_SERVER_ENCRYPTED,
        ),
      ).writeToBuffer();
    }
    if (route == 'media/DownloadChunk') {
      reads++;
      const chunk = MediaTransfers.chunkSize - 16;
      final start =
          (request as media.DownloadChunkRequest).index.toInt() * chunk;
      final end = (start + chunk).clamp(0, content.length);
      return media.ChunkResponse(
        data: corrupt ? [1, 2, 5] : Uint8List.sublistView(content, start, end),
      ).writeToBuffer();
    }
    throw StateError(route);
  }
}

void main() {
  test(
    'sender reuses a verified image without a second GET and respects clear',
    () async {
      final dir = await Directory.systemTemp.createTemp('airim-outgoing-');
      addTearDown(() => dir.delete(recursive: true));
      final core = MediaCore();
      final files = MediaTransfers(core, RuntimeState.new, () async => dir);
      final source = await File(
        '${dir.path}/selected.jpg',
      ).writeAsBytes([1, 2, 3]);
      final selected = await ChatFile.inspect(source.path);
      expect(core.reservations, isEmpty);
      final upload = await selected.prepare(files, encrypted: false);
      await files.upload(upload, (_) {});
      final image = await files.retainImage(upload, 0);
      expect(image?.original, isNotNull);
      core.authorized = false;
      final got = await files.loadChatAttachment(
        ConversationState(peerId: Int64(9)),
        msg.Entry(
          msgId: Int64.ONE,
          kind: msg.Kind.KIND_IMAGE,
          content: msg.MessageContent(
            media: msg.MediaContent(resourceId: fileId),
          ),
        ),
        onPreview: (_) => fail('unexpected fallback'),
        progress: (_) => fail('unexpected download'),
      );
      expect(await got.original!.readAsBytes(), [1, 2, 3]);
      expect(core.gets, 0);
      await files.cache.clear({CacheKind.image});
      expect(await files.retainImage(upload, 0), isNull);
      expect(await source.readAsBytes(), [1, 2, 3]);
      await source.writeAsBytes([3, 2, 1]);
      expect(await files.retainImage(upload, 1), isNull);
    },
  );

  for (final (kind, category, mime) in [
    (msg.Kind.KIND_FILE, CacheKind.file, 'application/pdf'),
    (msg.Kind.KIND_AUDIO, CacheKind.audio, 'audio/aac'),
    (msg.Kind.KIND_VIDEO, CacheKind.video, 'video/mp4'),
    (msg.Kind.KIND_FILE, CacheKind.video, 'video/mp4'),
  ]) {
    test(
      'cached $kind ($mime) survives expiry and restart until cleared',
      () async {
        final dir = Directory.systemTemp.createTempSync('airim-local-media-');
        addTearDown(() => dir.deleteSync(recursive: true));
        final core = MediaCore();
        MediaTransfers open() =>
            MediaTransfers(core, RuntimeState.new, () async => dir);
        final conversation = ConversationState(groupId: 'group');
        final entry = msg.Entry(
          msgId: Int64.ONE,
          kind: kind,
          content: msg.MessageContent(
            media: msg.MediaContent(resourceId: fileId),
          ),
        );
        final item = Attachment(
          resourceId: fileId,
          filename: '录音和文件.bin',
          mime: mime,
          size: 3,
          kind: kind,
          durationMs: 2134,
        );
        await open().download(conversation, entry, item);
        core.authorized = false;
        final restarted = open();
        final cached = await restarted.loadChatAttachment(
          conversation,
          entry,
          onPreview: (_) => fail('preview'),
          progress: (_) => fail('download'),
        );
        expect(cached.attachment.filename, item.filename);
        expect(cached.attachment.durationMs, 2134);
        final file = await restarted.download(
          conversation,
          entry,
          cached.attachment,
        );
        expect(await file.readAsBytes(), [1, 2, 3]);
        expect(core.gets, 1);
        expect(core.reads, 1);
        await restarted.cache.clear({category});
        expect(await file.parent.list().isEmpty, isTrue);
        await expectLater(
          restarted.download(conversation, entry, cached.attachment),
          throwsA(isA<CoreException>()),
        );
      },
    );
  }

  test(
    'old local downloads are indexed without a grant, then checked for changes',
    () async {
      final dir = Directory.systemTemp.createTempSync('airim-local-legacy-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final core = MediaCore()..authorized = false;
      final transfer = MediaTransfers(core, RuntimeState.new, () async => dir);
      final conversation = ConversationState(peerId: Int64(2));
      final entry = msg.Entry(
        msgId: Int64.ONE,
        kind: msg.Kind.KIND_FILE,
        content: msg.MessageContent(
          media: msg.MediaContent(resourceId: fileId),
        ),
      );
      final directory = (await transfer.cache.original(
        fileId,
        '.pdf',
        CacheKind.file,
      )).parent;
      await directory.create(recursive: true);
      final file = await File.fromUri(
        directory.uri.resolve('$fileId.pdf'),
      ).writeAsBytes([1, 2, 3]);
      final item = await transfer.describe(conversation, entry);
      expect(item.mime, 'application/pdf');
      expect(
        (await transfer.download(conversation, entry, item)).path,
        file.path,
      );
      expect(core.gets, 0);
      await file.writeAsBytes([1, 2, 4]);
      await expectLater(
        transfer.download(conversation, entry, item),
        throwsA(isA<CoreException>()),
      );
    },
  );

  test(
    'cached preview alone survives restart without treating it as an original',
    () async {
      final dir = Directory.systemTemp.createTempSync('airim-local-thumbnail-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final core = MediaCore()..authorized = false;
      MediaTransfers open() =>
          MediaTransfers(core, RuntimeState.new, () async => dir);
      final conversation = ConversationState(peerId: Int64(2));
      final entry = msg.Entry(
        msgId: Int64.ONE,
        kind: msg.Kind.KIND_IMAGE,
        content: msg.MessageContent(
          media: msg.MediaContent(resourceId: fileId),
        ),
      );
      final item = Attachment(
        resourceId: fileId,
        filename: 'photo.png',
        mime: 'image/png',
        size: 8 * 1048576,
        kind: entry.kind,
        thumbnailUrl: 'https://example.test/thumb.jpg',
      );
      final cache = open().cache;
      await cache.saveThumbnail(item.thumbnailUrl, Uint8List(8), 0);
      await item.remember(cache, CacheKind.thumbnail, 0);
      final restarted = open();
      final hit = await restarted.loadChatAttachment(
        conversation,
        entry,
        onPreview: (_) => fail('no download'),
        progress: (_) => fail('no download'),
      );
      expect(hit.original, isNull);
      expect(hit.attachment.thumbnailUrl, item.thumbnailUrl);
      expect(core.gets, 0);
      await expectLater(
        restarted.download(conversation, entry, hit.attachment),
        throwsA(isA<CoreException>()),
      );
      await restarted.cache.clear({CacheKind.thumbnail});
      expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
    },
  );

  test(
    'clearing a category stops its in-flight file from being published',
    () async {
      final dir = await Directory.systemTemp.createTemp('airim-clear-test-');
      addTearDown(() => dir.delete(recursive: true));
      final transfer = MediaTransfers(
        MediaCore(),
        RuntimeState.new,
        () async => dir,
      );
      final conversation = ConversationState(peerId: Int64(2));
      final entry = msg.Entry(msgId: Int64.ONE);
      final attachment = Attachment(
        resourceId: fileId,
        filename: 'record.bin',
        mime: 'audio/ogg',
        size: 3,
        kind: msg.Kind.KIND_AUDIO,
      );
      late Future<int> clearing;
      await expectLater(
        transfer.download(
          conversation,
          entry,
          attachment,
          progress: (_) {
            clearing = transfer.cache.clear({CacheKind.audio});
          },
        ),
        throwsA(ClientIssue.downloadIncomplete),
      );
      expect(await clearing, 0);
      expect(
        await dir.list(recursive: true).where((e) => e is File).isEmpty,
        isTrue,
      );
      await transfer.download(conversation, entry, attachment);
      expect((await transfer.cache.usage())[CacheKind.audio], (
        count: 1,
        bytes: 3,
      ));
    },
  );

  test(
    'Chat cache skips grants but checks revocation, owner and digest at the 5 MiB limit',
    () async {
      const limit = 5 * 1024 * 1024;
      final core = MediaCore()..content = Uint8List(limit);
      final dir = await Directory.systemTemp.createTemp('airim-cache-test-');
      addTearDown(() => dir.delete(recursive: true));
      final state = RuntimeState();
      final transfer = MediaTransfers(core, () => state, () async => dir);
      final conversation = ConversationState(peerId: Int64(2));
      final entry = msg.Entry(
        msgId: Int64.ONE,
        kind: msg.Kind.KIND_IMAGE,
        content: msg.MessageContent(
          media: msg.MediaContent(resourceId: fileId),
        ),
      );
      int previews = 0;
      final progress = <double>[];
      Future<({Attachment attachment, File? original})> load() =>
          transfer.loadChatAttachment(
            conversation,
            entry,
            onPreview: (_) => previews++,
            progress: progress.add,
          );
      final initial = await load();
      expect(initial.original, isNull);
      expect(core.reads, 0);
      final saved = await transfer.download(
        conversation,
        entry,
        initial.attachment,
      );
      final reads = core.reads;
      final gets = core.gets;
      expect((await load()).original?.path, saved.path);
      expect(core.reads, reads);
      core.authorized = false;
      expect((await load()).original?.path, saved.path);
      final restarted = MediaTransfers(core, () => state, () async => dir);
      final cached = await restarted.describe(conversation, entry);
      expect(
        (await restarted.download(conversation, entry, cached)).path,
        saved.path,
      );
      entry.revokedAtMs = Int64.ONE;
      await expectLater(load(), throwsA(ClientIssue.chatClosed));
      await expectLater(
        restarted.download(conversation, entry, cached),
        throwsA(ClientIssue.chatClosed),
      );
      entry.revokedAtMs = Int64.ZERO;
      state.conversations.add(
        ConversationState(
          peerId: conversation.peerId,
          messages: [msg.Entry(msgId: entry.msgId, revokedAtMs: Int64.ONE)],
        ),
      );
      await expectLater(load(), throwsA(ClientIssue.chatClosed));
      state.conversations.clear();
      expect(core.gets, gets);
      core.authorized = true;
      state.gatewayEndpoint = 'other';
      expect((await load()).original, isNull);
      state.gatewayEndpoint = '';
      await saved.writeAsBytes(Uint8List(limit)..[0] = 42);
      expect((await load()).original, isNull);
      expect(core.reads, reads);
      expect(previews, 0);
      expect(progress, isEmpty);

      core.content = Uint8List(limit - 1);
      final small = await load();
      expect(await small.original!.length(), limit - 1);
      expect(progress.first, (MediaTransfers.chunkSize - 16) / (limit - 1));
      expect(progress.last, 1);
      final after = core.reads;
      expect((await load()).original?.path, small.original!.path);
      expect(core.reads, after);
      expect(previews, 1);
    },
  );

  test('Shared downloads use local bytes unless missing or damaged', () async {
    final core = MediaCore();
    final dir = await Directory.systemTemp.createTemp('airim-transfer-test-');
    addTearDown(() => dir.delete(recursive: true));
    final transfer = MediaTransfers(core, RuntimeState.new, () async => dir);
    final conversation = ConversationState(peerId: Int64(2));
    final entry = msg.Entry(msgId: Int64(1));
    final attachment = Attachment(
      resourceId: fileId,
      filename: 'x.bin',
      mime: 'application/octet-stream',
      size: 3,
      kind: msg.Kind.KIND_FILE,
    );
    final result = await Future.wait([
      transfer.download(conversation, entry, attachment),
      transfer.download(conversation, entry, attachment),
    ]).timeout(const Duration(seconds: 3));
    expect(await result.first.readAsBytes(), [1, 2, 3]);
    expect(core.reads, 1);
    core.authorized = false;
    await transfer.download(conversation, entry, attachment);
    expect(core.gets, 1);
    core.authorized = true;
    expect(core.reads, 1);
    await result.first.writeAsBytes([9, 9, 9]);
    final repaired = await transfer.download(conversation, entry, attachment);
    expect(await repaired.readAsBytes(), [1, 2, 3]);
    expect(core.reads, 2);
    await repaired.delete();
    core.corrupt = true;
    await expectLater(
      transfer.download(conversation, entry, attachment),
      throwsA(ClientIssue.downloadIncomplete),
    );
    expect(await repaired.exists(), isFalse);
    expect(
      repaired.parent.listSync().where((e) => !e.path.endsWith('.pb')),
      isEmpty,
    );
    core.authorized = false;
    await expectLater(
      transfer.download(conversation, entry, attachment),
      throwsA(isA<CoreException>()),
    );
  });
  test(
    'Resume from the durable receipt, preserve the digest and bind the cover',
    () async {
      final dir = await Directory.systemTemp.createTemp('airim-test-');
      addTearDown(() => dir.delete(recursive: true));
      final source = List<int>.filled(MediaTransfers.chunkSize + 7, 34);
      final file = await File('${dir.path}/movie.mp4').writeAsBytes(source);
      final core = MediaCore()..fail = true;
      final state = RuntimeState();
      final transfer = MediaTransfers(core, () => state, () async => dir);
      final task = await transfer.prepare(file.path, encrypted: false);
      task.durationMs = 3700;
      await expectLater(
        transfer.upload(task, (_) {}, coverId: 'cover'),
        throwsA(isA<CoreException>()),
      );
      core.fail = false;
      final progress = <double>[];
      final a = await transfer.upload(task, progress.add, coverId: 'cover');
      expect(a.resourceId, fileId);
      expect(core.frames, [0, 1]);
      expect(progress.first, .5);
      expect(core.completed, 'task');
      final pre = core.reservations;
      expect(pre.length, 2);
      expect(pre.first.requestId, pre.last.requestId);
      expect(pre.last.fileSha256, sha256.convert(source).toString());
      expect(pre.last.coverFileId, 'cover');
      expect(pre.last.duration.toInt(), 3700);
      await transfer.upload(task, (_) {}, coverId: 'cover');
      expect(pre.length, 2);
      state.gatewayEndpoint = 'different';
      await expectLater(
        transfer.upload(task, (_) {}, coverId: 'cover'),
        throwsA(ClientIssue.accountSwitched),
      );
    },
  );
  test(
    'A changed file cannot be sent under the same upload reservation',
    () async {
      final dir = await Directory.systemTemp.createTemp('airim-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = await File('${dir.path}/cover.jpg').writeAsBytes([1, 2, 3]);
      final core = MediaCore();
      final transfer = MediaTransfers(core, RuntimeState.new, () async => dir);
      final task = await transfer.prepare(
        file.path,
        encrypted: false,
        cover: true,
      );
      await file.writeAsBytes([4, 5, 6]);
      await expectLater(
        transfer.upload(task, (_) {}),
        throwsA(ClientIssue.fileChanged),
      );
      expect(core.reservations.single.purpose, 'cover');
      expect(core.frames, isEmpty);
      expect(core.completed, isNull);
    },
  );
}
