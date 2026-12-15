// This is a generated file - do not edit.
//
// Generated from key/api.proto.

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

abstract class keyServiceBase extends $pb.GeneratedService {
  $async.Future<$1.BundleResponse> publish(
      $pb.ServerContext ctx, $1.PublishRequest request);
  $async.Future<$1.BundleResponse> revoke(
      $pb.ServerContext ctx, $1.RevokeRequest request);
  $async.Future<$1.ListResponse> list(
      $pb.ServerContext ctx, $1.ListRequest request);
  $async.Future<$1.CheckRecipientsResponse> checkRecipients(
      $pb.ServerContext ctx, $1.CheckRecipientsRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Publish':
        return $1.PublishRequest();
      case 'Revoke':
        return $1.RevokeRequest();
      case 'List':
        return $1.ListRequest();
      case 'CheckRecipients':
        return $1.CheckRecipientsRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Publish':
        return publish(ctx, request as $1.PublishRequest);
      case 'Revoke':
        return revoke(ctx, request as $1.RevokeRequest);
      case 'List':
        return list(ctx, request as $1.ListRequest);
      case 'CheckRecipients':
        return checkRecipients(ctx, request as $1.CheckRecipientsRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => keyServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => keyServiceBase$messageJson;
}
