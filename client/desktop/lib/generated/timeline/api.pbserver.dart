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

import 'api.pb.dart' as $1;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class timelineServiceBase extends $pb.GeneratedService {
  $async.Future<$1.SettingsResponse> getSettings(
      $pb.ServerContext ctx, $1.SettingsRequest request);
  $async.Future<$1.SettingsResponse> setSettings(
      $pb.ServerContext ctx, $1.SetSettingsRequest request);
  $async.Future<$1.PermissionResponse> getPeerPermission(
      $pb.ServerContext ctx, $1.PeerPermissionRequest request);
  $async.Future<$1.PermissionResponse> setPeerPermission(
      $pb.ServerContext ctx, $1.SetPeerPermissionRequest request);
  $async.Future<$1.PostResponse> publishPost(
      $pb.ServerContext ctx, $1.PublishPostRequest request);
  $async.Future<$1.PostResponse> revokePost(
      $pb.ServerContext ctx, $1.RevokePostRequest request);
  $async.Future<$1.PostResponse> getPost(
      $pb.ServerContext ctx, $1.GetPostRequest request);
  $async.Future<$1.FeedResponse> listFeed(
      $pb.ServerContext ctx, $1.ListFeedRequest request);
  $async.Future<$1.FeedResponse> listUserPosts(
      $pb.ServerContext ctx, $1.ListUserPostsRequest request);
  $async.Future<$1.InteractionsResponse> listLikes(
      $pb.ServerContext ctx, $1.ListInteractionsRequest request);
  $async.Future<$1.InteractionsResponse> listComments(
      $pb.ServerContext ctx, $1.ListInteractionsRequest request);
  $async.Future<$1.InteractionResponse> setLike(
      $pb.ServerContext ctx, $1.SetLikeRequest request);
  $async.Future<$1.InteractionResponse> addComment(
      $pb.ServerContext ctx, $1.AddCommentRequest request);
  $async.Future<$1.NotificationsResponse> listNotifications(
      $pb.ServerContext ctx, $1.ListNotificationsRequest request);
  $async.Future<$1.NotificationsResponse> markNotificationsRead(
      $pb.ServerContext ctx, $1.MarkNotificationsReadRequest request);
  $async.Future<$1.VisibilityResponse> checkVisibility(
      $pb.ServerContext ctx, $1.CheckVisibilityRequest request);
  $async.Future<$1.AuthorizeMediaResponse> authorizeMedia(
      $pb.ServerContext ctx, $1.AuthorizeMediaRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'GetSettings':
        return $1.SettingsRequest();
      case 'SetSettings':
        return $1.SetSettingsRequest();
      case 'GetPeerPermission':
        return $1.PeerPermissionRequest();
      case 'SetPeerPermission':
        return $1.SetPeerPermissionRequest();
      case 'PublishPost':
        return $1.PublishPostRequest();
      case 'RevokePost':
        return $1.RevokePostRequest();
      case 'GetPost':
        return $1.GetPostRequest();
      case 'ListFeed':
        return $1.ListFeedRequest();
      case 'ListUserPosts':
        return $1.ListUserPostsRequest();
      case 'ListLikes':
        return $1.ListInteractionsRequest();
      case 'ListComments':
        return $1.ListInteractionsRequest();
      case 'SetLike':
        return $1.SetLikeRequest();
      case 'AddComment':
        return $1.AddCommentRequest();
      case 'ListNotifications':
        return $1.ListNotificationsRequest();
      case 'MarkNotificationsRead':
        return $1.MarkNotificationsReadRequest();
      case 'CheckVisibility':
        return $1.CheckVisibilityRequest();
      case 'AuthorizeMedia':
        return $1.AuthorizeMediaRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'GetSettings':
        return getSettings(ctx, request as $1.SettingsRequest);
      case 'SetSettings':
        return setSettings(ctx, request as $1.SetSettingsRequest);
      case 'GetPeerPermission':
        return getPeerPermission(ctx, request as $1.PeerPermissionRequest);
      case 'SetPeerPermission':
        return setPeerPermission(ctx, request as $1.SetPeerPermissionRequest);
      case 'PublishPost':
        return publishPost(ctx, request as $1.PublishPostRequest);
      case 'RevokePost':
        return revokePost(ctx, request as $1.RevokePostRequest);
      case 'GetPost':
        return getPost(ctx, request as $1.GetPostRequest);
      case 'ListFeed':
        return listFeed(ctx, request as $1.ListFeedRequest);
      case 'ListUserPosts':
        return listUserPosts(ctx, request as $1.ListUserPostsRequest);
      case 'ListLikes':
        return listLikes(ctx, request as $1.ListInteractionsRequest);
      case 'ListComments':
        return listComments(ctx, request as $1.ListInteractionsRequest);
      case 'SetLike':
        return setLike(ctx, request as $1.SetLikeRequest);
      case 'AddComment':
        return addComment(ctx, request as $1.AddCommentRequest);
      case 'ListNotifications':
        return listNotifications(ctx, request as $1.ListNotificationsRequest);
      case 'MarkNotificationsRead':
        return markNotificationsRead(
            ctx, request as $1.MarkNotificationsReadRequest);
      case 'CheckVisibility':
        return checkVisibility(ctx, request as $1.CheckVisibilityRequest);
      case 'AuthorizeMedia':
        return authorizeMedia(ctx, request as $1.AuthorizeMediaRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => timelineServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => timelineServiceBase$messageJson;
}
