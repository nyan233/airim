import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:path/path.dart' as p;
import 'package:protobuf/protobuf.dart' show InvalidProtocolBufferException;

import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/media/api.pb.dart' as media;
import '../generated/message/api.pb.dart' as msg;
import 'client_issue.dart';
import 'media_cache.dart';
import 'desktop_cache.dart';
import 'desktop_core.dart';
import 'native_core.dart';
import '../generated/client/storage.pb.dart';

String newMessageId() => List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
String fileSize(int bytes) => bytes < 1024
    ? '$bytes B'
    : bytes < 1048576
    ? '${(bytes / 1024).toStringAsFixed(1)} KB'
    : bytes < 1073741824
    ? '${(bytes / 1048576).toStringAsFixed(1)} MB'
    : '${(bytes / 1073741824).toStringAsFixed(2)} GB';
String fileMime(String path) =>
    const {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'gif': 'image/gif',
      'heic': 'image/heic',
      'heif': 'image/heif',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
      'mkv': 'video/x-matroska',
      'webm': 'video/webm',
      'mp3': 'audio/mpeg',
      'm4a': 'audio/mp4',
      'aac': 'audio/aac',
      'wav': 'audio/wav',
      'ogg': 'audio/ogg',
      'flac': 'audio/flac',
      'pdf': 'application/pdf',
      'txt': 'text/plain',
    }[p.extension(path).replaceFirst('.', '').toLowerCase()] ??
    'application/octet-stream';
msg.Kind mediaKind(String mime) => mime.startsWith('image/')
    ? msg.Kind.KIND_IMAGE
    : mime.startsWith('audio/')
    ? msg.Kind.KIND_AUDIO
    : mime.startsWith('video/')
    ? msg.Kind.KIND_VIDEO
    : msg.Kind.KIND_FILE;

class Attachment {
  final String resourceId, filename, mime;
  final String thumbnailUrl;
  final int durationMs;
  final int size;
  final msg.Kind kind;
  final MediaKey? key;
  Attachment({
    required this.resourceId,
    required this.filename,
    required this.mime,
    required this.size,
    required this.kind,
    this.thumbnailUrl = '',
    this.durationMs = 0,
    this.key,
  });

  // Only store display fields and the checksum, never a download grant or a
  // private attachment key. Previews keep their own copy of the display data.
  Future<void> remember(
    MediaCache cache,
    CacheKind category,
    int revision, {
    String? digest,
  }) async {
    if (key != null) return;
    final uri = Uri.tryParse(thumbnailUrl);
    final public =
        uri != null &&
        ['https', 'http'].contains(uri.scheme) &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment;
    final info = media.Asset(
      fileId: resourceId,
      fileContentType: mime,
      filename: filename,
      fileSize: Int64(size),
      fileSha256: digest,
      duration: Int64(durationMs),
      thumbnailUrl: public ? thumbnailUrl : '',
    );
    try {
      await cache.saveInfo(
        resourceId,
        category,
        info.writeToBuffer(),
        revision,
      );
    } on FileSystemException {
      // The completed file remains usable if the device is out of space.
    }
  }

  Map<String, dynamic> toJson() => {
    'type': 'media',
    'version': 1,
    'resource': resourceId,
    'name': filename,
    'mime': mime,
    'size': size,
    'kind': kind.value,
    if (key != null) 'key': base64Encode(key!.writeToBuffer()),
  };
  static Attachment parse(Map<String, dynamic> value, List<String> resources) {
    final resource = value['resource'] as String, size = value['size'] as int;
    final kind = msg.Kind.valueOf(value['kind'] as int);
    final key = MediaKey.fromBuffer(base64Decode(value['key'] as String));
    if (value['version'] != 1 ||
        !resources.contains(resource) ||
        resources.length != 1 ||
        !RegExp(r'^a_[a-f0-9]{32}$').hasMatch(resource) ||
        size <= 0 ||
        size > 100 * 1048576 ||
        !{
          msg.Kind.KIND_IMAGE,
          msg.Kind.KIND_AUDIO,
          msg.Kind.KIND_VIDEO,
          msg.Kind.KIND_FILE,
        }.contains(kind) ||
        key.key.length != 32 ||
        key.noncePrefix.length != 8 ||
        key.contextId.length != 16) {
      throw ClientIssue.badPrivateAttachment;
    }
    return Attachment(
      resourceId: resource,
      filename: p.basename((value['name'] as String).replaceAll('\\', '/')),
      mime: value['mime'] as String,
      size: size,
      kind: kind!,
      key: key,
    );
  }
}

class _FileDigest implements Sink<Digest> {
  late final Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

typedef _Owner = (String, Int64, String);

/// The confirmation sheet only inspects metadata. Hash the selected bytes
/// after the bubble is visible, off the UI isolate.
class ChatFile {
  final String path, filename;
  final int size;
  final DateTime modified;
  final msg.Kind kind;
  final bool asFile;
  ChatFile._(
    this.path,
    this.filename,
    this.size,
    this.modified,
    this.kind,
    this.asFile,
  );

  static Future<ChatFile> inspect(
    String path, {
    bool asFile = false,
    bool encrypted = false,
    bool cover = false,
  }) async {
    final file = File(path);
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file) {
      throw ClientIssue.incompleteRead;
    }
    _checkSize(stat.size, encrypted, cover);
    return ChatFile._(
      path,
      p.basename(path),
      stat.size,
      stat.modified,
      asFile ? msg.Kind.KIND_FILE : mediaKind(fileMime(path)),
      asFile,
    );
  }

  Future<UploadTask> prepare(
    MediaTransfers media, {
    required bool encrypted,
    bool cover = false,
  }) async {
    final stat = await File(path).stat();
    if (stat.modified != modified || stat.size != size) {
      throw ClientIssue.fileChanged;
    }
    final result = await media.prepare(
      path,
      encrypted: encrypted,
      asFile: asFile,
      cover: cover,
    );
    if ((await File(path).stat()).modified != modified || result.size != size) {
      throw ClientIssue.fileChanged;
    }
    return result;
  }
}

void _checkSize(int size, bool encrypted, bool cover) {
  const chunk = MediaTransfers.chunkSize - 16;
  final wireSize = size + (encrypted ? ((size + chunk - 1) ~/ chunk) * 16 : 0);
  if (size <= 0 || wireSize > 100 * 1048576) throw ClientIssue.fileSizeLimit;
  if (cover && size > 5 * 1048576) throw ClientIssue.coverSizeLimit;
}

Future<(List<String>, String)> _digests(File file, int size, int chunk) async {
  final hashes = <String>[];
  final digest = _FileDigest();
  final hasher = sha256.startChunkedConversion(digest);
  final handle = await file.open();
  try {
    for (var offset = 0; offset < size; offset += chunk) {
      final data = await handle.read(min(chunk, size - offset));
      if (data.length != min(chunk, size - offset)) {
        throw ClientIssue.incompleteRead;
      }
      hasher.add(data);
      hashes.add(sha256.convert(data).toString());
    }
  } finally {
    await handle.close();
  }
  hasher.close();
  return (hashes, digest.value.toString());
}

class UploadTask {
  String _id = newMessageId();
  String get id => _id;
  final String sha, purpose;
  final _Owner _owner;
  String _coverId = '';
  int _deadline = 0;
  int durationMs = 0;
  final File file;
  final int size, chunkSize;
  final String filename, mime;
  final msg.Kind kind;
  final MediaKey? key;
  final List<String> hashes;
  Attachment? uploaded;
  bool cancelled = false;
  UploadTask._(
    this.file,
    this.size,
    this.chunkSize,
    this.filename,
    this.mime,
    this.kind,
    this.key,
    this.hashes,
    this.sha,
    this.purpose,
    this._owner,
  );
}

typedef SentImage = ({
  Attachment attachment,
  File? original,
  Uint8List? bytes,
  int revision,
});

Future<Uint8List?> _readVerified(File file, int size, String digest) async {
  if (await file.length() != size) return null;
  final bytes = await file.readAsBytes();
  return sha256.convert(bytes).toString() == digest ? bytes : null;
}

class MediaTransfers {
  final ClientCore core;
  final RuntimeState Function() state;
  final Future<Directory> Function() directory;
  final Map<(_Owner, Int64, String, Int64, String), Future<File>> _downloads =
      {};
  bool get downloading => _downloads.isNotEmpty;
  final bool Function()? active;
  MediaTransfers(this.core, this.state, this.directory, {this.active});
  static const chunkSize = 192 * 1024;
  static const autoImageLimit = 5 * 1024 * 1024;

  /// Reuse the verified selection on the first paint after acknowledgement.
  /// Private images are handed off in memory only. Cache failures are not
  /// failures to send a resource that the server has already verified.
  Future<SentImage?> retainImage(UploadTask task, int revision) async {
    final a = task.uploaded;
    if (a == null || a.kind != msg.Kind.KIND_IMAGE || task._owner != _owner) {
      return null;
    }
    final storage = cache;
    final source = task.file, size = task.size, digest = task.sha;
    if (!storage.canWrite(CacheKind.image, revision)) return null;
    try {
      if (a.key != null) {
        if (size >= autoImageLimit) return null;
        final bytes = await Isolate.run(
          () => _readVerified(source, size, digest),
        );
        if (bytes == null || !storage.canWrite(CacheKind.image, revision)) {
          return null;
        }
        return (
          attachment: a,
          original: null,
          bytes: bytes,
          revision: revision,
        );
      }
      final target = await _cacheFile(a, task._owner);
      if (storage.desktop case final d?) {
        final original = await d.publish(
          target,
          'image',
          size,
          digest,
          source.openRead(),
          () {
            if (!storage.canWrite(CacheKind.image, revision)) {
              throw ClientIssue.downloadIncomplete;
            }
          },
        );
        await a.remember(storage, CacheKind.image, revision, digest: digest);
        return (
          attachment: a,
          original: original,
          bytes: null,
          revision: revision,
        );
      }
      await target.parent.create(recursive: true);
      final part = File('${target.path}.${newMessageId()}.part');
      try {
        await source.copy(part.path);
        if (!await _matches(part, size, digest)) return null;
        final original = await storage.publish(
          part,
          target,
          CacheKind.image,
          revision,
        );
        await a.remember(storage, CacheKind.image, revision, digest: digest);
        return (
          attachment: a,
          original: original,
          bytes: null,
          revision: revision,
        );
      } finally {
        if (await part.exists()) await part.delete();
      }
    } catch (_) {
      return null;
    }
  }

  _Owner get _owner {
    final s = state();
    return (s.gatewayEndpoint, s.session.profile.id, s.session.deviceId);
  }

  _Owner? _cacheOwner;
  MediaCache? _cache;
  Future<void> closeCache({bool logout = false}) async {
    final old = _cache;
    _cacheOwner = null;
    _cache = null;
    await old?.images?.close(logout: logout);
  }

  MediaCache get cache {
    final owner = _owner;
    if (_cacheOwner != owner) {
      unawaited(closeCache());
      _cacheOwner = owner;
      final scope = sha256
          .convert(utf8.encode('${owner.$1}/${owner.$2}/${owner.$3}'))
          .toString();
      late final MediaCache handle;
      handle = MediaCache(
        directory,
        scope,
        () =>
            identical(_cache, handle) &&
            owner == _owner &&
            (active?.call() ?? true),
        desktop: core is DesktopCore
            ? DesktopCache(core as DesktopCore, scope)
            : null,
        avatarGateway:
            owner.$1.isNotEmpty && owner.$2 > Int64.ZERO && owner.$3.isNotEmpty
            ? owner.$1
            : null,
        objectOrigin: core is PagedCore
            ? (core as PagedCore).httpDNSImageOrigin
            : '',
      );
      _cache = handle;
    }
    return _cache!;
  }

  Future<UploadTask> prepare(
    String path, {
    required bool encrypted,
    bool asFile = false,
    bool cover = false,
    bool background = false,
  }) async {
    final owner = _owner;
    if ((cover && encrypted) || (background && (encrypted || cover))) {
      throw ClientIssue.invalidMedia;
    }
    final file = File(path), size = await File(path).length();
    const chunk = chunkSize - 16;
    _checkSize(size, encrypted, cover || background);
    final key = encrypted
        ? MediaKey.fromBuffer(
            await core.invoke(
              'local/GenerateMediaKey',
              GenerateMediaKeyRequest(),
            ),
          )
        : null;
    final (hashes, digest) = size >= 1048576
        ? await Isolate.run(() => _digests(file, size, chunk))
        : await _digests(file, size, chunk);
    if (_owner != owner) throw ClientIssue.accountSwitched;
    final mime = fileMime(path);
    return UploadTask._(
      file,
      size,
      chunk,
      p.basename(path),
      mime,
      asFile ? msg.Kind.KIND_FILE : mediaKind(mime),
      key,
      hashes,
      digest,
      background
          ? 'profile_background'
          : cover
          ? 'cover'
          : 'file',
      owner,
    );
  }

  // Write only the exported crop. A retry of the same pixels reuses the
  // reservation, including when the completion acknowledgement was lost.
  Future<String> uploadBackground(
    List<int> png,
    String requestId,
    void Function(double) progress,
  ) async {
    final owner = _owner;
    final tmp = await Directory.systemTemp.createTemp('airim-background-');
    try {
      final file = await File(
        p.join(tmp.path, 'background.png'),
      ).writeAsBytes(png);
      final task = await prepare(file.path, encrypted: false, background: true);
      if (owner != _owner) throw ClientIssue.accountSwitched;
      task._id = requestId;
      return (await upload(task, progress)).resourceId;
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  Future<void> cancelUpload(UploadTask task) async {
    task.cancelled = true;
    if (task._owner != _owner) return;
    try {
      await core.invoke(
        'runtime/ControlUpload',
        UploadControl(
          requestId: task.id,
          sessionToken: state().session.sessionToken,
          cancel: true,
        ),
      );
    } catch (_) {
      // The local cancellation flag also gates completion and submission.
    }
  }

  Future<Attachment> uploadChat(
    UploadTask task,
    void Function(double) progress,
    void Function() verifying, {
    String coverId = '',
  }) async {
    final token = state().session.sessionToken;
    bool polling = false, finished = false;
    final timer = Timer.periodic(const Duration(milliseconds: 140), (_) async {
      if (polling || finished || task.cancelled || task._owner != _owner) {
        return;
      }
      polling = true;
      try {
        final p = UploadProgress.fromBuffer(
          await core.invoke(
            'runtime/ControlUpload',
            UploadControl(requestId: task.id, sessionToken: token),
          ),
        );
        if (!finished &&
            !task.cancelled &&
            p.totalBytes > Int64.ZERO &&
            p.transferredBytes > Int64.ZERO) {
          progress(p.transferredBytes.toInt() / p.totalBytes.toInt());
        }
      } catch (_) {
        // No reading yet. The upload itself owns all terminal errors.
      } finally {
        polling = false;
      }
    });
    try {
      return await upload(
        task,
        progress,
        coverId: coverId,
        onVerify: () {
          finished = true;
          verifying();
        },
      );
    } finally {
      finished = true;
      timer.cancel();
    }
  }

  Future<Attachment> upload(
    UploadTask task,
    void Function(double) progress, {
    String coverId = '',
    void Function()? onVerify,
  }) async {
    void check() {
      if (_owner != task._owner) throw ClientIssue.accountSwitched;
      if (task.cancelled) throw ClientIssue.uploadCancelled;
    }

    task.cancelled = false;
    check();
    if (task.key != null && coverId.isNotEmpty) throw ClientIssue.invalidMedia;
    // Changing the cover changes the reservation. An interrupted operation
    // keeps its request ID so PreUpload can return durable part receipts.
    if (coverId != task._coverId) {
      task._coverId = coverId;
      task._id = newMessageId();
      task.uploaded = null;
      task._deadline = 0;
    }
    if (task.uploaded != null) return task.uploaded!;
    if (task._deadline > 0 &&
        DateTime.now().millisecondsSinceEpoch >= task._deadline * 1000) {
      task._id = newMessageId();
      task._deadline = 0;
    }
    final private = task.key != null;
    final wireSize = task.size + (private ? task.hashes.length * 16 : 0);
    final mode = private
        ? media.Mode.MODE_CLIENT_ENCRYPTED
        : media.Mode.MODE_SERVER_ENCRYPTED;
    final token = state().session.sessionToken;
    final grant = media.UploadResponse.fromBuffer(
      await core.invoke(
        'media/PreUpload',
        media.BeginUploadRequest(
          sessionToken: token,
          requestId: task.id,
          size: Int64(wireSize),
          mediaType: private ? 'application/octet-stream' : task.mime,
          filename: private ? '' : task.filename,
          fileSha256: private ? '' : task.sha,
          purpose: task.purpose,
          coverFileId: coverId,
          duration: Int64(private ? 0 : task.durationMs),
          mode: mode,
        ),
      ),
    );
    check();
    final id = grant.asset.fileId;
    final next = grant.nextChunk.toInt();
    if (id.isEmpty ||
        grant.asset.resourceId != id ||
        grant.uploadId.isEmpty ||
        grant.asset.fileSize.toInt() != wireSize ||
        grant.asset.mode != mode ||
        grant.asset.chunkSize.toInt() !=
            (private ? chunkSize : task.chunkSize) ||
        next < 0 ||
        next > task.hashes.length) {
      throw ClientIssue.invalidMetadata;
    }
    task._deadline = grant.uploadDeadline.toInt();
    var result = grant;
    if (!grant.asset.ready) {
      if (onVerify == null) progress(next / task.hashes.length);
      final handle = await task.file.open();
      try {
        if (await handle.length() != task.size) throw ClientIssue.fileChanged;
        await handle.setPosition(next * task.chunkSize);
        for (var index = next; index < task.hashes.length; index++) {
          check();
          List<int> data = await handle.read(
            min(task.chunkSize, task.size - index * task.chunkSize),
          );
          if (sha256.convert(data).toString() != task.hashes[index]) {
            throw ClientIssue.fileChanged;
          }
          if (private) {
            data = MediaChunkResponse.fromBuffer(
              await core.invoke(
                'local/TransformMediaChunk',
                MediaChunkRequest(
                  key: task.key,
                  index: index,
                  plaintextSize: Int64(task.size),
                  data: data,
                ),
              ),
            ).data;
          }
          check();
          final receipt = media.UploadResponse.fromBuffer(
            await core.invoke(
              'media/UploadChunk',
              media.UploadChunkRequest(
                sessionToken: token,
                resourceId: id,
                index: Int64(index),
                data: data,
              ),
            ),
          );
          check();
          if (receipt.nextChunk.toInt() != index + 1 ||
              receipt.asset.resourceId != id) {
            throw ClientIssue.uploadIncomplete;
          }
          if (onVerify == null) progress((index + 1) / task.hashes.length);
        }
      } finally {
        await handle.close();
      }
      check();
      onVerify?.call();
      result = media.UploadResponse.fromBuffer(
        await core.invoke(
          'media/CompleteUpload',
          media.CompleteUploadRequest(
            sessionToken: token,
            resourceId: id,
            uploadId: grant.uploadId,
          ),
        ),
      );
    }
    check();
    final asset = result.asset;
    if (!asset.ready ||
        result.uploadId != grant.uploadId ||
        asset.fileId != id ||
        asset.mode != mode ||
        asset.fileSize.toInt() != wireSize ||
        (!private && asset.fileSha256 != task.sha)) {
      throw ClientIssue.uploadIncomplete;
    }
    progress(1);
    return task.uploaded = Attachment(
      resourceId: id,
      filename: task.filename,
      mime: task.mime,
      size: task.size,
      kind: task.kind,
      key: task.key,
      thumbnailUrl: asset.thumbnailUrl,
      durationMs: asset.duration.toInt(),
    );
  }

  final _targets = Expando<StoreChat>();
  media.DownloadRequest request(
    ConversationState conversation,
    msg.Entry entry,
    String resource,
  ) {
    final req = media.DownloadRequest(
      sessionToken: state().session.sessionToken,
      resourceId: resource,
      peerId: conversation.peerId,
      groupId: conversation.groupId,
      msgId: entry.msgId,
    );
    _targets[req] = StoreChat(
      peerId: conversation.peerId,
      groupId: conversation.groupId,
      joinedRevision: conversation.joinedRevision,
    );
    return req;
  }

  Future<void> _checkMessage(media.DownloadRequest req, msg.Entry entry) async {
    if (entry.revokedAtMs != Int64.ZERO ||
        entry.msgId <= Int64.ZERO ||
        (entry.content.hasMedia() &&
            entry.content.media.resourceId != req.resourceId)) {
      throw ClientIssue.chatClosed;
    }
    final native = core;
    final pages = native is PagedCore ? native.pages : null;
    if (pages != null) {
      final target = _targets[req];
      final owner = _owner;
      bool current() =>
          target != null &&
          owner == _owner &&
          req.sessionToken == state().session.sessionToken &&
          state().conversations.any(
            (c) =>
                c.peerId == target.peerId &&
                c.groupId == target.groupId &&
                c.joinedRevision == target.joinedRevision,
          );
      if (!current()) throw ClientIssue.chatClosed;
      final reply = await pages.read(
        owner.$2.toInt(),
        StoreRequest(
          operation: StoreOperation.STORE_MESSAGE,
          chat: target,
          messageId: req.msgId,
        ),
      );
      final row = reply.entries.firstOrNull;
      if (!current() ||
          row == null ||
          row.revokedAtMs != Int64.ZERO ||
          row.senderId != entry.senderId) {
        throw ClientIssue.chatClosed;
      }
      if (row.kind == msg.Kind.KIND_MULTI_BLOCK) {
        var from = Int64.ZERO;
        while (current()) {
          final chunk = await pages.read(
            owner.$2.toInt(),
            StoreRequest(
              operation: StoreOperation.STORE_BLOCKS,
              chat: target,
              messageId: req.msgId,
              afterId: from,
            ),
          );
          if (!current() || chunk.blocks.isEmpty) break;
          if (chunk.blocks.any(
            (b) =>
                b.content.hasMedia() &&
                b.content.media.resourceId == req.resourceId,
          )) {
            return;
          }
          from = chunk.blocks.last.blockId + Int64.ONE;
          if (from > chunk.lastBlockId) break;
        }
        throw ClientIssue.chatClosed;
      }
      if (row.content.hasMedia() &&
          row.content.media.resourceId == req.resourceId) {
        return;
      }
      if (row.content.hasEncrypted() &&
          row.content.encrypted.resourceIds.contains(req.resourceId)) {
        return;
      }
      throw ClientIssue.chatClosed;
    }
    // An open viewer can still hold the entry from a previous snapshot.
    for (final chat in state().conversations) {
      if (chat.groupId != req.groupId || chat.peerId != req.peerId) continue;
      for (final row in chat.messages.reversed) {
        if (row.msgId == req.msgId) {
          if (row.revokedAtMs != Int64.ZERO ||
              (row.content.hasMedia() &&
                  row.content.media.resourceId != req.resourceId)) {
            throw ClientIssue.chatClosed;
          }
          break;
        }
      }
      break;
    }
  }

  Future<Attachment> describe(
    ConversationState conversation,
    msg.Entry entry,
  ) async {
    final req = request(conversation, entry, entry.content.media.resourceId);
    await _checkMessage(req, entry);
    final local = await _local(req, entry.kind);
    await _checkMessage(req, entry);
    if (local != null) return local.attachment;
    final result = await _describe(req, entry.kind);
    await _checkMessage(req, entry);
    return result.attachment;
  }

  Future<({Attachment attachment, media.Asset asset})> _describe(
    media.DownloadRequest req,
    msg.Kind kind,
  ) async {
    final owner = _owner;
    final asset = media.AssetResponse.fromBuffer(
      await core.invoke('media/Get', req),
    ).asset;
    if (owner != _owner) throw ClientIssue.accountSwitched;
    if (!asset.ready ||
        asset.fileId != req.resourceId ||
        asset.fileSize <= Int64.ZERO ||
        asset.fileSize.toInt() > 100 * 1048576) {
      throw ClientIssue.invalidMetadata;
    }
    if (asset.mode != media.Mode.MODE_SERVER_ENCRYPTED) {
      throw ClientIssue.missingFileKey;
    }
    return (attachment: _attachment(asset, kind), asset: asset);
  }

  Attachment _attachment(media.Asset asset, msg.Kind kind) => Attachment(
    resourceId: asset.fileId,
    filename: asset.filename,
    mime: asset.fileContentType,
    size: asset.fileSize.toInt(),
    thumbnailUrl: asset.thumbnailUrl,
    durationMs: asset.duration.toInt(),
    kind: kind,
  );
  // A local hit is scoped to this account and a live message. A thumbnail
  // alone can restore the bubble, but never stands in for a full download.
  Future<({Attachment attachment, File? original})?> _local(
    media.DownloadRequest req,
    msg.Kind kind, {
    Attachment? expected,
  }) async {
    final storage = cache;
    final id = req.resourceId;
    if (!RegExp(r'^a_[a-f0-9]{32}$').hasMatch(id)) return null;
    final category = expected != null ? _category(expected) : _kind(kind);
    final kinds = [
      category,
      if (category == CacheKind.file && expected == null) ...[
        CacheKind.audio,
        CacheKind.video,
      ],
    ];
    final revisions = {
      for (final k in [...kinds, CacheKind.thumbnail]) k: storage.version(k),
    };
    final owner = _owner;
    try {
      var recorded = false;
      for (final k in kinds) {
        final data = await storage.readInfo(id, k);
        if (data == null) continue;
        recorded = true;
        final info = media.Asset.fromBuffer(data);
        final a = _attachment(info, kind);
        if (info.fileId != id ||
            a.size <= 0 ||
            a.size > 100 * 1048576 ||
            (expected != null && a.size != expected.size) ||
            _category(a) != k) {
          continue;
        }
        final file = await _cacheFile(a, owner);
        // Rendering a file card must not hash an entire video. Opening or
        // exporting it goes back through _local with an expected attachment.
        if (expected == null &&
            kind != msg.Kind.KIND_IMAGE &&
            await FileSystemEntity.type(file.path, followLinks: false) ==
                FileSystemEntityType.file &&
            await file.length() == a.size &&
            storage.canWrite(k, revisions[k]!)) {
          return (attachment: a, original: null);
        }
        if (await _matches(file, a.size, info.fileSha256) &&
            storage.canWrite(k, revisions[k]!)) {
          return (attachment: a, original: file);
        }
      }
      if (!recorded) {
        final file = await storage.legacy(id);
        if (file != null) {
          final size = await file.length();
          final a =
              expected ??
              Attachment(
                resourceId: id,
                kind: kind,
                filename: '$id${p.extension(file.path)}',
                mime: fileMime(file.path),
                size: size,
              );
          final k = _category(a);
          if (size > 0 &&
              size <= 100 * 1048576 &&
              size == a.size &&
              revisions.containsKey(k) &&
              (await _cacheFile(a, owner)).path == file.path) {
            final hash = (await sha256.bind(file.openRead()).single).toString();
            await a.remember(storage, k, revisions[k]!, digest: hash);
            if (storage.canWrite(k, revisions[k]!)) {
              return (attachment: a, original: file);
            }
          }
        }
      }
      if (expected == null &&
          (kind == msg.Kind.KIND_IMAGE || kind == msg.Kind.KIND_VIDEO)) {
        final data = await storage.readInfo(id, CacheKind.thumbnail);
        if (data != null) {
          final a = _attachment(media.Asset.fromBuffer(data), kind);
          if (a.resourceId == id &&
              a.thumbnailUrl.isNotEmpty &&
              a.size > 0 &&
              a.size <= 100 * 1048576 &&
              await storage.readThumbnail(a.thumbnailUrl) != null &&
              storage.canWrite(
                CacheKind.thumbnail,
                revisions[CacheKind.thumbnail]!,
              )) {
            return (attachment: a, original: null);
          }
        }
      }
    } on FileSystemException {
      // Fall back to the normal download for unreadable or damaged entries.
    } on InvalidProtocolBufferException {
      // Invalid local descriptor.
    }
    if (!identical(cache, storage) || !(active?.call() ?? true)) {
      throw ClientIssue.accountSwitched;
    }
    return null;
  }

  Future<({Attachment attachment, File? original})> loadChatAttachment(
    ConversationState conversation,
    msg.Entry entry, {
    required void Function(Attachment) onPreview,
    required void Function(double) progress,
    bool retry = false,
  }) async {
    final owner = _owner;
    final storage = cache;
    final revision = storage.version(CacheKind.image);
    final req = request(conversation, entry, entry.content.media.resourceId);
    await _checkMessage(req, entry);
    final local = await _local(req, entry.kind);
    await _checkMessage(req, entry);
    if (local != null && (local.original != null || !retry)) return local;
    final (attachment: a, :asset) = await _describe(req, entry.kind);
    await _checkMessage(req, entry);
    File? original;
    if (a.kind == msg.Kind.KIND_IMAGE) {
      final File file;
      try {
        file = await _cacheFile(a, owner);
      } on FileSystemException {
        if (owner != _owner) throw ClientIssue.accountSwitched;
        onPreview(a);
        rethrow;
      }
      if (await _matches(file, a.size, asset.fileSha256)) {
        await a.remember(
          storage,
          CacheKind.image,
          revision,
          digest: asset.fileSha256,
        );
        original = file;
      } else if (a.size < autoImageLimit &&
          storage.canWrite(CacheKind.image, revision)) {
        if (owner != _owner) throw ClientIssue.accountSwitched;
        onPreview(a);
        original = await _shared(
          req,
          () => _download(
            req,
            entry,
            a,
            progress,
            prepared: (asset: asset, file: file),
          ),
        );
      }
      if (owner != _owner) throw ClientIssue.accountSwitched;
    }
    await _checkMessage(req, entry);
    return (attachment: a, original: original);
  }

  String _extension(String filename) {
    final suffix = p.extension(filename).toLowerCase();
    return RegExp(r'^\.[a-z0-9]{1,8}$').hasMatch(suffix) ? suffix : '.bin';
  }

  Future<File> _cacheFile(Attachment a, _Owner owner) async {
    if (owner != _owner) throw ClientIssue.accountSwitched;
    return cache.original(a.resourceId, _extension(a.filename), _category(a));
  }

  CacheKind _category(Attachment a) => _kind(a.kind, a.mime);
  CacheKind _kind(msg.Kind kind, [String mime = '']) => switch (kind) {
    msg.Kind.KIND_IMAGE => CacheKind.image,
    msg.Kind.KIND_AUDIO => CacheKind.audio,
    msg.Kind.KIND_VIDEO => CacheKind.video,
    _ when mime.startsWith('audio/') => CacheKind.audio,
    _ when mime.startsWith('video/') => CacheKind.video,
    _ => CacheKind.file,
  };

  Future<bool> _matches(File file, int size, String digest) async {
    try {
      return await FileSystemEntity.type(file.path, followLinks: false) ==
              FileSystemEntityType.file &&
          await file.length() == size &&
          (await sha256.bind(file.openRead()).single).toString() == digest;
    } on FileSystemException {
      return false;
    }
  }

  Future<File> download(
    ConversationState conversation,
    msg.Entry entry,
    Attachment attachment, {
    void Function(double)? progress,
  }) async {
    final req = request(conversation, entry, attachment.resourceId);
    await _checkMessage(req, entry);
    // Private plaintext is temporary and never reused between views.
    if (attachment.key != null) {
      return _download(req, entry, attachment, progress);
    }
    final result = await _shared(
      req,
      () => _download(req, entry, attachment, progress),
    );
    await _checkMessage(req, entry);
    return result;
  }

  Future<File> _shared(
    media.DownloadRequest req,
    Future<File> Function() start,
  ) {
    final id = (_owner, req.peerId, req.groupId, req.msgId, req.resourceId);
    return _downloads.putIfAbsent(
      id,
      () => start().whenComplete(() {
        _downloads.remove(id);
      }),
    );
  }

  Future<File> _download(
    media.DownloadRequest req,
    msg.Entry entry,
    Attachment a,
    void Function(double)? progress, {
    ({media.Asset asset, File file})? prepared,
  }) async {
    final owner = _owner;
    final storage = cache;
    final category = _category(a);
    final revision = storage.version(category);
    void checkOwner() {
      if (_owner != owner) throw ClientIssue.accountSwitched;
      if (a.key == null && !storage.canWrite(category, revision)) {
        throw ClientIssue.downloadIncomplete;
      }
    }

    if (prepared == null && a.key == null) {
      final local = await _local(req, a.kind, expected: a);
      checkOwner();
      await _checkMessage(req, entry);
      if (local?.original != null) return local!.original!;
    }
    final asset =
        prepared?.asset ??
        media.AssetResponse.fromBuffer(
          await core.invoke('media/Get', req),
        ).asset;
    const plainChunk = chunkSize - 16;
    final chunks = (a.size + plainChunk - 1) ~/ plainChunk;
    final expected = a.size + (a.key != null ? chunks * 16 : 0);
    checkOwner();
    await _checkMessage(req, entry);
    if (!asset.ready ||
        !RegExp(r'^a_[a-f0-9]{32}$').hasMatch(a.resourceId) ||
        asset.fileId != a.resourceId ||
        asset.fileSize.toInt() != expected ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(asset.fileSha256) ||
        asset.chunkSize.toInt() != (a.key != null ? chunkSize : plainChunk) ||
        (a.key != null) != (asset.mode == media.Mode.MODE_CLIENT_ENCRYPTED)) {
      throw ClientIssue.invalidMetadata;
    }
    final File file;
    if (a.key == null) {
      file = prepared?.file ?? await _cacheFile(a, owner);
      if (prepared == null && await _matches(file, a.size, asset.fileSha256)) {
        await a.remember(storage, category, revision, digest: asset.fileSha256);
        checkOwner();
        return file;
      }
      if (storage.desktop case final d?) {
        final chat = _targets[req];
        if (chat == null) throw ClientIssue.chatClosed;
        final saved = await d.publish(
          file,
          category.name,
          a.size,
          asset.fileSha256,
          Stream.fromIterable(
            Iterable.generate(
              chunks,
              (i) => media.DownloadChunkRequest(
                sessionToken: req.sessionToken,
                resource: req,
                index: Int64(i),
              ).writeToBuffer(),
            ),
          ),
          checkOwner,
          chat: chat,
          message: req.msgId,
          progress: progress,
        );
        checkOwner();
        await _checkMessage(req, entry);
        await a.remember(storage, category, revision, digest: asset.fileSha256);
        return saved;
      }
      await file.parent.create(recursive: true);
    } else {
      final folder = await Directory.systemTemp.createTemp(
        'airim-private-media-',
      );
      final name =
          '${a.resourceId}-private-${newMessageId()}${_extension(a.filename)}';
      file = File(p.join(folder.path, name));
    }
    final digest = _FileDigest();
    final hasher = sha256.startChunkedConversion(digest);
    final pending = File('${file.path}.${newMessageId()}.part');
    final handle = await pending.open(mode: FileMode.write);
    try {
      try {
        for (var index = 0; index < chunks; index++) {
          checkOwner();
          var data = media.ChunkResponse.fromBuffer(
            await core.invoke(
              'media/DownloadChunk',
              media.DownloadChunkRequest(
                sessionToken: req.sessionToken,
                resource: req,
                index: Int64(index),
              ),
            ),
          ).data;
          final bytes = min(
            asset.chunkSize.toInt(),
            expected - index * asset.chunkSize.toInt(),
          );
          if (data.length != bytes) throw ClientIssue.downloadIncomplete;
          hasher.add(data);
          if (a.key != null) {
            data = MediaChunkResponse.fromBuffer(
              await core.invoke(
                'local/TransformMediaChunk',
                MediaChunkRequest(
                  key: a.key,
                  index: index,
                  plaintextSize: Int64(a.size),
                  data: data,
                  decrypt: true,
                ),
              ),
            ).data;
          }
          await handle.writeFrom(data);
          progress?.call(min((index + 1) * plainChunk, a.size) / a.size);
        }
        hasher.close();
        if (digest.value.toString() != asset.fileSha256) {
          throw ClientIssue.downloadIncomplete;
        }
        await handle.flush();
      } finally {
        await handle.close();
      }
      checkOwner();
      await _checkMessage(req, entry);
      if (a.key != null) return await pending.rename(file.path);
      final saved = await storage.publish(pending, file, category, revision);
      await a.remember(storage, category, revision, digest: asset.fileSha256);
      checkOwner();
      return saved;
    } catch (_) {
      if (await pending.exists()) await pending.delete();
      if (a.key != null && await file.parent.exists()) {
        await file.parent.delete();
      }
      rethrow;
    }
  }
}
