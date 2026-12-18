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

import 'api.pb.dart' as $2;
import 'api.pbjson.dart';
import 'events.pb.dart' as $1;

export 'api.pb.dart';

abstract class mqttServiceBase extends $pb.GeneratedService {
  $async.Future<$2.RegisterResponse> register(
      $pb.ServerContext ctx, $2.RegisterRequest request);
  $async.Future<$2.DeviceResponse> unregister(
      $pb.ServerContext ctx, $2.DeviceRequest request);
  $async.Future<$2.DeviceResponse> revokeDevice(
      $pb.ServerContext ctx, $2.DeviceRequest request);
  $async.Future<$2.DeviceResponse> disconnectDevice(
      $pb.ServerContext ctx, $2.DeviceRequest request);
  $async.Future<$2.DeviceResponse> closeConnection(
      $pb.ServerContext ctx, $1.ConnectionRef request);
  $async.Future<$2.ListDevicesResponse> listDevices(
      $pb.ServerContext ctx, $2.ListDevicesRequest request);
  $async.Future<$2.BatchListDevicesResponse> batchListDevices(
      $pb.ServerContext ctx, $2.BatchListDevicesRequest request);
  $async.Future<$2.BatchPublishResponse> batchPublish(
      $pb.ServerContext ctx, $2.BatchPublishRequest request);
  $async.Future<$2.PublishResponse> publish(
      $pb.ServerContext ctx, $2.PublishRequest request);
  $async.Future<$2.NodeStatusResponse> getNodeStatus(
      $pb.ServerContext ctx, $2.NodeStatusRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Register':
        return $2.RegisterRequest();
      case 'Unregister':
        return $2.DeviceRequest();
      case 'RevokeDevice':
        return $2.DeviceRequest();
      case 'DisconnectDevice':
        return $2.DeviceRequest();
      case 'CloseConnection':
        return $1.ConnectionRef();
      case 'ListDevices':
        return $2.ListDevicesRequest();
      case 'BatchListDevices':
        return $2.BatchListDevicesRequest();
      case 'BatchPublish':
        return $2.BatchPublishRequest();
      case 'Publish':
        return $2.PublishRequest();
      case 'GetNodeStatus':
        return $2.NodeStatusRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Register':
        return register(ctx, request as $2.RegisterRequest);
      case 'Unregister':
        return unregister(ctx, request as $2.DeviceRequest);
      case 'RevokeDevice':
        return revokeDevice(ctx, request as $2.DeviceRequest);
      case 'DisconnectDevice':
        return disconnectDevice(ctx, request as $2.DeviceRequest);
      case 'CloseConnection':
        return closeConnection(ctx, request as $1.ConnectionRef);
      case 'ListDevices':
        return listDevices(ctx, request as $2.ListDevicesRequest);
      case 'BatchListDevices':
        return batchListDevices(ctx, request as $2.BatchListDevicesRequest);
      case 'BatchPublish':
        return batchPublish(ctx, request as $2.BatchPublishRequest);
      case 'Publish':
        return publish(ctx, request as $2.PublishRequest);
      case 'GetNodeStatus':
        return getNodeStatus(ctx, request as $2.NodeStatusRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => mqttServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => mqttServiceBase$messageJson;
}
