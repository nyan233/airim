import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:path/path.dart' as p;
import '../generated/client/desktop_ipc.pb.dart';
import '../generated/client/storage.pb.dart';
import '../storage/avatar_store.dart';
import 'desktop_core.dart';

/// The UI receives immutable references, never a writable database or paths
/// chosen by callers. Read slots are independent of image decode slots.
class DesktopCache {
  DesktopCache(this.host, this.scope);
  final DesktopCore host;
  final String scope;
  final _slots = List.filled(4, Future<void>.value());
  var _slot = 0;
  Future<DesktopMedia> ask(
    DesktopMedia_Action action,
    Iterable<MediaFile> files, {
    List<int>? data,
    StoreChat? chat,
    Int64? message,
    int offset = 0,
  }) => host.media(
    DesktopMedia(
      action: action,
      scope: scope,
      files: files,
      data: data,
      chat: chat,
      messageId: message,
      offset: Int64(offset),
    ),
  );

  File path(MediaFile f) {
    final name = f.relativePath;
    if (name.isEmpty ||
        name.startsWith('.') ||
        !RegExp(r'^[a-z0-9_.-]+$').hasMatch(name)) {
      throw const FileSystemException('Invalid desktop media reference');
    }
    return File(p.join(host.mediaRoot, scope, name));
  }

  Future<File?> probe(String key, String kind) async {
    final r = await ask(DesktopMedia_Action.PROBE, [
      MediaFile(key: key, kind: kind),
    ]);
    return r.files.isEmpty ? null : path(r.files.single);
  }

  Future<Uint8List> read(MediaFile f) async {
    final slot = _slot++ % _slots.length;
    final before = _slots[slot];
    final done = Completer<void>();
    _slots[slot] = done.future;
    try {
      await before;
      if (f.expires.toInt() <= DateTime.now().millisecondsSinceEpoch ||
          f.size <= Int64.ZERO ||
          f.size.toInt() > AvatarStore.maxBytes) {
        throw const FileSystemException('Stale desktop avatar');
      }
      final file = path(f);
      if (await FileSystemEntity.type(file.path, followLinks: false) !=
              FileSystemEntityType.file ||
          await file.length() != f.size.toInt()) {
        throw const FileSystemException('Missing desktop avatar');
      }
      final bytes = await file.readAsBytes();
      if (bytes.length != f.size.toInt() ||
          sha256.convert(bytes).toString() != f.digest) {
        throw const FileSystemException('Damaged desktop avatar');
      }
      return bytes;
    } finally {
      done.complete();
      unawaited(
        ask(DesktopMedia_Action.RELEASE, [
          f,
        ]).then<void>((_) {}).catchError((Object _) {}),
      );
    }
  }

  /// For ordinary downloads each item is a typed chunk request. The Core
  /// fetches and writes the chunk and replies with only the resulting offset.
  /// A user-selected upload is streamed in bounded blocks from the UI.
  Future<File> publish(
    File target,
    String kind,
    int size,
    String digest,
    Stream<List<int>> chunks,
    void Function() check, {
    StoreChat? chat,
    Int64? message,
    void Function(double)? progress,
  }) async {
    var file = MediaFile(
      key: p.basename(target.path),
      kind: kind,
      size: Int64(size),
      digest: digest,
    );
    var offset = 0;
    try {
      await for (final chunk in chunks) {
        check();
        final response = await ask(
          DesktopMedia_Action.APPEND,
          [file],
          data: chunk,
          chat: chat,
          message: message,
          offset: offset,
        );
        file = response.files.single;
        offset = response.offset.toInt();
        progress?.call(offset / size);
      }
      check();
      final r = await ask(
        DesktopMedia_Action.PUBLISH,
        [file],
        chat: chat,
        message: message,
      );
      return path(r.files.single);
    } catch (_) {
      if (file.lease.isNotEmpty) {
        try {
          await ask(DesktopMedia_Action.ABORT, [file]);
        } catch (_) {
          /* reset on detach */
        }
      }
      rethrow;
    }
  }
}

class DesktopAvatars implements AvatarStore {
  DesktopAvatars(this.cache);
  final DesktopCache cache;
  final _pending = <String, Completer<(Uint8List, int)?>>{};
  int _revision = 0;
  int _bytes = 0;
  bool _closed = false;
  MediaFile _item([String? key]) => MediaFile(key: key, kind: 'avatar');
  Future<DesktopMedia> _ask(
    DesktopMedia_Action op, [
    MediaFile? f,
    Uint8List? bytes,
  ]) => cache.ask(op, [f ?? _item()], data: bytes);

  @override
  Future<Map<int, AvatarBinding>> lookup(List<int> ids) async {
    final result = <int, AvatarBinding>{};
    for (var i = 0; i < ids.length; i += 32) {
      final r = await cache.ask(
        DesktopMedia_Action.RESOLVE,
        ids.skip(i).take(32).map((id) => _item()..userId = Int64(id)),
      );
      for (final f in r.files) {
        result[f.userId.toInt()] = (
          key: f.key,
          file: f.fileId,
          updated: f.updated.toInt(),
          confirmed: f.confirmed.toInt(),
        );
      }
    }
    return result;
  }

  @override
  Future<void> bind(int id, AvatarBinding b) async {
    await _ask(
      DesktopMedia_Action.BIND,
      _item(b.key)
        ..userId = Int64(id)
        ..fileId = b.file
        ..confirmed = Int64(b.confirmed)
        ..updated = Int64(b.updated),
    );
  }

  @override
  Future<(Uint8List, int)?> read(String key, int now) {
    if (_pending.isEmpty) scheduleMicrotask(_batch);
    return (_pending[key] ??= Completer()).future;
  }

  Future<void> _batch() async {
    final entries = _pending.entries.toList();
    _pending.clear();
    final version = _revision;
    for (var i = 0; i < entries.length; i += 32) {
      final items = entries.sublist(i, min(i + 32, entries.length));
      try {
        final r = await cache.ask(
          DesktopMedia_Action.READ,
          items.map((item) => _item(item.key)),
        );
        final files = {for (final f in r.files) f.key: f};
        for (final item in items) {
          final file = files[item.key];
          if (file == null) {
            item.value.complete(null);
            continue;
          }
          item.value.complete(_load(file, version));
        }
      } catch (_) {
        for (final item in items) {
          if (!item.value.isCompleted) item.value.complete(null);
        }
      }
    }
  }

  Future<(Uint8List, int)?> _load(MediaFile f, int version) async {
    try {
      final bytes = await cache.read(f);
      if (_closed || _revision != version) return null;
      return (bytes, f.lastUsed.toInt());
    } on FileSystemException {
      return null;
    }
  }

  Future<Uint8List> download(String key, String url) async {
    final r = await _ask(DesktopMedia_Action.READ, _item(key)..fileId = url);
    if (r.data.isNotEmpty) return Uint8List.fromList(r.data);
    return cache.read(r.files.single);
  }

  @override
  Future<void> put(String key, Uint8List bytes, int now) async {
    await _ask(DesktopMedia_Action.PUT, _item(key), bytes);
  }

  @override
  Future<void> remove(String key) async {
    await _ask(DesktopMedia_Action.REMOVE, _item(key));
  }

  @override
  Future<void> touch(Map<String, int> times) async {
    final items = times.entries.toList();
    for (var i = 0; i < items.length; i += 32) {
      await cache.ask(
        DesktopMedia_Action.TOUCH,
        items
            .skip(i)
            .take(32)
            .map((item) => _item(item.key)..lastUsed = Int64(item.value)),
      );
    }
  }

  @override
  Future<AvatarUsage> usage(int now) async {
    final r = await _ask(DesktopMedia_Action.USAGE);
    _bytes = r.diskBytes.toInt();
    return (
      count: r.files.single.count.toInt(),
      bytes: r.files.single.size.toInt(),
    );
  }

  @override
  Future<int> diskBytes() async => _bytes;
  @override
  Future<void> clear() async {
    _revision++;
    await _ask(DesktopMedia_Action.CLEAR);
  }

  @override
  Future<void> prune(int now) async {
    await _ask(DesktopMedia_Action.PRUNE);
  }

  @override
  Future<void> close() async {
    _closed = true;
    _revision++;
  }
}
