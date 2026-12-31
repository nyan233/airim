import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show imageCache;

import '../generated/user/api.pb.dart' as user;
import '../storage/avatar_store.dart';
import 'desktop_cache.dart';

typedef AvatarFetch = Future<Uint8List> Function(String url);
typedef AvatarSource = ({
  String key,
  String? url,
  bool persist,
  AvatarVersion version,
});

/// Per-session totals for local diagnostics. No URLs, identifiers or samples.
class AvatarStats {
  int memoryHits = 0;
  int diskHits = 0;
  int downloads = 0;
  int bytesReceived = 0;
  int coalesced = 0;
  int decodes = 0;
  int displayed = 0;
  int firstFrameMicros = 0;
}

/// The Flutter cache key holds only this opaque identity and a size. Never
/// retain the repository, active account, URL or compressed bytes in a key.
class AvatarVersion {
  final Object identity = Object();
  final keys = <Object>{};
  int? lastUse;
  bool valid = true;

  void evict() {
    valid = false;
    for (final key in keys) {
      imageCache.evict(key, includeLive: false);
    }
    keys.clear();
  }
}

class ImageRepository extends ChangeNotifier {
  ImageRepository(
    this.store,
    this.gateway, {
    this.objectOrigin = '',
    int Function()? clock,
  }) : _clock = clock ?? _now {
    unawaited(prune());
    _cleanup = Timer.periodic(
      const Duration(days: 1),
      (_) => unawaited(prune()),
    );
  }
  final AvatarStore store;
  final stats = AvatarStats();
  final String gateway, objectOrigin;
  final int Function() _clock;
  static int _now() => DateTime.now().millisecondsSinceEpoch;
  static String previewKey(String url) =>
      sha256.convert(utf8.encode(url)).toString();
  static const _day = Duration.millisecondsPerDay;
  late final Timer _cleanup;
  Timer? _flushTimer;
  bool _closed = false;
  int _epoch = 0;
  int _route = 0;
  String _proxy = '';
  int get epoch => _epoch;
  int get route => _route;
  int? changedUser;
  final _bindings = <int, AvatarBinding?>{};
  final _pending = <int, Completer<AvatarBinding?>>{};
  final _updates = <int, Object>{};
  final _urls = <int, String>{};
  final _versions = <String, AvatarVersion>{};
  final _touches = <String, int>{};
  final _reads = <String, Future<Uint8List?>>{};
  final _downloads = <String, Future<Uint8List>>{};
  final _waiting = Queue<Completer<void>>();
  int _running = 0;
  final _recheck = <int>{};

  bool _trusted(Uri uri) {
    if (objectOrigin.isNotEmpty && uri.origin == objectOrigin) return true;
    final base = Uri.tryParse(gateway);
    if (base == null || base.host.isEmpty) return false;
    if (base.host.startsWith('im.') &&
        uri.origin == 'https://objects.${base.authority.substring(3)}') {
      return true;
    }
    if (base.scheme == 'https' &&
        base.port == 443 &&
        uri.origin == 'https://${base.host}:9443' &&
        InternetAddress.tryParse(base.host)?.type == InternetAddressType.IPv4) {
      final ip = InternetAddress(base.host).rawAddress;
      return ip[0] == 10 ||
          ip[0] == 172 && ip[1] >= 16 && ip[1] <= 31 ||
          ip[0] == 192 && ip[1] == 168;
    }
    return uri.scheme == 'http' &&
        base.scheme == 'http' &&
        _local(base.host) &&
        _local(uri.host);
  }

  static bool _local(String host) =>
      host == 'localhost' || host == '127.0.0.1' || host == '::1';

  static Uri? _preview(String url) {
    if (url.length > 2048) return null;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return uri;
  }

  /// Batch all users requested during one build, without reading any BLOBs.
  Future<AvatarBinding?> _binding(int id) {
    if (_bindings.containsKey(id)) return SynchronousFuture(_bindings[id]);
    if (_pending.isEmpty) scheduleMicrotask(_lookup);
    return _pending.putIfAbsent(id, Completer<AvatarBinding?>.new).future;
  }

  Future<void> _lookup() async {
    if (_pending.isEmpty) return;
    final requests = Map.of(_pending);
    _pending.clear();
    final epoch = _epoch;
    final result = await _optional(store.lookup(requests.keys.toList()));
    for (final e in requests.entries) {
      if (!_closed && epoch == _epoch && result?.containsKey(e.key) == true) {
        _bindings.putIfAbsent(e.key, () => result?[e.key]);
      }
      e.value.complete(_bindings[e.key]);
    }
  }

  /// Only call for a full user service response. A missing roster field is
  /// never evidence that the user removed their avatar.
  Future<void> confirm(user.Profile profile) async {
    final id = profile.id.toInt();
    if (_closed || id <= 0 || profile.isBot) return;
    final url = profile.avatarUrl;
    final updated = profile.updatedAt.toInt();
    final file = profile.avatarFileId;
    if (url.isNotEmpty && _preview(url) == null) return;
    final key = url.isEmpty ? '' : previewKey(url);
    final request = _updates[id] = Object();
    final previous = await _binding(id);
    if (_closed || _updates[id] != request) return;
    _updates.remove(id);
    if (previous != null && previous.updated > updated) return;
    final same = previous?.key == key && previous?.file == file;
    if (!same && previous?.key == key && key.isNotEmpty) {
      _invalidate(key);
      unawaited(_optional(store.remove(key)));
    }
    final binding = (
      key: key,
      file: file,
      updated: updated,
      confirmed: _clock(),
    );
    _bindings[id] = binding;
    final hadUrl = _urls[id] == url;
    _urls[id] = url;
    _recheck.remove(id);
    if (!same || !hadUrl) {
      changedUser = id;
      notifyListeners();
    }
    if (same &&
        previous?.updated == updated &&
        binding.confirmed - previous!.confirmed < _day) {
      return;
    }
    await _optional(store.bind(id, binding));
  }

  /// Directory refreshes consume the visible users whose hints disagree.
  Set<int> takeRechecks() {
    final result = _recheck.take(100).toSet();
    _recheck.removeAll(result);
    return result;
  }

  Future<AvatarSource?> resolve({
    int? userId,
    String? hint,
    bool cacheOnly = false,
    user.Profile? knownProfile,
  }) async {
    final startEpoch = _epoch;
    var binding = userId == null ? null : await _binding(userId);
    // A manual clear drops disk bindings too. A newly opened view can
    // re-establish one from the signed-in model's existing full profile.
    if (binding == null &&
        !cacheOnly &&
        userId != null &&
        knownProfile != null &&
        knownProfile.id.toInt() == userId &&
        !_updates.containsKey(userId) &&
        startEpoch == _epoch) {
      await confirm(knownProfile);
      binding = _bindings[userId];
    }
    if (_closed || startEpoch != _epoch) return null;
    String? url = hint;
    final uri = _preview(hint ?? '');
    final hintKey = uri == null ? '' : previewKey(hint!);
    var persist = uri != null && _trusted(uri);
    String key;
    if (binding != null) {
      key = binding.key;
      if (!cacheOnly &&
          (binding.confirmed <= _clock() - _day ||
              (hintKey.isNotEmpty && hintKey != key))) {
        _recheck.add(userId!);
      }
      if (key.isEmpty) return null;
      url = _urls[userId] ?? (hintKey == key ? hint : null);
      persist =
          binding.file.isNotEmpty || (url != null && _trusted(Uri.parse(url)));
    } else {
      if (hintKey.isEmpty) return null;
      key = hintKey;
    }
    var version = _versions.remove(key);
    if (version != null &&
        (version.lastUse ?? _clock()) <=
            _clock() - AvatarStore.lifetime.inMilliseconds) {
      version.evict();
      version = null;
    }
    // Bound the in-process directory even for huge rosters. Disk has no quota.
    if (_versions.length >= 1024) {
      _versions.removeWhere(
        (k, v) =>
            !_reads.containsKey(k) &&
            !_downloads.containsKey(k) &&
            !v.keys.any((key) => imageCache.statusForKey(key).tracked),
      );
    }
    version ??= AvatarVersion();
    _versions[key] = version;
    return (key: key, url: url, persist: persist, version: version);
  }

  void changeProxy(String address) {
    if (_proxy == address) return;
    _proxy = address;
    _route++;
    // Do not let a new route attach to an old route's pending image stream.
    for (final key in {..._downloads.keys, ..._reads.keys}) {
      _invalidate(key);
    }
  }

  bool current(AvatarSource source) => !_closed && source.version.valid;

  Future<Uint8List?> _disk(AvatarSource source) async {
    if (_touches.containsKey(source.key)) await flush();
    if (!current(source)) return null;
    final entry = await _optional(store.read(source.key, _clock()));
    if (!current(source) || entry == null) return null;
    stats.diskHits++;
    if ((source.version.lastUse ?? 0) < entry.$2) {
      source.version.lastUse = entry.$2;
    }
    return entry.$1;
  }

  Future<Uint8List?> load(
    AvatarSource source,
    AvatarFetch fetch, {
    bool cacheOnly = false,
    bool refresh = false,
  }) async {
    final key = source.key;
    final route = _route;
    if (!current(source)) return null;
    if (!refresh) {
      if (_reads.containsKey(key)) stats.coalesced++;
      final bytes = await _reads.putIfAbsent(
        key,
        () => _disk(source).whenComplete(() {
          if (current(source)) _reads.remove(key);
        }),
      );
      if (!current(source)) return null;
      if (bytes != null) return bytes;
    }
    if (cacheOnly ||
        source.url == null ||
        !current(source) ||
        route != _route) {
      return null;
    }
    final existing = _downloads[key];
    if (existing != null) {
      stats.coalesced++;
      return existing;
    }
    late Future<Uint8List> task;
    task = _fetch(source, fetch, route).whenComplete(() {
      if (identical(_downloads[key], task)) _downloads.remove(key);
    });
    return _downloads[key] = task;
  }

  Future<Uint8List> _fetch(
    AvatarSource source,
    AvatarFetch fetch,
    int route,
  ) async {
    if (_running >= 4) {
      final ready = Completer<void>();
      _waiting.add(ready);
      await ready.future;
    } else {
      _running++;
    }
    void check() {
      if (!current(source) || route != _route) {
        throw StateError('Avatar request cancelled');
      }
    }

    try {
      check();
      stats.downloads++;
      final remote = store;
      if (source.persist && remote is DesktopAvatars) {
        final bytes = await remote.download(source.key, source.url!);
        check();
        stats.bytesReceived += bytes.length;
        source.version.lastUse = _clock();
        return bytes;
      }
      final bytes = await fetch(source.url!);
      stats.bytesReceived += bytes.length;
      check();
      if (bytes.isEmpty || bytes.length > 5 << 20) {
        throw const FormatException('Invalid image size');
      }
      if (source.persist &&
          bytes.length <= AvatarStore.maxBytes &&
          await _isPreview(bytes)) {
        check();
        final now = _clock();
        source.version.lastUse = now;
        await _optional(store.put(source.key, bytes, now));
      }
      check();
      return bytes;
    } finally {
      if (_waiting.isNotEmpty) {
        _waiting.removeFirst().complete();
      } else {
        _running--;
      }
    }
  }

  static Future<bool> _isPreview(Uint8List bytes) async {
    if (bytes.length < 3 ||
        bytes[0] != 255 ||
        bytes[1] != 216 ||
        bytes[2] != 255) {
      return false;
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final d = await ui.ImageDescriptor.encoded(buffer);
      try {
        return d.width > 0 &&
            d.height > 0 &&
            d.width <= 1024 &&
            d.height <= 1024;
      } finally {
        d.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  /// Called on display, never for metadata lookup, prefetch or a notification.
  void displayed(AvatarSource source, {int? elapsedMicros}) {
    if (!current(source)) return;
    if (elapsedMicros != null) {
      stats.displayed++;
      stats.firstFrameMicros += elapsedMicros;
    }
    final now = _clock();
    final last = source.version.lastUse;
    if (last == null || now - last >= AvatarStore.lifetime.inMilliseconds) {
      return;
    }
    source.version.lastUse = now;
    _touches[source.key] = now;
    _flushTimer ??= Timer(const Duration(seconds: 1), flush);
  }

  Future<void> flush() async {
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_touches.isEmpty) return;
    final batch = Map.of(_touches);
    _touches.clear();
    await _optional(store.touch(batch));
  }

  Future<void> prune() async {
    await flush();
    if (!_closed) await _optional(store.prune(_clock()));
  }

  Future<AvatarUsage> usage() async {
    await flush();
    return store.usage(_clock());
  }

  void _invalidate(String key) {
    _versions.remove(key)?.evict();
    _downloads.remove(key);
    _reads.remove(key);
    _touches.remove(key);
  }

  void _reset() {
    _epoch++;
    for (final request in _pending.values) {
      request.complete(null);
    }
    _pending.clear();
    _updates.clear();
    _bindings.clear();
    _urls.clear();
    _recheck.clear();
    for (final version in _versions.values) {
      version.evict();
    }
    _versions.clear();
    _downloads.clear();
    _reads.clear();
    _touches.clear();
  }

  Future<void> clear() async {
    _reset();
    changedUser = null;
    notifyListeners();
    await store.clear();
  }

  Future<void> close({bool logout = false}) async {
    if (_closed) return;
    _closed = true;
    _cleanup.cancel();
    final pending = flush();
    _reset();
    await pending;
    if (logout) await _optional(store.clear());
    await store.close();
    dispose();
  }

  // A corrupt or full cache must not prevent opening a profile or logging in.
  Future<T?> _optional<T>(Future<T> call) async {
    try {
      return await call;
    } on Exception {
      return null;
    } on StateError {
      return null;
    }
  }
}
