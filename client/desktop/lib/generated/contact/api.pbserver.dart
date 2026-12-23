// This is a generated file - do not edit.
//
// Generated from contact/api.proto.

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

abstract class contactServiceBase extends $pb.GeneratedService {
  $async.Future<$2.ContactResponse> installBot(
      $pb.ServerContext ctx, $2.PeerRequest request);
  $async.Future<$2.ContactResponse> get(
      $pb.ServerContext ctx, $2.PeerRequest request);
  $async.Future<$2.ContactResponse> apply(
      $pb.ServerContext ctx, $2.ApplyRequest request);
  $async.Future<$2.ContactResponse> respond(
      $pb.ServerContext ctx, $2.RespondRequest request);
  $async.Future<$2.ContactResponse> remove(
      $pb.ServerContext ctx, $2.PeerRequest request);
  $async.Future<$2.ContactResponse> update(
      $pb.ServerContext ctx, $2.UpdateRequest request);
  $async.Future<$2.ListResponse> list(
      $pb.ServerContext ctx, $2.ListRequest request);
  $async.Future<$2.FriendsResponse> listFriends(
      $pb.ServerContext ctx, $2.FriendsRequest request);
  $async.Future<$2.RelationshipResponse> checkRelationship(
      $pb.ServerContext ctx, $2.RelationshipRequest request);
  $async.Future<$1.DeliveryResponse> handleNotification(
      $pb.ServerContext ctx, $1.DeliveryRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'InstallBot':
        return $2.PeerRequest();
      case 'Get':
        return $2.PeerRequest();
      case 'Apply':
        return $2.ApplyRequest();
      case 'Respond':
        return $2.RespondRequest();
      case 'Remove':
        return $2.PeerRequest();
      case 'Update':
        return $2.UpdateRequest();
      case 'List':
        return $2.ListRequest();
      case 'ListFriends':
        return $2.FriendsRequest();
      case 'CheckRelationship':
        return $2.RelationshipRequest();
      case 'HandleNotification':
        return $1.DeliveryRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'InstallBot':
        return installBot(ctx, request as $2.PeerRequest);
      case 'Get':
        return get(ctx, request as $2.PeerRequest);
      case 'Apply':
        return apply(ctx, request as $2.ApplyRequest);
      case 'Respond':
        return respond(ctx, request as $2.RespondRequest);
      case 'Remove':
        return remove(ctx, request as $2.PeerRequest);
      case 'Update':
        return update(ctx, request as $2.UpdateRequest);
      case 'List':
        return list(ctx, request as $2.ListRequest);
      case 'ListFriends':
        return listFriends(ctx, request as $2.FriendsRequest);
      case 'CheckRelationship':
        return checkRelationship(ctx, request as $2.RelationshipRequest);
      case 'HandleNotification':
        return handleNotification(ctx, request as $1.DeliveryRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => contactServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => contactServiceBase$messageJson;
}
