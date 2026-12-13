import 'dart:io';
import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';

class MediaCore implements ClientCore {
  int reads = 0;
  bool authorized = true;
  @override
  Stream<RuntimeEvent> get events => const Stream.empty();
  @override
  Future<void> close() async {}
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    if (!authorized) throw CoreException('media', 10002, 'forbidden');
    if (route == 'media/Get') {
      return media.AssetResponse(
        asset: media.Asset(
          resourceId: 'a_test',
          size: Int64(3),
          chunkSize: Int64(MediaTransfers.chunkSize),
          ready: true,
          mode: media.Mode.MODE_SERVER_ENCRYPTED,
        ),
      ).writeToBuffer();
    }
    if (route == 'media/DownloadChunk') {
      reads++;
      return media.ChunkResponse(data: [1, 2, 3]).writeToBuffer();
    }
    throw StateError(route);
  }
}

void main() {
  test(
    'Shared download completes; cached data still requires authorization',
    () async {
      final core = MediaCore();
      final dir = await Directory.systemTemp.createTemp('airim-transfer-test-');
      final transfer = MediaTransfers(core, RuntimeState.new, () async => dir);
      final conversation = ConversationState(peerId: Int64(2));
      final entry = msg.Entry(msgId: Int64(1));
      final attachment = Attachment(
        resourceId: 'a_test',
        filename: 'x.bin',
        mime: 'application/octet-stream',
        size: 3,
        kind: msg.Kind.KIND_FILE,
      );
      final result = await Future.wait([
        transfer.download(conversation, entry, attachment),
        transfer.download(conversation, entry, attachment),
      ]).timeout(const Duration(seconds: 3));
      expect(await result.first.readAsBytes(), [1, 2, 3]);
      expect(core.reads, 1);
      await transfer.download(conversation, entry, attachment);
      expect(core.reads, 1);
      core.authorized = false;
      await expectLater(
        transfer.download(conversation, entry, attachment),
        throwsA(isA<CoreException>()),
      );
    },
  );
}
