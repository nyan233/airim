import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:path/path.dart' as p;

import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/media/api.pb.dart' as media;
import '../generated/message/api.pb.dart' as msg;
import 'client_issue.dart';
import 'media_cache.dart';
import 'native_core.dart';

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

class MediaTransfers {
  final ClientCore core;
  final RuntimeState Function() state;
  final Future<Directory> Function() directory;
  final Map<(_Owner, Int64, String, Int64, String), Future<File>> _downloads =
      {};
  final bool Function()? active;
  MediaTransfers(this.core, this.state, this.directory, {this.active});
  static const chunkSize = 192 * 1024;
  static const autoImageLimit = 5 * 1024 * 1024;
  _Owner get _owner {
    final s = state();
    return (s.gatewayEndpoint, s.session.profile.id, s.session.deviceId);
  }

  _Owner? _cacheOwner;
  MediaCache? _cache;
  MediaCache get cache {
    final owner = _owner;
    if (_cacheOwner != owner) {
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
  }) async {
    final owner = _owner;
    if (cover && encrypted) throw ClientIssue.invalidMedia;
    final file = File(path), size = await File(path).length();
    const chunk = chunkSize - 16;
    final wireSize =
        size + (encrypted ? ((size + chunk - 1) ~/ chunk) * 16 : 0);
    if (size <= 0 || wireSize > 100 * 1048576) {
      throw ClientIssue.fileSizeLimit;
    }
    if (cover && size > 5 * 1048576) throw ClientIssue.coverSizeLimit;
    final key = encrypted
        ? MediaKey.fromBuffer(
            await core.invoke(
              'local/GenerateMediaKey',
              GenerateMediaKeyRequest(),
            ),
          )
        : null;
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
      digest.value.toString(),
      cover ? 'cover' : 'file',
      owner,
    );
  }

  Future<Attachment> upload(
    UploadTask task,
    void Function(double) progress, {
    String coverId = '',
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
      progress(next / task.hashes.length);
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
          progress((index + 1) / task.hashes.length);
        }
      } finally {
        await handle.close();
      }
      check();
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

  media.DownloadRequest request(
    ConversationState conversation,
    msg.Entry entry,
    String resource,
  ) => media.DownloadRequest(
    sessionToken: state().session.sessionToken,
    resourceId: resource,
    peerId: conversation.peerId,
    groupId: conversation.groupId,
    msgId: entry.msgId,
  );
  Future<Attachment> describe(
    ConversationState conversation,
    msg.Entry entry,
  ) async {
    final req = request(conversation, entry, entry.content.media.resourceId);
    return (await _describe(req, entry.kind)).attachment;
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
    final a = Attachment(
      resourceId: asset.fileId,
      filename: asset.filename,
      mime: asset.fileContentType,
      size: asset.fileSize.toInt(),
      thumbnailUrl: asset.thumbnailUrl,
      durationMs: asset.duration.toInt(),
      kind: kind,
    );
    return (attachment: a, asset: asset);
  }

  // Resolve an ordinary chat attachment with one fresh, message-scoped grant.
  // A cache hit skips both the thumbnail request and the download indicator.
  Future<({Attachment attachment, File? original})> loadChatAttachment(
    ConversationState conversation,
    msg.Entry entry, {
    required void Function(Attachment) onPreview,
    required void Function(double) progress,
  }) async {
    final owner = _owner;
    final storage = cache;
    final revision = storage.version(CacheKind.image);
    final req = request(conversation, entry, entry.content.media.resourceId);
    final (attachment: a, :asset) = await _describe(req, entry.kind);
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
        original = file;
      } else if (a.size < autoImageLimit &&
          storage.canWrite(CacheKind.image, revision)) {
        if (owner != _owner) throw ClientIssue.accountSwitched;
        onPreview(a);
        original = await _shared(
          req,
          () =>
              _download(req, a, progress, prepared: (asset: asset, file: file)),
        );
      }
      if (owner != _owner) throw ClientIssue.accountSwitched;
    }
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

  CacheKind _category(Attachment a) => switch (a.kind) {
    msg.Kind.KIND_IMAGE => CacheKind.image,
    msg.Kind.KIND_AUDIO => CacheKind.audio,
    msg.Kind.KIND_VIDEO => CacheKind.video,
    _ when a.mime.startsWith('audio/') => CacheKind.audio,
    _ when a.mime.startsWith('video/') => CacheKind.video,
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
  }) {
    final req = request(conversation, entry, attachment.resourceId);
    // Private plaintext is temporary and never reused between views.
    if (attachment.key != null) {
      return _download(req, attachment, progress);
    }
    return _shared(req, () => _download(req, attachment, progress));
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

    final asset =
        prepared?.asset ??
        media.AssetResponse.fromBuffer(
          await core.invoke('media/Get', req),
        ).asset;
    const plainChunk = chunkSize - 16;
    final chunks = (a.size + plainChunk - 1) ~/ plainChunk;
    final expected = a.size + (a.key != null ? chunks * 16 : 0);
    checkOwner();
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
        checkOwner();
        return file;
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
      if (a.key != null) return await pending.rename(file.path);
      final saved = await storage.publish(pending, file, category, revision);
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
