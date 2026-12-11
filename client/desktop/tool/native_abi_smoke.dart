// Offline cross-platform ABI check used by the desktop build matrix.
import 'dart:io';
import 'package:airim_desktop/core/native_core.dart';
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
  stdout.writeln(
    'PASS: native library load, concurrent requests, persisted device and clean close',
  );
}
