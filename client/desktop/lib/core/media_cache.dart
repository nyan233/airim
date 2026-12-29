import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'client_issue.dart';

enum CacheKind { image, thumbnail, audio, video, file }

typedef CacheUsage = ({int count, int bytes});

/// A cache handle stays bound to one device even while the user is confirming
/// deletion. Never accept a path or filename from the settings UI.
class MediaCache extends ChangeNotifier {
  final Future<Directory> Function() _support;
  final bool Function() _current;
  final String scope;
  MediaCache(this._support, this.scope, this._current) {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(scope)) {
      throw ClientIssue.invalidMetadata;
    }
  }

  static final _original = RegExp(
    r'^a_[a-f0-9]{32}\.(?:(image|audio|video|file)\.)?([a-z0-9]{1,8})$',
  );
  static final _preview = RegExp(r'^thumb-[a-f0-9]{64}\.jpg$');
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
    final dir = await _directory();
    if (!RegExp(r'^\.[a-z0-9]{1,8}$').hasMatch(ext) ||
        !RegExp(r'^a_[a-f0-9]{32}$').hasMatch(id) ||
        kind == CacheKind.thumbnail) {
      throw ClientIssue.invalidMetadata;
    }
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

  Stream<(File, CacheKind)> _entries() async* {
    final dir = await _directory();
    if (!await dir.exists()) return;
    await for (final entry in dir.list(followLinks: false)) {
      if (entry is! File) continue;
      final kind = _classify(p.basename(entry.path));
      if (kind != null) yield (entry, kind);
    }
  }

  Future<Map<CacheKind, CacheUsage>> usage() async {
    final result = {for (final k in CacheKind.values) k: (count: 0, bytes: 0)};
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
      // A rename already submitted to the OS can finish after invalidation.
      // Wait for just those operations, never for network transfers.
      for (final write in _renaming.toList()) {
        try {
          await write;
        } on FileSystemException {
          // The writer handles failure and disposes its .part file.
        }
      }
      await for (final (file, kind) in _entries()) {
        if (!cleared.contains(kind)) continue;
        _check();
        try {
          await file.delete();
          onRemoved?.call(file, kind);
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

  Future<File> _thumbnail(String url) async =>
      File(p.join((await _directory()).path, thumbnailName(url)));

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
    await file.parent.create(recursive: true);
    final part = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.part',
    );
    try {
      await part.writeAsBytes(data);
      if (canWrite(CacheKind.thumbnail, revision)) {
        await publish(part, file, CacheKind.thumbnail, revision);
      }
    } finally {
      if (await part.exists()) await part.delete();
    }
  }
}
