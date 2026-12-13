// This is a generated file - do not edit.
//
// Generated from infra/gateway/api.proto.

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

abstract class gatewayServiceBase extends $pb.GeneratedService {
  $async.Future<$1.RegisterServiceResponse> registerService(
      $pb.ServerContext ctx, $1.RegisterServiceRequest request);
  $async.Future<$1.ListRoutesResponse> listRoutes(
      $pb.ServerContext ctx, $1.ListRoutesRequest request);
  $async.Future<$1.RouteResponse> getRateLimit(
      $pb.ServerContext ctx, $1.RouteRequest request);
  $async.Future<$1.RouteResponse> updateRateLimit(
      $pb.ServerContext ctx, $1.UpdateRateLimitRequest request);
  $async.Future<$1.RouteResponse> resetRateLimit(
      $pb.ServerContext ctx, $1.ResetRateLimitRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'RegisterService':
        return $1.RegisterServiceRequest();
      case 'ListRoutes':
        return $1.ListRoutesRequest();
      case 'GetRateLimit':
        return $1.RouteRequest();
      case 'UpdateRateLimit':
        return $1.UpdateRateLimitRequest();
      case 'ResetRateLimit':
        return $1.ResetRateLimitRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'RegisterService':
        return registerService(ctx, request as $1.RegisterServiceRequest);
      case 'ListRoutes':
        return listRoutes(ctx, request as $1.ListRoutesRequest);
      case 'GetRateLimit':
        return getRateLimit(ctx, request as $1.RouteRequest);
      case 'UpdateRateLimit':
        return updateRateLimit(ctx, request as $1.UpdateRateLimitRequest);
      case 'ResetRateLimit':
        return resetRateLimit(ctx, request as $1.ResetRateLimitRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => gatewayServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => gatewayServiceBase$messageJson;
}
