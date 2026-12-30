import 'dart:io';
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/desktop_proxy.dart';
import '../core/chat_model.dart';
import '../core/image_repository.dart';
import '../core/native_core.dart';
import '../generated/client/bindings.pb.dart';

class ProxyScope extends InheritedNotifier<DesktopProxy> {
  final ClientCore? core;
  final ChatModel? model;

  const ProxyScope({
    super.key,
    required super.notifier,
    required this.core,
    this.model,
    required super.child,
  });

  static bool get _desktop =>
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux;

  static ProxyScope? of(BuildContext context) {
    if (!_desktop) return null;
    final scope = context.dependOnInheritedWidgetOfExactType<ProxyScope>();
    return scope?.notifier == null ? null : scope;
  }

  static ImageRepository? images(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProxyScope>();
    final repo = scope?.model?.images;
    repo?.changeProxy(_desktop ? scope?.notifier?.value.address ?? '' : '');
    return repo;
  }

  static AvatarFetch avatarFetcher(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProxyScope>();
    final address = _desktop ? scope?.notifier?.value.address ?? '' : '';
    final client = scope?.core;
    return (url) async {
      final source = _image(client, address, url, Uri.parse(url));
      if (source is ProxyAvatarImage) return source.fetch();
      if (source is! NetworkImage) throw const HttpException('No avatar route');
      final request = await _http.getUrl(Uri.parse(url));
      request.followRedirects = false;
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      final data = BytesBuilder(copy: false);
      await for (final block in response.timeout(const Duration(seconds: 12))) {
        if (response.statusCode != HttpStatus.ok ||
            data.length + block.length > 5 << 20) {
          throw const HttpException('Invalid avatar response');
        }
        data.add(block);
      }
      return data.takeBytes();
    };
  }

  static final _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12);

  // The mobile host has a core but no desktop proxy settings.
  static ImageProvider? publicImage(BuildContext context, String url, Uri uri) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProxyScope>();
    final core = scope?.core;
    final address = _desktop ? scope?.notifier?.value.address ?? '' : '';
    return _image(core, address, url, uri);
  }

  static ImageProvider? _image(
    ClientCore? core,
    String address,
    String url,
    Uri uri,
  ) {
    if (address.isNotEmpty) {
      return core == null ? null : ProxyAvatarImage(core, address, url);
    }
    if (core is NativeCore &&
        core.httpDNSImageOrigin.isNotEmpty &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.origin == core.httpDNSImageOrigin) {
      return ProxyAvatarImage(core, '', url);
    }
    return NetworkImage(url);
  }

  @override
  bool updateShouldNotify(ProxyScope oldWidget) =>
      model != oldWidget.model ||
      core != oldWidget.core ||
      super.updateShouldNotify(oldWidget);
}

// Cached public images must not hold on to a closed account or SQLite host.
typedef ProxyAvatarKey = ({String address, String url});

/// Keep Flutter's normal decoded image cache and animated GIF support. The
/// proxy path must never fall through to Image.network on a failed download.
class ProxyAvatarImage extends ImageProvider<ProxyAvatarKey> {
  final ClientCore core;
  final String address;
  final String url;
  const ProxyAvatarImage(this.core, this.address, this.url);

  @override
  Future<ProxyAvatarKey> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture((address: address, url: url));

  @override
  ImageStreamCompleter loadImage(
    ProxyAvatarKey key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<Uint8List> fetch() async {
    final bytes = await core.invoke(
      address.isEmpty ? 'runtime/PublicImage' : 'runtime/ProxyAvatar',
      RuntimeAvatarRequest(url: url),
    );
    return Uint8List.fromList(RuntimeAvatarResponse.fromBuffer(bytes).data);
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      return await decode(
        await ui.ImmutableBuffer.fromUint8List(await fetch()),
      );
    } catch (_) {
      await evict();
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ProxyAvatarImage &&
      other.url == url &&
      other.address == address &&
      identical(other.core, core);

  @override
  int get hashCode => Object.hash(url, address, identityHashCode(core));
}
