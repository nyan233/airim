// This is a generated file - do not edit.
//
// Generated from infra/mqtt/events.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'events.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'events.pbenum.dart';

class DevicePresenceEvent extends $pb.GeneratedMessage {
  factory DevicePresenceEvent({
    $core.String? eventId,
    PresenceType? eventType,
    $fixnum.Int64? userId,
    $core.String? deviceId,
    $core.String? connectionId,
    $core.String? nodeId,
    $fixnum.Int64? presenceVersion,
    $core.int? shardId,
    $fixnum.Int64? shardSeq,
    $fixnum.Int64? occurredAtMs,
    PresenceReason? reason,
  }) {
    final result = DevicePresenceEvent._();
    if (eventId != null) result.eventId = eventId;
    if (eventType != null) result.eventType = eventType;
    if (userId != null) result.userId = userId;
    if (deviceId != null) result.deviceId = deviceId;
    if (connectionId != null) result.connectionId = connectionId;
    if (nodeId != null) result.nodeId = nodeId;
    if (presenceVersion != null) result.presenceVersion = presenceVersion;
    if (shardId != null) result.shardId = shardId;
    if (shardSeq != null) result.shardSeq = shardSeq;
    if (occurredAtMs != null) result.occurredAtMs = occurredAtMs;
    if (reason != null) result.reason = reason;
    return result;
  }

  DevicePresenceEvent._();

  factory DevicePresenceEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DevicePresenceEvent()..mergeFromBuffer(data, registry);
  factory DevicePresenceEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DevicePresenceEvent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DevicePresenceEvent',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.mqtt'),
      createEmptyInstance: DevicePresenceEvent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'eventId')
    ..aE<PresenceType>(2, _omitFieldNames ? '' : 'eventType',
        enumValues: PresenceType.values)
    ..aInt64(3, _omitFieldNames ? '' : 'userId')
    ..aOS(4, _omitFieldNames ? '' : 'deviceId')
    ..aOS(5, _omitFieldNames ? '' : 'connectionId')
    ..aOS(6, _omitFieldNames ? '' : 'nodeId')
    ..aInt64(7, _omitFieldNames ? '' : 'presenceVersion')
    ..aI(8, _omitFieldNames ? '' : 'shardId', fieldType: $pb.PbFieldType.OU3)
    ..aInt64(9, _omitFieldNames ? '' : 'shardSeq')
    ..aInt64(10, _omitFieldNames ? '' : 'occurredAtMs')
    ..aE<PresenceReason>(11, _omitFieldNames ? '' : 'reason',
        enumValues: PresenceReason.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DevicePresenceEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DevicePresenceEvent copyWith(void Function(DevicePresenceEvent) updates) =>
      super.copyWith((message) => updates(message as DevicePresenceEvent))
          as DevicePresenceEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use DevicePresenceEvent() / DevicePresenceEvent.new instead')
  static DevicePresenceEvent create() => DevicePresenceEvent._();
  static $pb.GeneratedMessage $_createMessage() => DevicePresenceEvent._();
  @$core.override
  DevicePresenceEvent createEmptyInstance() => DevicePresenceEvent._();
  @$core.pragma('dart2js:noInline')
  static DevicePresenceEvent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DevicePresenceEvent>(
          DevicePresenceEvent.$_createMessage);
  static DevicePresenceEvent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get eventId => $_getSZ(0);
  @$pb.TagNumber(1)
  set eventId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEventId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEventId() => $_clearField(1);

  @$pb.TagNumber(2)
  PresenceType get eventType => $_getN(1);
  @$pb.TagNumber(2)
  set eventType(PresenceType value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasEventType() => $_has(1);
  @$pb.TagNumber(2)
  void clearEventType() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get userId => $_getI64(2);
  @$pb.TagNumber(3)
  set userId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get deviceId => $_getSZ(3);
  @$pb.TagNumber(4)
  set deviceId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDeviceId() => $_has(3);
  @$pb.TagNumber(4)
  void clearDeviceId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get connectionId => $_getSZ(4);
  @$pb.TagNumber(5)
  set connectionId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasConnectionId() => $_has(4);
  @$pb.TagNumber(5)
  void clearConnectionId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get nodeId => $_getSZ(5);
  @$pb.TagNumber(6)
  set nodeId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNodeId() => $_has(5);
  @$pb.TagNumber(6)
  void clearNodeId() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get presenceVersion => $_getI64(6);
  @$pb.TagNumber(7)
  set presenceVersion($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPresenceVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearPresenceVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.int get shardId => $_getIZ(7);
  @$pb.TagNumber(8)
  set shardId($core.int value) => $_setUnsignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasShardId() => $_has(7);
  @$pb.TagNumber(8)
  void clearShardId() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get shardSeq => $_getI64(8);
  @$pb.TagNumber(9)
  set shardSeq($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasShardSeq() => $_has(8);
  @$pb.TagNumber(9)
  void clearShardSeq() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get occurredAtMs => $_getI64(9);
  @$pb.TagNumber(10)
  set occurredAtMs($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasOccurredAtMs() => $_has(9);
  @$pb.TagNumber(10)
  void clearOccurredAtMs() => $_clearField(10);

  @$pb.TagNumber(11)
  PresenceReason get reason => $_getN(10);
  @$pb.TagNumber(11)
  set reason(PresenceReason value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasReason() => $_has(10);
  @$pb.TagNumber(11)
  void clearReason() => $_clearField(11);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
