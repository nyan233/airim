import 'dart:async';
import 'dart:io';

import '../core/client_issue.dart';
import '../core/failed_messages.dart';
import '../core/native_core.dart';
import '../core/timeline_api.dart';
import '../generated/bot/api.pbenum.dart' as bot;
import '../generated/common/error.pbenum.dart' as common;
import '../generated/contact/api.pbenum.dart' as contact;
import '../generated/group/api.pbenum.dart' as group;
import '../generated/infra/gateway/api.pbenum.dart' as gateway;
import '../generated/infra/mq/api.pbenum.dart' as mq;
import '../generated/infra/mqtt/api.pbenum.dart' as mqtt;
import '../generated/key/api.pbenum.dart' as keys;
import '../generated/media/api.pbenum.dart' as media;
import '../generated/message/api.pbenum.dart' as msg;
import '../generated/timeline/api.pbenum.dart' as timeline;
import '../generated/user/api.pbenum.dart' as user;
import 'generated/app_localizations.dart';

enum ErrorAction { login, register, scan }

/// Only UI validation can supply a literal message. All other exceptions,
/// including core diagnostics, must resolve to a local resource.
class ValidationError extends FormatException {
  const ValidationError(super.message);
}

extension ErrorMessages on AppLocalizations {
  String errorText(Object error, {ErrorAction? action, String? fallback}) {
    if (error is TimelineCancelled) return reopenPage;
    if (error is ValidationError) return error.message;
    if (error is ClientIssue) {
      return switch (error) {
        ClientIssue.badPrivateAttachment => badPrivateAttachment,
        ClientIssue.fileSizeLimit => fileSizeLimit,
        ClientIssue.coverSizeLimit => coverSizeLimit,
        ClientIssue.incompleteRead => incompleteRead,
        ClientIssue.fileChanged => fileChanged,
        ClientIssue.uploadCancelled => uploadCancelled,
        ClientIssue.uploadIncomplete => uploadIncomplete,
        ClientIssue.missingFileKey => missingFileKey,
        ClientIssue.invalidMetadata => invalidMetadata,
        ClientIssue.accountSwitched => accountSwitched,
        ClientIssue.downloadIncomplete => downloadIncomplete,
        ClientIssue.missingPrivateKey => missingPrivateKey,
        ClientIssue.deviceRevoked => deviceRevoked,
        ClientIssue.identityMismatch => identityMismatch,
        ClientIssue.privateRetryChanged => privateRetryChanged,
        ClientIssue.chooseValidDevices => chooseValidDevices,
        ClientIssue.verifyAgain => verifyAgain,
        ClientIssue.noRecipients => noDeviceKeys,
        ClientIssue.privateTooLarge => privateTooLarge,
        ClientIssue.unsupportedProtocol => unsupportedProtocol,
        ClientIssue.keyStorageFailed => keyStorageFailed,
        ClientIssue.chooseOtherFriend => chooseOtherFriend,
        ClientIssue.botNotInChat => botNotInChat,
        ClientIssue.invalidMedia => invalidMedia,
        ClientIssue.incompleteFile => incompleteFile,
        ClientIssue.postUnavailable => postUnavailable,
        ClientIssue.catalogFailed => catalogFailed,
        ClientIssue.proxyReadFailed => proxyReadFailed,
        ClientIssue.checkDevice => checkDevice,
        ClientIssue.chatClosed => chatClosed,
        ClientIssue.paginationFailed => paginationFailed,
        ClientIssue.visibilityUnavailable => visibilityUnavailable,
      };
    }
    if (error is SocketException || error is TimeoutException) {
      return networkError;
    }
    if (error is! CoreException) return fallback ?? requestFailed;

    // The QR decoder in the Go runtime also reports local validation failures
    // as client/SYSTEM_ERROR. A scan has its own safe, actionable fallback.
    if (error.code == common.ErrorCode.SYSTEM_ERROR.value) {
      if (error.source == 'gateway' && error.httpStatus == 429) {
        return _rateLimit(error);
      }
      if (error.source == 'client') {
        if (action == ErrorAction.scan) return invalidQr;
        return fallback ?? networkError;
      }
      return serviceUnavailable;
    }
    final unknown = fallback ?? requestFailed;
    // Business codes overlap across services. Never branch on diagnostic text.
    return switch (error.source) {
      'gateway' => switch (gateway.ErrorCode.valueOf(error.code)) {
        gateway.ErrorCode.GATEWAY_INVALID_ARGUMENT => invalidRequest,
        gateway.ErrorCode.GATEWAY_NOT_FOUND => notFound,
        gateway.ErrorCode.GATEWAY_CONFLICT => conflict,
        gateway.ErrorCode.GATEWAY_RATE_LIMITED => _rateLimit(error),
        gateway.ErrorCode.GATEWAY_LIMITER_UNAVAILABLE => serviceUnavailable,
        gateway.ErrorCode.GATEWAY_PERMISSION_DENIED => accessDenied,
        gateway.ErrorCode.GATEWAY_UNAUTHENTICATED => sessionExpired,
        _ => unknown,
      },
      'user' => switch (user.ErrorCode.valueOf(error.code)) {
        user.ErrorCode.USER_INVALID_ARGUMENT => switch (action) {
          ErrorAction.register => invalidSignUp,
          ErrorAction.scan => invalidQr,
          _ => invalidRequest,
        },
        user.ErrorCode.USER_UNAUTHENTICATED =>
          action == ErrorAction.login ? badCredentials : sessionExpired,
        user.ErrorCode.USER_NOT_FOUND => userNotFound,
        user.ErrorCode.USER_CONFLICT =>
          action == ErrorAction.register ? accountTaken : userConflict,
        user.ErrorCode.USER_FORBIDDEN => accessDenied,
        user.ErrorCode.USER_ACCOUNT_DISABLED => accountDisabled,
        user.ErrorCode.USER_INVITATION_CODE_INVALID => inviteInvalid,
        user.ErrorCode.USER_INVITATION_CODE_USED => inviteUsed,
        user.ErrorCode.USER_INVITATION_CODE_DISABLED => inviteDisabled,
        _ => unknown,
      },
      'contact' => switch (contact.ErrorCode.valueOf(error.code)) {
        contact.ErrorCode.CONTACT_INVALID_ARGUMENT => invalidRequest,
        contact.ErrorCode.CONTACT_NOT_FOUND => contactMissing,
        contact.ErrorCode.CONTACT_CONFLICT => contactConflict,
        contact.ErrorCode.CONTACT_FORBIDDEN => contactDenied,
        _ => unknown,
      },
      'group' => switch (group.ErrorCode.valueOf(error.code)) {
        group.ErrorCode.GROUP_INVALID_ARGUMENT => invalidRequest,
        group.ErrorCode.GROUP_FORBIDDEN => groupDenied,
        group.ErrorCode.GROUP_NOT_FOUND => groupMissing,
        group.ErrorCode.GROUP_FULL => groupFull,
        group.ErrorCode.GROUP_VERSION_CONFLICT => roomChanged,
        group.ErrorCode.GROUP_MENTION_TARGET_INVALID => roomGone,
        group.ErrorCode.GROUP_REQUEST_CONFLICT => roomBadId,
        _ => unknown,
      },
      'message' => switch (msg.ErrorCode.valueOf(error.code)) {
        msg.ErrorCode.MESSAGE_INVALID_ARGUMENT => messageInvalid,
        msg.ErrorCode.MESSAGE_NOT_FOUND => messageMissing,
        msg.ErrorCode.MESSAGE_FORBIDDEN => sendDenied,
        msg.ErrorCode.MESSAGE_IDEMPOTENCY_CONFLICT => differentRequest,
        msg.ErrorCode.MESSAGE_REVOKE_EXPIRED => recallExpired,
        msg.ErrorCode.MESSAGE_DEVICE_REQUIRED => deviceRequired,
        msg.ErrorCode.MESSAGE_E2EE_REQUIRED => privateRequired,
        msg.ErrorCode.MESSAGE_STREAM_CLOSED => streamClosed,
        msg.ErrorCode.MESSAGE_BLOCK_CONFLICT => conflict,
        _ => unknown,
      },
      'media' => switch (media.ErrorCode.valueOf(error.code)) {
        media.ErrorCode.MEDIA_INVALID_ARGUMENT => mediaInvalid,
        media.ErrorCode.MEDIA_FORBIDDEN => mediaDenied,
        media.ErrorCode.MEDIA_NOT_FOUND => mediaMissing,
        media.ErrorCode.MEDIA_CONFLICT => conflict,
        media.ErrorCode.MEDIA_UNAVAILABLE => mediaUnavailable,
        media.ErrorCode.MEDIA_EXPIRED => mediaExpired,
        media.ErrorCode.MEDIA_REJECTED => mediaRejected,
        _ => unknown,
      },
      'key' => switch (keys.ErrorCode.valueOf(error.code)) {
        keys.ErrorCode.KEY_INVALID_ARGUMENT => invalidRequest,
        keys.ErrorCode.KEY_FORBIDDEN => keyDenied,
        keys.ErrorCode.KEY_NOT_FOUND => keyMissing,
        keys.ErrorCode.KEY_VERSION_CONFLICT => keyChanged,
        keys.ErrorCode.KEY_RECIPIENT_OFFLINE => privateOffline,
        _ => unknown,
      },
      'bot' => switch (bot.ErrorCode.valueOf(error.code)) {
        bot.ErrorCode.BOT_INVALID_ARGUMENT => invalidRequest,
        bot.ErrorCode.BOT_UNAUTHENTICATED => sessionExpired,
        bot.ErrorCode.BOT_FORBIDDEN => botDenied,
        bot.ErrorCode.BOT_NOT_FOUND => botNotFound,
        bot.ErrorCode.BOT_CONFLICT => botConflict,
        bot.ErrorCode.BOT_INVITATION_UNAVAILABLE => botInviteUnavailable,
        bot.ErrorCode.BOT_UNAVAILABLE => botUnavailable,
        _ => unknown,
      },
      'timeline' => switch (timeline.ErrorCode.valueOf(error.code)) {
        timeline.ErrorCode.TIMELINE_INVALID_ARGUMENT => postInvalid,
        timeline.ErrorCode.TIMELINE_POST_UNAVAILABLE => postUnavailable,
        timeline.ErrorCode.TIMELINE_FORBIDDEN => postDenied,
        timeline.ErrorCode.TIMELINE_IDEMPOTENCY_CONFLICT => differentRequest,
        timeline.ErrorCode.TIMELINE_VERSION_CONFLICT => settingsChanged,
        _ => unknown,
      },
      'mqtt' => switch (mqtt.ErrorCode.valueOf(error.code)) {
        mqtt.ErrorCode.MQTT_INVALID_ARGUMENT => invalidRequest,
        mqtt.ErrorCode.MQTT_NOT_FOUND => notFound,
        mqtt.ErrorCode.MQTT_FORBIDDEN => accessDenied,
        mqtt.ErrorCode.MQTT_DEVICE_INACTIVE => deviceInactive,
        mqtt.ErrorCode.MQTT_AUTH_FAILED => sessionExpired,
        mqtt.ErrorCode.MQTT_REPLAY => conflict,
        mqtt.ErrorCode.MQTT_OFFLINE => deviceOfflineError,
        mqtt.ErrorCode.MQTT_BUSY => serviceUnavailable,
        mqtt.ErrorCode.MQTT_VERSION_CONFLICT => conflict,
        _ => unknown,
      },
      'mq' => switch (mq.ErrorCode.valueOf(error.code)) {
        mq.ErrorCode.MQ_INVALID_ARGUMENT => invalidRequest,
        mq.ErrorCode.MQ_NOT_FOUND => notFound,
        mq.ErrorCode.MQ_VERSION_CONFLICT => conflict,
        mq.ErrorCode.MQ_BUSY => serviceUnavailable,
        mq.ErrorCode.MQ_PAUSED => serviceUnavailable,
        mq.ErrorCode.MQ_CAPACITY_EXCEEDED => serviceUnavailable,
        mq.ErrorCode.MQ_ORDER_CONFLICT => conflict,
        mq.ErrorCode.MQ_HISTORY_LOST => notFound,
        mq.ErrorCode.MQ_PERMISSION_DENIED => accessDenied,
        _ => unknown,
      },
      _ => unknown,
    };
  }

  String _rateLimit(CoreException error) {
    final seconds = int.tryParse(error.retryAfter);
    return seconds != null && seconds > 0 ? waitSeconds(seconds) : tooFrequent;
  }

  String failedSendReason(FailedSend failure) {
    final status = failure.error;
    if (status.source == 'message' &&
        status.code == msg.ErrorCode.MESSAGE_FORBIDDEN.value) {
      if (failure.blockedByMe) return blockedByMe;
      if (failure.send.groupId.isNotEmpty) return groupSendDenied;
    }
    final connection = status.source == 'client' || status.source == 'gateway';
    return errorText(
      CoreException.fromStatus(status),
      fallback: connection ? unconfirmed : sendFailed,
    );
  }
}
