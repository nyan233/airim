// This is a generated file - do not edit.
//
// Generated from timeline/api.proto.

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

abstract class timelineServiceBase extends $pb.GeneratedService {
  $async.Future<$0.SettingsResponse> getSettings(
      $pb.ServerContext ctx, $0.SettingsRequest request);
  $async.Future<$0.SettingsResponse> setSettings(
      $pb.ServerContext ctx, $0.SetSettingsRequest request);
  $async.Future<$0.PermissionResponse> getPeerPermission(
      $pb.ServerContext ctx, $0.PeerPermissionRequest request);
  $async.Future<$0.PermissionResponse> setPeerPermission(
      $pb.ServerContext ctx, $0.SetPeerPermissionRequest request);
  $async.Future<$0.PostResponse> publishPost(
      $pb.ServerContext ctx, $0.PublishPostRequest request);
  $async.Future<$0.PostResponse> revokePost(
      $pb.ServerContext ctx, $0.RevokePostRequest request);
  $async.Future<$0.PostResponse> getPost(
      $pb.ServerContext ctx, $0.GetPostRequest request);
  $async.Future<$0.FeedResponse> listFeed(
      $pb.ServerContext ctx, $0.ListFeedRequest request);
  $async.Future<$0.FeedResponse> listUserPosts(
      $pb.ServerContext ctx, $0.ListUserPostsRequest request);
  $async.Future<$0.InteractionsResponse> listLikes(
      $pb.ServerContext ctx, $0.ListInteractionsRequest request);
  $async.Future<$0.InteractionsResponse> listComments(
      $pb.ServerContext ctx, $0.ListInteractionsRequest request);
  $async.Future<$0.InteractionResponse> setLike(
      $pb.ServerContext ctx, $0.SetLikeRequest request);
  $async.Future<$0.InteractionResponse> addComment(
      $pb.ServerContext ctx, $0.AddCommentRequest request);
  $async.Future<$0.NotificationsResponse> listNotifications(
      $pb.ServerContext ctx, $0.ListNotificationsRequest request);
  $async.Future<$0.NotificationsResponse> markNotificationsRead(
      $pb.ServerContext ctx, $0.MarkNotificationsReadRequest request);
  $async.Future<$0.VisibilityResponse> checkVisibility(
      $pb.ServerContext ctx, $0.CheckVisibilityRequest request);
  $async.Future<$0.AuthorizeMediaResponse> authorizeMedia(
      $pb.ServerContext ctx, $0.AuthorizeMediaRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'GetSettings':
        return $0.SettingsRequest();
      case 'SetSettings':
        return $0.SetSettingsRequest();
      case 'GetPeerPermission':
        return $0.PeerPermissionRequest();
      case 'SetPeerPermission':
        return $0.SetPeerPermissionRequest();
      case 'PublishPost':
        return $0.PublishPostRequest();
      case 'RevokePost':
        return $0.RevokePostRequest();
      case 'GetPost':
        return $0.GetPostRequest();
      case 'ListFeed':
        return $0.ListFeedRequest();
      case 'ListUserPosts':
        return $0.ListUserPostsRequest();
      case 'ListLikes':
        return $0.ListInteractionsRequest();
      case 'ListComments':
        return $0.ListInteractionsRequest();
      case 'SetLike':
        return $0.SetLikeRequest();
      case 'AddComment':
        return $0.AddCommentRequest();
      case 'ListNotifications':
        return $0.ListNotificationsRequest();
      case 'MarkNotificationsRead':
        return $0.MarkNotificationsReadRequest();
      case 'CheckVisibility':
        return $0.CheckVisibilityRequest();
      case 'AuthorizeMedia':
        return $0.AuthorizeMediaRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'GetSettings':
        return getSettings(ctx, request as $0.SettingsRequest);
      case 'SetSettings':
        return setSettings(ctx, request as $0.SetSettingsRequest);
      case 'GetPeerPermission':
        return getPeerPermission(ctx, request as $0.PeerPermissionRequest);
      case 'SetPeerPermission':
        return setPeerPermission(ctx, request as $0.SetPeerPermissionRequest);
      case 'PublishPost':
        return publishPost(ctx, request as $0.PublishPostRequest);
      case 'RevokePost':
        return revokePost(ctx, request as $0.RevokePostRequest);
      case 'GetPost':
        return getPost(ctx, request as $0.GetPostRequest);
      case 'ListFeed':
        return listFeed(ctx, request as $0.ListFeedRequest);
      case 'ListUserPosts':
        return listUserPosts(ctx, request as $0.ListUserPostsRequest);
      case 'ListLikes':
        return listLikes(ctx, request as $0.ListInteractionsRequest);
      case 'ListComments':
        return listComments(ctx, request as $0.ListInteractionsRequest);
      case 'SetLike':
        return setLike(ctx, request as $0.SetLikeRequest);
      case 'AddComment':
        return addComment(ctx, request as $0.AddCommentRequest);
      case 'ListNotifications':
        return listNotifications(ctx, request as $0.ListNotificationsRequest);
      case 'MarkNotificationsRead':
        return markNotificationsRead(
            ctx, request as $0.MarkNotificationsReadRequest);
      case 'CheckVisibility':
        return checkVisibility(ctx, request as $0.CheckVisibilityRequest);
      case 'AuthorizeMedia':
        return authorizeMedia(ctx, request as $0.AuthorizeMediaRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => timelineServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => timelineServiceBase$messageJson;
}
