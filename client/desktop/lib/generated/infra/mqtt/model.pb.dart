// This is a generated file - do not edit.
//
// Generated from infra/mqtt/model.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

class ModelDevice extends $pb.GeneratedMessage {
  factory ModelDevice({
    $core.String? deviceId,
    $fixnum.Int64? userId,
    $core.List<$core.int>? deviceKey,
    $core.int? status,
    $fixnum.Int64? keyVersion,
    $core.String? registrationId,
    $core.String? connectionId,
    $core.String? nodeId,
    $core.bool? online,
    $fixnum.Int64? presenceVersion,
    $fixnum.Int64? createdAtMs,
    $fixnum.Int64? updatedAtMs,
    $fixnum.Int64? lastSeenAtMs,
  }) {
    final result = ModelDevice._();
    if (deviceId != null) result.deviceId = deviceId;
    if (userId != null) result.userId = userId;
    if (deviceKey != null) result.deviceKey = deviceKey;
    if (status != null) result.status = status;
    if (keyVersion != null) result.keyVersion = keyVersion;
    if (registrationId != null) result.registrationId = registrationId;
    if (connectionId != null) result.connectionId = connectionId;
    if (nodeId != null) result.nodeId = nodeId;
    if (online != null) result.online = online;
    if (presenceVersion != null) result.presenceVersion = presenceVersion;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (updatedAtMs != null) result.updatedAtMs = updatedAtMs;
    if (lastSeenAtMs != null) result.lastSeenAtMs = lastSeenAtMs;
    return result;
  }

  ModelDevice._();

  factory ModelDevice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelDevice()..mergeFromBuffer(data, registry);
  factory ModelDevice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelDevice()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelDevice',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ModelDevice.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'deviceKey', $pb.PbFieldType.OY)
    ..aI(4, _omitFieldNames ? '' : 'status')
    ..aInt64(5, _omitFieldNames ? '' : 'keyVersion')
    ..aOS(6, _omitFieldNames ? '' : 'registrationId')
    ..aOS(7, _omitFieldNames ? '' : 'connectionId')
    ..aOS(8, _omitFieldNames ? '' : 'nodeId')
    ..aOB(9, _omitFieldNames ? '' : 'online')
    ..aInt64(10, _omitFieldNames ? '' : 'presenceVersion')
    ..aInt64(11, _omitFieldNames ? '' : 'createdAtMs')
    ..aInt64(12, _omitFieldNames ? '' : 'updatedAtMs')
    ..aInt64(13, _omitFieldNames ? '' : 'lastSeenAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelDevice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelDevice copyWith(void Function(ModelDevice) updates) =>
      super.copyWith((message) => updates(message as ModelDevice))
          as ModelDevice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelDevice() / ModelDevice.new instead')
  static ModelDevice create() => ModelDevice._();
  static $pb.GeneratedMessage $_createMessage() => ModelDevice._();
  @$core.override
  ModelDevice createEmptyInstance() => ModelDevice._();
  @$core.pragma('dart2js:noInline')
  static ModelDevice getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelDevice>(
          ModelDevice.$_createMessage);
  static ModelDevice? _defaultInstance;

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
  $core.List<$core.int> get deviceKey => $_getN(2);
  @$pb.TagNumber(3)
  set deviceKey($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDeviceKey() => $_has(2);
  @$pb.TagNumber(3)
  void clearDeviceKey() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get status => $_getIZ(3);
  @$pb.TagNumber(4)
  set status($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasStatus() => $_has(3);
  @$pb.TagNumber(4)
  void clearStatus() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get keyVersion => $_getI64(4);
  @$pb.TagNumber(5)
  set keyVersion($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasKeyVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearKeyVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get registrationId => $_getSZ(5);
  @$pb.TagNumber(6)
  set registrationId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRegistrationId() => $_has(5);
  @$pb.TagNumber(6)
  void clearRegistrationId() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get connectionId => $_getSZ(6);
  @$pb.TagNumber(7)
  set connectionId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasConnectionId() => $_has(6);
  @$pb.TagNumber(7)
  void clearConnectionId() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get nodeId => $_getSZ(7);
  @$pb.TagNumber(8)
  set nodeId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasNodeId() => $_has(7);
  @$pb.TagNumber(8)
  void clearNodeId() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get online => $_getBF(8);
  @$pb.TagNumber(9)
  set online($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasOnline() => $_has(8);
  @$pb.TagNumber(9)
  void clearOnline() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get presenceVersion => $_getI64(9);
  @$pb.TagNumber(10)
  set presenceVersion($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasPresenceVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearPresenceVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get createdAtMs => $_getI64(10);
  @$pb.TagNumber(11)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasCreatedAtMs() => $_has(10);
  @$pb.TagNumber(11)
  void clearCreatedAtMs() => $_clearField(11);

  @$pb.TagNumber(12)
  $fixnum.Int64 get updatedAtMs => $_getI64(11);
  @$pb.TagNumber(12)
  set updatedAtMs($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasUpdatedAtMs() => $_has(11);
  @$pb.TagNumber(12)
  void clearUpdatedAtMs() => $_clearField(12);

  @$pb.TagNumber(13)
  $fixnum.Int64 get lastSeenAtMs => $_getI64(12);
  @$pb.TagNumber(13)
  set lastSeenAtMs($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasLastSeenAtMs() => $_has(12);
  @$pb.TagNumber(13)
  void clearLastSeenAtMs() => $_clearField(13);
}

class ModelNonce extends $pb.GeneratedMessage {
  factory ModelNonce({
    $core.String? id,
    $fixnum.Int64? expiresAt,
  }) {
    final result = ModelNonce._();
    if (id != null) result.id = id;
    if (expiresAt != null) result.expiresAt = expiresAt;
    return result;
  }

  ModelNonce._();

  factory ModelNonce.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelNonce()..mergeFromBuffer(data, registry);
  factory ModelNonce.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelNonce()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelNonce',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ModelNonce.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'expiresAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelNonce clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelNonce copyWith(void Function(ModelNonce) updates) =>
      super.copyWith((message) => updates(message as ModelNonce)) as ModelNonce;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelNonce() / ModelNonce.new instead')
  static ModelNonce create() => ModelNonce._();
  static $pb.GeneratedMessage $_createMessage() => ModelNonce._();
  @$core.override
  ModelNonce createEmptyInstance() => ModelNonce._();
  @$core.pragma('dart2js:noInline')
  static ModelNonce getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelNonce>(ModelNonce.$_createMessage);
  static ModelNonce? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get expiresAt => $_getI64(1);
  @$pb.TagNumber(2)
  set expiresAt($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpiresAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpiresAt() => $_clearField(2);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
