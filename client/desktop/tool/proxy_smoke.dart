// Local only. Exercise the Dart isolate, native ABI and Go SOCKS5 transport.
import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:fixnum/fixnum.dart';

void check(bool ok, String reason) {
  if (!ok) throw StateError(reason);
}

// Only the two synthetic hosts below are accepted. Never dial a destination.
Future<void> serve(Socket socket, List<String> targets) async {
  final pending = <int>[];
  var state = 0;
  try {
    await for (final bytes in socket) {
      pending.addAll(bytes);
      if (state == 0 && pending.length >= 3) {
        check(
          pending.take(3).join(',') == '5,1,0',
          'Unexpected SOCKS greeting',
        );
        pending.removeRange(0, 3);
        socket.add([5, 0]);
        state = 1;
      }
      if (state == 1 && pending.length >= 5) {
        check(
          pending.take(4).join(',') == '5,1,0,3',
          'Expected SOCKS5 CONNECT with remote DNS',
        );
        final length = pending[4];
        if (pending.length < length + 7) continue;
        final host = ascii.decode(pending.sublist(5, 5 + length));
        check(
          host == 'im.invalid' || host == 'avatar.invalid',
          'Unexpected destination',
        );
        targets.add(host);
        pending.removeRange(0, 7 + length);
        socket.add([5, 0, 0, 1, 127, 0, 0, 1, 0, 80]);
        state = 2;
      }
      if (state == 2 && latin1.decode(pending).contains('\r\n\r\n')) {
        final body = latin1.decode(pending).startsWith('GET ')
            ? 'fixture'
            : '{}';
        socket.write(
          'HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Length: ${body.length}\r\n\r\n$body',
        );
        await socket.flush();
        return;
      }
    }
  } finally {
    socket.destroy();
  }
}

Future<void> main(List<String> args) async {
  final scratch = await Directory.systemTemp.createTemp('airim-proxy-test-');
  final proxy = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final targets = <String>[];
  proxy.listen((socket) => serve(socket, targets));
  final address = '127.0.0.1:${proxy.port}';
  try {
    final core = await NativeCore.open(
      File(args.single).absolute.path,
      'http://im.invalid',
      '${scratch.path}/device.pb',
      proxyAddress: address,
    );
    try {
      Future<String> device() async => RuntimeState.fromBuffer(
        await core.invoke('runtime/Snapshot', Empty()),
      ).deviceInstanceId;
      final original = await device();
      await core.invoke(
        'user/GetProfile',
        user.GetProfileRequest(userId: Int64(1)),
      );
      check(
        targets.single == 'im.invalid',
        'First request missed the saved proxy',
      );
      await core.invoke('runtime/TestProxy', RuntimeProxy(address: address));
      final images = await Future.wait(
        List.generate(8, (i) async {
          final data = await core.invoke(
            'runtime/ProxyAvatar',
            RuntimeAvatarRequest(url: 'http://avatar.invalid/objects/$i'),
          );
          return ascii.decode(RuntimeAvatarResponse.fromBuffer(data).data);
        }),
      );
      check(
        images.every((bytes) => bytes == 'fixture') &&
            targets[1] == 'im.invalid' &&
            targets.skip(2).every((host) => host == 'avatar.invalid'),
        'Probe or avatar missed the proxy',
      );
      await core.invoke('runtime/SetProxy', RuntimeProxy());
      await core.invoke('runtime/SetProxy', RuntimeProxy(address: address));
      await core.invoke(
        'user/GetProfile',
        user.GetProfileRequest(userId: Int64(1)),
      );
      check(
        targets.length == 11 &&
            original.isNotEmpty &&
            await device() == original,
        'Proxy switch changed the device or route',
      );
    } finally {
      await core.close();
    }
  } finally {
    await proxy.close();
    await scratch.delete(recursive: true);
  }
  stdout.writeln(
    'PASS: startup SOCKS5, gateway probe, avatar and live switching',
  );
}
