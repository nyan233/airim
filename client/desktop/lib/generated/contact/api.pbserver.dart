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

import 'api.pb.dart' as $0;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class contactServiceBase extends $pb.GeneratedService {
  $async.Future<$0.ContactResponse> get(
      $pb.ServerContext ctx, $0.PeerRequest request);
  $async.Future<$0.ContactResponse> apply(
      $pb.ServerContext ctx, $0.ApplyRequest request);
  $async.Future<$0.ContactResponse> respond(
      $pb.ServerContext ctx, $0.RespondRequest request);
  $async.Future<$0.ContactResponse> remove(
      $pb.ServerContext ctx, $0.PeerRequest request);
  $async.Future<$0.ContactResponse> update(
      $pb.ServerContext ctx, $0.UpdateRequest request);
  $async.Future<$0.ListResponse> list(
      $pb.ServerContext ctx, $0.ListRequest request);
  $async.Future<$0.FriendsResponse> listFriends(
      $pb.ServerContext ctx, $0.FriendsRequest request);
  $async.Future<$0.RelationshipResponse> checkRelationship(
      $pb.ServerContext ctx, $0.RelationshipRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Get':
        return $0.PeerRequest();
      case 'Apply':
        return $0.ApplyRequest();
      case 'Respond':
        return $0.RespondRequest();
      case 'Remove':
        return $0.PeerRequest();
      case 'Update':
        return $0.UpdateRequest();
      case 'List':
        return $0.ListRequest();
      case 'ListFriends':
        return $0.FriendsRequest();
      case 'CheckRelationship':
        return $0.RelationshipRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Get':
        return get(ctx, request as $0.PeerRequest);
      case 'Apply':
        return apply(ctx, request as $0.ApplyRequest);
      case 'Respond':
        return respond(ctx, request as $0.RespondRequest);
      case 'Remove':
        return remove(ctx, request as $0.PeerRequest);
      case 'Update':
        return update(ctx, request as $0.UpdateRequest);
      case 'List':
        return list(ctx, request as $0.ListRequest);
      case 'ListFriends':
        return listFriends(ctx, request as $0.FriendsRequest);
      case 'CheckRelationship':
        return checkRelationship(ctx, request as $0.RelationshipRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => contactServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => contactServiceBase$messageJson;
}
