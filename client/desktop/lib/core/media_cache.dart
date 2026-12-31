import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../storage/avatar_store.dart';
import 'client_issue.dart';
import 'desktop_cache.dart';
import '../generated/client/desktop_ipc.pb.dart';
import 'image_repository.dart';

enum CacheKind { image, thumbnail, audio, video, file, avatar }

typedef CacheUsage = ({int count, int bytes});

/// A cache handle stays bound to one device even while the user is confirming
/// deletion. Never accept a path or filename from the settings UI.
class MediaCache extends ChangeNotifier {
  final Future<Directory> Function() _support;
  final bool Function() _current;
  final String scope;
  final DesktopCache? desktop;
  late final ImageRepository? images;
  int avatarDiskBytes = 0;
  MediaCache(
    this._support,
    this.scope,
    this._current, {
    this.desktop,
    String? avatarGateway,
    String objectOrigin = '',
  }) {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(scope)) {
      throw ClientIssue.invalidMetadata;
    }
    images = avatarGateway == null
        ? null
        : ImageRepository(
            desktop == null
                ? AvatarStore(_directory)
                : DesktopAvatars(desktop!),
            avatarGateway,
            objectOrigin: objectOrigin,
          );
  }

  static final _original = RegExp(
    r'^a_[a-f0-9]{32}\.(?:(image|audio|video|file)\.)?([a-z0-9]{1,8})$',
  );
  static final _preview = RegExp(r'^thumb-[a-f0-9]{64}\.jpg$');
  static final _info = RegExp(
    r'^info-a_[a-f0-9]{32}\.(image|audio|video|file|thumbnail)\.pb$',
  );
  static const maxThumbnailBytes = 1024 * 1024;

  final _versions = <CacheKind, int>{};
  final _renaming = <Future<File>>{};
  int version(CacheKind kind) => _versions[kind] ?? 0;
  Set<CacheKind> cleared = {};
  bool _clearing = false;

  void _check() {
    if (!_current()) throw ClientIssue.accountSwitched;
  }

  Future<Directory> _directory() async {
    final root = p.join((await _support()).path, 'media-cache');
    final path = p.join(root, scope);
    for (final item in [root, path]) {
      final type = await FileSystemEntity.type(item, followLinks: false);
      if (type != FileSystemEntityType.notFound &&
          type != FileSystemEntityType.directory) {
        throw FileSystemException('Invalid cache directory', item);
      }
    }
    _check();
    return Directory(path);
  }

  Future<File> original(String id, String ext, CacheKind kind) async {
    if (!RegExp(r'^\.[a-z0-9]{1,8}$').hasMatch(ext) ||
        !RegExp(r'^a_[a-f0-9]{32}$').hasMatch(id) ||
        kind == CacheKind.thumbnail ||
        kind == CacheKind.avatar) {
      throw ClientIssue.invalidMetadata;
    }
    if (desktop case final d?) {
      _check();
      return (await d.probe('$id.${kind.name}$ext', kind.name))!;
    }
    final dir = await _directory();
    // Existing downloads have no kind suffix. Reuse them without a copy.
    final legacy = File(p.join(dir.path, '$id$ext'));
    if (await FileSystemEntity.type(legacy.path, followLinks: false) ==
        FileSystemEntityType.file) {
      return legacy;
    }
    return File(p.join(dir.path, '$id.${kind.name}$ext'));
  }

  CacheKind? _classify(String name) {
    if (_preview.hasMatch(name)) return CacheKind.thumbnail;
    final match = _original.firstMatch(name);
    if (match == null) return null;
    if (match[1] != null) return CacheKind.values.byName(match[1]!);
    return switch (match[2]) {
      'jpg' ||
      'jpeg' ||
      'png' ||
      'gif' ||
      'webp' ||
      'bmp' ||
      'avif' ||
      'heic' ||
      'heif' => CacheKind.image,
      'mp4' || 'mov' || 'mkv' || 'webm' || 'm4v' || 'avi' => CacheKind.video,
      'mp3' ||
      'm4a' ||
      'aac' ||
      'wav' ||
      'ogg' ||
      'opus' ||
      'flac' ||
      'amr' => CacheKind.audio,
      _ => CacheKind.file,
    };
  }

  Stream<(File, CacheKind)> _entries({bool includeInfo = false}) async* {
    final dir = await _directory();
    if (!await dir.exists()) return;
    await for (final entry in dir.list(followLinks: false)) {
      if (entry is! File) continue;
      final name = p.basename(entry.path);
      final kind = _classify(name);
      if (kind != null) {
        yield (entry, kind);
      } else if (includeInfo) {
        final meta = _info.firstMatch(name);
        if (meta != null) yield (entry, CacheKind.values.byName(meta[1]!));
      }
    }
  }

  Future<Map<CacheKind, CacheUsage>> usage() async {
    _check();
    final result = {for (final k in CacheKind.values) k: (count: 0, bytes: 0)};
    if (images case final repo?) {
      result[CacheKind.avatar] = await repo.usage();
      avatarDiskBytes = await repo.store.diskBytes();
    }
    if (desktop case final d?) {
      final r = await d.ask(
        DesktopMedia_Action.USAGE,
        CacheKind.values
            .where((k) => k != CacheKind.avatar)
            .map((k) => MediaFile(kind: k.name)),
      );
      for (final f in r.files) {
        result[CacheKind.values.byName(f.kind)] = (
          count: f.count.toInt(),
          bytes: f.size.toInt(),
        );
      }
      _check();
      return result;
    }
    await for (final (file, kind) in _entries()) {
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file) continue;
      final old = result[kind]!;
      result[kind] = (count: old.count + 1, bytes: old.bytes + stat.size);
    }
    _check();
    return result;
  }

  /// Invalidate pending downloads before scanning. A late completion cannot
  /// recreate a copy that the user has just removed.
  Future<int> clear(
    Set<CacheKind> selection, {
    void Function(File, CacheKind)? onRemoved,
  }) async {
    _check();
    if (_clearing || selection.isEmpty) return 0;
    _clearing = true;
    cleared = Set.unmodifiable(selection);
    for (final kind in cleared) {
      _versions[kind] = version(kind) + 1;
    }
    notifyListeners();
    var failed = 0;
    try {
      if (cleared.contains(CacheKind.avatar)) {
        try {
          await images?.clear();
        } on FileSystemException {
          failed++;
        }
        _check();
        if (cleared.length == 1) return failed;
      }
      if (desktop case final d?) {
        final r = await d.ask(
          DesktopMedia_Action.CLEAR,
          cleared
              .where((k) => k != CacheKind.avatar)
              .map((k) => MediaFile(kind: k.name)),
        );
        return failed + r.files.fold<int>(0, (n, f) => n + f.count.toInt());
      }
      // A rename already submitted to the OS can finish after invalidation.
      // Wait for just those operations, never for network transfers.
      for (final write in _renaming.toList()) {
        try {
          await write;
        } on FileSystemException {
          // The writer handles failure and disposes its .part file.
        }
      }
      await for (final (file, kind) in _entries(includeInfo: true)) {
        if (!cleared.contains(kind)) continue;
        _check();
        try {
          await file.delete();
          if (!_info.hasMatch(p.basename(file.path))) {
            onRemoved?.call(file, kind);
          }
        } on FileSystemException {
          if (await file.exists()) failed++;
        }
      }
      return failed;
    } finally {
      _clearing = false;
    }
  }

  bool canWrite(CacheKind kind, int revision) =>
      _current() &&
      version(kind) == revision &&
      !(_clearing && cleared.contains(kind));

  Future<File> publish(
    File part,
    File target,
    CacheKind kind,
    int revision,
  ) async {
    if (!canWrite(kind, revision)) throw ClientIssue.downloadIncomplete;
    final write = part.rename(target.path);
    _renaming.add(write);
    try {
      return await write;
    } finally {
      _renaming.remove(write);
    }
  }

  static String thumbnailName(String url) =>
      'thumb-${sha256.convert(utf8.encode(url))}.jpg';

  // Older versions saved the verified bytes but no filename or checksum.
  // Index old names at most once per account, not once per visible row.
  Future<Map<String, File>>? _legacy;
  Future<Map<String, File>> _indexLegacy() async {
    final files = <String, File>{};
    await for (final (file, kind) in _entries()) {
      if (kind == CacheKind.thumbnail) continue;
      files[p.basename(file.path).split('.').first] = file;
    }
    return files;
  }

  Future<File?> legacy(String id) async {
    if (desktop case final d?) return d.probe(id, "file");
    final files = await (_legacy ??= _indexLegacy());
    _check();
    final file = files[id];
    if (file == null ||
        await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.file) {
      return null;
    }
    return file;
  }

  Future<File> _infoFile(String id, CacheKind kind) async {
    final name = 'info-$id.${kind.name}.pb';
    if (!_info.hasMatch(name)) throw ClientIssue.invalidMetadata;
    if (desktop case final d?) return (await d.probe(name, kind.name))!;
    return File(p.join((await _directory()).path, name));
  }

  Future<Uint8List?> readInfo(String id, CacheKind kind) async {
    final file = await _infoFile(id, kind);
    final type = await FileSystemEntity.type(file.path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return null;
    if (type != FileSystemEntityType.file || await file.length() > 16384) {
      throw FileSystemException('Invalid cache metadata', file.path);
    }
    return file.readAsBytes();
  }

  Future<void> saveInfo(
    String id,
    CacheKind kind,
    Uint8List bytes,
    int revision,
  ) async {
    if (!canWrite(kind, revision)) return;
    final file = await _infoFile(id, kind);
    await _save(file, bytes, kind, revision);
  }

  Future<File> _thumbnail(String url) async {
    if (desktop case final d?) {
      return (await d.probe(thumbnailName(url), "thumbnail"))!;
    }
    return File(p.join((await _directory()).path, thumbnailName(url)));
  }

  Future<Uint8List?> readThumbnail(String url) async {
    final file = await _thumbnail(url);
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await file.length() > maxThumbnailBytes) {
      return null;
    }
    return file.readAsBytes();
  }

  Future<void> saveThumbnail(String url, Uint8List data, int revision) async {
    if (data.isEmpty ||
        data.length > maxThumbnailBytes ||
        !canWrite(CacheKind.thumbnail, revision)) {
      return;
    }
    final file = await _thumbnail(url);
    await _save(file, data, CacheKind.thumbnail, revision);
  }

  Future<void> _save(
    File file,
    Uint8List data,
    CacheKind kind,
    int revision,
  ) async {
    if (desktop case final d?) {
      if (canWrite(kind, revision)) {
        await d.ask(DesktopMedia_Action.PUT, [
          MediaFile(kind: kind.name, key: p.basename(file.path)),
        ], data: data);
      }
      return;
    }
    await file.parent.create(recursive: true);
    final part = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.part',
    );
    try {
      await part.writeAsBytes(data);
      if (canWrite(kind, revision)) {
        await publish(part, file, kind, revision);
      }
    } finally {
      if (await part.exists()) await part.delete();
    }
  }
}
