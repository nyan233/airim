// This is a generated file - do not edit.
//
// Generated from group/api.proto.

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

abstract class groupServiceBase extends $pb.GeneratedService {
  $async.Future<$1.GroupResponse> create(
      $pb.ServerContext ctx, $1.CreateRequest request);
  $async.Future<$1.GroupResponse> get(
      $pb.ServerContext ctx, $1.GroupRequest request);
  $async.Future<$1.GroupResponse> update(
      $pb.ServerContext ctx, $1.UpdateRequest request);
  $async.Future<$1.MemberResponse> addMember(
      $pb.ServerContext ctx, $1.MemberRequest request);
  $async.Future<$1.MemberResponse> removeMember(
      $pb.ServerContext ctx, $1.MemberRequest request);
  $async.Future<$1.MemberResponse> setMember(
      $pb.ServerContext ctx, $1.SetMemberRequest request);
  $async.Future<$1.MembersResponse> listMembers(
      $pb.ServerContext ctx, $1.ListMembersRequest request);
  $async.Future<$1.GroupsResponse> listMyGroups(
      $pb.ServerContext ctx, $1.ListMyGroupsRequest request);
  $async.Future<$1.AccessResponse> checkAccess(
      $pb.ServerContext ctx, $1.AccessRequest request);
  $async.Future<$1.DeliveryResponse> listDeliveryMembers(
      $pb.ServerContext ctx, $1.DeliveryRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Create':
        return $1.CreateRequest();
      case 'Get':
        return $1.GroupRequest();
      case 'Update':
        return $1.UpdateRequest();
      case 'AddMember':
        return $1.MemberRequest();
      case 'RemoveMember':
        return $1.MemberRequest();
      case 'SetMember':
        return $1.SetMemberRequest();
      case 'ListMembers':
        return $1.ListMembersRequest();
      case 'ListMyGroups':
        return $1.ListMyGroupsRequest();
      case 'CheckAccess':
        return $1.AccessRequest();
      case 'ListDeliveryMembers':
        return $1.DeliveryRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Create':
        return create(ctx, request as $1.CreateRequest);
      case 'Get':
        return get(ctx, request as $1.GroupRequest);
      case 'Update':
        return update(ctx, request as $1.UpdateRequest);
      case 'AddMember':
        return addMember(ctx, request as $1.MemberRequest);
      case 'RemoveMember':
        return removeMember(ctx, request as $1.MemberRequest);
      case 'SetMember':
        return setMember(ctx, request as $1.SetMemberRequest);
      case 'ListMembers':
        return listMembers(ctx, request as $1.ListMembersRequest);
      case 'ListMyGroups':
        return listMyGroups(ctx, request as $1.ListMyGroupsRequest);
      case 'CheckAccess':
        return checkAccess(ctx, request as $1.AccessRequest);
      case 'ListDeliveryMembers':
        return listDeliveryMembers(ctx, request as $1.DeliveryRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => groupServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => groupServiceBase$messageJson;
}
