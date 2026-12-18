// This is a generated file - do not edit.
//
// Generated from call/api.proto.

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

abstract class callServiceBase extends $pb.GeneratedService {
  $async.Future<$1.CallResponse> invite(
      $pb.ServerContext ctx, $1.InviteRequest request);
  $async.Future<$1.CallResponse> accept(
      $pb.ServerContext ctx, $1.ActionRequest request);
  $async.Future<$1.CallResponse> reject(
      $pb.ServerContext ctx, $1.ActionRequest request);
  $async.Future<$1.CallResponse> hangup(
      $pb.ServerContext ctx, $1.ActionRequest request);
  $async.Future<$1.CallResponse> signal(
      $pb.ServerContext ctx, $1.SignalRequest request);
  $async.Future<$1.CallResponse> sync(
      $pb.ServerContext ctx, $1.SyncRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Invite':
        return $1.InviteRequest();
      case 'Accept':
        return $1.ActionRequest();
      case 'Reject':
        return $1.ActionRequest();
      case 'Hangup':
        return $1.ActionRequest();
      case 'Signal':
        return $1.SignalRequest();
      case 'Sync':
        return $1.SyncRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Invite':
        return invite(ctx, request as $1.InviteRequest);
      case 'Accept':
        return accept(ctx, request as $1.ActionRequest);
      case 'Reject':
        return reject(ctx, request as $1.ActionRequest);
      case 'Hangup':
        return hangup(ctx, request as $1.ActionRequest);
      case 'Signal':
        return signal(ctx, request as $1.SignalRequest);
      case 'Sync':
        return sync(ctx, request as $1.SyncRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => callServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => callServiceBase$messageJson;
}
