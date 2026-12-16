import 'package:fixnum/fixnum.dart';

import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;

/// Local-only delivery history. It is not a field of the protocol snapshot.
abstract interface class FailedMessageSource {
  Future<List<FailedSend>> failedFor(RuntimeState state);
}

class FailedSend {
  final PendingSend send;
  final ServiceError error;
  final Int64 createdAtMs;
  final bool blockedByMe;
  FailedSend({
    required this.send,
    required this.error,
    Int64? createdAtMs,
    this.blockedByMe = false,
  }) : createdAtMs = createdAtMs ?? Int64.ZERO;
}

typedef ChatRow = ({msg.Entry entry, FailedSend? failure});

extension FailedMessage on FailedSend {
  bool belongsTo(ConversationState c) =>
      send.peerId == c.peerId && send.groupId == c.groupId;

  // A local row has no server sequence number. Keep it out of history,
  // synchronization cursors, read receipts and revoke requests.
  msg.Entry forDisplay(Int64 owner) => msg.Entry(
    senderId: owner,
    clientMsgId: send.clientMsgId,
    kind: send.kind,
    content: send.content,
    sentAtMs: createdAtMs,
  );
}
