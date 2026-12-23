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

import '../infra/cronjob/api.pb.dart' as $2;
import '../infra/mq/api.pb.dart' as $1;
import 'api.pb.dart' as $3;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class messageServiceBase extends $pb.GeneratedService {
  $async.Future<$3.MessageResponse> recordCall(
      $pb.ServerContext ctx, $3.RecordCallRequest request);
  $async.Future<$3.MessageResponse> sendAsBot(
      $pb.ServerContext ctx, $3.BotSendRequest request);
  $async.Future<$3.BlockResponse> appendBlock(
      $pb.ServerContext ctx, $3.AppendBlockRequest request);
  $async.Future<$3.BlockResponse> finishStream(
      $pb.ServerContext ctx, $3.FinishStreamRequest request);
  $async.Future<$3.BlocksResponse> listBlocks(
      $pb.ServerContext ctx, $3.ListBlocksRequest request);
  $async.Future<$3.BlockResponse> cancelStream(
      $pb.ServerContext ctx, $3.MessageRequest request);
  $async.Future<$3.MessageResponse> getBotVisibleMessage(
      $pb.ServerContext ctx, $3.BotEvent request);
  $async.Future<$3.BoundaryResponse> getConversationBoundary(
      $pb.ServerContext ctx, $3.BotEvent request);
  $async.Future<$3.MessageResponse> send(
      $pb.ServerContext ctx, $3.SendRequest request);
  $async.Future<$3.MessageResponse> revoke(
      $pb.ServerContext ctx, $3.MessageRequest request);
  $async.Future<$3.PageResponse> sync(
      $pb.ServerContext ctx, $3.SyncRequest request);
  $async.Future<$3.BatchSyncResponse> batchSync(
      $pb.ServerContext ctx, $3.BatchSyncRequest request);
  $async.Future<$1.DeliveryBatchResponse> handlePrivatePush(
      $pb.ServerContext ctx, $1.DeliveryBatchRequest request);
  $async.Future<$1.DeliveryBatchResponse> handleGroupPush(
      $pb.ServerContext ctx, $1.DeliveryBatchRequest request);
  $async.Future<$3.PageResponse> history(
      $pb.ServerContext ctx, $3.HistoryRequest request);
  $async.Future<$3.CursorResponse> confirmSync(
      $pb.ServerContext ctx, $3.ConfirmSyncRequest request);
  $async.Future<$3.StatusResponse> checkStatus(
      $pb.ServerContext ctx, $3.CheckStatusRequest request);
  $async.Future<$3.ReadResponse> markRead(
      $pb.ServerContext ctx, $3.MarkReadRequest request);
  $async.Future<$3.ReadResponse> getReadState(
      $pb.ServerContext ctx, $3.ConversationRequest request);
  $async.Future<$3.ListResponse> listConversations(
      $pb.ServerContext ctx, $3.ListRequest request);
  $async.Future<$3.ListGroupConversationsResponse> listGroupConversations(
      $pb.ServerContext ctx, $3.ListGroupConversationsRequest request);
  $async.Future<$3.AuthorizeMediaResponse> authorizeMedia(
      $pb.ServerContext ctx, $3.AuthorizeMediaRequest request);
  $async.Future<$2.ExecuteResponse> executeCronJob(
      $pb.ServerContext ctx, $2.ExecuteRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'RecordCall':
        return $3.RecordCallRequest();
      case 'SendAsBot':
        return $3.BotSendRequest();
      case 'AppendBlock':
        return $3.AppendBlockRequest();
      case 'FinishStream':
        return $3.FinishStreamRequest();
      case 'ListBlocks':
        return $3.ListBlocksRequest();
      case 'CancelStream':
        return $3.MessageRequest();
      case 'GetBotVisibleMessage':
        return $3.BotEvent();
      case 'GetConversationBoundary':
        return $3.BotEvent();
      case 'Send':
        return $3.SendRequest();
      case 'Revoke':
        return $3.MessageRequest();
      case 'Sync':
        return $3.SyncRequest();
      case 'BatchSync':
        return $3.BatchSyncRequest();
      case 'HandlePrivatePush':
        return $1.DeliveryBatchRequest();
      case 'HandleGroupPush':
        return $1.DeliveryBatchRequest();
      case 'History':
        return $3.HistoryRequest();
      case 'ConfirmSync':
        return $3.ConfirmSyncRequest();
      case 'CheckStatus':
        return $3.CheckStatusRequest();
      case 'MarkRead':
        return $3.MarkReadRequest();
      case 'GetReadState':
        return $3.ConversationRequest();
      case 'ListConversations':
        return $3.ListRequest();
      case 'ListGroupConversations':
        return $3.ListGroupConversationsRequest();
      case 'AuthorizeMedia':
        return $3.AuthorizeMediaRequest();
      case 'ExecuteCronJob':
        return $2.ExecuteRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'RecordCall':
        return recordCall(ctx, request as $3.RecordCallRequest);
      case 'SendAsBot':
        return sendAsBot(ctx, request as $3.BotSendRequest);
      case 'AppendBlock':
        return appendBlock(ctx, request as $3.AppendBlockRequest);
      case 'FinishStream':
        return finishStream(ctx, request as $3.FinishStreamRequest);
      case 'ListBlocks':
        return listBlocks(ctx, request as $3.ListBlocksRequest);
      case 'CancelStream':
        return cancelStream(ctx, request as $3.MessageRequest);
      case 'GetBotVisibleMessage':
        return getBotVisibleMessage(ctx, request as $3.BotEvent);
      case 'GetConversationBoundary':
        return getConversationBoundary(ctx, request as $3.BotEvent);
      case 'Send':
        return send(ctx, request as $3.SendRequest);
      case 'Revoke':
        return revoke(ctx, request as $3.MessageRequest);
      case 'Sync':
        return sync(ctx, request as $3.SyncRequest);
      case 'BatchSync':
        return batchSync(ctx, request as $3.BatchSyncRequest);
      case 'HandlePrivatePush':
        return handlePrivatePush(ctx, request as $1.DeliveryBatchRequest);
      case 'HandleGroupPush':
        return handleGroupPush(ctx, request as $1.DeliveryBatchRequest);
      case 'History':
        return history(ctx, request as $3.HistoryRequest);
      case 'ConfirmSync':
        return confirmSync(ctx, request as $3.ConfirmSyncRequest);
      case 'CheckStatus':
        return checkStatus(ctx, request as $3.CheckStatusRequest);
      case 'MarkRead':
        return markRead(ctx, request as $3.MarkReadRequest);
      case 'GetReadState':
        return getReadState(ctx, request as $3.ConversationRequest);
      case 'ListConversations':
        return listConversations(ctx, request as $3.ListRequest);
      case 'ListGroupConversations':
        return listGroupConversations(
            ctx, request as $3.ListGroupConversationsRequest);
      case 'AuthorizeMedia':
        return authorizeMedia(ctx, request as $3.AuthorizeMediaRequest);
      case 'ExecuteCronJob':
        return executeCronJob(ctx, request as $2.ExecuteRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => messageServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => messageServiceBase$messageJson;
}
