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

class ModelRuntime extends $pb.GeneratedMessage {
  factory ModelRuntime({
    $core.String? id,
    $fixnum.Int64? epoch,
    $fixnum.Int64? partitions,
  }) {
    final result = ModelRuntime._();
    if (id != null) result.id = id;
    if (epoch != null) result.epoch = epoch;
    if (partitions != null) result.partitions = partitions;
    return result;
  }

  ModelRuntime._();

  factory ModelRuntime.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelRuntime()..mergeFromBuffer(data, registry);
  factory ModelRuntime.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelRuntime()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelRuntime',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ModelRuntime.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'epoch')
    ..aInt64(3, _omitFieldNames ? '' : 'partitions')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelRuntime clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelRuntime copyWith(void Function(ModelRuntime) updates) =>
      super.copyWith((message) => updates(message as ModelRuntime))
          as ModelRuntime;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelRuntime() / ModelRuntime.new instead')
  static ModelRuntime create() => ModelRuntime._();
  static $pb.GeneratedMessage $_createMessage() => ModelRuntime._();
  @$core.override
  ModelRuntime createEmptyInstance() => ModelRuntime._();
  @$core.pragma('dart2js:noInline')
  static ModelRuntime getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelRuntime>(
          ModelRuntime.$_createMessage);
  static ModelRuntime? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get epoch => $_getI64(1);
  @$pb.TagNumber(2)
  set epoch($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEpoch() => $_has(1);
  @$pb.TagNumber(2)
  void clearEpoch() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get partitions => $_getI64(2);
  @$pb.TagNumber(3)
  set partitions($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPartitions() => $_has(2);
  @$pb.TagNumber(3)
  void clearPartitions() => $_clearField(3);
}

class ModelLease extends $pb.GeneratedMessage {
  factory ModelLease({
    $core.String? id,
    $core.String? owner,
    $fixnum.Int64? expiresAtMs,
  }) {
    final result = ModelLease._();
    if (id != null) result.id = id;
    if (owner != null) result.owner = owner;
    if (expiresAtMs != null) result.expiresAtMs = expiresAtMs;
    return result;
  }

  ModelLease._();

  factory ModelLease.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelLease()..mergeFromBuffer(data, registry);
  factory ModelLease.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelLease()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelLease',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ModelLease.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'owner')
    ..aInt64(3, _omitFieldNames ? '' : 'expiresAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelLease clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelLease copyWith(void Function(ModelLease) updates) =>
      super.copyWith((message) => updates(message as ModelLease)) as ModelLease;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelLease() / ModelLease.new instead')
  static ModelLease create() => ModelLease._();
  static $pb.GeneratedMessage $_createMessage() => ModelLease._();
  @$core.override
  ModelLease createEmptyInstance() => ModelLease._();
  @$core.pragma('dart2js:noInline')
  static ModelLease getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelLease>(ModelLease.$_createMessage);
  static ModelLease? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get owner => $_getSZ(1);
  @$pb.TagNumber(2)
  set owner($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOwner() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwner() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get expiresAtMs => $_getI64(2);
  @$pb.TagNumber(3)
  set expiresAtMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasExpiresAtMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearExpiresAtMs() => $_clearField(3);
}

class ModelShard extends $pb.GeneratedMessage {
  factory ModelShard({
    $fixnum.Int64? id,
    $fixnum.Int64? sequence,
  }) {
    final result = ModelShard._();
    if (id != null) result.id = id;
    if (sequence != null) result.sequence = sequence;
    return result;
  }

  ModelShard._();

  factory ModelShard.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelShard()..mergeFromBuffer(data, registry);
  factory ModelShard.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelShard()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelShard',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ModelShard.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'sequence')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelShard clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelShard copyWith(void Function(ModelShard) updates) =>
      super.copyWith((message) => updates(message as ModelShard)) as ModelShard;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelShard() / ModelShard.new instead')
  static ModelShard create() => ModelShard._();
  static $pb.GeneratedMessage $_createMessage() => ModelShard._();
  @$core.override
  ModelShard createEmptyInstance() => ModelShard._();
  @$core.pragma('dart2js:noInline')
  static ModelShard getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelShard>(ModelShard.$_createMessage);
  static ModelShard? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get sequence => $_getI64(1);
  @$pb.TagNumber(2)
  set sequence($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSequence() => $_has(1);
  @$pb.TagNumber(2)
  void clearSequence() => $_clearField(2);
}

class ModelOutbox extends $pb.GeneratedMessage {
  factory ModelOutbox({
    $core.String? eventId,
    $fixnum.Int64? shardId,
    $fixnum.Int64? shardSeq,
    $core.List<$core.int>? message,
    $core.bool? published,
  }) {
    final result = ModelOutbox._();
    if (eventId != null) result.eventId = eventId;
    if (shardId != null) result.shardId = shardId;
    if (shardSeq != null) result.shardSeq = shardSeq;
    if (message != null) result.message = message;
    if (published != null) result.published = published;
    return result;
  }

  ModelOutbox._();

  factory ModelOutbox.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelOutbox()..mergeFromBuffer(data, registry);
  factory ModelOutbox.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelOutbox()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelOutbox',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: ModelOutbox.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'eventId')
    ..aInt64(2, _omitFieldNames ? '' : 'shardId')
    ..aInt64(3, _omitFieldNames ? '' : 'shardSeq')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'message', $pb.PbFieldType.OY)
    ..aOB(5, _omitFieldNames ? '' : 'published')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelOutbox clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelOutbox copyWith(void Function(ModelOutbox) updates) =>
      super.copyWith((message) => updates(message as ModelOutbox))
          as ModelOutbox;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelOutbox() / ModelOutbox.new instead')
  static ModelOutbox create() => ModelOutbox._();
  static $pb.GeneratedMessage $_createMessage() => ModelOutbox._();
  @$core.override
  ModelOutbox createEmptyInstance() => ModelOutbox._();
  @$core.pragma('dart2js:noInline')
  static ModelOutbox getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelOutbox>(
          ModelOutbox.$_createMessage);
  static ModelOutbox? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get eventId => $_getSZ(0);
  @$pb.TagNumber(1)
  set eventId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEventId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEventId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get shardId => $_getI64(1);
  @$pb.TagNumber(2)
  set shardId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasShardId() => $_has(1);
  @$pb.TagNumber(2)
  void clearShardId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get shardSeq => $_getI64(2);
  @$pb.TagNumber(3)
  set shardSeq($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasShardSeq() => $_has(2);
  @$pb.TagNumber(3)
  void clearShardSeq() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get message => $_getN(3);
  @$pb.TagNumber(4)
  set message($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMessage() => $_has(3);
  @$pb.TagNumber(4)
  void clearMessage() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get published => $_getBF(4);
  @$pb.TagNumber(5)
  set published($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPublished() => $_has(4);
  @$pb.TagNumber(5)
  void clearPublished() => $_clearField(5);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
