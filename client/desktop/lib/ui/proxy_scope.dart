import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/desktop_proxy.dart';
import '../core/native_core.dart';
import '../generated/client/bindings.pb.dart';

class ProxyScope extends InheritedNotifier<DesktopProxy> {
  final ClientCore? core;

  const ProxyScope({
    super.key,
    required super.notifier,
    required this.core,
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

  // The mobile host has a core but no desktop proxy settings.
  static ImageProvider? publicImage(BuildContext context, String url, Uri uri) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProxyScope>();
    final core = scope?.core;
    final address = _desktop ? scope?.notifier?.value.address ?? '' : '';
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
      core != oldWidget.core || super.updateShouldNotify(oldWidget);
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
