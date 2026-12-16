// This is a generated file - do not edit.
//
// Generated from user/state.proto.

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

class ModelSessionDevice extends $pb.GeneratedMessage {
  factory ModelSessionDevice({
    $core.String? tokenHash,
    $core.String? deviceId,
    $fixnum.Int64? expiresAt,
  }) {
    final result = ModelSessionDevice._();
    if (tokenHash != null) result.tokenHash = tokenHash;
    if (deviceId != null) result.deviceId = deviceId;
    if (expiresAt != null) result.expiresAt = expiresAt;
    return result;
  }

  ModelSessionDevice._();

  factory ModelSessionDevice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelSessionDevice()..mergeFromBuffer(data, registry);
  factory ModelSessionDevice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelSessionDevice()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelSessionDevice',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelSessionDevice.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'tokenHash')
    ..aOS(2, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(3, _omitFieldNames ? '' : 'expiresAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelSessionDevice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelSessionDevice copyWith(void Function(ModelSessionDevice) updates) =>
      super.copyWith((message) => updates(message as ModelSessionDevice))
          as ModelSessionDevice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelSessionDevice() / ModelSessionDevice.new instead')
  static ModelSessionDevice create() => ModelSessionDevice._();
  static $pb.GeneratedMessage $_createMessage() => ModelSessionDevice._();
  @$core.override
  ModelSessionDevice createEmptyInstance() => ModelSessionDevice._();
  @$core.pragma('dart2js:noInline')
  static ModelSessionDevice getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelSessionDevice>(
          ModelSessionDevice.$_createMessage);
  static ModelSessionDevice? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tokenHash => $_getSZ(0);
  @$pb.TagNumber(1)
  set tokenHash($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTokenHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearTokenHash() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get deviceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set deviceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDeviceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearDeviceId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get expiresAt => $_getI64(2);
  @$pb.TagNumber(3)
  set expiresAt($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasExpiresAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearExpiresAt() => $_clearField(3);
}

class ModelDeviceRoute extends $pb.GeneratedMessage {
  factory ModelDeviceRoute({
    $core.String? deviceId,
    $fixnum.Int64? userId,
    $core.String? nodeId,
    $core.String? connectionId,
    $fixnum.Int64? presenceVersion,
    $core.bool? online,
  }) {
    final result = ModelDeviceRoute._();
    if (deviceId != null) result.deviceId = deviceId;
    if (userId != null) result.userId = userId;
    if (nodeId != null) result.nodeId = nodeId;
    if (connectionId != null) result.connectionId = connectionId;
    if (presenceVersion != null) result.presenceVersion = presenceVersion;
    if (online != null) result.online = online;
    return result;
  }

  ModelDeviceRoute._();

  factory ModelDeviceRoute.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelDeviceRoute()..mergeFromBuffer(data, registry);
  factory ModelDeviceRoute.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelDeviceRoute()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelDeviceRoute',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelDeviceRoute.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'nodeId')
    ..aOS(4, _omitFieldNames ? '' : 'connectionId')
    ..aInt64(5, _omitFieldNames ? '' : 'presenceVersion')
    ..aOB(6, _omitFieldNames ? '' : 'online')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelDeviceRoute clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelDeviceRoute copyWith(void Function(ModelDeviceRoute) updates) =>
      super.copyWith((message) => updates(message as ModelDeviceRoute))
          as ModelDeviceRoute;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelDeviceRoute() / ModelDeviceRoute.new instead')
  static ModelDeviceRoute create() => ModelDeviceRoute._();
  static $pb.GeneratedMessage $_createMessage() => ModelDeviceRoute._();
  @$core.override
  ModelDeviceRoute createEmptyInstance() => ModelDeviceRoute._();
  @$core.pragma('dart2js:noInline')
  static ModelDeviceRoute getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelDeviceRoute>(
          ModelDeviceRoute.$_createMessage);
  static ModelDeviceRoute? _defaultInstance;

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
  $core.String get nodeId => $_getSZ(2);
  @$pb.TagNumber(3)
  set nodeId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNodeId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNodeId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get connectionId => $_getSZ(3);
  @$pb.TagNumber(4)
  set connectionId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasConnectionId() => $_has(3);
  @$pb.TagNumber(4)
  void clearConnectionId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get presenceVersion => $_getI64(4);
  @$pb.TagNumber(5)
  set presenceVersion($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPresenceVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearPresenceVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get online => $_getBF(5);
  @$pb.TagNumber(6)
  set online($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasOnline() => $_has(5);
  @$pb.TagNumber(6)
  void clearOnline() => $_clearField(6);
}

class ModelPresenceCursor extends $pb.GeneratedMessage {
  factory ModelPresenceCursor({
    $fixnum.Int64? shardId,
    $fixnum.Int64? shardSeq,
    $core.String? eventId,
  }) {
    final result = ModelPresenceCursor._();
    if (shardId != null) result.shardId = shardId;
    if (shardSeq != null) result.shardSeq = shardSeq;
    if (eventId != null) result.eventId = eventId;
    return result;
  }

  ModelPresenceCursor._();

  factory ModelPresenceCursor.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPresenceCursor()..mergeFromBuffer(data, registry);
  factory ModelPresenceCursor.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPresenceCursor()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPresenceCursor',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelPresenceCursor.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'shardId')
    ..aInt64(2, _omitFieldNames ? '' : 'shardSeq')
    ..aOS(3, _omitFieldNames ? '' : 'eventId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPresenceCursor clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPresenceCursor copyWith(void Function(ModelPresenceCursor) updates) =>
      super.copyWith((message) => updates(message as ModelPresenceCursor))
          as ModelPresenceCursor;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ModelPresenceCursor() / ModelPresenceCursor.new instead')
  static ModelPresenceCursor create() => ModelPresenceCursor._();
  static $pb.GeneratedMessage $_createMessage() => ModelPresenceCursor._();
  @$core.override
  ModelPresenceCursor createEmptyInstance() => ModelPresenceCursor._();
  @$core.pragma('dart2js:noInline')
  static ModelPresenceCursor getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelPresenceCursor>(
          ModelPresenceCursor.$_createMessage);
  static ModelPresenceCursor? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get shardId => $_getI64(0);
  @$pb.TagNumber(1)
  set shardId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasShardId() => $_has(0);
  @$pb.TagNumber(1)
  void clearShardId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get shardSeq => $_getI64(1);
  @$pb.TagNumber(2)
  set shardSeq($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasShardSeq() => $_has(1);
  @$pb.TagNumber(2)
  void clearShardSeq() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get eventId => $_getSZ(2);
  @$pb.TagNumber(3)
  set eventId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEventId() => $_has(2);
  @$pb.TagNumber(3)
  void clearEventId() => $_clearField(3);
}

class ModelPreference extends $pb.GeneratedMessage {
  factory ModelPreference({
    $core.String? key,
    $fixnum.Int64? userId,
    $fixnum.Int64? peerId,
    $core.bool? pinned,
    $core.bool? muted,
    $core.bool? hidden,
    $core.bool? blocked,
    $core.bool? shareReadReceipts,
    $fixnum.Int64? blockVersion,
  }) {
    final result = ModelPreference._();
    if (key != null) result.key = key;
    if (userId != null) result.userId = userId;
    if (peerId != null) result.peerId = peerId;
    if (pinned != null) result.pinned = pinned;
    if (muted != null) result.muted = muted;
    if (hidden != null) result.hidden = hidden;
    if (blocked != null) result.blocked = blocked;
    if (shareReadReceipts != null) result.shareReadReceipts = shareReadReceipts;
    if (blockVersion != null) result.blockVersion = blockVersion;
    return result;
  }

  ModelPreference._();

  factory ModelPreference.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPreference()..mergeFromBuffer(data, registry);
  factory ModelPreference.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPreference()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPreference',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelPreference.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aInt64(3, _omitFieldNames ? '' : 'peerId')
    ..aOB(4, _omitFieldNames ? '' : 'pinned')
    ..aOB(5, _omitFieldNames ? '' : 'muted')
    ..aOB(6, _omitFieldNames ? '' : 'hidden')
    ..aOB(7, _omitFieldNames ? '' : 'blocked')
    ..aOB(8, _omitFieldNames ? '' : 'shareReadReceipts')
    ..aInt64(9, _omitFieldNames ? '' : 'blockVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPreference clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPreference copyWith(void Function(ModelPreference) updates) =>
      super.copyWith((message) => updates(message as ModelPreference))
          as ModelPreference;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelPreference() / ModelPreference.new instead')
  static ModelPreference create() => ModelPreference._();
  static $pb.GeneratedMessage $_createMessage() => ModelPreference._();
  @$core.override
  ModelPreference createEmptyInstance() => ModelPreference._();
  @$core.pragma('dart2js:noInline')
  static ModelPreference getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelPreference>(
          ModelPreference.$_createMessage);
  static ModelPreference? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get peerId => $_getI64(2);
  @$pb.TagNumber(3)
  set peerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeerId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get pinned => $_getBF(3);
  @$pb.TagNumber(4)
  set pinned($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPinned() => $_has(3);
  @$pb.TagNumber(4)
  void clearPinned() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get muted => $_getBF(4);
  @$pb.TagNumber(5)
  set muted($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMuted() => $_has(4);
  @$pb.TagNumber(5)
  void clearMuted() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get hidden => $_getBF(5);
  @$pb.TagNumber(6)
  set hidden($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHidden() => $_has(5);
  @$pb.TagNumber(6)
  void clearHidden() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get blocked => $_getBF(6);
  @$pb.TagNumber(7)
  set blocked($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasBlocked() => $_has(6);
  @$pb.TagNumber(7)
  void clearBlocked() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get shareReadReceipts => $_getBF(7);
  @$pb.TagNumber(8)
  set shareReadReceipts($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasShareReadReceipts() => $_has(7);
  @$pb.TagNumber(8)
  void clearShareReadReceipts() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get blockVersion => $_getI64(8);
  @$pb.TagNumber(9)
  set blockVersion($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasBlockVersion() => $_has(8);
  @$pb.TagNumber(9)
  void clearBlockVersion() => $_clearField(9);
}

class ModelPolicyOutbox extends $pb.GeneratedMessage {
  factory ModelPolicyOutbox({
    $core.String? eventId,
    $fixnum.Int64? userId,
    $fixnum.Int64? dueAtMs,
  }) {
    final result = ModelPolicyOutbox._();
    if (eventId != null) result.eventId = eventId;
    if (userId != null) result.userId = userId;
    if (dueAtMs != null) result.dueAtMs = dueAtMs;
    return result;
  }

  ModelPolicyOutbox._();

  factory ModelPolicyOutbox.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPolicyOutbox()..mergeFromBuffer(data, registry);
  factory ModelPolicyOutbox.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPolicyOutbox()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPolicyOutbox',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelPolicyOutbox.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'eventId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aInt64(3, _omitFieldNames ? '' : 'dueAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPolicyOutbox clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPolicyOutbox copyWith(void Function(ModelPolicyOutbox) updates) =>
      super.copyWith((message) => updates(message as ModelPolicyOutbox))
          as ModelPolicyOutbox;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelPolicyOutbox() / ModelPolicyOutbox.new instead')
  static ModelPolicyOutbox create() => ModelPolicyOutbox._();
  static $pb.GeneratedMessage $_createMessage() => ModelPolicyOutbox._();
  @$core.override
  ModelPolicyOutbox createEmptyInstance() => ModelPolicyOutbox._();
  @$core.pragma('dart2js:noInline')
  static ModelPolicyOutbox getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelPolicyOutbox>(
          ModelPolicyOutbox.$_createMessage);
  static ModelPolicyOutbox? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get eventId => $_getSZ(0);
  @$pb.TagNumber(1)
  set eventId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEventId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEventId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get dueAtMs => $_getI64(2);
  @$pb.TagNumber(3)
  set dueAtMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDueAtMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearDueAtMs() => $_clearField(3);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
