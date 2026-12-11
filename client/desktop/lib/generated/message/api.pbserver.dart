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

import 'api.pb.dart' as $0;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class messageServiceBase extends $pb.GeneratedService {
  $async.Future<$0.MessageResponse> send(
      $pb.ServerContext ctx, $0.SendRequest request);
  $async.Future<$0.MessageResponse> revoke(
      $pb.ServerContext ctx, $0.MessageRequest request);
  $async.Future<$0.PageResponse> sync(
      $pb.ServerContext ctx, $0.SyncRequest request);
  $async.Future<$0.PageResponse> history(
      $pb.ServerContext ctx, $0.HistoryRequest request);
  $async.Future<$0.CursorResponse> confirmSync(
      $pb.ServerContext ctx, $0.ConfirmSyncRequest request);
  $async.Future<$0.StatusResponse> checkStatus(
      $pb.ServerContext ctx, $0.CheckStatusRequest request);
  $async.Future<$0.ReadResponse> markRead(
      $pb.ServerContext ctx, $0.MarkReadRequest request);
  $async.Future<$0.ReadResponse> getReadState(
      $pb.ServerContext ctx, $0.ConversationRequest request);
  $async.Future<$0.ListResponse> listConversations(
      $pb.ServerContext ctx, $0.ListRequest request);
  $async.Future<$0.ListGroupConversationsResponse> listGroupConversations(
      $pb.ServerContext ctx, $0.ListGroupConversationsRequest request);
  $async.Future<$0.AuthorizeMediaResponse> authorizeMedia(
      $pb.ServerContext ctx, $0.AuthorizeMediaRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Send':
        return $0.SendRequest();
      case 'Revoke':
        return $0.MessageRequest();
      case 'Sync':
        return $0.SyncRequest();
      case 'History':
        return $0.HistoryRequest();
      case 'ConfirmSync':
        return $0.ConfirmSyncRequest();
      case 'CheckStatus':
        return $0.CheckStatusRequest();
      case 'MarkRead':
        return $0.MarkReadRequest();
      case 'GetReadState':
        return $0.ConversationRequest();
      case 'ListConversations':
        return $0.ListRequest();
      case 'ListGroupConversations':
        return $0.ListGroupConversationsRequest();
      case 'AuthorizeMedia':
        return $0.AuthorizeMediaRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Send':
        return send(ctx, request as $0.SendRequest);
      case 'Revoke':
        return revoke(ctx, request as $0.MessageRequest);
      case 'Sync':
        return sync(ctx, request as $0.SyncRequest);
      case 'History':
        return history(ctx, request as $0.HistoryRequest);
      case 'ConfirmSync':
        return confirmSync(ctx, request as $0.ConfirmSyncRequest);
      case 'CheckStatus':
        return checkStatus(ctx, request as $0.CheckStatusRequest);
      case 'MarkRead':
        return markRead(ctx, request as $0.MarkReadRequest);
      case 'GetReadState':
        return getReadState(ctx, request as $0.ConversationRequest);
      case 'ListConversations':
        return listConversations(ctx, request as $0.ListRequest);
      case 'ListGroupConversations':
        return listGroupConversations(
            ctx, request as $0.ListGroupConversationsRequest);
      case 'AuthorizeMedia':
        return authorizeMedia(ctx, request as $0.AuthorizeMediaRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => messageServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => messageServiceBase$messageJson;
}
