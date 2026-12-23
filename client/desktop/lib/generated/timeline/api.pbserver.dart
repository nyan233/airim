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

import '../infra/mq/api.pb.dart' as $1;
import 'api.pb.dart' as $2;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class timelineServiceBase extends $pb.GeneratedService {
  $async.Future<$2.SettingsResponse> getSettings(
      $pb.ServerContext ctx, $2.SettingsRequest request);
  $async.Future<$2.SettingsResponse> setSettings(
      $pb.ServerContext ctx, $2.SetSettingsRequest request);
  $async.Future<$2.PermissionResponse> getPeerPermission(
      $pb.ServerContext ctx, $2.PeerPermissionRequest request);
  $async.Future<$2.PermissionResponse> setPeerPermission(
      $pb.ServerContext ctx, $2.SetPeerPermissionRequest request);
  $async.Future<$2.PostResponse> publishPost(
      $pb.ServerContext ctx, $2.PublishPostRequest request);
  $async.Future<$2.PostResponse> revokePost(
      $pb.ServerContext ctx, $2.RevokePostRequest request);
  $async.Future<$2.PostResponse> getPost(
      $pb.ServerContext ctx, $2.GetPostRequest request);
  $async.Future<$2.FeedResponse> listFeed(
      $pb.ServerContext ctx, $2.ListFeedRequest request);
  $async.Future<$2.FeedResponse> listUserPosts(
      $pb.ServerContext ctx, $2.ListUserPostsRequest request);
  $async.Future<$2.InteractionsResponse> listLikes(
      $pb.ServerContext ctx, $2.ListInteractionsRequest request);
  $async.Future<$2.InteractionsResponse> listComments(
      $pb.ServerContext ctx, $2.ListInteractionsRequest request);
  $async.Future<$2.InteractionResponse> setLike(
      $pb.ServerContext ctx, $2.SetLikeRequest request);
  $async.Future<$2.InteractionResponse> addComment(
      $pb.ServerContext ctx, $2.AddCommentRequest request);
  $async.Future<$2.NotificationsResponse> listNotifications(
      $pb.ServerContext ctx, $2.ListNotificationsRequest request);
  $async.Future<$2.NotificationsResponse> markNotificationsRead(
      $pb.ServerContext ctx, $2.MarkNotificationsReadRequest request);
  $async.Future<$2.VisibilityResponse> checkVisibility(
      $pb.ServerContext ctx, $2.CheckVisibilityRequest request);
  $async.Future<$2.AuthorizeMediaResponse> authorizeMedia(
      $pb.ServerContext ctx, $2.AuthorizeMediaRequest request);
  $async.Future<$1.DeliveryResponse> handleNotification(
      $pb.ServerContext ctx, $1.DeliveryRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'GetSettings':
        return $2.SettingsRequest();
      case 'SetSettings':
        return $2.SetSettingsRequest();
      case 'GetPeerPermission':
        return $2.PeerPermissionRequest();
      case 'SetPeerPermission':
        return $2.SetPeerPermissionRequest();
      case 'PublishPost':
        return $2.PublishPostRequest();
      case 'RevokePost':
        return $2.RevokePostRequest();
      case 'GetPost':
        return $2.GetPostRequest();
      case 'ListFeed':
        return $2.ListFeedRequest();
      case 'ListUserPosts':
        return $2.ListUserPostsRequest();
      case 'ListLikes':
        return $2.ListInteractionsRequest();
      case 'ListComments':
        return $2.ListInteractionsRequest();
      case 'SetLike':
        return $2.SetLikeRequest();
      case 'AddComment':
        return $2.AddCommentRequest();
      case 'ListNotifications':
        return $2.ListNotificationsRequest();
      case 'MarkNotificationsRead':
        return $2.MarkNotificationsReadRequest();
      case 'CheckVisibility':
        return $2.CheckVisibilityRequest();
      case 'AuthorizeMedia':
        return $2.AuthorizeMediaRequest();
      case 'HandleNotification':
        return $1.DeliveryRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'GetSettings':
        return getSettings(ctx, request as $2.SettingsRequest);
      case 'SetSettings':
        return setSettings(ctx, request as $2.SetSettingsRequest);
      case 'GetPeerPermission':
        return getPeerPermission(ctx, request as $2.PeerPermissionRequest);
      case 'SetPeerPermission':
        return setPeerPermission(ctx, request as $2.SetPeerPermissionRequest);
      case 'PublishPost':
        return publishPost(ctx, request as $2.PublishPostRequest);
      case 'RevokePost':
        return revokePost(ctx, request as $2.RevokePostRequest);
      case 'GetPost':
        return getPost(ctx, request as $2.GetPostRequest);
      case 'ListFeed':
        return listFeed(ctx, request as $2.ListFeedRequest);
      case 'ListUserPosts':
        return listUserPosts(ctx, request as $2.ListUserPostsRequest);
      case 'ListLikes':
        return listLikes(ctx, request as $2.ListInteractionsRequest);
      case 'ListComments':
        return listComments(ctx, request as $2.ListInteractionsRequest);
      case 'SetLike':
        return setLike(ctx, request as $2.SetLikeRequest);
      case 'AddComment':
        return addComment(ctx, request as $2.AddCommentRequest);
      case 'ListNotifications':
        return listNotifications(ctx, request as $2.ListNotificationsRequest);
      case 'MarkNotificationsRead':
        return markNotificationsRead(
            ctx, request as $2.MarkNotificationsReadRequest);
      case 'CheckVisibility':
        return checkVisibility(ctx, request as $2.CheckVisibilityRequest);
      case 'AuthorizeMedia':
        return authorizeMedia(ctx, request as $2.AuthorizeMediaRequest);
      case 'HandleNotification':
        return handleNotification(ctx, request as $1.DeliveryRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => timelineServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => timelineServiceBase$messageJson;
}
