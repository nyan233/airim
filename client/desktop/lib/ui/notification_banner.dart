import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/notification_content.dart';
import 'avatar_image.dart';
import 'proxy_scope.dart';
import 'theme.dart';

/// Use exactly the same cache key as Avatar. A notification must never start
/// a network fetch, especially when the app is running in the background.
Future<Uint8List?> cachedNotificationAvatar(
  BuildContext context,
  String url, {
  int? userId,
}) async {
  final configuration = createLocalImageConfiguration(context);
  ImageStream? stream;
  final repository = ProxyScope.images(context);
  final epoch = repository?.epoch;
  if (repository != null) {
    final ref = await repository.resolve(
      userId: userId,
      hint: url,
      cacheOnly: true,
    );
    if (ref == null) return null;
    stream = AvatarImage(
      repository,
      ref,
      (_) => throw StateError('Cache only'),
      128,
      cacheOnly: true,
    ).resolve(configuration);
  } else {
    final uri = Uri.tryParse(url);
    if (uri == null || !['https', 'http'].contains(uri.scheme)) return null;
    final original = ProxyScope.publicImage(context, url, uri);
    if (original == null) return null;
    for (final edge in Avatar.cacheEdges) {
      final provider = Avatar.thumbnail(original, edge);
      final key = await provider.obtainKey(configuration);
      if (imageCache.statusForKey(key).tracked) {
        stream = provider.resolve(configuration);
        break;
      }
    }
  }
  if (stream == null) return null;
  final image = Completer<ImageInfo?>();
  final listener = ImageStreamListener(
    (value, _) {
      if (image.isCompleted) {
        value.dispose();
      } else {
        image.complete(value);
      }
    },
    onError: (Object _, StackTrace? _) {
      if (!image.isCompleted) image.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    final info = await image.future.timeout(
      const Duration(milliseconds: 150),
      onTimeout: () => null,
    );
    if (info == null) return null;
    try {
      final bytes = await info.image.toByteData(format: ui.ImageByteFormat.png);
      if (epoch != repository?.epoch) return null;
      return bytes?.buffer.asUint8List();
    } finally {
      info.dispose();
    }
  } finally {
    stream.removeListener(listener);
  }
}

class NotificationBanner {
  OverlayEntry? _entry;
  Timer? _timer;

  void clear() {
    _timer?.cancel();
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  void show(OverlayState? overlay, Notice n, VoidCallback tap) {
    if (overlay == null) return;
    clear();
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        top: 12,
        right: 12,
        left: 12,
        child: SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 368),
              child: Material(
                color: context.air.surface,
                clipBehavior: Clip.antiAlias,
                elevation: 6,
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  onTap: () {
                    clear();
                    tap();
                  },
                  leading:
                      n.avatarUserId != null || n.avatarUrl?.isNotEmpty == true
                      ? Avatar(
                          n.title,
                          userId: n.avatarUserId,
                          url: n.avatarUrl,
                          size: 40,
                          cacheOnly: true,
                        )
                      : Image.asset('assets/airim.png', width: 40, height: 40),
                  title: Text(
                    n.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    n.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: clear,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(const Duration(seconds: 5), clear);
  }
}
