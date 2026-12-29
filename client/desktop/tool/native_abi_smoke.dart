// Offline cross-platform ABI check used by the desktop build matrix.
import 'dart:io';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';

Future<void> main(List<String> args) async {
  final library = File(args.single).absolute.path;
  final directory = await Directory.systemTemp.createTemp('airim-abi-');
  String? device;
  for (var i = 0; i < 2; i++) {
    final core = await NativeCore.open(
      library,
      'http://localhost:8080',
      '${directory.path}/device.pb',
    );
    try {
      for (final mode in [
        RealtimeMode.BACKGROUND,
        RealtimeMode.SUSPENDED,
        RealtimeMode.FOREGROUND,
      ]) {
        await core.invoke(
          'runtime/SetRealtimeMode',
          RuntimeRealtimeMode(mode: mode),
        );
      }
      final snapshots = await Future.wait(
        List.generate(8, (_) => core.invoke('runtime/Snapshot', Empty())),
      );
      for (final bytes in snapshots) {
        final state = RuntimeState.fromBuffer(bytes);
        if (state.deviceInstanceId.isEmpty ||
            (device != null && device != state.deviceInstanceId)) {
          throw StateError(
            'Device persistence or concurrent ABI response mismatch',
          );
        }
        device = state.deviceInstanceId;
      }
    } finally {
      await core.close();
    }
  }
  // No network access is needed to check the opt-in and restored device.
  for (final (token, dohUrl) in [
    ('', ''),
    ('fixture-only', ''),
    ('', 'https://resolver.example.org/dns-query'),
    ('', ''),
  ]) {
    final core = await NativeCore.open(
      library,
      'https://im.example.com',
      '${directory.path}/network.pb',
      tencentHTTPDNSToken: token,
      dohUrl: dohUrl,
    );
    try {
      final expected = token.isEmpty && dohUrl.isEmpty
          ? ''
          : 'https://objects.example.com';
      if (core.httpDNSImageOrigin != expected) {
        throw StateError('Unexpected HTTPDNS image origin');
      }
      final state = RuntimeState.fromBuffer(
        await core.invoke('runtime/Snapshot', Empty()),
      );
      if (state.gatewayEndpoint != 'https://im.example.com') {
        throw StateError('HTTPDNS changed the gateway identity');
      }
    } finally {
      await core.close();
    }
  }
  try {
    final conflicting = await NativeCore.open(
      library,
      'https://im.example.com',
      '',
      tencentHTTPDNSToken: 'fixture-only',
      dohUrl: 'https://resolver.example.org/dns-query',
    );
    await conflicting.close();
    throw StateError('Conflicting DNS settings were accepted');
  } on FormatException {
    // Invalid combinations must fail before opening the host or native library.
  }
  stdout.writeln(
    'PASS: native library load, concurrent requests, persisted device, HTTPDNS and DoH opt-in, clean close',
  );
}
