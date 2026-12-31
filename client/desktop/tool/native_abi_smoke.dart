// Offline cross-platform ABI check used by the desktop build matrix.
import 'dart:io';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/storage/device_database.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';

Future<void> main(List<String> args) async {
  final library = File(args.single).absolute.path;
  final directory = await Directory.systemTemp.createTemp('airim-abi-');
  try {
    await checkLibrary(library, directory);
  } finally {
    await directory.delete(recursive: true);
  }
}

Future<void> checkLibrary(String library, Directory directory) async {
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
  await checkLargeReplies(library, directory);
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
          : Platform.environment['AIRIM_TEST_OBJECT_ORIGIN'] ??
                'https://objects.example.com';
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
    'PASS: native library load, concurrent requests, large replies, persisted device, HTTPDNS and DoH opt-in, clean close',
  );
}

// Keep the response buffers alive past subsequent calls and native shutdown.
Future<void> checkLargeReplies(String library, Directory directory) async {
  const endpoint = 'http://127.0.0.1:1';
  final path = '${directory.path}/history.pb';
  final body = 'test message ' * 8;
  final state = RuntimeState(
    gatewayEndpoint: endpoint,
    deviceInstanceId: 'device',
    ownerId: Int64(1),
    session: user.AuthResponse(
      sessionToken: 'offline',
      profile: user.Profile(id: Int64(1)),
    ),
    conversations: [
      ConversationState(
        peerId: Int64(2),
        messages: [
          for (var i = 1; i <= 1024; i++)
            msg.Entry(
              msgId: Int64(i),
              senderId: Int64(2),
              kind: msg.Kind.KIND_TEXT,
              content: msg.MessageContent(
                text: msg.TextContent(text: '$body$i'),
              ),
            ),
        ],
      ),
    ],
  );
  final db = DeviceDatabase.open(path);
  try {
    db.save(StateChange(state: state));
  } finally {
    db.close();
  }
  final core = await NativeCore.open(library, endpoint, path);
  late final List<List<int>> replies;
  try {
    replies = await Future.wait(
      List.generate(4, (_) => core.invoke('runtime/Snapshot', Empty())),
    );
  } finally {
    await core.close();
  }
  for (final reply in replies) {
    if (reply.length <= 65536 || RuntimeState.fromBuffer(reply) != state) {
      throw StateError('Large native response mismatch');
    }
  }
}
