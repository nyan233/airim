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
import 'native_core.dart';

String newMessageId() => List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
String fileSize(int bytes) => bytes < 1024
    ? '$bytes B'
    : bytes < 1048576
    ? '${(bytes / 1024).toStringAsFixed(1)} KB'
    : '${(bytes / 1048576).toStringAsFixed(1)} MB';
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
  final int size;
  final msg.Kind kind;
  final MediaKey? key;
  Attachment({
    required this.resourceId,
    required this.filename,
    required this.mime,
    required this.size,
    required this.kind,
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

class UploadTask {
  final String id = newMessageId();
  final File file;
  final int size, chunkSize;
  final String filename, mime;
  final msg.Kind kind;
  final MediaKey? key;
  final List<String> hashes;
  Attachment? uploaded;
  bool cancelled = false;
  UploadTask(
    this.file,
    this.size,
    this.chunkSize,
    this.filename,
    this.mime,
    this.kind,
    this.key,
    this.hashes,
  );
}

class MediaTransfers {
  final ClientCore core;
  final RuntimeState Function() state;
  final Future<Directory> Function() directory;
  final Map<String, Future<File>> _downloads = {};
  MediaTransfers(this.core, this.state, this.directory);
  static const chunkSize = 192 * 1024;
  Future<UploadTask> prepare(
    String path, {
    required bool encrypted,
    bool asFile = false,
  }) async {
    final file = File(path), size = await File(path).length();
    final chunk = encrypted ? chunkSize - 16 : chunkSize;
    final wireSize =
        size + (encrypted ? ((size + chunk - 1) ~/ chunk) * 16 : 0);
    if (size <= 0 || wireSize > 100 * 1048576) {
      throw ClientIssue.fileSizeLimit;
    }
    final key = encrypted
        ? MediaKey.fromBuffer(
            await core.invoke(
              'local/GenerateMediaKey',
              GenerateMediaKeyRequest(),
            ),
          )
        : null;
    final hashes = <String>[];
    final handle = await file.open();
    try {
      for (var offset = 0; offset < size; offset += chunk) {
        final data = await handle.read(min(chunk, size - offset));
        if (data.length != min(chunk, size - offset)) {
          throw ClientIssue.incompleteRead;
        }
        hashes.add(sha256.convert(data).toString());
      }
    } finally {
      await handle.close();
    }
    final mime = fileMime(path);
    return UploadTask(
      file,
      size,
      chunk,
      p.basename(path),
      mime,
      asFile ? msg.Kind.KIND_FILE : mediaKind(mime),
      key,
      hashes,
    );
  }

  Future<Attachment> upload(
    UploadTask task,
    void Function(double) progress,
  ) async {
    if (task.uploaded != null) return task.uploaded!;
    task.cancelled = false;
    final wireSize =
        task.size + (task.key != null ? task.hashes.length * 16 : 0);
    var response = media.UploadResponse.fromBuffer(
      await core.invoke(
        'media/BeginUpload',
        media.BeginUploadRequest(
          requestId: task.id,
          size: Int64(wireSize),
          mediaType: task.key != null ? 'application/octet-stream' : task.mime,
          filename: task.key != null ? '' : task.filename,
          mode: task.key != null
              ? media.Mode.MODE_CLIENT_ENCRYPTED
              : media.Mode.MODE_SERVER_ENCRYPTED,
        ),
      ),
    );
    final id = response.asset.resourceId;
    final handle = await task.file.open();
    try {
      if (await handle.length() != task.size) throw ClientIssue.fileChanged;
      for (
        var index = response.nextChunk.toInt();
        index < task.hashes.length && !response.asset.ready;
        index++
      ) {
        if (task.cancelled) throw ClientIssue.uploadCancelled;
        await handle.setPosition(index * task.chunkSize);
        List<int> data = await handle.read(
          min(task.chunkSize, task.size - index * task.chunkSize),
        );
        if (sha256.convert(data).toString() != task.hashes[index]) {
          throw ClientIssue.fileChanged;
        }
        if (task.key != null) {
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
        response = media.UploadResponse.fromBuffer(
          await core.invoke(
            'media/UploadChunk',
            media.UploadChunkRequest(
              resourceId: id,
              index: Int64(index),
              data: data,
            ),
          ),
        );
        progress((index + 1) / task.hashes.length);
      }
      if (task.cancelled) throw ClientIssue.uploadCancelled;
      response = media.UploadResponse.fromBuffer(
        await core.invoke(
          'media/CompleteUpload',
          media.CompleteUploadRequest(resourceId: id),
        ),
      );
      if (!response.asset.ready) throw ClientIssue.uploadIncomplete;
      return task.uploaded = Attachment(
        resourceId: id,
        filename: task.filename,
        mime: task.mime,
        size: task.size,
        kind: task.kind,
        key: task.key,
      );
    } finally {
      await handle.close();
    }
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
    final asset = media.AssetResponse.fromBuffer(
      await core.invoke(
        'media/Get',
        request(conversation, entry, entry.content.media.resourceId),
      ),
    ).asset;
    if (asset.mode != media.Mode.MODE_SERVER_ENCRYPTED) {
      throw ClientIssue.missingFileKey;
    }
    return Attachment(
      resourceId: asset.resourceId,
      filename: asset.filename,
      mime: asset.mediaType,
      size: asset.size.toInt(),
      kind: entry.kind,
    );
  }

  Future<File> download(
    ConversationState conversation,
    msg.Entry entry,
    Attachment attachment, {
    void Function(double)? progress,
  }) {
    final id =
        '${state().session.profile.id}/${state().session.deviceId}/${conversation.peerId}/${conversation.groupId}/${entry.msgId}/${attachment.resourceId}';
    // Private plaintext is temporary and never reused between views.
    if (attachment.key != null) {
      return _download(conversation, entry, attachment, progress);
    }
    return _downloads.putIfAbsent(
      id,
      () =>
          _download(conversation, entry, attachment, progress).whenComplete(() {
            _downloads.remove(id);
          }),
    );
  }

  Future<File> _download(
    ConversationState conversation,
    msg.Entry entry,
    Attachment a,
    void Function(double)? progress,
  ) async {
    final snapshot = state();
    final req = request(conversation, entry, a.resourceId);
    final asset = media.AssetResponse.fromBuffer(
      await core.invoke('media/Get', req),
    ).asset;
    final chunks =
        (a.size + (a.key != null ? chunkSize - 16 : chunkSize) - 1) ~/
        (a.key != null ? chunkSize - 16 : chunkSize);
    final expected = a.size + (a.key != null ? chunks * 16 : 0);
    if (!asset.ready ||
        asset.size.toInt() != expected ||
        asset.chunkSize.toInt() != chunkSize ||
        (a.key != null) != (asset.mode == media.Mode.MODE_CLIENT_ENCRYPTED)) {
      throw ClientIssue.invalidMetadata;
    }
    final base = await directory();
    final scope = sha256
        .convert(
          utf8.encode(
            '${snapshot.gatewayEndpoint}/${snapshot.session.profile.id}/${snapshot.session.deviceId}',
          ),
        )
        .toString();
    final folder = a.key != null
        ? await Directory.systemTemp.createTemp('airim-private-media-')
        : Directory(p.join(base.path, 'media-cache', scope));
    await folder.create(recursive: true);
    final suffix = p.extension(a.filename).toLowerCase();
    final ext = RegExp(r'^\.[a-z0-9]{1,8}$').hasMatch(suffix) ? suffix : '.bin';
    final file = File(
      p.join(
        folder.path,
        '${a.resourceId}${a.key != null ? '-private-${newMessageId()}' : ''}$ext',
      ),
    );
    if (a.key == null && await file.exists() && await file.length() == a.size) {
      return file;
    }
    final handle = await file.open(mode: FileMode.write);
    try {
      for (var index = 0; index < chunks; index++) {
        if (state().session.profile.id != snapshot.session.profile.id ||
            state().session.deviceId != snapshot.session.deviceId) {
          throw ClientIssue.accountSwitched;
        }
        var data = media.ChunkResponse.fromBuffer(
          await core.invoke(
            'media/DownloadChunk',
            media.DownloadChunkRequest(resource: req, index: Int64(index)),
          ),
        ).data;
        final bytes = min(chunkSize, expected - index * chunkSize);
        if (data.length != bytes) throw ClientIssue.downloadIncomplete;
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
        progress?.call((index + 1) / chunks);
      }
      await handle.flush();
      return file;
    } catch (_) {
      // Invalidate partial downloads; they must never appear to be complete.
      await handle.truncate(0);
      rethrow;
    } finally {
      await handle.close();
    }
  }
}
