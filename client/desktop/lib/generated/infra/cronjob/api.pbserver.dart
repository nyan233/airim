// This is a generated file - do not edit.
//
// Generated from infra/cronjob/api.proto.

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

abstract class cronjobServiceBase extends $pb.GeneratedService {
  $async.Future<$1.Response> manage($pb.ServerContext ctx, $1.Request request);
  $async.Future<$1.ExecuteResponse> executeCronJob(
      $pb.ServerContext ctx, $1.ExecuteRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Manage':
        return $1.Request();
      case 'ExecuteCronJob':
        return $1.ExecuteRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Manage':
        return manage(ctx, request as $1.Request);
      case 'ExecuteCronJob':
        return executeCronJob(ctx, request as $1.ExecuteRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => cronjobServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => cronjobServiceBase$messageJson;
}
