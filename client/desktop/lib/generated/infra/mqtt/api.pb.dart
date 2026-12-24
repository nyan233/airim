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

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../../common/error.pb.dart' as $0;
import 'api.pbenum.dart';
import 'events.pb.dart' as $1;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class Device extends $pb.GeneratedMessage {
  factory Device({
    $core.String? deviceId,
    $fixnum.Int64? userId,
    DeviceStatus? status,
    $fixnum.Int64? keyVersion,
    $core.bool? online,
    $core.String? connectionId,
    $core.String? nodeId,
    $fixnum.Int64? presenceVersion,
    $fixnum.Int64? createdAtMs,
    $fixnum.Int64? updatedAtMs,
    $fixnum.Int64? lastSeenAtMs,
  }) {
    final result = Device._();
    if (deviceId != null) result.deviceId = deviceId;
    if (userId != null) result.userId = userId;
    if (status != null) result.status = status;
    if (keyVersion != null) result.keyVersion = keyVersion;
    if (online != null) result.online = online;
    if (connectionId != null) result.connectionId = connectionId;
    if (nodeId != null) result.nodeId = nodeId;
    if (presenceVersion != null) result.presenceVersion = presenceVersion;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (updatedAtMs != null) result.updatedAtMs = updatedAtMs;
    if (lastSeenAtMs != null) result.lastSeenAtMs = lastSeenAtMs;
    return result;
  }

  Device._();

  factory Device.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Device()..mergeFromBuffer(data, registry);
  factory Device.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Device()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Device',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: Device.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aE<DeviceStatus>(3, _omitFieldNames ? '' : 'status',
        enumValues: DeviceStatus.values)
    ..aInt64(4, _omitFieldNames ? '' : 'keyVersion')
    ..aOB(5, _omitFieldNames ? '' : 'online')
    ..aOS(6, _omitFieldNames ? '' : 'connectionId')
    ..aOS(7, _omitFieldNames ? '' : 'nodeId')
    ..aInt64(8, _omitFieldNames ? '' : 'presenceVersion')
    ..aInt64(9, _omitFieldNames ? '' : 'createdAtMs')
    ..aInt64(10, _omitFieldNames ? '' : 'updatedAtMs')
    ..aInt64(11, _omitFieldNames ? '' : 'lastSeenAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Device clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Device copyWith(void Function(Device) updates) =>
      super.copyWith((message) => updates(message as Device)) as Device;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Device() / Device.new instead')
  static Device create() => Device._();
  static $pb.GeneratedMessage $_createMessage() => Device._();
  @$core.override
  Device createEmptyInstance() => Device._();
  @$core.pragma('dart2js:noInline')
  static Device getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Device>(Device.$_createMessage);
  static Device? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get deviceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set deviceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  DeviceStatus get status => $_getN(2);
  @$pb.TagNumber(3)
  set status(DeviceStatus value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get keyVersion => $_getI64(3);
  @$pb.TagNumber(4)
  set keyVersion($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKeyVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearKeyVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get online => $_getBF(4);
  @$pb.TagNumber(5)
  set online($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOnline() => $_has(4);
  @$pb.TagNumber(5)
  void clearOnline() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get connectionId => $_getSZ(5);
  @$pb.TagNumber(6)
  set connectionId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasConnectionId() => $_has(5);
  @$pb.TagNumber(6)
  void clearConnectionId() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get nodeId => $_getSZ(6);
  @$pb.TagNumber(7)
  set nodeId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasNodeId() => $_has(6);
  @$pb.TagNumber(7)
  void clearNodeId() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get presenceVersion => $_getI64(7);
  @$pb.TagNumber(8)
  set presenceVersion($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPresenceVersion() => $_has(7);
  @$pb.TagNumber(8)
  void clearPresenceVersion() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get createdAtMs => $_getI64(8);
  @$pb.TagNumber(9)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasCreatedAtMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearCreatedAtMs() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get updatedAtMs => $_getI64(9);
  @$pb.TagNumber(10)
  set updatedAtMs($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasUpdatedAtMs() => $_has(9);
  @$pb.TagNumber(10)
  void clearUpdatedAtMs() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get lastSeenAtMs => $_getI64(10);
  @$pb.TagNumber(11)
  set lastSeenAtMs($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasLastSeenAtMs() => $_has(10);
  @$pb.TagNumber(11)
  void clearLastSeenAtMs() => $_clearField(11);
}

class RegisterRequest extends $pb.GeneratedMessage {
  factory RegisterRequest({
    $fixnum.Int64? userId,
    $core.String? registrationId,
  }) {
    final result = RegisterRequest._();
    if (userId != null) result.userId = userId;
    if (registrationId != null) result.registrationId = registrationId;
    return result;
  }

  RegisterRequest._();

  factory RegisterRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterRequest()..mergeFromBuffer(data, registry);
  factory RegisterRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegisterRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: RegisterRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOS(2, _omitFieldNames ? '' : 'registrationId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterRequest copyWith(void Function(RegisterRequest) updates) =>
      super.copyWith((message) => updates(message as RegisterRequest))
          as RegisterRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RegisterRequest() / RegisterRequest.new instead')
  static RegisterRequest create() => RegisterRequest._();
  static $pb.GeneratedMessage $_createMessage() => RegisterRequest._();
  @$core.override
  RegisterRequest createEmptyInstance() => RegisterRequest._();
  @$core.pragma('dart2js:noInline')
  static RegisterRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RegisterRequest>(
          RegisterRequest.$_createMessage);
  static RegisterRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get registrationId => $_getSZ(1);
  @$pb.TagNumber(2)
  set registrationId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRegistrationId() => $_has(1);
  @$pb.TagNumber(2)
  void clearRegistrationId() => $_clearField(2);
}

class RegisterResponse extends $pb.GeneratedMessage {
  factory RegisterResponse({
    $0.Status? status,
    Device? device,
    $core.String? deviceKey,
    $core.String? topic,
  }) {
    final result = RegisterResponse._();
    if (status != null) result.status = status;
    if (device != null) result.device = device;
    if (deviceKey != null) result.deviceKey = deviceKey;
    if (topic != null) result.topic = topic;
    return result;
  }

  RegisterResponse._();

  factory RegisterResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterResponse()..mergeFromBuffer(data, registry);
  factory RegisterResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegisterResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: RegisterResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Device>(2, _omitFieldNames ? '' : 'device',
        subBuilder: Device.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'deviceKey')
    ..aOS(4, _omitFieldNames ? '' : 'topic')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterResponse copyWith(void Function(RegisterResponse) updates) =>
      super.copyWith((message) => updates(message as RegisterResponse))
          as RegisterResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RegisterResponse() / RegisterResponse.new instead')
  static RegisterResponse create() => RegisterResponse._();
  static $pb.GeneratedMessage $_createMessage() => RegisterResponse._();
  @$core.override
  RegisterResponse createEmptyInstance() => RegisterResponse._();
  @$core.pragma('dart2js:noInline')
  static RegisterResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RegisterResponse>(
          RegisterResponse.$_createMessage);
  static RegisterResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  Device get device => $_getN(1);
  @$pb.TagNumber(2)
  set device(Device value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasDevice() => $_has(1);
  @$pb.TagNumber(2)
  void clearDevice() => $_clearField(2);
  @$pb.TagNumber(2)
  Device ensureDevice() => $_ensure(1);

  @$pb.TagNumber(3)
  $core.String get deviceKey => $_getSZ(2);
  @$pb.TagNumber(3)
  set deviceKey($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDeviceKey() => $_has(2);
  @$pb.TagNumber(3)
  void clearDeviceKey() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get topic => $_getSZ(3);
  @$pb.TagNumber(4)
  set topic($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTopic() => $_has(3);
  @$pb.TagNumber(4)
  void clearTopic() => $_clearField(4);
}

class DeviceRequest extends $pb.GeneratedMessage {
  factory DeviceRequest({
    $fixnum.Int64? userId,
    $core.String? deviceId,
    $core.String? connectionId,
  }) {
    final result = DeviceRequest._();
    if (userId != null) result.userId = userId;
    if (deviceId != null) result.deviceId = deviceId;
    if (connectionId != null) result.connectionId = connectionId;
    return result;
  }

  DeviceRequest._();

  factory DeviceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceRequest()..mergeFromBuffer(data, registry);
  factory DeviceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeviceRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: DeviceRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOS(2, _omitFieldNames ? '' : 'deviceId')
    ..aOS(3, _omitFieldNames ? '' : 'connectionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceRequest copyWith(void Function(DeviceRequest) updates) =>
      super.copyWith((message) => updates(message as DeviceRequest))
          as DeviceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeviceRequest() / DeviceRequest.new instead')
  static DeviceRequest create() => DeviceRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeviceRequest._();
  @$core.override
  DeviceRequest createEmptyInstance() => DeviceRequest._();
  @$core.pragma('dart2js:noInline')
  static DeviceRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeviceRequest>(
          DeviceRequest.$_createMessage);
  static DeviceRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get deviceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set deviceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDeviceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearDeviceId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get connectionId => $_getSZ(2);
  @$pb.TagNumber(3)
  set connectionId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasConnectionId() => $_has(2);
  @$pb.TagNumber(3)
  void clearConnectionId() => $_clearField(3);
}

class DeviceResponse extends $pb.GeneratedMessage {
  factory DeviceResponse({
    $0.Status? status,
    Device? device,
  }) {
    final result = DeviceResponse._();
    if (status != null) result.status = status;
    if (device != null) result.device = device;
    return result;
  }

  DeviceResponse._();

  factory DeviceResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceResponse()..mergeFromBuffer(data, registry);
  factory DeviceResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeviceResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: DeviceResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Device>(2, _omitFieldNames ? '' : 'device',
        subBuilder: Device.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceResponse copyWith(void Function(DeviceResponse) updates) =>
      super.copyWith((message) => updates(message as DeviceResponse))
          as DeviceResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeviceResponse() / DeviceResponse.new instead')
  static DeviceResponse create() => DeviceResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeviceResponse._();
  @$core.override
  DeviceResponse createEmptyInstance() => DeviceResponse._();
  @$core.pragma('dart2js:noInline')
  static DeviceResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeviceResponse>(
          DeviceResponse.$_createMessage);
  static DeviceResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  Device get device => $_getN(1);
  @$pb.TagNumber(2)
  set device(Device value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasDevice() => $_has(1);
  @$pb.TagNumber(2)
  void clearDevice() => $_clearField(2);
  @$pb.TagNumber(2)
  Device ensureDevice() => $_ensure(1);
}

class ListDevicesRequest extends $pb.GeneratedMessage {
  factory ListDevicesRequest({
    $fixnum.Int64? userId,
    $core.String? afterDeviceId,
    $core.int? limit,
    $core.bool? refresh,
    $core.bool? online,
  }) {
    final result = ListDevicesRequest._();
    if (userId != null) result.userId = userId;
    if (afterDeviceId != null) result.afterDeviceId = afterDeviceId;
    if (limit != null) result.limit = limit;
    if (refresh != null) result.refresh = refresh;
    if (online != null) result.online = online;
    return result;
  }

  ListDevicesRequest._();

  factory ListDevicesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListDevicesRequest()..mergeFromBuffer(data, registry);
  factory ListDevicesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListDevicesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListDevicesRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ListDevicesRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOS(2, _omitFieldNames ? '' : 'afterDeviceId')
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aOB(4, _omitFieldNames ? '' : 'refresh')
    ..aOB(5, _omitFieldNames ? '' : 'online')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListDevicesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListDevicesRequest copyWith(void Function(ListDevicesRequest) updates) =>
      super.copyWith((message) => updates(message as ListDevicesRequest))
          as ListDevicesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListDevicesRequest() / ListDevicesRequest.new instead')
  static ListDevicesRequest create() => ListDevicesRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListDevicesRequest._();
  @$core.override
  ListDevicesRequest createEmptyInstance() => ListDevicesRequest._();
  @$core.pragma('dart2js:noInline')
  static ListDevicesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListDevicesRequest>(
          ListDevicesRequest.$_createMessage);
  static ListDevicesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get afterDeviceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set afterDeviceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterDeviceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterDeviceId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get refresh => $_getBF(3);
  @$pb.TagNumber(4)
  set refresh($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRefresh() => $_has(3);
  @$pb.TagNumber(4)
  void clearRefresh() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get online => $_getBF(4);
  @$pb.TagNumber(5)
  set online($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOnline() => $_has(4);
  @$pb.TagNumber(5)
  void clearOnline() => $_clearField(5);
}

class ListDevicesResponse extends $pb.GeneratedMessage {
  factory ListDevicesResponse({
    $0.Status? status,
    $core.Iterable<Device>? devices,
    $core.String? nextAfterDeviceId,
  }) {
    final result = ListDevicesResponse._();
    if (status != null) result.status = status;
    if (devices != null) result.devices.addAll(devices);
    if (nextAfterDeviceId != null) result.nextAfterDeviceId = nextAfterDeviceId;
    return result;
  }

  ListDevicesResponse._();

  factory ListDevicesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListDevicesResponse()..mergeFromBuffer(data, registry);
  factory ListDevicesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListDevicesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListDevicesResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ListDevicesResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Device>(2, _omitFieldNames ? '' : 'devices',
        subBuilder: Device.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextAfterDeviceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListDevicesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListDevicesResponse copyWith(void Function(ListDevicesResponse) updates) =>
      super.copyWith((message) => updates(message as ListDevicesResponse))
          as ListDevicesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ListDevicesResponse() / ListDevicesResponse.new instead')
  static ListDevicesResponse create() => ListDevicesResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListDevicesResponse._();
  @$core.override
  ListDevicesResponse createEmptyInstance() => ListDevicesResponse._();
  @$core.pragma('dart2js:noInline')
  static ListDevicesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListDevicesResponse>(
          ListDevicesResponse.$_createMessage);
  static ListDevicesResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Device> get devices => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextAfterDeviceId => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextAfterDeviceId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextAfterDeviceId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextAfterDeviceId() => $_clearField(3);
}

/// Cursors and limits apply independently to each user. An absent online
/// filter returns all devices. Every requested user has a page, even if empty.
class BatchListDevicesRequest extends $pb.GeneratedMessage {
  factory BatchListDevicesRequest({
    $core.Iterable<$fixnum.Int64>? userIds,
    $core.bool? online,
    $core.bool? refresh,
    $core.int? limit,
    $core.Iterable<$core.MapEntry<$fixnum.Int64, $core.String>>? afterDeviceIds,
  }) {
    final result = BatchListDevicesRequest._();
    if (userIds != null) result.userIds.addAll(userIds);
    if (online != null) result.online = online;
    if (refresh != null) result.refresh = refresh;
    if (limit != null) result.limit = limit;
    if (afterDeviceIds != null)
      result.afterDeviceIds.addEntries(afterDeviceIds);
    return result;
  }

  BatchListDevicesRequest._();

  factory BatchListDevicesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchListDevicesRequest()..mergeFromBuffer(data, registry);
  factory BatchListDevicesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchListDevicesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BatchListDevicesRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: BatchListDevicesRequest.$_createMessage)
    ..p<$fixnum.Int64>(1, _omitFieldNames ? '' : 'userIds', $pb.PbFieldType.K6)
    ..aOB(2, _omitFieldNames ? '' : 'online')
    ..aOB(3, _omitFieldNames ? '' : 'refresh')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..m<$fixnum.Int64, $core.String>(5, _omitFieldNames ? '' : 'afterDeviceIds',
        entryClassName: 'BatchListDevicesRequest.AfterDeviceIdsEntry',
        keyFieldType: $pb.PbFieldType.O6,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('airim.infra.mqtt'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchListDevicesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchListDevicesRequest copyWith(
          void Function(BatchListDevicesRequest) updates) =>
      super.copyWith((message) => updates(message as BatchListDevicesRequest))
          as BatchListDevicesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use BatchListDevicesRequest() / BatchListDevicesRequest.new instead')
  static BatchListDevicesRequest create() => BatchListDevicesRequest._();
  static $pb.GeneratedMessage $_createMessage() => BatchListDevicesRequest._();
  @$core.override
  BatchListDevicesRequest createEmptyInstance() => BatchListDevicesRequest._();
  @$core.pragma('dart2js:noInline')
  static BatchListDevicesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BatchListDevicesRequest>(
          BatchListDevicesRequest.$_createMessage);
  static BatchListDevicesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$fixnum.Int64> get userIds => $_getList(0);

  @$pb.TagNumber(2)
  $core.bool get online => $_getBF(1);
  @$pb.TagNumber(2)
  set online($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOnline() => $_has(1);
  @$pb.TagNumber(2)
  void clearOnline() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get refresh => $_getBF(2);
  @$pb.TagNumber(3)
  set refresh($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRefresh() => $_has(2);
  @$pb.TagNumber(3)
  void clearRefresh() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbMap<$fixnum.Int64, $core.String> get afterDeviceIds => $_getMap(4);
}

class DevicePage extends $pb.GeneratedMessage {
  factory DevicePage({
    $core.Iterable<Device>? devices,
    $core.String? nextAfterDeviceId,
  }) {
    final result = DevicePage._();
    if (devices != null) result.devices.addAll(devices);
    if (nextAfterDeviceId != null) result.nextAfterDeviceId = nextAfterDeviceId;
    return result;
  }

  DevicePage._();

  factory DevicePage.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DevicePage()..mergeFromBuffer(data, registry);
  factory DevicePage.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DevicePage()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DevicePage',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: DevicePage.$_createMessage)
    ..pPM<Device>(1, _omitFieldNames ? '' : 'devices',
        subBuilder: Device.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'nextAfterDeviceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DevicePage clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DevicePage copyWith(void Function(DevicePage) updates) =>
      super.copyWith((message) => updates(message as DevicePage)) as DevicePage;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DevicePage() / DevicePage.new instead')
  static DevicePage create() => DevicePage._();
  static $pb.GeneratedMessage $_createMessage() => DevicePage._();
  @$core.override
  DevicePage createEmptyInstance() => DevicePage._();
  @$core.pragma('dart2js:noInline')
  static DevicePage getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DevicePage>(DevicePage.$_createMessage);
  static DevicePage? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Device> get devices => $_getList(0);

  @$pb.TagNumber(2)
  $core.String get nextAfterDeviceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set nextAfterDeviceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNextAfterDeviceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearNextAfterDeviceId() => $_clearField(2);
}

class BatchListDevicesResponse extends $pb.GeneratedMessage {
  factory BatchListDevicesResponse({
    $0.Status? status,
    $core.Iterable<$core.MapEntry<$fixnum.Int64, DevicePage>>? users,
  }) {
    final result = BatchListDevicesResponse._();
    if (status != null) result.status = status;
    if (users != null) result.users.addEntries(users);
    return result;
  }

  BatchListDevicesResponse._();

  factory BatchListDevicesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchListDevicesResponse()..mergeFromBuffer(data, registry);
  factory BatchListDevicesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchListDevicesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BatchListDevicesResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: BatchListDevicesResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..m<$fixnum.Int64, DevicePage>(2, _omitFieldNames ? '' : 'users',
        entryClassName: 'BatchListDevicesResponse.UsersEntry',
        keyFieldType: $pb.PbFieldType.O6,
        valueFieldType: $pb.PbFieldType.OM,
        valueCreator: DevicePage.$_createMessage,
        valueDefaultOrMaker: DevicePage.getDefault,
        packageName: const $pb.PackageName('airim.infra.mqtt'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchListDevicesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchListDevicesResponse copyWith(
          void Function(BatchListDevicesResponse) updates) =>
      super.copyWith((message) => updates(message as BatchListDevicesResponse))
          as BatchListDevicesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use BatchListDevicesResponse() / BatchListDevicesResponse.new instead')
  static BatchListDevicesResponse create() => BatchListDevicesResponse._();
  static $pb.GeneratedMessage $_createMessage() => BatchListDevicesResponse._();
  @$core.override
  BatchListDevicesResponse createEmptyInstance() =>
      BatchListDevicesResponse._();
  @$core.pragma('dart2js:noInline')
  static BatchListDevicesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BatchListDevicesResponse>(
          BatchListDevicesResponse.$_createMessage);
  static BatchListDevicesResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbMap<$fixnum.Int64, DevicePage> get users => $_getMap(1);
}

class Notification extends $pb.GeneratedMessage {
  factory Notification({
    $core.String? eventId,
    $core.String? eventType,
    $core.int? schemaVersion,
    $core.List<$core.int>? payload,
    $fixnum.Int64? createdAtMs,
  }) {
    final result = Notification._();
    if (eventId != null) result.eventId = eventId;
    if (eventType != null) result.eventType = eventType;
    if (schemaVersion != null) result.schemaVersion = schemaVersion;
    if (payload != null) result.payload = payload;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    return result;
  }

  Notification._();

  factory Notification.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Notification()..mergeFromBuffer(data, registry);
  factory Notification.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Notification()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Notification',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: Notification.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'eventId')
    ..aOS(2, _omitFieldNames ? '' : 'eventType')
    ..aI(3, _omitFieldNames ? '' : 'schemaVersion',
        fieldType: $pb.PbFieldType.OU3)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'payload', $pb.PbFieldType.OY)
    ..aInt64(5, _omitFieldNames ? '' : 'createdAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Notification clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Notification copyWith(void Function(Notification) updates) =>
      super.copyWith((message) => updates(message as Notification))
          as Notification;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Notification() / Notification.new instead')
  static Notification create() => Notification._();
  static $pb.GeneratedMessage $_createMessage() => Notification._();
  @$core.override
  Notification createEmptyInstance() => Notification._();
  @$core.pragma('dart2js:noInline')
  static Notification getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Notification>(
          Notification.$_createMessage);
  static Notification? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get eventId => $_getSZ(0);
  @$pb.TagNumber(1)
  set eventId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEventId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEventId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get eventType => $_getSZ(1);
  @$pb.TagNumber(2)
  set eventType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEventType() => $_has(1);
  @$pb.TagNumber(2)
  void clearEventType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get schemaVersion => $_getIZ(2);
  @$pb.TagNumber(3)
  set schemaVersion($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSchemaVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearSchemaVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get payload => $_getN(3);
  @$pb.TagNumber(4)
  set payload($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPayload() => $_has(3);
  @$pb.TagNumber(4)
  void clearPayload() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get createdAtMs => $_getI64(4);
  @$pb.TagNumber(5)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCreatedAtMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearCreatedAtMs() => $_clearField(5);
}

class PublishTarget extends $pb.GeneratedMessage {
  factory PublishTarget({
    $core.String? deviceId,
    $core.String? connectionId,
  }) {
    final result = PublishTarget._();
    if (deviceId != null) result.deviceId = deviceId;
    if (connectionId != null) result.connectionId = connectionId;
    return result;
  }

  PublishTarget._();

  factory PublishTarget.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishTarget()..mergeFromBuffer(data, registry);
  factory PublishTarget.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishTarget()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishTarget',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: PublishTarget.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..aOS(2, _omitFieldNames ? '' : 'connectionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishTarget clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishTarget copyWith(void Function(PublishTarget) updates) =>
      super.copyWith((message) => updates(message as PublishTarget))
          as PublishTarget;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PublishTarget() / PublishTarget.new instead')
  static PublishTarget create() => PublishTarget._();
  static $pb.GeneratedMessage $_createMessage() => PublishTarget._();
  @$core.override
  PublishTarget createEmptyInstance() => PublishTarget._();
  @$core.pragma('dart2js:noInline')
  static PublishTarget getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PublishTarget>(
          PublishTarget.$_createMessage);
  static PublishTarget? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get deviceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set deviceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get connectionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set connectionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConnectionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearConnectionId() => $_clearField(2);
}

class PublishRequest extends $pb.GeneratedMessage {
  factory PublishRequest({
    $fixnum.Int64? userId,
    $core.Iterable<$core.String>? deviceIds,
    Notification? notification,
    $core.Iterable<PublishTarget>? targets,
  }) {
    final result = PublishRequest._();
    if (userId != null) result.userId = userId;
    if (deviceIds != null) result.deviceIds.addAll(deviceIds);
    if (notification != null) result.notification = notification;
    if (targets != null) result.targets.addAll(targets);
    return result;
  }

  PublishRequest._();

  factory PublishRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishRequest()..mergeFromBuffer(data, registry);
  factory PublishRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: PublishRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..pPS(2, _omitFieldNames ? '' : 'deviceIds')
    ..aOM<Notification>(3, _omitFieldNames ? '' : 'notification',
        subBuilder: Notification.$_createMessage)
    ..pPM<PublishTarget>(4, _omitFieldNames ? '' : 'targets',
        subBuilder: PublishTarget.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishRequest copyWith(void Function(PublishRequest) updates) =>
      super.copyWith((message) => updates(message as PublishRequest))
          as PublishRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PublishRequest() / PublishRequest.new instead')
  static PublishRequest create() => PublishRequest._();
  static $pb.GeneratedMessage $_createMessage() => PublishRequest._();
  @$core.override
  PublishRequest createEmptyInstance() => PublishRequest._();
  @$core.pragma('dart2js:noInline')
  static PublishRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PublishRequest>(
          PublishRequest.$_createMessage);
  static PublishRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get deviceIds => $_getList(1);

  @$pb.TagNumber(3)
  Notification get notification => $_getN(2);
  @$pb.TagNumber(3)
  set notification(Notification value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasNotification() => $_has(2);
  @$pb.TagNumber(3)
  void clearNotification() => $_clearField(3);
  @$pb.TagNumber(3)
  Notification ensureNotification() => $_ensure(2);

  @$pb.TagNumber(4)
  $pb.PbList<PublishTarget> get targets => $_getList(3);
}

class PublishResult extends $pb.GeneratedMessage {
  factory PublishResult({
    $core.String? deviceId,
    $0.Status? status,
  }) {
    final result = PublishResult._();
    if (deviceId != null) result.deviceId = deviceId;
    if (status != null) result.status = status;
    return result;
  }

  PublishResult._();

  factory PublishResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishResult()..mergeFromBuffer(data, registry);
  factory PublishResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishResult()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishResult',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: PublishResult.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..aOM<$0.Status>(2, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishResult copyWith(void Function(PublishResult) updates) =>
      super.copyWith((message) => updates(message as PublishResult))
          as PublishResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PublishResult() / PublishResult.new instead')
  static PublishResult create() => PublishResult._();
  static $pb.GeneratedMessage $_createMessage() => PublishResult._();
  @$core.override
  PublishResult createEmptyInstance() => PublishResult._();
  @$core.pragma('dart2js:noInline')
  static PublishResult getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PublishResult>(
          PublishResult.$_createMessage);
  static PublishResult? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get deviceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set deviceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $0.Status get status => $_getN(1);
  @$pb.TagNumber(2)
  set status($0.Status value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);
  @$pb.TagNumber(2)
  $0.Status ensureStatus() => $_ensure(1);
}

class PublishResponse extends $pb.GeneratedMessage {
  factory PublishResponse({
    $0.Status? status,
    $core.Iterable<PublishResult>? results,
  }) {
    final result = PublishResponse._();
    if (status != null) result.status = status;
    if (results != null) result.results.addAll(results);
    return result;
  }

  PublishResponse._();

  factory PublishResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishResponse()..mergeFromBuffer(data, registry);
  factory PublishResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: PublishResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<PublishResult>(2, _omitFieldNames ? '' : 'results',
        subBuilder: PublishResult.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishResponse copyWith(void Function(PublishResponse) updates) =>
      super.copyWith((message) => updates(message as PublishResponse))
          as PublishResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PublishResponse() / PublishResponse.new instead')
  static PublishResponse create() => PublishResponse._();
  static $pb.GeneratedMessage $_createMessage() => PublishResponse._();
  @$core.override
  PublishResponse createEmptyInstance() => PublishResponse._();
  @$core.pragma('dart2js:noInline')
  static PublishResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PublishResponse>(
          PublishResponse.$_createMessage);
  static PublishResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<PublishResult> get results => $_getList(1);
}

/// One call per addressed broker. Results match items and their targets in order.
class BatchPublishRequest extends $pb.GeneratedMessage {
  factory BatchPublishRequest({
    $core.String? nodeId,
    $core.Iterable<PublishRequest>? items,
  }) {
    final result = BatchPublishRequest._();
    if (nodeId != null) result.nodeId = nodeId;
    if (items != null) result.items.addAll(items);
    return result;
  }

  BatchPublishRequest._();

  factory BatchPublishRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchPublishRequest()..mergeFromBuffer(data, registry);
  factory BatchPublishRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchPublishRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BatchPublishRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: BatchPublishRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'nodeId')
    ..pPM<PublishRequest>(2, _omitFieldNames ? '' : 'items',
        subBuilder: PublishRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchPublishRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchPublishRequest copyWith(void Function(BatchPublishRequest) updates) =>
      super.copyWith((message) => updates(message as BatchPublishRequest))
          as BatchPublishRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use BatchPublishRequest() / BatchPublishRequest.new instead')
  static BatchPublishRequest create() => BatchPublishRequest._();
  static $pb.GeneratedMessage $_createMessage() => BatchPublishRequest._();
  @$core.override
  BatchPublishRequest createEmptyInstance() => BatchPublishRequest._();
  @$core.pragma('dart2js:noInline')
  static BatchPublishRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BatchPublishRequest>(
          BatchPublishRequest.$_createMessage);
  static BatchPublishRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get nodeId => $_getSZ(0);
  @$pb.TagNumber(1)
  set nodeId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNodeId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNodeId() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<PublishRequest> get items => $_getList(1);
}

class BatchPublishResponse extends $pb.GeneratedMessage {
  factory BatchPublishResponse({
    $0.Status? status,
    $core.Iterable<PublishResponse>? items,
  }) {
    final result = BatchPublishResponse._();
    if (status != null) result.status = status;
    if (items != null) result.items.addAll(items);
    return result;
  }

  BatchPublishResponse._();

  factory BatchPublishResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchPublishResponse()..mergeFromBuffer(data, registry);
  factory BatchPublishResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchPublishResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BatchPublishResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: BatchPublishResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<PublishResponse>(2, _omitFieldNames ? '' : 'items',
        subBuilder: PublishResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchPublishResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchPublishResponse copyWith(void Function(BatchPublishResponse) updates) =>
      super.copyWith((message) => updates(message as BatchPublishResponse))
          as BatchPublishResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use BatchPublishResponse() / BatchPublishResponse.new instead')
  static BatchPublishResponse create() => BatchPublishResponse._();
  static $pb.GeneratedMessage $_createMessage() => BatchPublishResponse._();
  @$core.override
  BatchPublishResponse createEmptyInstance() => BatchPublishResponse._();
  @$core.pragma('dart2js:noInline')
  static BatchPublishResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BatchPublishResponse>(
          BatchPublishResponse.$_createMessage);
  static BatchPublishResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<PublishResponse> get items => $_getList(1);
}

/// A snapshot applies to this user's local connections in one namespace.
/// Only an explicit, current connection can activate a new binding.
class SetSubscriptionsRequest extends $pb.GeneratedMessage {
  factory SetSubscriptionsRequest({
    $core.String? nodeId,
    $fixnum.Int64? userId,
    $core.String? namespace,
    $fixnum.Int64? version,
    $core.Iterable<$core.String>? topics,
    $1.ConnectionRef? connection,
    $fixnum.Int64? authExpiresAt,
  }) {
    final result = SetSubscriptionsRequest._();
    if (nodeId != null) result.nodeId = nodeId;
    if (userId != null) result.userId = userId;
    if (namespace != null) result.namespace = namespace;
    if (version != null) result.version = version;
    if (topics != null) result.topics.addAll(topics);
    if (connection != null) result.connection = connection;
    if (authExpiresAt != null) result.authExpiresAt = authExpiresAt;
    return result;
  }

  SetSubscriptionsRequest._();

  factory SetSubscriptionsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSubscriptionsRequest()..mergeFromBuffer(data, registry);
  factory SetSubscriptionsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSubscriptionsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetSubscriptionsRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: SetSubscriptionsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'nodeId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'namespace')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..pPS(5, _omitFieldNames ? '' : 'topics')
    ..aOM<$1.ConnectionRef>(6, _omitFieldNames ? '' : 'connection',
        subBuilder: $1.ConnectionRef.$_createMessage)
    ..aInt64(7, _omitFieldNames ? '' : 'authExpiresAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSubscriptionsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSubscriptionsRequest copyWith(
          void Function(SetSubscriptionsRequest) updates) =>
      super.copyWith((message) => updates(message as SetSubscriptionsRequest))
          as SetSubscriptionsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetSubscriptionsRequest() / SetSubscriptionsRequest.new instead')
  static SetSubscriptionsRequest create() => SetSubscriptionsRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetSubscriptionsRequest._();
  @$core.override
  SetSubscriptionsRequest createEmptyInstance() => SetSubscriptionsRequest._();
  @$core.pragma('dart2js:noInline')
  static SetSubscriptionsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetSubscriptionsRequest>(
          SetSubscriptionsRequest.$_createMessage);
  static SetSubscriptionsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get nodeId => $_getSZ(0);
  @$pb.TagNumber(1)
  set nodeId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNodeId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNodeId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get namespace => $_getSZ(2);
  @$pb.TagNumber(3)
  set namespace($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNamespace() => $_has(2);
  @$pb.TagNumber(3)
  void clearNamespace() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get version => $_getI64(3);
  @$pb.TagNumber(4)
  set version($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$core.String> get topics => $_getList(4);

  @$pb.TagNumber(6)
  $1.ConnectionRef get connection => $_getN(5);
  @$pb.TagNumber(6)
  set connection($1.ConnectionRef value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasConnection() => $_has(5);
  @$pb.TagNumber(6)
  void clearConnection() => $_clearField(6);
  @$pb.TagNumber(6)
  $1.ConnectionRef ensureConnection() => $_ensure(5);

  @$pb.TagNumber(7)
  $fixnum.Int64 get authExpiresAt => $_getI64(6);
  @$pb.TagNumber(7)
  set authExpiresAt($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAuthExpiresAt() => $_has(6);
  @$pb.TagNumber(7)
  void clearAuthExpiresAt() => $_clearField(7);
}

class SetSubscriptionsResponse extends $pb.GeneratedMessage {
  factory SetSubscriptionsResponse({
    $0.Status? status,
    $fixnum.Int64? version,
  }) {
    final result = SetSubscriptionsResponse._();
    if (status != null) result.status = status;
    if (version != null) result.version = version;
    return result;
  }

  SetSubscriptionsResponse._();

  factory SetSubscriptionsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSubscriptionsResponse()..mergeFromBuffer(data, registry);
  factory SetSubscriptionsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSubscriptionsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetSubscriptionsResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: SetSubscriptionsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSubscriptionsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSubscriptionsResponse copyWith(
          void Function(SetSubscriptionsResponse) updates) =>
      super.copyWith((message) => updates(message as SetSubscriptionsResponse))
          as SetSubscriptionsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetSubscriptionsResponse() / SetSubscriptionsResponse.new instead')
  static SetSubscriptionsResponse create() => SetSubscriptionsResponse._();
  static $pb.GeneratedMessage $_createMessage() => SetSubscriptionsResponse._();
  @$core.override
  SetSubscriptionsResponse createEmptyInstance() =>
      SetSubscriptionsResponse._();
  @$core.pragma('dart2js:noInline')
  static SetSubscriptionsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetSubscriptionsResponse>(
          SetSubscriptionsResponse.$_createMessage);
  static SetSubscriptionsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $fixnum.Int64 get version => $_getI64(1);
  @$pb.TagNumber(2)
  set version($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearVersion() => $_clearField(2);
}

class PublishSubscriptionRequest extends $pb.GeneratedMessage {
  factory PublishSubscriptionRequest({
    $core.String? nodeId,
    $core.String? namespace,
    $core.String? topic,
    Notification? notification,
    $core.String? overrideDeviceId,
    Notification? overrideNotification,
  }) {
    final result = PublishSubscriptionRequest._();
    if (nodeId != null) result.nodeId = nodeId;
    if (namespace != null) result.namespace = namespace;
    if (topic != null) result.topic = topic;
    if (notification != null) result.notification = notification;
    if (overrideDeviceId != null) result.overrideDeviceId = overrideDeviceId;
    if (overrideNotification != null)
      result.overrideNotification = overrideNotification;
    return result;
  }

  PublishSubscriptionRequest._();

  factory PublishSubscriptionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishSubscriptionRequest()..mergeFromBuffer(data, registry);
  factory PublishSubscriptionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishSubscriptionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishSubscriptionRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: PublishSubscriptionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'nodeId')
    ..aOS(2, _omitFieldNames ? '' : 'namespace')
    ..aOS(3, _omitFieldNames ? '' : 'topic')
    ..aOM<Notification>(4, _omitFieldNames ? '' : 'notification',
        subBuilder: Notification.$_createMessage)
    ..aOS(5, _omitFieldNames ? '' : 'overrideDeviceId')
    ..aOM<Notification>(6, _omitFieldNames ? '' : 'overrideNotification',
        subBuilder: Notification.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishSubscriptionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishSubscriptionRequest copyWith(
          void Function(PublishSubscriptionRequest) updates) =>
      super.copyWith(
              (message) => updates(message as PublishSubscriptionRequest))
          as PublishSubscriptionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PublishSubscriptionRequest() / PublishSubscriptionRequest.new instead')
  static PublishSubscriptionRequest create() => PublishSubscriptionRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      PublishSubscriptionRequest._();
  @$core.override
  PublishSubscriptionRequest createEmptyInstance() =>
      PublishSubscriptionRequest._();
  @$core.pragma('dart2js:noInline')
  static PublishSubscriptionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PublishSubscriptionRequest>(
          PublishSubscriptionRequest.$_createMessage);
  static PublishSubscriptionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get nodeId => $_getSZ(0);
  @$pb.TagNumber(1)
  set nodeId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNodeId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNodeId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get namespace => $_getSZ(1);
  @$pb.TagNumber(2)
  set namespace($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNamespace() => $_has(1);
  @$pb.TagNumber(2)
  void clearNamespace() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get topic => $_getSZ(2);
  @$pb.TagNumber(3)
  set topic($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTopic() => $_has(2);
  @$pb.TagNumber(3)
  void clearTopic() => $_clearField(3);

  @$pb.TagNumber(4)
  Notification get notification => $_getN(3);
  @$pb.TagNumber(4)
  set notification(Notification value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasNotification() => $_has(3);
  @$pb.TagNumber(4)
  void clearNotification() => $_clearField(4);
  @$pb.TagNumber(4)
  Notification ensureNotification() => $_ensure(3);

  /// Omit the override notification to suppress echo on this device.
  @$pb.TagNumber(5)
  $core.String get overrideDeviceId => $_getSZ(4);
  @$pb.TagNumber(5)
  set overrideDeviceId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOverrideDeviceId() => $_has(4);
  @$pb.TagNumber(5)
  void clearOverrideDeviceId() => $_clearField(5);

  @$pb.TagNumber(6)
  Notification get overrideNotification => $_getN(5);
  @$pb.TagNumber(6)
  set overrideNotification(Notification value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasOverrideNotification() => $_has(5);
  @$pb.TagNumber(6)
  void clearOverrideNotification() => $_clearField(6);
  @$pb.TagNumber(6)
  Notification ensureOverrideNotification() => $_ensure(5);
}

class PublishSubscriptionResponse extends $pb.GeneratedMessage {
  factory PublishSubscriptionResponse({
    $0.Status? status,
    $core.int? matched,
    $core.int? published,
    $core.int? failed,
  }) {
    final result = PublishSubscriptionResponse._();
    if (status != null) result.status = status;
    if (matched != null) result.matched = matched;
    if (published != null) result.published = published;
    if (failed != null) result.failed = failed;
    return result;
  }

  PublishSubscriptionResponse._();

  factory PublishSubscriptionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishSubscriptionResponse()..mergeFromBuffer(data, registry);
  factory PublishSubscriptionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishSubscriptionResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishSubscriptionResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: PublishSubscriptionResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aI(2, _omitFieldNames ? '' : 'matched', fieldType: $pb.PbFieldType.OU3)
    ..aI(3, _omitFieldNames ? '' : 'published', fieldType: $pb.PbFieldType.OU3)
    ..aI(4, _omitFieldNames ? '' : 'failed', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishSubscriptionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishSubscriptionResponse copyWith(
          void Function(PublishSubscriptionResponse) updates) =>
      super.copyWith(
              (message) => updates(message as PublishSubscriptionResponse))
          as PublishSubscriptionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PublishSubscriptionResponse() / PublishSubscriptionResponse.new instead')
  static PublishSubscriptionResponse create() =>
      PublishSubscriptionResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      PublishSubscriptionResponse._();
  @$core.override
  PublishSubscriptionResponse createEmptyInstance() =>
      PublishSubscriptionResponse._();
  @$core.pragma('dart2js:noInline')
  static PublishSubscriptionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PublishSubscriptionResponse>(
          PublishSubscriptionResponse.$_createMessage);
  static PublishSubscriptionResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.int get matched => $_getIZ(1);
  @$pb.TagNumber(2)
  set matched($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMatched() => $_has(1);
  @$pb.TagNumber(2)
  void clearMatched() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get published => $_getIZ(2);
  @$pb.TagNumber(3)
  set published($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPublished() => $_has(2);
  @$pb.TagNumber(3)
  void clearPublished() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get failed => $_getIZ(3);
  @$pb.TagNumber(4)
  set failed($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFailed() => $_has(3);
  @$pb.TagNumber(4)
  void clearFailed() => $_clearField(4);
}

class NodeStatusRequest extends $pb.GeneratedMessage {
  factory NodeStatusRequest() => NodeStatusRequest._();

  NodeStatusRequest._();

  factory NodeStatusRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeStatusRequest()..mergeFromBuffer(data, registry);
  factory NodeStatusRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeStatusRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeStatusRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: NodeStatusRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeStatusRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeStatusRequest copyWith(void Function(NodeStatusRequest) updates) =>
      super.copyWith((message) => updates(message as NodeStatusRequest))
          as NodeStatusRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeStatusRequest() / NodeStatusRequest.new instead')
  static NodeStatusRequest create() => NodeStatusRequest._();
  static $pb.GeneratedMessage $_createMessage() => NodeStatusRequest._();
  @$core.override
  NodeStatusRequest createEmptyInstance() => NodeStatusRequest._();
  @$core.pragma('dart2js:noInline')
  static NodeStatusRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeStatusRequest>(
          NodeStatusRequest.$_createMessage);
  static NodeStatusRequest? _defaultInstance;
}

class NodeStatusResponse extends $pb.GeneratedMessage {
  factory NodeStatusResponse({
    $0.Status? status,
    $core.bool? ready,
    $core.String? nodeId,
    $fixnum.Int64? onlineDevices,
  }) {
    final result = NodeStatusResponse._();
    if (status != null) result.status = status;
    if (ready != null) result.ready = ready;
    if (nodeId != null) result.nodeId = nodeId;
    if (onlineDevices != null) result.onlineDevices = onlineDevices;
    return result;
  }

  NodeStatusResponse._();

  factory NodeStatusResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeStatusResponse()..mergeFromBuffer(data, registry);
  factory NodeStatusResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeStatusResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeStatusResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: NodeStatusResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'ready')
    ..aOS(3, _omitFieldNames ? '' : 'nodeId')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'onlineDevices', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeStatusResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeStatusResponse copyWith(void Function(NodeStatusResponse) updates) =>
      super.copyWith((message) => updates(message as NodeStatusResponse))
          as NodeStatusResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeStatusResponse() / NodeStatusResponse.new instead')
  static NodeStatusResponse create() => NodeStatusResponse._();
  static $pb.GeneratedMessage $_createMessage() => NodeStatusResponse._();
  @$core.override
  NodeStatusResponse createEmptyInstance() => NodeStatusResponse._();
  @$core.pragma('dart2js:noInline')
  static NodeStatusResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeStatusResponse>(
          NodeStatusResponse.$_createMessage);
  static NodeStatusResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.bool get ready => $_getBF(1);
  @$pb.TagNumber(2)
  set ready($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReady() => $_has(1);
  @$pb.TagNumber(2)
  void clearReady() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get nodeId => $_getSZ(2);
  @$pb.TagNumber(3)
  set nodeId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNodeId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNodeId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get onlineDevices => $_getI64(3);
  @$pb.TagNumber(4)
  set onlineDevices($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOnlineDevices() => $_has(3);
  @$pb.TagNumber(4)
  void clearOnlineDevices() => $_clearField(4);
}

class mqttApi {
  final $pb.RpcClient _client;

  mqttApi(this._client);

  $async.Future<SetSubscriptionsResponse> setSubscriptions(
          $pb.ClientContext? ctx, SetSubscriptionsRequest request) =>
      _client.invoke<SetSubscriptionsResponse>(
          ctx, 'mqtt', 'SetSubscriptions', request, SetSubscriptionsResponse());
  $async.Future<PublishSubscriptionResponse> publishSubscription(
          $pb.ClientContext? ctx, PublishSubscriptionRequest request) =>
      _client.invoke<PublishSubscriptionResponse>(ctx, 'mqtt',
          'PublishSubscription', request, PublishSubscriptionResponse());
  $async.Future<RegisterResponse> register(
          $pb.ClientContext? ctx, RegisterRequest request) =>
      _client.invoke<RegisterResponse>(
          ctx, 'mqtt', 'Register', request, RegisterResponse());
  $async.Future<DeviceResponse> unregister(
          $pb.ClientContext? ctx, DeviceRequest request) =>
      _client.invoke<DeviceResponse>(
          ctx, 'mqtt', 'Unregister', request, DeviceResponse());
  $async.Future<DeviceResponse> revokeDevice(
          $pb.ClientContext? ctx, DeviceRequest request) =>
      _client.invoke<DeviceResponse>(
          ctx, 'mqtt', 'RevokeDevice', request, DeviceResponse());
  $async.Future<DeviceResponse> disconnectDevice(
          $pb.ClientContext? ctx, DeviceRequest request) =>
      _client.invoke<DeviceResponse>(
          ctx, 'mqtt', 'DisconnectDevice', request, DeviceResponse());

  /// Broker-to-broker cleanup after the route change has committed.
  $async.Future<DeviceResponse> closeConnection(
          $pb.ClientContext? ctx, $1.ConnectionRef request) =>
      _client.invoke<DeviceResponse>(
          ctx, 'mqtt', 'CloseConnection', request, DeviceResponse());
  $async.Future<ListDevicesResponse> listDevices(
          $pb.ClientContext? ctx, ListDevicesRequest request) =>
      _client.invoke<ListDevicesResponse>(
          ctx, 'mqtt', 'ListDevices', request, ListDevicesResponse());
  $async.Future<BatchListDevicesResponse> batchListDevices(
          $pb.ClientContext? ctx, BatchListDevicesRequest request) =>
      _client.invoke<BatchListDevicesResponse>(
          ctx, 'mqtt', 'BatchListDevices', request, BatchListDevicesResponse());
  $async.Future<BatchPublishResponse> batchPublish(
          $pb.ClientContext? ctx, BatchPublishRequest request) =>
      _client.invoke<BatchPublishResponse>(
          ctx, 'mqtt', 'BatchPublish', request, BatchPublishResponse());
  $async.Future<PublishResponse> publish(
          $pb.ClientContext? ctx, PublishRequest request) =>
      _client.invoke<PublishResponse>(
          ctx, 'mqtt', 'Publish', request, PublishResponse());
  $async.Future<NodeStatusResponse> getNodeStatus(
          $pb.ClientContext? ctx, NodeStatusRequest request) =>
      _client.invoke<NodeStatusResponse>(
          ctx, 'mqtt', 'GetNodeStatus', request, NodeStatusResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
