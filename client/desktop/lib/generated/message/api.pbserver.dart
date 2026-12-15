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

import 'api.pb.dart' as $1;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class messageServiceBase extends $pb.GeneratedService {
  $async.Future<$1.MessageResponse> sendAsBot(
      $pb.ServerContext ctx, $1.BotSendRequest request);
  $async.Future<$1.BlockResponse> appendBlock(
      $pb.ServerContext ctx, $1.AppendBlockRequest request);
  $async.Future<$1.BlockResponse> finishStream(
      $pb.ServerContext ctx, $1.FinishStreamRequest request);
  $async.Future<$1.BlocksResponse> listBlocks(
      $pb.ServerContext ctx, $1.ListBlocksRequest request);
  $async.Future<$1.BlockResponse> cancelStream(
      $pb.ServerContext ctx, $1.MessageRequest request);
  $async.Future<$1.MessageResponse> getBotVisibleMessage(
      $pb.ServerContext ctx, $1.BotEvent request);
  $async.Future<$1.BoundaryResponse> getConversationBoundary(
      $pb.ServerContext ctx, $1.BotEvent request);
  $async.Future<$1.MessageResponse> send(
      $pb.ServerContext ctx, $1.SendRequest request);
  $async.Future<$1.MessageResponse> revoke(
      $pb.ServerContext ctx, $1.MessageRequest request);
  $async.Future<$1.PageResponse> sync(
      $pb.ServerContext ctx, $1.SyncRequest request);
  $async.Future<$1.PageResponse> history(
      $pb.ServerContext ctx, $1.HistoryRequest request);
  $async.Future<$1.CursorResponse> confirmSync(
      $pb.ServerContext ctx, $1.ConfirmSyncRequest request);
  $async.Future<$1.StatusResponse> checkStatus(
      $pb.ServerContext ctx, $1.CheckStatusRequest request);
  $async.Future<$1.ReadResponse> markRead(
      $pb.ServerContext ctx, $1.MarkReadRequest request);
  $async.Future<$1.ReadResponse> getReadState(
      $pb.ServerContext ctx, $1.ConversationRequest request);
  $async.Future<$1.ListResponse> listConversations(
      $pb.ServerContext ctx, $1.ListRequest request);
  $async.Future<$1.ListGroupConversationsResponse> listGroupConversations(
      $pb.ServerContext ctx, $1.ListGroupConversationsRequest request);
  $async.Future<$1.AuthorizeMediaResponse> authorizeMedia(
      $pb.ServerContext ctx, $1.AuthorizeMediaRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'SendAsBot':
        return $1.BotSendRequest();
      case 'AppendBlock':
        return $1.AppendBlockRequest();
      case 'FinishStream':
        return $1.FinishStreamRequest();
      case 'ListBlocks':
        return $1.ListBlocksRequest();
      case 'CancelStream':
        return $1.MessageRequest();
      case 'GetBotVisibleMessage':
        return $1.BotEvent();
      case 'GetConversationBoundary':
        return $1.BotEvent();
      case 'Send':
        return $1.SendRequest();
      case 'Revoke':
        return $1.MessageRequest();
      case 'Sync':
        return $1.SyncRequest();
      case 'History':
        return $1.HistoryRequest();
      case 'ConfirmSync':
        return $1.ConfirmSyncRequest();
      case 'CheckStatus':
        return $1.CheckStatusRequest();
      case 'MarkRead':
        return $1.MarkReadRequest();
      case 'GetReadState':
        return $1.ConversationRequest();
      case 'ListConversations':
        return $1.ListRequest();
      case 'ListGroupConversations':
        return $1.ListGroupConversationsRequest();
      case 'AuthorizeMedia':
        return $1.AuthorizeMediaRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'SendAsBot':
        return sendAsBot(ctx, request as $1.BotSendRequest);
      case 'AppendBlock':
        return appendBlock(ctx, request as $1.AppendBlockRequest);
      case 'FinishStream':
        return finishStream(ctx, request as $1.FinishStreamRequest);
      case 'ListBlocks':
        return listBlocks(ctx, request as $1.ListBlocksRequest);
      case 'CancelStream':
        return cancelStream(ctx, request as $1.MessageRequest);
      case 'GetBotVisibleMessage':
        return getBotVisibleMessage(ctx, request as $1.BotEvent);
      case 'GetConversationBoundary':
        return getConversationBoundary(ctx, request as $1.BotEvent);
      case 'Send':
        return send(ctx, request as $1.SendRequest);
      case 'Revoke':
        return revoke(ctx, request as $1.MessageRequest);
      case 'Sync':
        return sync(ctx, request as $1.SyncRequest);
      case 'History':
        return history(ctx, request as $1.HistoryRequest);
      case 'ConfirmSync':
        return confirmSync(ctx, request as $1.ConfirmSyncRequest);
      case 'CheckStatus':
        return checkStatus(ctx, request as $1.CheckStatusRequest);
      case 'MarkRead':
        return markRead(ctx, request as $1.MarkReadRequest);
      case 'GetReadState':
        return getReadState(ctx, request as $1.ConversationRequest);
      case 'ListConversations':
        return listConversations(ctx, request as $1.ListRequest);
      case 'ListGroupConversations':
        return listGroupConversations(
            ctx, request as $1.ListGroupConversationsRequest);
      case 'AuthorizeMedia':
        return authorizeMedia(ctx, request as $1.AuthorizeMediaRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => messageServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => messageServiceBase$messageJson;
}
