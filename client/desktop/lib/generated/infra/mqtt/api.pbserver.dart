// This is a generated file - do not edit.
//
// Generated from infra/mqtt/api.proto.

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

abstract class mqttServiceBase extends $pb.GeneratedService {
  $async.Future<$0.RegisterResponse> register(
      $pb.ServerContext ctx, $0.RegisterRequest request);
  $async.Future<$0.DeviceResponse> unregister(
      $pb.ServerContext ctx, $0.DeviceRequest request);
  $async.Future<$0.DeviceResponse> revokeDevice(
      $pb.ServerContext ctx, $0.DeviceRequest request);
  $async.Future<$0.DeviceResponse> disconnectDevice(
      $pb.ServerContext ctx, $0.DeviceRequest request);
  $async.Future<$0.ListDevicesResponse> listDevices(
      $pb.ServerContext ctx, $0.ListDevicesRequest request);
  $async.Future<$0.PublishResponse> publish(
      $pb.ServerContext ctx, $0.PublishRequest request);
  $async.Future<$0.NodeStatusResponse> getNodeStatus(
      $pb.ServerContext ctx, $0.NodeStatusRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Register':
        return $0.RegisterRequest();
      case 'Unregister':
        return $0.DeviceRequest();
      case 'RevokeDevice':
        return $0.DeviceRequest();
      case 'DisconnectDevice':
        return $0.DeviceRequest();
      case 'ListDevices':
        return $0.ListDevicesRequest();
      case 'Publish':
        return $0.PublishRequest();
      case 'GetNodeStatus':
        return $0.NodeStatusRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Register':
        return register(ctx, request as $0.RegisterRequest);
      case 'Unregister':
        return unregister(ctx, request as $0.DeviceRequest);
      case 'RevokeDevice':
        return revokeDevice(ctx, request as $0.DeviceRequest);
      case 'DisconnectDevice':
        return disconnectDevice(ctx, request as $0.DeviceRequest);
      case 'ListDevices':
        return listDevices(ctx, request as $0.ListDevicesRequest);
      case 'Publish':
        return publish(ctx, request as $0.PublishRequest);
      case 'GetNodeStatus':
        return getNodeStatus(ctx, request as $0.NodeStatusRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => mqttServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => mqttServiceBase$messageJson;
}
