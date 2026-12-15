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

import 'api.pb.dart' as $1;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class contactServiceBase extends $pb.GeneratedService {
  $async.Future<$1.ContactResponse> installBot(
      $pb.ServerContext ctx, $1.PeerRequest request);
  $async.Future<$1.ContactResponse> get(
      $pb.ServerContext ctx, $1.PeerRequest request);
  $async.Future<$1.ContactResponse> apply(
      $pb.ServerContext ctx, $1.ApplyRequest request);
  $async.Future<$1.ContactResponse> respond(
      $pb.ServerContext ctx, $1.RespondRequest request);
  $async.Future<$1.ContactResponse> remove(
      $pb.ServerContext ctx, $1.PeerRequest request);
  $async.Future<$1.ContactResponse> update(
      $pb.ServerContext ctx, $1.UpdateRequest request);
  $async.Future<$1.ListResponse> list(
      $pb.ServerContext ctx, $1.ListRequest request);
  $async.Future<$1.FriendsResponse> listFriends(
      $pb.ServerContext ctx, $1.FriendsRequest request);
  $async.Future<$1.RelationshipResponse> checkRelationship(
      $pb.ServerContext ctx, $1.RelationshipRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'InstallBot':
        return $1.PeerRequest();
      case 'Get':
        return $1.PeerRequest();
      case 'Apply':
        return $1.ApplyRequest();
      case 'Respond':
        return $1.RespondRequest();
      case 'Remove':
        return $1.PeerRequest();
      case 'Update':
        return $1.UpdateRequest();
      case 'List':
        return $1.ListRequest();
      case 'ListFriends':
        return $1.FriendsRequest();
      case 'CheckRelationship':
        return $1.RelationshipRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'InstallBot':
        return installBot(ctx, request as $1.PeerRequest);
      case 'Get':
        return get(ctx, request as $1.PeerRequest);
      case 'Apply':
        return apply(ctx, request as $1.ApplyRequest);
      case 'Respond':
        return respond(ctx, request as $1.RespondRequest);
      case 'Remove':
        return remove(ctx, request as $1.PeerRequest);
      case 'Update':
        return update(ctx, request as $1.UpdateRequest);
      case 'List':
        return list(ctx, request as $1.ListRequest);
      case 'ListFriends':
        return listFriends(ctx, request as $1.FriendsRequest);
      case 'CheckRelationship':
        return checkRelationship(ctx, request as $1.RelationshipRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => contactServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => contactServiceBase$messageJson;
}
