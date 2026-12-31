import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../core/image_repository.dart';
import '../core/desktop_cache.dart';
import 'proxy_scope.dart';

typedef AvatarKey = ({Object version, int edge, bool only});

class AvatarImage extends ImageProvider<AvatarKey> {
  final ImageRepository repository;
  final AvatarSource source;
  final AvatarFetch fetch;
  final bool cacheOnly;
  final AvatarKey key;
  AvatarImage(
    this.repository,
    this.source,
    this.fetch,
    int edge, {
    this.cacheOnly = false,
  }) : key = _key(source, edge, cacheOnly);

  // A cache-only miss cannot occupy the slot for a foreground download.
  static AvatarKey _key(AvatarSource source, int edge, bool cacheOnly) {
    final normal = (version: source.version.identity, edge: edge, only: false);
    if (!cacheOnly || imageCache.statusForKey(normal).tracked) return normal;
    return (version: source.version.identity, edge: edge, only: true);
  }

  @override
  Future<AvatarKey> obtainKey(ImageConfiguration config) {
    source.version.keys.add(key);
    final status = imageCache.statusForKey(key);
    if (status.pending) {
      repository.stats.coalesced++;
    } else if (status.tracked) {
      repository.stats.memoryHits++;
    }
    return SynchronousFuture(key);
  }

  @override
  ImageStreamCompleter loadImage(AvatarKey key, ImageDecoderCallback decode) {
    final stream = MultiFrameImageStreamCompleter(
      codec: _load(decode),
      scale: 1,
    );
    stream.addEphemeralErrorListener((_, _) {
      scheduleMicrotask(() => imageCache.evict(key));
    });
    return stream;
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await repository.load(source, fetch, cacheOnly: cacheOnly);
    if (bytes == null || !repository.current(source)) {
      throw StateError('No avatar available');
    }
    if (repository.store is! DesktopAvatars) return _decode(decode, bytes);
    final slot = _next++ % 2;
    final before = _decoding[slot];
    final done = Completer<void>();
    _decoding[slot] = done.future;
    try {
      await before;
      if (!repository.current(source)) throw StateError('Expired avatar');
      final codec = await _decode(decode, bytes);
      if (!repository.current(source)) {
        codec.dispose();
        throw StateError('Expired avatar');
      }
      return codec;
    } finally {
      done.complete();
    }
  }

  static final _decoding = List.filled(2, Future<void>.value());
  static int _next = 0;

  Future<ui.Codec> _decode(ImageDecoderCallback decode, Uint8List bytes) async {
    final edge = key.edge;
    repository.stats.decodes++;
    return decode(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: (width, height) {
        if (edge == 0 || (width <= edge && height <= edge)) {
          return ui.TargetImageSize();
        }
        return width >= height
            ? ui.TargetImageSize(width: edge)
            : ui.TargetImageSize(height: edge);
      },
    );
  }

  @override
  bool operator ==(Object other) => other is AvatarImage && key == other.key;
  @override
  int get hashCode => key.hashCode;
}

/// The avatar slot follows a person. A snapshot (no user ID) always follows
/// its exact URL, even while the user's current profile is being refreshed.
class AvatarPicture extends StatefulWidget {
  const AvatarPicture({
    super.key,
    required this.repository,
    required this.userId,
    required this.url,
    required this.edge,
    required this.fallback,
    this.cacheOnly = false,
  });
  final ImageRepository repository;
  final int? userId;
  final String? url;
  final int edge;
  final bool cacheOnly;
  final Widget fallback;
  @override
  State<AvatarPicture> createState() => _AvatarPictureState();
}

class _AvatarPictureState extends State<AvatarPicture> {
  AvatarSource? source;
  final _latency = Stopwatch();
  Timer? _initials;
  Widget get _waiting =>
      _initials?.isActive == true ? const SizedBox.shrink() : widget.fallback;
  int request = 0;
  int route = -1;
  bool cleared = false;
  ImageRepository get repo => widget.repository;
  @override
  void initState() {
    super.initState();
    repo.addListener(changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (route != repo.route && !cleared) resolve();
  }

  @override
  void didUpdateWidget(AvatarPicture old) {
    super.didUpdateWidget(old);
    if (old.repository != repo) {
      old.repository.removeListener(changed);
      repo.addListener(changed);
    }
    if (old.repository != repo ||
        old.userId != widget.userId ||
        old.url != widget.url ||
        old.cacheOnly != widget.cacheOnly ||
        route != repo.route) {
      if (cleared &&
          old.repository == repo &&
          old.userId == widget.userId &&
          old.url == widget.url) {
        return;
      }
      cleared = false;
      resolve();
    }
  }

  void changed() {
    if (repo.changedUser == null) {
      request++;
      cleared = true;
      _initials?.cancel();
      setState(() => source = null);
    } else if (!cleared && widget.userId == repo.changedUser) {
      setState(resolve);
    }
  }

  void resolve() {
    _latency
      ..reset()
      ..start();
    final ticket = ++request;
    // A disk or decoded hit usually arrives within a frame. Avoid building
    // and rasterizing a temporary text avatar for every row during scrolling.
    _initials?.cancel();
    if (widget.edge > 0 && !widget.cacheOnly) {
      _initials = Timer(
        const Duration(milliseconds: 160),
        () => setState(() {}),
      );
    }
    final model = context.getInheritedWidgetOfExactType<ProxyScope>()?.model;
    route = repo.route;
    source = null;
    repo
        .resolve(
          userId: widget.userId,
          hint: widget.url,
          knownProfile: widget.userId == null
              ? null
              : model?.profiles['${widget.userId}'],
          cacheOnly: widget.cacheOnly,
        )
        .then((next) {
          if (!mounted || ticket != request) return;
          final available = next != null && repo.current(next);
          if (!available) _initials?.cancel();
          setState(() => source = available ? next : null);
        });
  }

  @override
  void dispose() {
    _initials?.cancel();
    repo.removeListener(changed);
    if (widget.edge == 0 && source != null) {
      imageCache.evict((
        version: source!.version.identity,
        edge: 0,
        only: widget.cacheOnly,
      ), includeLive: false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = source;
    if (value == null) return _waiting;
    return Image(
      image: AvatarImage(
        repo,
        value,
        ProxyScope.avatarFetcher(context),
        widget.edge,
        cacheOnly: widget.cacheOnly,
      ),
      fit: widget.edge == 0 ? BoxFit.contain : BoxFit.cover,
      gaplessPlayback: false,
      frameBuilder: (_, child, frame, _) {
        if (frame == null) return _waiting;
        _initials?.cancel();
        if (widget.cacheOnly) return child;
        return _OnDisplay(
          key: ObjectKey(value.version),
          onPaint: () {
            _latency.stop();
            repo.displayed(value, elapsedMicros: _latency.elapsedMicroseconds);
          },
          child: child,
        );
      },
      errorBuilder: (_, _, _) {
        _initials?.cancel();
        return widget.fallback;
      },
    );
  }
}

/// ListView builds rows outside the viewport. Renew only a painted image.
class _OnDisplay extends SingleChildRenderObjectWidget {
  const _OnDisplay({
    required super.key,
    required super.child,
    required this.onPaint,
  });
  final VoidCallback onPaint;
  @override
  RenderObject createRenderObject(BuildContext context) => _DisplayBox(onPaint);
}

class _DisplayBox extends RenderProxyBox {
  _DisplayBox(this.callback);
  VoidCallback? callback;
  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    callback?.call();
    callback = null;
  }
}
