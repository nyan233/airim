import 'package:fixnum/fixnum.dart';

import '../generated/client/runtime.pb.dart';
import '../generated/client/protocol.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import '../generated/user/api.pb.dart' as user;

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

  String get reason {
    if (error.source == 'message' &&
        error.code == msg.ErrorCode.MESSAGE_FORBIDDEN.value) {
      if (blockedByMe) return '你已拉黑对方，解除拉黑后可重试';
      if (send.groupId.isNotEmpty) return '当前无法在群里发言，请检查发言权限';
      return '无法发送，请检查好友关系或聊天权限';
    }
    if (error.source == 'user' &&
        error.code == user.ErrorCode.USER_UNAUTHENTICATED.value) {
      return '登录已过期，请重新登录后重试';
    }
    if (error.source == 'client' || error.source == 'gateway') {
      return '发送未确认，请检查网络后重试';
    }
    return '消息发送失败，请稍后重试';
  }
}
