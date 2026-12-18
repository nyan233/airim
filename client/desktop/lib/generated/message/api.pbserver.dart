// This is a generated file - do not edit.
//
// Generated from message/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import '../infra/mq/api.pb.dart' as $1;
import 'api.pb.dart' as $2;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class messageServiceBase extends $pb.GeneratedService {
  $async.Future<$2.MessageResponse> recordCall(
      $pb.ServerContext ctx, $2.RecordCallRequest request);
  $async.Future<$2.MessageResponse> sendAsBot(
      $pb.ServerContext ctx, $2.BotSendRequest request);
  $async.Future<$2.BlockResponse> appendBlock(
      $pb.ServerContext ctx, $2.AppendBlockRequest request);
  $async.Future<$2.BlockResponse> finishStream(
      $pb.ServerContext ctx, $2.FinishStreamRequest request);
  $async.Future<$2.BlocksResponse> listBlocks(
      $pb.ServerContext ctx, $2.ListBlocksRequest request);
  $async.Future<$2.BlockResponse> cancelStream(
      $pb.ServerContext ctx, $2.MessageRequest request);
  $async.Future<$2.MessageResponse> getBotVisibleMessage(
      $pb.ServerContext ctx, $2.BotEvent request);
  $async.Future<$2.BoundaryResponse> getConversationBoundary(
      $pb.ServerContext ctx, $2.BotEvent request);
  $async.Future<$2.MessageResponse> send(
      $pb.ServerContext ctx, $2.SendRequest request);
  $async.Future<$2.MessageResponse> revoke(
      $pb.ServerContext ctx, $2.MessageRequest request);
  $async.Future<$2.PageResponse> sync(
      $pb.ServerContext ctx, $2.SyncRequest request);
  $async.Future<$2.BatchSyncResponse> batchSync(
      $pb.ServerContext ctx, $2.BatchSyncRequest request);
  $async.Future<$1.DeliveryBatchResponse> handlePrivatePush(
      $pb.ServerContext ctx, $1.DeliveryBatchRequest request);
  $async.Future<$2.PageResponse> history(
      $pb.ServerContext ctx, $2.HistoryRequest request);
  $async.Future<$2.CursorResponse> confirmSync(
      $pb.ServerContext ctx, $2.ConfirmSyncRequest request);
  $async.Future<$2.StatusResponse> checkStatus(
      $pb.ServerContext ctx, $2.CheckStatusRequest request);
  $async.Future<$2.ReadResponse> markRead(
      $pb.ServerContext ctx, $2.MarkReadRequest request);
  $async.Future<$2.ReadResponse> getReadState(
      $pb.ServerContext ctx, $2.ConversationRequest request);
  $async.Future<$2.ListResponse> listConversations(
      $pb.ServerContext ctx, $2.ListRequest request);
  $async.Future<$2.ListGroupConversationsResponse> listGroupConversations(
      $pb.ServerContext ctx, $2.ListGroupConversationsRequest request);
  $async.Future<$2.AuthorizeMediaResponse> authorizeMedia(
      $pb.ServerContext ctx, $2.AuthorizeMediaRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'RecordCall':
        return $2.RecordCallRequest();
      case 'SendAsBot':
        return $2.BotSendRequest();
      case 'AppendBlock':
        return $2.AppendBlockRequest();
      case 'FinishStream':
        return $2.FinishStreamRequest();
      case 'ListBlocks':
        return $2.ListBlocksRequest();
      case 'CancelStream':
        return $2.MessageRequest();
      case 'GetBotVisibleMessage':
        return $2.BotEvent();
      case 'GetConversationBoundary':
        return $2.BotEvent();
      case 'Send':
        return $2.SendRequest();
      case 'Revoke':
        return $2.MessageRequest();
      case 'Sync':
        return $2.SyncRequest();
      case 'BatchSync':
        return $2.BatchSyncRequest();
      case 'HandlePrivatePush':
        return $1.DeliveryBatchRequest();
      case 'History':
        return $2.HistoryRequest();
      case 'ConfirmSync':
        return $2.ConfirmSyncRequest();
      case 'CheckStatus':
        return $2.CheckStatusRequest();
      case 'MarkRead':
        return $2.MarkReadRequest();
      case 'GetReadState':
        return $2.ConversationRequest();
      case 'ListConversations':
        return $2.ListRequest();
      case 'ListGroupConversations':
        return $2.ListGroupConversationsRequest();
      case 'AuthorizeMedia':
        return $2.AuthorizeMediaRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'RecordCall':
        return recordCall(ctx, request as $2.RecordCallRequest);
      case 'SendAsBot':
        return sendAsBot(ctx, request as $2.BotSendRequest);
      case 'AppendBlock':
        return appendBlock(ctx, request as $2.AppendBlockRequest);
      case 'FinishStream':
        return finishStream(ctx, request as $2.FinishStreamRequest);
      case 'ListBlocks':
        return listBlocks(ctx, request as $2.ListBlocksRequest);
      case 'CancelStream':
        return cancelStream(ctx, request as $2.MessageRequest);
      case 'GetBotVisibleMessage':
        return getBotVisibleMessage(ctx, request as $2.BotEvent);
      case 'GetConversationBoundary':
        return getConversationBoundary(ctx, request as $2.BotEvent);
      case 'Send':
        return send(ctx, request as $2.SendRequest);
      case 'Revoke':
        return revoke(ctx, request as $2.MessageRequest);
      case 'Sync':
        return sync(ctx, request as $2.SyncRequest);
      case 'BatchSync':
        return batchSync(ctx, request as $2.BatchSyncRequest);
      case 'HandlePrivatePush':
        return handlePrivatePush(ctx, request as $1.DeliveryBatchRequest);
      case 'History':
        return history(ctx, request as $2.HistoryRequest);
      case 'ConfirmSync':
        return confirmSync(ctx, request as $2.ConfirmSyncRequest);
      case 'CheckStatus':
        return checkStatus(ctx, request as $2.CheckStatusRequest);
      case 'MarkRead':
        return markRead(ctx, request as $2.MarkReadRequest);
      case 'GetReadState':
        return getReadState(ctx, request as $2.ConversationRequest);
      case 'ListConversations':
        return listConversations(ctx, request as $2.ListRequest);
      case 'ListGroupConversations':
        return listGroupConversations(
            ctx, request as $2.ListGroupConversationsRequest);
      case 'AuthorizeMedia':
        return authorizeMedia(ctx, request as $2.AuthorizeMediaRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => messageServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => messageServiceBase$messageJson;
}
