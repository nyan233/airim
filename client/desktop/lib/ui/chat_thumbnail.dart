import 'dart:async';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../core/media_cache.dart';
import '../core/media_transfers.dart';
import 'proxy_scope.dart';

typedef ThumbnailKey = ({String scope, String name, int version});

ResizeImage chatPhoto(ImageProvider source) =>
    ResizeImage(source, width: 600, height: 600, policy: ResizeImagePolicy.fit);

/// Evict just the decoded copies of files removed by this account.
void evictChatImage(MediaCache cache, File file, CacheKind kind) {
  if (kind == CacheKind.image) {
    final source = FileImage(file);
    unawaited(source.evict());
    unawaited(chatPhoto(source).evict());
  } else if (kind == CacheKind.thumbnail) {
    imageCache.evict((
      scope: cache.scope,
      name: p.basename(file.path),
      version: cache.version(kind) - 1,
    ));
  }
}

/// The decoded image key holds no reference to the active core or account.
class ChatThumbnail extends ImageProvider<ThumbnailKey> {
  final MediaCache cache;
  final ImageProvider source;
  final Uri uri;
  final ThumbnailKey key;
  final Attachment? attachment;

  ChatThumbnail(this.cache, this.source, this.uri, {this.attachment})
    : key = (
        scope: cache.scope,
        name: MediaCache.thumbnailName(uri.toString()),
        version: cache.version(CacheKind.thumbnail),
      );

  @override
  Future<ThumbnailKey> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(key);

  @override
  ImageStreamCompleter loadImage(
    ThumbnailKey key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    Future<ui.Codec> codec(Uint8List data) async =>
        decode(await ui.ImmutableBuffer.fromUint8List(data));
    try {
      final bytes = await cache.readThumbnail(uri.toString());
      if (bytes != null) {
        final image = await codec(bytes);
        unawaited(_upgrade().catchError((Object _) {}));
        return image;
      }
    } catch (_) {
      // A damaged or inaccessible disk cache must not break the live preview.
    }
    try {
      final route = source;
      final bytes = route is ProxyAvatarImage
          ? await route.fetch()
          : await _direct();
      final image = await codec(bytes);
      unawaited(_save(bytes).catchError((Object _) {}));
      return image;
    } catch (_) {
      await evict();
      rethrow;
    }
  }

  Future<void> _save(Uint8List bytes) async {
    if (bytes.length > MediaCache.maxThumbnailBytes) return;
    await cache.saveThumbnail(uri.toString(), bytes, key.version);
    await attachment?.remember(cache, CacheKind.thumbnail, key.version);
  }

  Future<void> _upgrade() async {
    final item = attachment;
    if (item != null &&
        await cache.readInfo(item.resourceId, CacheKind.thumbnail) == null) {
      await item.remember(cache, CacheKind.thumbnail, key.version);
    }
  }

  static final _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12);

  Future<Uint8List> _direct() async {
    final request = await _client.getUrl(uri);
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 12));
    final data = BytesBuilder(copy: false);
    await for (final chunk in response.timeout(const Duration(seconds: 12))) {
      if (response.statusCode != HttpStatus.ok ||
          data.length + chunk.length > MediaCache.maxThumbnailBytes) {
        throw const HttpException('Invalid thumbnail');
      }
      data.add(chunk);
    }
    return data.takeBytes();
  }

  @override
  bool operator ==(Object other) => other is ChatThumbnail && key == other.key;

  @override
  int get hashCode => key.hashCode;
}
