// This is a generated file - do not edit.
//
// Generated from infra/mq/api.proto.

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

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class HeaderKeyValue extends $pb.GeneratedMessage {
  factory HeaderKeyValue({
    $core.String? key,
    $core.String? value,
  }) {
    final result = HeaderKeyValue._();
    if (key != null) result.key = key;
    if (value != null) result.value = value;
    return result;
  }

  HeaderKeyValue._();

  factory HeaderKeyValue.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HeaderKeyValue()..mergeFromBuffer(data, registry);
  factory HeaderKeyValue.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HeaderKeyValue()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HeaderKeyValue',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: HeaderKeyValue.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aOS(2, _omitFieldNames ? '' : 'value')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HeaderKeyValue clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HeaderKeyValue copyWith(void Function(HeaderKeyValue) updates) =>
      super.copyWith((message) => updates(message as HeaderKeyValue))
          as HeaderKeyValue;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HeaderKeyValue() / HeaderKeyValue.new instead')
  static HeaderKeyValue create() => HeaderKeyValue._();
  static $pb.GeneratedMessage $_createMessage() => HeaderKeyValue._();
  @$core.override
  HeaderKeyValue createEmptyInstance() => HeaderKeyValue._();
  @$core.pragma('dart2js:noInline')
  static HeaderKeyValue getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HeaderKeyValue>(
          HeaderKeyValue.$_createMessage);
  static HeaderKeyValue? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get value => $_getSZ(1);
  @$pb.TagNumber(2)
  set value($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasValue() => $_has(1);
  @$pb.TagNumber(2)
  void clearValue() => $_clearField(2);
}

class Message extends $pb.GeneratedMessage {
  factory Message({
    $core.String? eventId,
    $core.String? topic,
    $core.String? partitionKey,
    $core.String? eventType,
    $core.int? schemaVersion,
    $core.List<$core.int>? payload,
    $fixnum.Int64? createdAtMs,
    $core.Iterable<HeaderKeyValue>? headers,
    $fixnum.Int64? hash,
  }) {
    final result = Message._();
    if (eventId != null) result.eventId = eventId;
    if (topic != null) result.topic = topic;
    if (partitionKey != null) result.partitionKey = partitionKey;
    if (eventType != null) result.eventType = eventType;
    if (schemaVersion != null) result.schemaVersion = schemaVersion;
    if (payload != null) result.payload = payload;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (headers != null) result.headers.addAll(headers);
    if (hash != null) result.hash = hash;
    return result;
  }

  Message._();

  factory Message.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Message()..mergeFromBuffer(data, registry);
  factory Message.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Message()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Message',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Message.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'eventId')
    ..aOS(2, _omitFieldNames ? '' : 'topic')
    ..aOS(3, _omitFieldNames ? '' : 'partitionKey')
    ..aOS(4, _omitFieldNames ? '' : 'eventType')
    ..aI(5, _omitFieldNames ? '' : 'schemaVersion',
        fieldType: $pb.PbFieldType.OU3)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'payload', $pb.PbFieldType.OY)
    ..aInt64(7, _omitFieldNames ? '' : 'createdAtMs')
    ..pPM<HeaderKeyValue>(8, _omitFieldNames ? '' : 'headers',
        subBuilder: HeaderKeyValue.$_createMessage)
    ..a<$fixnum.Int64>(9, _omitFieldNames ? '' : 'hash', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Message clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Message copyWith(void Function(Message) updates) =>
      super.copyWith((message) => updates(message as Message)) as Message;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Message() / Message.new instead')
  static Message create() => Message._();
  static $pb.GeneratedMessage $_createMessage() => Message._();
  @$core.override
  Message createEmptyInstance() => Message._();
  @$core.pragma('dart2js:noInline')
  static Message getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Message>(Message.$_createMessage);
  static Message? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get eventId => $_getSZ(0);
  @$pb.TagNumber(1)
  set eventId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEventId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEventId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get topic => $_getSZ(1);
  @$pb.TagNumber(2)
  set topic($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTopic() => $_has(1);
  @$pb.TagNumber(2)
  void clearTopic() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get partitionKey => $_getSZ(2);
  @$pb.TagNumber(3)
  set partitionKey($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPartitionKey() => $_has(2);
  @$pb.TagNumber(3)
  void clearPartitionKey() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get eventType => $_getSZ(3);
  @$pb.TagNumber(4)
  set eventType($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEventType() => $_has(3);
  @$pb.TagNumber(4)
  void clearEventType() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get schemaVersion => $_getIZ(4);
  @$pb.TagNumber(5)
  set schemaVersion($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSchemaVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearSchemaVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get payload => $_getN(5);
  @$pb.TagNumber(6)
  set payload($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPayload() => $_has(5);
  @$pb.TagNumber(6)
  void clearPayload() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get createdAtMs => $_getI64(6);
  @$pb.TagNumber(7)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCreatedAtMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearCreatedAtMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $pb.PbList<HeaderKeyValue> get headers => $_getList(7);

  @$pb.TagNumber(9)
  $fixnum.Int64 get hash => $_getI64(8);
  @$pb.TagNumber(9)
  set hash($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasHash() => $_has(8);
  @$pb.TagNumber(9)
  void clearHash() => $_clearField(9);
}

class Topic extends $pb.GeneratedMessage {
  factory Topic({
    $core.String? name,
    $core.int? partitions,
    DeliveryMode? mode,
    $core.int? maxInflightPerPartition,
    $fixnum.Int64? maxBytes,
    $core.bool? publishPaused,
    $fixnum.Int64? version,
    $core.int? retentionSeconds,
    SyncMode? syncMode,
  }) {
    final result = Topic._();
    if (name != null) result.name = name;
    if (partitions != null) result.partitions = partitions;
    if (mode != null) result.mode = mode;
    if (maxInflightPerPartition != null)
      result.maxInflightPerPartition = maxInflightPerPartition;
    if (maxBytes != null) result.maxBytes = maxBytes;
    if (publishPaused != null) result.publishPaused = publishPaused;
    if (version != null) result.version = version;
    if (retentionSeconds != null) result.retentionSeconds = retentionSeconds;
    if (syncMode != null) result.syncMode = syncMode;
    return result;
  }

  Topic._();

  factory Topic.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Topic()..mergeFromBuffer(data, registry);
  factory Topic.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Topic()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Topic',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Topic.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aI(2, _omitFieldNames ? '' : 'partitions', fieldType: $pb.PbFieldType.OU3)
    ..aE<DeliveryMode>(3, _omitFieldNames ? '' : 'mode',
        enumValues: DeliveryMode.values)
    ..aI(4, _omitFieldNames ? '' : 'maxInflightPerPartition',
        fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'maxBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(6, _omitFieldNames ? '' : 'publishPaused')
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aI(8, _omitFieldNames ? '' : 'retentionSeconds',
        fieldType: $pb.PbFieldType.OU3)
    ..aE<SyncMode>(9, _omitFieldNames ? '' : 'syncMode',
        enumValues: SyncMode.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Topic clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Topic copyWith(void Function(Topic) updates) =>
      super.copyWith((message) => updates(message as Topic)) as Topic;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Topic() / Topic.new instead')
  static Topic create() => Topic._();
  static $pb.GeneratedMessage $_createMessage() => Topic._();
  @$core.override
  Topic createEmptyInstance() => Topic._();
  @$core.pragma('dart2js:noInline')
  static Topic getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Topic>(Topic.$_createMessage);
  static Topic? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get partitions => $_getIZ(1);
  @$pb.TagNumber(2)
  set partitions($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPartitions() => $_has(1);
  @$pb.TagNumber(2)
  void clearPartitions() => $_clearField(2);

  @$pb.TagNumber(3)
  DeliveryMode get mode => $_getN(2);
  @$pb.TagNumber(3)
  set mode(DeliveryMode value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasMode() => $_has(2);
  @$pb.TagNumber(3)
  void clearMode() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get maxInflightPerPartition => $_getIZ(3);
  @$pb.TagNumber(4)
  set maxInflightPerPartition($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMaxInflightPerPartition() => $_has(3);
  @$pb.TagNumber(4)
  void clearMaxInflightPerPartition() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get maxBytes => $_getI64(4);
  @$pb.TagNumber(5)
  set maxBytes($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMaxBytes() => $_has(4);
  @$pb.TagNumber(5)
  void clearMaxBytes() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get publishPaused => $_getBF(5);
  @$pb.TagNumber(6)
  set publishPaused($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPublishPaused() => $_has(5);
  @$pb.TagNumber(6)
  void clearPublishPaused() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get version => $_getI64(6);
  @$pb.TagNumber(7)
  set version($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearVersion() => $_clearField(7);

  /// Keep fully acknowledged segments for one hour by default. Explicit zero permits immediate cleanup.
  @$pb.TagNumber(8)
  $core.int get retentionSeconds => $_getIZ(7);
  @$pb.TagNumber(8)
  set retentionSeconds($core.int value) => $_setUnsignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRetentionSeconds() => $_has(7);
  @$pb.TagNumber(8)
  void clearRetentionSeconds() => $_clearField(8);

  @$pb.TagNumber(9)
  SyncMode get syncMode => $_getN(8);
  @$pb.TagNumber(9)
  set syncMode(SyncMode value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasSyncMode() => $_has(8);
  @$pb.TagNumber(9)
  void clearSyncMode() => $_clearField(9);
}

class ReplayRange extends $pb.GeneratedMessage {
  factory ReplayRange({
    $core.int? partition,
    $fixnum.Int64? startOffset,
    $fixnum.Int64? endOffset,
  }) {
    final result = ReplayRange._();
    if (partition != null) result.partition = partition;
    if (startOffset != null) result.startOffset = startOffset;
    if (endOffset != null) result.endOffset = endOffset;
    return result;
  }

  ReplayRange._();

  factory ReplayRange.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReplayRange()..mergeFromBuffer(data, registry);
  factory ReplayRange.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReplayRange()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReplayRange',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: ReplayRange.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'partition', fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(
        2, _omitFieldNames ? '' : 'startOffset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'endOffset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReplayRange clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReplayRange copyWith(void Function(ReplayRange) updates) =>
      super.copyWith((message) => updates(message as ReplayRange))
          as ReplayRange;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReplayRange() / ReplayRange.new instead')
  static ReplayRange create() => ReplayRange._();
  static $pb.GeneratedMessage $_createMessage() => ReplayRange._();
  @$core.override
  ReplayRange createEmptyInstance() => ReplayRange._();
  @$core.pragma('dart2js:noInline')
  static ReplayRange getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReplayRange>(
          ReplayRange.$_createMessage);
  static ReplayRange? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get partition => $_getIZ(0);
  @$pb.TagNumber(1)
  set partition($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPartition() => $_has(0);
  @$pb.TagNumber(1)
  void clearPartition() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get startOffset => $_getI64(1);
  @$pb.TagNumber(2)
  set startOffset($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStartOffset() => $_has(1);
  @$pb.TagNumber(2)
  void clearStartOffset() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get endOffset => $_getI64(2);
  @$pb.TagNumber(3)
  set endOffset($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEndOffset() => $_has(2);
  @$pb.TagNumber(3)
  void clearEndOffset() => $_clearField(3);
}

class Subscription extends $pb.GeneratedMessage {
  factory Subscription({
    $core.String? id,
    $core.String? topic,
    $core.String? targetService,
    $core.String? targetMethod,
    $core.int? timeoutMs,
    $core.int? retryIntervalMs,
    $core.int? maxAttempts,
    $core.bool? paused,
    $core.Iterable<$core.int>? pausedPartitions,
    $fixnum.Int64? version,
    $core.Iterable<ReplayRange>? replayRanges,
    $core.int? batchSize,
    $core.bool? retryUnknown,
  }) {
    final result = Subscription._();
    if (id != null) result.id = id;
    if (topic != null) result.topic = topic;
    if (targetService != null) result.targetService = targetService;
    if (targetMethod != null) result.targetMethod = targetMethod;
    if (timeoutMs != null) result.timeoutMs = timeoutMs;
    if (retryIntervalMs != null) result.retryIntervalMs = retryIntervalMs;
    if (maxAttempts != null) result.maxAttempts = maxAttempts;
    if (paused != null) result.paused = paused;
    if (pausedPartitions != null)
      result.pausedPartitions.addAll(pausedPartitions);
    if (version != null) result.version = version;
    if (replayRanges != null) result.replayRanges.addAll(replayRanges);
    if (batchSize != null) result.batchSize = batchSize;
    if (retryUnknown != null) result.retryUnknown = retryUnknown;
    return result;
  }

  Subscription._();

  factory Subscription.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Subscription()..mergeFromBuffer(data, registry);
  factory Subscription.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Subscription()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Subscription',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Subscription.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'topic')
    ..aOS(3, _omitFieldNames ? '' : 'targetService')
    ..aOS(4, _omitFieldNames ? '' : 'targetMethod')
    ..aI(5, _omitFieldNames ? '' : 'timeoutMs', fieldType: $pb.PbFieldType.OU3)
    ..aI(6, _omitFieldNames ? '' : 'retryIntervalMs',
        fieldType: $pb.PbFieldType.OU3)
    ..aI(7, _omitFieldNames ? '' : 'maxAttempts',
        fieldType: $pb.PbFieldType.OU3)
    ..aOB(8, _omitFieldNames ? '' : 'paused')
    ..p<$core.int>(
        9, _omitFieldNames ? '' : 'pausedPartitions', $pb.PbFieldType.KU3)
    ..a<$fixnum.Int64>(
        10, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..pPM<ReplayRange>(11, _omitFieldNames ? '' : 'replayRanges',
        subBuilder: ReplayRange.$_createMessage)
    ..aI(12, _omitFieldNames ? '' : 'batchSize', fieldType: $pb.PbFieldType.OU3)
    ..aOB(13, _omitFieldNames ? '' : 'retryUnknown')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Subscription clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Subscription copyWith(void Function(Subscription) updates) =>
      super.copyWith((message) => updates(message as Subscription))
          as Subscription;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Subscription() / Subscription.new instead')
  static Subscription create() => Subscription._();
  static $pb.GeneratedMessage $_createMessage() => Subscription._();
  @$core.override
  Subscription createEmptyInstance() => Subscription._();
  @$core.pragma('dart2js:noInline')
  static Subscription getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Subscription>(
          Subscription.$_createMessage);
  static Subscription? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get topic => $_getSZ(1);
  @$pb.TagNumber(2)
  set topic($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTopic() => $_has(1);
  @$pb.TagNumber(2)
  void clearTopic() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get targetService => $_getSZ(2);
  @$pb.TagNumber(3)
  set targetService($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTargetService() => $_has(2);
  @$pb.TagNumber(3)
  void clearTargetService() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get targetMethod => $_getSZ(3);
  @$pb.TagNumber(4)
  set targetMethod($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTargetMethod() => $_has(3);
  @$pb.TagNumber(4)
  void clearTargetMethod() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get timeoutMs => $_getIZ(4);
  @$pb.TagNumber(5)
  set timeoutMs($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTimeoutMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearTimeoutMs() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get retryIntervalMs => $_getIZ(5);
  @$pb.TagNumber(6)
  set retryIntervalMs($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRetryIntervalMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearRetryIntervalMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get maxAttempts => $_getIZ(6);
  @$pb.TagNumber(7)
  set maxAttempts($core.int value) => $_setUnsignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMaxAttempts() => $_has(6);
  @$pb.TagNumber(7)
  void clearMaxAttempts() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get paused => $_getBF(7);
  @$pb.TagNumber(8)
  set paused($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPaused() => $_has(7);
  @$pb.TagNumber(8)
  void clearPaused() => $_clearField(8);

  @$pb.TagNumber(9)
  $pb.PbList<$core.int> get pausedPartitions => $_getList(8);

  @$pb.TagNumber(10)
  $fixnum.Int64 get version => $_getI64(9);
  @$pb.TagNumber(10)
  set version($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $pb.PbList<ReplayRange> get replayRanges => $_getList(10);

  /// 0/1 uses DeliveryRequest. 2..500 selects batch RPCs. ORDERED admits only the first unfinished item of each hash.
  @$pb.TagNumber(12)
  $core.int get batchSize => $_getIZ(11);
  @$pb.TagNumber(12)
  set batchSize($core.int value) => $_setUnsignedInt32(11, value);
  @$pb.TagNumber(12)
  $core.bool hasBatchSize() => $_has(11);
  @$pb.TagNumber(12)
  void clearBatchSize() => $_clearField(12);

  /// Only for idempotent consumers. A lost reply may cause duplicates.
  @$pb.TagNumber(13)
  $core.bool get retryUnknown => $_getBF(12);
  @$pb.TagNumber(13)
  set retryUnknown($core.bool value) => $_setBool(12, value);
  @$pb.TagNumber(13)
  $core.bool hasRetryUnknown() => $_has(12);
  @$pb.TagNumber(13)
  void clearRetryUnknown() => $_clearField(13);
}

class Location extends $pb.GeneratedMessage {
  factory Location({
    $core.String? topic,
    $core.int? partition,
    $fixnum.Int64? offset,
  }) {
    final result = Location._();
    if (topic != null) result.topic = topic;
    if (partition != null) result.partition = partition;
    if (offset != null) result.offset = offset;
    return result;
  }

  Location._();

  factory Location.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Location()..mergeFromBuffer(data, registry);
  factory Location.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Location()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Location',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Location.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'topic')
    ..aI(2, _omitFieldNames ? '' : 'partition', fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'offset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Location clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Location copyWith(void Function(Location) updates) =>
      super.copyWith((message) => updates(message as Location)) as Location;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Location() / Location.new instead')
  static Location create() => Location._();
  static $pb.GeneratedMessage $_createMessage() => Location._();
  @$core.override
  Location createEmptyInstance() => Location._();
  @$core.pragma('dart2js:noInline')
  static Location getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Location>(Location.$_createMessage);
  static Location? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get topic => $_getSZ(0);
  @$pb.TagNumber(1)
  set topic($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTopic() => $_has(0);
  @$pb.TagNumber(1)
  void clearTopic() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get partition => $_getIZ(1);
  @$pb.TagNumber(2)
  set partition($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPartition() => $_has(1);
  @$pb.TagNumber(2)
  void clearPartition() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get offset => $_getI64(2);
  @$pb.TagNumber(3)
  set offset($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOffset() => $_has(2);
  @$pb.TagNumber(3)
  void clearOffset() => $_clearField(3);
}

class PublishRequest extends $pb.GeneratedMessage {
  factory PublishRequest({
    Message? message,
  }) {
    final result = PublishRequest._();
    if (message != null) result.message = message;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: PublishRequest.$_createMessage)
    ..aOM<Message>(1, _omitFieldNames ? '' : 'message',
        subBuilder: Message.$_createMessage)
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
  Message get message => $_getN(0);
  @$pb.TagNumber(1)
  set message(Message value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
  @$pb.TagNumber(1)
  Message ensureMessage() => $_ensure(0);
}

class PublishResponse extends $pb.GeneratedMessage {
  factory PublishResponse({
    $0.Status? status,
    Location? location,
    $core.bool? duplicate,
  }) {
    final result = PublishResponse._();
    if (status != null) result.status = status;
    if (location != null) result.location = location;
    if (duplicate != null) result.duplicate = duplicate;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: PublishResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Location>(2, _omitFieldNames ? '' : 'location',
        subBuilder: Location.$_createMessage)
    ..aOB(3, _omitFieldNames ? '' : 'duplicate')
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
  Location get location => $_getN(1);
  @$pb.TagNumber(2)
  set location(Location value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasLocation() => $_has(1);
  @$pb.TagNumber(2)
  void clearLocation() => $_clearField(2);
  @$pb.TagNumber(2)
  Location ensureLocation() => $_ensure(1);

  @$pb.TagNumber(3)
  $core.bool get duplicate => $_getBF(2);
  @$pb.TagNumber(3)
  set duplicate($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDuplicate() => $_has(2);
  @$pb.TagNumber(3)
  void clearDuplicate() => $_clearField(3);
}

class PublishBatchRequest extends $pb.GeneratedMessage {
  factory PublishBatchRequest({
    $core.Iterable<Message>? messages,
  }) {
    final result = PublishBatchRequest._();
    if (messages != null) result.messages.addAll(messages);
    return result;
  }

  PublishBatchRequest._();

  factory PublishBatchRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishBatchRequest()..mergeFromBuffer(data, registry);
  factory PublishBatchRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishBatchRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishBatchRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: PublishBatchRequest.$_createMessage)
    ..pPM<Message>(1, _omitFieldNames ? '' : 'messages',
        subBuilder: Message.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishBatchRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishBatchRequest copyWith(void Function(PublishBatchRequest) updates) =>
      super.copyWith((message) => updates(message as PublishBatchRequest))
          as PublishBatchRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use PublishBatchRequest() / PublishBatchRequest.new instead')
  static PublishBatchRequest create() => PublishBatchRequest._();
  static $pb.GeneratedMessage $_createMessage() => PublishBatchRequest._();
  @$core.override
  PublishBatchRequest createEmptyInstance() => PublishBatchRequest._();
  @$core.pragma('dart2js:noInline')
  static PublishBatchRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PublishBatchRequest>(
          PublishBatchRequest.$_createMessage);
  static PublishBatchRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Message> get messages => $_getList(0);
}

class PublishBatchResponse extends $pb.GeneratedMessage {
  factory PublishBatchResponse({
    $core.Iterable<PublishResponse>? results,
    $0.Status? status,
  }) {
    final result = PublishBatchResponse._();
    if (results != null) result.results.addAll(results);
    if (status != null) result.status = status;
    return result;
  }

  PublishBatchResponse._();

  factory PublishBatchResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishBatchResponse()..mergeFromBuffer(data, registry);
  factory PublishBatchResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishBatchResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishBatchResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: PublishBatchResponse.$_createMessage)
    ..pPM<PublishResponse>(1, _omitFieldNames ? '' : 'results',
        subBuilder: PublishResponse.$_createMessage)
    ..aOM<$0.Status>(2, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishBatchResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishBatchResponse copyWith(void Function(PublishBatchResponse) updates) =>
      super.copyWith((message) => updates(message as PublishBatchResponse))
          as PublishBatchResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PublishBatchResponse() / PublishBatchResponse.new instead')
  static PublishBatchResponse create() => PublishBatchResponse._();
  static $pb.GeneratedMessage $_createMessage() => PublishBatchResponse._();
  @$core.override
  PublishBatchResponse createEmptyInstance() => PublishBatchResponse._();
  @$core.pragma('dart2js:noInline')
  static PublishBatchResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PublishBatchResponse>(
          PublishBatchResponse.$_createMessage);
  static PublishBatchResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<PublishResponse> get results => $_getList(0);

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

class DeliveryRequest extends $pb.GeneratedMessage {
  factory DeliveryRequest({
    Message? message,
    $core.String? subscriptionId,
    $core.int? partition,
    $fixnum.Int64? offset,
    $core.int? attempt,
    $fixnum.Int64? ownerEpoch,
  }) {
    final result = DeliveryRequest._();
    if (message != null) result.message = message;
    if (subscriptionId != null) result.subscriptionId = subscriptionId;
    if (partition != null) result.partition = partition;
    if (offset != null) result.offset = offset;
    if (attempt != null) result.attempt = attempt;
    if (ownerEpoch != null) result.ownerEpoch = ownerEpoch;
    return result;
  }

  DeliveryRequest._();

  factory DeliveryRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryRequest()..mergeFromBuffer(data, registry);
  factory DeliveryRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveryRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: DeliveryRequest.$_createMessage)
    ..aOM<Message>(1, _omitFieldNames ? '' : 'message',
        subBuilder: Message.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'subscriptionId')
    ..aI(3, _omitFieldNames ? '' : 'partition', fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'offset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aI(5, _omitFieldNames ? '' : 'attempt', fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'ownerEpoch', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryRequest copyWith(void Function(DeliveryRequest) updates) =>
      super.copyWith((message) => updates(message as DeliveryRequest))
          as DeliveryRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeliveryRequest() / DeliveryRequest.new instead')
  static DeliveryRequest create() => DeliveryRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeliveryRequest._();
  @$core.override
  DeliveryRequest createEmptyInstance() => DeliveryRequest._();
  @$core.pragma('dart2js:noInline')
  static DeliveryRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeliveryRequest>(
          DeliveryRequest.$_createMessage);
  static DeliveryRequest? _defaultInstance;

  @$pb.TagNumber(1)
  Message get message => $_getN(0);
  @$pb.TagNumber(1)
  set message(Message value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasMessage() => $_has(0);
  @$pb.TagNumber(1)
  void clearMessage() => $_clearField(1);
  @$pb.TagNumber(1)
  Message ensureMessage() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get subscriptionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set subscriptionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubscriptionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubscriptionId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get partition => $_getIZ(2);
  @$pb.TagNumber(3)
  set partition($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPartition() => $_has(2);
  @$pb.TagNumber(3)
  void clearPartition() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get offset => $_getI64(3);
  @$pb.TagNumber(4)
  set offset($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOffset() => $_has(3);
  @$pb.TagNumber(4)
  void clearOffset() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get attempt => $_getIZ(4);
  @$pb.TagNumber(5)
  set attempt($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAttempt() => $_has(4);
  @$pb.TagNumber(5)
  void clearAttempt() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get ownerEpoch => $_getI64(5);
  @$pb.TagNumber(6)
  set ownerEpoch($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasOwnerEpoch() => $_has(5);
  @$pb.TagNumber(6)
  void clearOwnerEpoch() => $_clearField(6);
}

/// Only code=0 acknowledges a message. retryable governs automatic retries;
/// other failures retain the message for operator recovery.
class DeliveryResponse extends $pb.GeneratedMessage {
  factory DeliveryResponse({
    $0.Status? status,
    $core.bool? retryable,
  }) {
    final result = DeliveryResponse._();
    if (status != null) result.status = status;
    if (retryable != null) result.retryable = retryable;
    return result;
  }

  DeliveryResponse._();

  factory DeliveryResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryResponse()..mergeFromBuffer(data, registry);
  factory DeliveryResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveryResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: DeliveryResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'retryable')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryResponse copyWith(void Function(DeliveryResponse) updates) =>
      super.copyWith((message) => updates(message as DeliveryResponse))
          as DeliveryResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeliveryResponse() / DeliveryResponse.new instead')
  static DeliveryResponse create() => DeliveryResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeliveryResponse._();
  @$core.override
  DeliveryResponse createEmptyInstance() => DeliveryResponse._();
  @$core.pragma('dart2js:noInline')
  static DeliveryResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeliveryResponse>(
          DeliveryResponse.$_createMessage);
  static DeliveryResponse? _defaultInstance;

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
  $core.bool get retryable => $_getBF(1);
  @$pb.TagNumber(2)
  set retryable($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRetryable() => $_has(1);
  @$pb.TagNumber(2)
  void clearRetryable() => $_clearField(2);
}

class DeliveryBatchRequest extends $pb.GeneratedMessage {
  factory DeliveryBatchRequest({
    $core.Iterable<DeliveryRequest>? items,
  }) {
    final result = DeliveryBatchRequest._();
    if (items != null) result.items.addAll(items);
    return result;
  }

  DeliveryBatchRequest._();

  factory DeliveryBatchRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryBatchRequest()..mergeFromBuffer(data, registry);
  factory DeliveryBatchRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryBatchRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveryBatchRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: DeliveryBatchRequest.$_createMessage)
    ..pPM<DeliveryRequest>(1, _omitFieldNames ? '' : 'items',
        subBuilder: DeliveryRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryBatchRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryBatchRequest copyWith(void Function(DeliveryBatchRequest) updates) =>
      super.copyWith((message) => updates(message as DeliveryBatchRequest))
          as DeliveryBatchRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeliveryBatchRequest() / DeliveryBatchRequest.new instead')
  static DeliveryBatchRequest create() => DeliveryBatchRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeliveryBatchRequest._();
  @$core.override
  DeliveryBatchRequest createEmptyInstance() => DeliveryBatchRequest._();
  @$core.pragma('dart2js:noInline')
  static DeliveryBatchRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeliveryBatchRequest>(
          DeliveryBatchRequest.$_createMessage);
  static DeliveryBatchRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<DeliveryRequest> get items => $_getList(0);
}

/// The i-th result acknowledges only the i-th input. No implicit successes.
class DeliveryBatchResponse extends $pb.GeneratedMessage {
  factory DeliveryBatchResponse({
    $0.Status? status,
    $core.Iterable<DeliveryResponse>? results,
  }) {
    final result = DeliveryBatchResponse._();
    if (status != null) result.status = status;
    if (results != null) result.results.addAll(results);
    return result;
  }

  DeliveryBatchResponse._();

  factory DeliveryBatchResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryBatchResponse()..mergeFromBuffer(data, registry);
  factory DeliveryBatchResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryBatchResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveryBatchResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: DeliveryBatchResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<DeliveryResponse>(2, _omitFieldNames ? '' : 'results',
        subBuilder: DeliveryResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryBatchResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryBatchResponse copyWith(
          void Function(DeliveryBatchResponse) updates) =>
      super.copyWith((message) => updates(message as DeliveryBatchResponse))
          as DeliveryBatchResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeliveryBatchResponse() / DeliveryBatchResponse.new instead')
  static DeliveryBatchResponse create() => DeliveryBatchResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeliveryBatchResponse._();
  @$core.override
  DeliveryBatchResponse createEmptyInstance() => DeliveryBatchResponse._();
  @$core.pragma('dart2js:noInline')
  static DeliveryBatchResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeliveryBatchResponse>(
          DeliveryBatchResponse.$_createMessage);
  static DeliveryBatchResponse? _defaultInstance;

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
  $pb.PbList<DeliveryResponse> get results => $_getList(1);
}

class Delivery extends $pb.GeneratedMessage {
  factory Delivery({
    Location? location,
    $core.String? subscriptionId,
    $core.String? eventId,
    DeliveryState? state,
    $core.int? attempts,
    $fixnum.Int64? nextRetryAtMs,
    $0.Status? lastError,
    $fixnum.Int64? ownerEpoch,
  }) {
    final result = Delivery._();
    if (location != null) result.location = location;
    if (subscriptionId != null) result.subscriptionId = subscriptionId;
    if (eventId != null) result.eventId = eventId;
    if (state != null) result.state = state;
    if (attempts != null) result.attempts = attempts;
    if (nextRetryAtMs != null) result.nextRetryAtMs = nextRetryAtMs;
    if (lastError != null) result.lastError = lastError;
    if (ownerEpoch != null) result.ownerEpoch = ownerEpoch;
    return result;
  }

  Delivery._();

  factory Delivery.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Delivery()..mergeFromBuffer(data, registry);
  factory Delivery.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Delivery()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Delivery',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Delivery.$_createMessage)
    ..aOM<Location>(1, _omitFieldNames ? '' : 'location',
        subBuilder: Location.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'subscriptionId')
    ..aOS(3, _omitFieldNames ? '' : 'eventId')
    ..aE<DeliveryState>(4, _omitFieldNames ? '' : 'state',
        enumValues: DeliveryState.values)
    ..aI(5, _omitFieldNames ? '' : 'attempts', fieldType: $pb.PbFieldType.OU3)
    ..aInt64(6, _omitFieldNames ? '' : 'nextRetryAtMs')
    ..aOM<$0.Status>(7, _omitFieldNames ? '' : 'lastError',
        subBuilder: $0.Status.$_createMessage)
    ..a<$fixnum.Int64>(
        8, _omitFieldNames ? '' : 'ownerEpoch', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Delivery clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Delivery copyWith(void Function(Delivery) updates) =>
      super.copyWith((message) => updates(message as Delivery)) as Delivery;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Delivery() / Delivery.new instead')
  static Delivery create() => Delivery._();
  static $pb.GeneratedMessage $_createMessage() => Delivery._();
  @$core.override
  Delivery createEmptyInstance() => Delivery._();
  @$core.pragma('dart2js:noInline')
  static Delivery getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Delivery>(Delivery.$_createMessage);
  static Delivery? _defaultInstance;

  @$pb.TagNumber(1)
  Location get location => $_getN(0);
  @$pb.TagNumber(1)
  set location(Location value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasLocation() => $_has(0);
  @$pb.TagNumber(1)
  void clearLocation() => $_clearField(1);
  @$pb.TagNumber(1)
  Location ensureLocation() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get subscriptionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set subscriptionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubscriptionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubscriptionId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get eventId => $_getSZ(2);
  @$pb.TagNumber(3)
  set eventId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEventId() => $_has(2);
  @$pb.TagNumber(3)
  void clearEventId() => $_clearField(3);

  @$pb.TagNumber(4)
  DeliveryState get state => $_getN(3);
  @$pb.TagNumber(4)
  set state(DeliveryState value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasState() => $_has(3);
  @$pb.TagNumber(4)
  void clearState() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get attempts => $_getIZ(4);
  @$pb.TagNumber(5)
  set attempts($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAttempts() => $_has(4);
  @$pb.TagNumber(5)
  void clearAttempts() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get nextRetryAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set nextRetryAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNextRetryAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearNextRetryAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $0.Status get lastError => $_getN(6);
  @$pb.TagNumber(7)
  set lastError($0.Status value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasLastError() => $_has(6);
  @$pb.TagNumber(7)
  void clearLastError() => $_clearField(7);
  @$pb.TagNumber(7)
  $0.Status ensureLastError() => $_ensure(6);

  @$pb.TagNumber(8)
  $fixnum.Int64 get ownerEpoch => $_getI64(7);
  @$pb.TagNumber(8)
  set ownerEpoch($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasOwnerEpoch() => $_has(7);
  @$pb.TagNumber(8)
  void clearOwnerEpoch() => $_clearField(8);
}

class PartitionStats extends $pb.GeneratedMessage {
  factory PartitionStats({
    $core.int? partition,
    $fixnum.Int64? nextOffset,
    $fixnum.Int64? completedThrough,
    $core.bool? hasCompleted,
    $fixnum.Int64? pending,
    $fixnum.Int64? inflight,
    $fixnum.Int64? retry,
    $fixnum.Int64? blocked,
    $fixnum.Int64? completedOutOfOrder,
    $fixnum.Int64? oldestPendingAtMs,
    $core.String? subscriptionId,
    $fixnum.Int64? baseOffset,
  }) {
    final result = PartitionStats._();
    if (partition != null) result.partition = partition;
    if (nextOffset != null) result.nextOffset = nextOffset;
    if (completedThrough != null) result.completedThrough = completedThrough;
    if (hasCompleted != null) result.hasCompleted = hasCompleted;
    if (pending != null) result.pending = pending;
    if (inflight != null) result.inflight = inflight;
    if (retry != null) result.retry = retry;
    if (blocked != null) result.blocked = blocked;
    if (completedOutOfOrder != null)
      result.completedOutOfOrder = completedOutOfOrder;
    if (oldestPendingAtMs != null) result.oldestPendingAtMs = oldestPendingAtMs;
    if (subscriptionId != null) result.subscriptionId = subscriptionId;
    if (baseOffset != null) result.baseOffset = baseOffset;
    return result;
  }

  PartitionStats._();

  factory PartitionStats.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PartitionStats()..mergeFromBuffer(data, registry);
  factory PartitionStats.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PartitionStats()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PartitionStats',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: PartitionStats.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'partition', fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(
        2, _omitFieldNames ? '' : 'nextOffset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'completedThrough', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(4, _omitFieldNames ? '' : 'hasCompleted')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'pending', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'inflight', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'retry', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'blocked', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        9, _omitFieldNames ? '' : 'completedOutOfOrder', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aInt64(10, _omitFieldNames ? '' : 'oldestPendingAtMs')
    ..aOS(11, _omitFieldNames ? '' : 'subscriptionId')
    ..a<$fixnum.Int64>(
        12, _omitFieldNames ? '' : 'baseOffset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PartitionStats clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PartitionStats copyWith(void Function(PartitionStats) updates) =>
      super.copyWith((message) => updates(message as PartitionStats))
          as PartitionStats;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PartitionStats() / PartitionStats.new instead')
  static PartitionStats create() => PartitionStats._();
  static $pb.GeneratedMessage $_createMessage() => PartitionStats._();
  @$core.override
  PartitionStats createEmptyInstance() => PartitionStats._();
  @$core.pragma('dart2js:noInline')
  static PartitionStats getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PartitionStats>(
          PartitionStats.$_createMessage);
  static PartitionStats? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get partition => $_getIZ(0);
  @$pb.TagNumber(1)
  set partition($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPartition() => $_has(0);
  @$pb.TagNumber(1)
  void clearPartition() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get nextOffset => $_getI64(1);
  @$pb.TagNumber(2)
  set nextOffset($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNextOffset() => $_has(1);
  @$pb.TagNumber(2)
  void clearNextOffset() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get completedThrough => $_getI64(2);
  @$pb.TagNumber(3)
  set completedThrough($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCompletedThrough() => $_has(2);
  @$pb.TagNumber(3)
  void clearCompletedThrough() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get hasCompleted => $_getBF(3);
  @$pb.TagNumber(4)
  set hasCompleted($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHasCompleted() => $_has(3);
  @$pb.TagNumber(4)
  void clearHasCompleted() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get pending => $_getI64(4);
  @$pb.TagNumber(5)
  set pending($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPending() => $_has(4);
  @$pb.TagNumber(5)
  void clearPending() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get inflight => $_getI64(5);
  @$pb.TagNumber(6)
  set inflight($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasInflight() => $_has(5);
  @$pb.TagNumber(6)
  void clearInflight() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get retry => $_getI64(6);
  @$pb.TagNumber(7)
  set retry($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRetry() => $_has(6);
  @$pb.TagNumber(7)
  void clearRetry() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get blocked => $_getI64(7);
  @$pb.TagNumber(8)
  set blocked($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasBlocked() => $_has(7);
  @$pb.TagNumber(8)
  void clearBlocked() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get completedOutOfOrder => $_getI64(8);
  @$pb.TagNumber(9)
  set completedOutOfOrder($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasCompletedOutOfOrder() => $_has(8);
  @$pb.TagNumber(9)
  void clearCompletedOutOfOrder() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get oldestPendingAtMs => $_getI64(9);
  @$pb.TagNumber(10)
  set oldestPendingAtMs($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasOldestPendingAtMs() => $_has(9);
  @$pb.TagNumber(10)
  void clearOldestPendingAtMs() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get subscriptionId => $_getSZ(10);
  @$pb.TagNumber(11)
  set subscriptionId($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasSubscriptionId() => $_has(10);
  @$pb.TagNumber(11)
  void clearSubscriptionId() => $_clearField(11);

  @$pb.TagNumber(12)
  $fixnum.Int64 get baseOffset => $_getI64(11);
  @$pb.TagNumber(12)
  set baseOffset($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasBaseOffset() => $_has(11);
  @$pb.TagNumber(12)
  void clearBaseOffset() => $_clearField(12);
}

class Node extends $pb.GeneratedMessage {
  factory Node({
    $core.String? id,
    $core.bool? ready,
    $core.bool? draining,
    $fixnum.Int64? appliedVersion,
    $fixnum.Int64? ownerEpoch,
    $fixnum.Int64? inflight,
    $core.String? error,
  }) {
    final result = Node._();
    if (id != null) result.id = id;
    if (ready != null) result.ready = ready;
    if (draining != null) result.draining = draining;
    if (appliedVersion != null) result.appliedVersion = appliedVersion;
    if (ownerEpoch != null) result.ownerEpoch = ownerEpoch;
    if (inflight != null) result.inflight = inflight;
    if (error != null) result.error = error;
    return result;
  }

  Node._();

  factory Node.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Node()..mergeFromBuffer(data, registry);
  factory Node.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Node()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Node',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Node.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOB(2, _omitFieldNames ? '' : 'ready')
    ..aOB(3, _omitFieldNames ? '' : 'draining')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'appliedVersion', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'ownerEpoch', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'inflight', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(7, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Node clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Node copyWith(void Function(Node) updates) =>
      super.copyWith((message) => updates(message as Node)) as Node;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Node() / Node.new instead')
  static Node create() => Node._();
  static $pb.GeneratedMessage $_createMessage() => Node._();
  @$core.override
  Node createEmptyInstance() => Node._();
  @$core.pragma('dart2js:noInline')
  static Node getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Node>(Node.$_createMessage);
  static Node? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get ready => $_getBF(1);
  @$pb.TagNumber(2)
  set ready($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReady() => $_has(1);
  @$pb.TagNumber(2)
  void clearReady() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get draining => $_getBF(2);
  @$pb.TagNumber(3)
  set draining($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDraining() => $_has(2);
  @$pb.TagNumber(3)
  void clearDraining() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get appliedVersion => $_getI64(3);
  @$pb.TagNumber(4)
  set appliedVersion($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAppliedVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearAppliedVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get ownerEpoch => $_getI64(4);
  @$pb.TagNumber(5)
  set ownerEpoch($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOwnerEpoch() => $_has(4);
  @$pb.TagNumber(5)
  void clearOwnerEpoch() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get inflight => $_getI64(5);
  @$pb.TagNumber(6)
  set inflight($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasInflight() => $_has(5);
  @$pb.TagNumber(6)
  void clearInflight() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get error => $_getSZ(6);
  @$pb.TagNumber(7)
  set error($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasError() => $_has(6);
  @$pb.TagNumber(7)
  void clearError() => $_clearField(7);
}

class Operation extends $pb.GeneratedMessage {
  factory Operation({
    $core.String? id,
    $core.String? action,
    $core.String? actor,
    $core.String? reason,
    $core.String? target,
    $core.String? state,
    $fixnum.Int64? createdAtMs,
    $core.Iterable<HeaderKeyValue>? headers,
    $core.List<$core.int>? requestHash,
    $fixnum.Int64? configVersion,
    $core.Iterable<$core.int>? partitions,
  }) {
    final result = Operation._();
    if (id != null) result.id = id;
    if (action != null) result.action = action;
    if (actor != null) result.actor = actor;
    if (reason != null) result.reason = reason;
    if (target != null) result.target = target;
    if (state != null) result.state = state;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (headers != null) result.headers.addAll(headers);
    if (requestHash != null) result.requestHash = requestHash;
    if (configVersion != null) result.configVersion = configVersion;
    if (partitions != null) result.partitions.addAll(partitions);
    return result;
  }

  Operation._();

  factory Operation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Operation()..mergeFromBuffer(data, registry);
  factory Operation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Operation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Operation',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Operation.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'action')
    ..aOS(3, _omitFieldNames ? '' : 'actor')
    ..aOS(4, _omitFieldNames ? '' : 'reason')
    ..aOS(5, _omitFieldNames ? '' : 'target')
    ..aOS(6, _omitFieldNames ? '' : 'state')
    ..aInt64(7, _omitFieldNames ? '' : 'createdAtMs')
    ..pPM<HeaderKeyValue>(8, _omitFieldNames ? '' : 'headers',
        subBuilder: HeaderKeyValue.$_createMessage)
    ..a<$core.List<$core.int>>(
        9, _omitFieldNames ? '' : 'requestHash', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(
        10, _omitFieldNames ? '' : 'configVersion', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$core.int>(11, _omitFieldNames ? '' : 'partitions', $pb.PbFieldType.KU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Operation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Operation copyWith(void Function(Operation) updates) =>
      super.copyWith((message) => updates(message as Operation)) as Operation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Operation() / Operation.new instead')
  static Operation create() => Operation._();
  static $pb.GeneratedMessage $_createMessage() => Operation._();
  @$core.override
  Operation createEmptyInstance() => Operation._();
  @$core.pragma('dart2js:noInline')
  static Operation getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Operation>(Operation.$_createMessage);
  static Operation? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get action => $_getSZ(1);
  @$pb.TagNumber(2)
  set action($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAction() => $_has(1);
  @$pb.TagNumber(2)
  void clearAction() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get actor => $_getSZ(2);
  @$pb.TagNumber(3)
  set actor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasActor() => $_has(2);
  @$pb.TagNumber(3)
  void clearActor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get reason => $_getSZ(3);
  @$pb.TagNumber(4)
  set reason($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReason() => $_has(3);
  @$pb.TagNumber(4)
  void clearReason() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get target => $_getSZ(4);
  @$pb.TagNumber(5)
  set target($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTarget() => $_has(4);
  @$pb.TagNumber(5)
  void clearTarget() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get state => $_getSZ(5);
  @$pb.TagNumber(6)
  set state($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasState() => $_has(5);
  @$pb.TagNumber(6)
  void clearState() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get createdAtMs => $_getI64(6);
  @$pb.TagNumber(7)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCreatedAtMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearCreatedAtMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $pb.PbList<HeaderKeyValue> get headers => $_getList(7);

  @$pb.TagNumber(9)
  $core.List<$core.int> get requestHash => $_getN(8);
  @$pb.TagNumber(9)
  set requestHash($core.List<$core.int> value) => $_setBytes(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRequestHash() => $_has(8);
  @$pb.TagNumber(9)
  void clearRequestHash() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get configVersion => $_getI64(9);
  @$pb.TagNumber(10)
  set configVersion($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasConfigVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearConfigVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $pb.PbList<$core.int> get partitions => $_getList(10);
}

/// Shared request shape for administration; only fields relevant to each method
/// are accepted. page_token is an opaque decimal index into a stable sort order.
class AdminRequest extends $pb.GeneratedMessage {
  factory AdminRequest({
    $core.String? topic,
    $core.String? subscriptionId,
    Topic? topicConfig,
    Subscription? subscriptionConfig,
    $fixnum.Int64? expectedVersion,
    $core.String? operationId,
    $core.String? reason,
    $core.Iterable<$core.int>? partitions,
    $core.int? partition,
    $fixnum.Int64? offset,
    $core.int? pageSize,
    $core.String? pageToken,
    $core.String? nodeId,
    $core.Iterable<ReplayRange>? replayRanges,
    $core.String? replaySubscriptionId,
  }) {
    final result = AdminRequest._();
    if (topic != null) result.topic = topic;
    if (subscriptionId != null) result.subscriptionId = subscriptionId;
    if (topicConfig != null) result.topicConfig = topicConfig;
    if (subscriptionConfig != null)
      result.subscriptionConfig = subscriptionConfig;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (operationId != null) result.operationId = operationId;
    if (reason != null) result.reason = reason;
    if (partitions != null) result.partitions.addAll(partitions);
    if (partition != null) result.partition = partition;
    if (offset != null) result.offset = offset;
    if (pageSize != null) result.pageSize = pageSize;
    if (pageToken != null) result.pageToken = pageToken;
    if (nodeId != null) result.nodeId = nodeId;
    if (replayRanges != null) result.replayRanges.addAll(replayRanges);
    if (replaySubscriptionId != null)
      result.replaySubscriptionId = replaySubscriptionId;
    return result;
  }

  AdminRequest._();

  factory AdminRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminRequest()..mergeFromBuffer(data, registry);
  factory AdminRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: AdminRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'topic')
    ..aOS(2, _omitFieldNames ? '' : 'subscriptionId')
    ..aOM<Topic>(3, _omitFieldNames ? '' : 'topicConfig',
        subBuilder: Topic.$_createMessage)
    ..aOM<Subscription>(4, _omitFieldNames ? '' : 'subscriptionConfig',
        subBuilder: Subscription.$_createMessage)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'expectedVersion', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'operationId')
    ..aOS(7, _omitFieldNames ? '' : 'reason')
    ..p<$core.int>(8, _omitFieldNames ? '' : 'partitions', $pb.PbFieldType.KU3)
    ..aI(9, _omitFieldNames ? '' : 'partition', fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(10, _omitFieldNames ? '' : 'offset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aI(11, _omitFieldNames ? '' : 'pageSize', fieldType: $pb.PbFieldType.OU3)
    ..aOS(12, _omitFieldNames ? '' : 'pageToken')
    ..aOS(13, _omitFieldNames ? '' : 'nodeId')
    ..pPM<ReplayRange>(14, _omitFieldNames ? '' : 'replayRanges',
        subBuilder: ReplayRange.$_createMessage)
    ..aOS(15, _omitFieldNames ? '' : 'replaySubscriptionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminRequest copyWith(void Function(AdminRequest) updates) =>
      super.copyWith((message) => updates(message as AdminRequest))
          as AdminRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AdminRequest() / AdminRequest.new instead')
  static AdminRequest create() => AdminRequest._();
  static $pb.GeneratedMessage $_createMessage() => AdminRequest._();
  @$core.override
  AdminRequest createEmptyInstance() => AdminRequest._();
  @$core.pragma('dart2js:noInline')
  static AdminRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AdminRequest>(
          AdminRequest.$_createMessage);
  static AdminRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get topic => $_getSZ(0);
  @$pb.TagNumber(1)
  set topic($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTopic() => $_has(0);
  @$pb.TagNumber(1)
  void clearTopic() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get subscriptionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set subscriptionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubscriptionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubscriptionId() => $_clearField(2);

  @$pb.TagNumber(3)
  Topic get topicConfig => $_getN(2);
  @$pb.TagNumber(3)
  set topicConfig(Topic value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasTopicConfig() => $_has(2);
  @$pb.TagNumber(3)
  void clearTopicConfig() => $_clearField(3);
  @$pb.TagNumber(3)
  Topic ensureTopicConfig() => $_ensure(2);

  @$pb.TagNumber(4)
  Subscription get subscriptionConfig => $_getN(3);
  @$pb.TagNumber(4)
  set subscriptionConfig(Subscription value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasSubscriptionConfig() => $_has(3);
  @$pb.TagNumber(4)
  void clearSubscriptionConfig() => $_clearField(4);
  @$pb.TagNumber(4)
  Subscription ensureSubscriptionConfig() => $_ensure(3);

  @$pb.TagNumber(5)
  $fixnum.Int64 get expectedVersion => $_getI64(4);
  @$pb.TagNumber(5)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExpectedVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpectedVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get operationId => $_getSZ(5);
  @$pb.TagNumber(6)
  set operationId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasOperationId() => $_has(5);
  @$pb.TagNumber(6)
  void clearOperationId() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get reason => $_getSZ(6);
  @$pb.TagNumber(7)
  set reason($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasReason() => $_has(6);
  @$pb.TagNumber(7)
  void clearReason() => $_clearField(7);

  @$pb.TagNumber(8)
  $pb.PbList<$core.int> get partitions => $_getList(7);

  @$pb.TagNumber(9)
  $core.int get partition => $_getIZ(8);
  @$pb.TagNumber(9)
  set partition($core.int value) => $_setUnsignedInt32(8, value);
  @$pb.TagNumber(9)
  $core.bool hasPartition() => $_has(8);
  @$pb.TagNumber(9)
  void clearPartition() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get offset => $_getI64(9);
  @$pb.TagNumber(10)
  set offset($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasOffset() => $_has(9);
  @$pb.TagNumber(10)
  void clearOffset() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.int get pageSize => $_getIZ(10);
  @$pb.TagNumber(11)
  set pageSize($core.int value) => $_setUnsignedInt32(10, value);
  @$pb.TagNumber(11)
  $core.bool hasPageSize() => $_has(10);
  @$pb.TagNumber(11)
  void clearPageSize() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get pageToken => $_getSZ(11);
  @$pb.TagNumber(12)
  set pageToken($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasPageToken() => $_has(11);
  @$pb.TagNumber(12)
  void clearPageToken() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get nodeId => $_getSZ(12);
  @$pb.TagNumber(13)
  set nodeId($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasNodeId() => $_has(12);
  @$pb.TagNumber(13)
  void clearNodeId() => $_clearField(13);

  @$pb.TagNumber(14)
  $pb.PbList<ReplayRange> get replayRanges => $_getList(13);

  @$pb.TagNumber(15)
  $core.String get replaySubscriptionId => $_getSZ(14);
  @$pb.TagNumber(15)
  set replaySubscriptionId($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasReplaySubscriptionId() => $_has(14);
  @$pb.TagNumber(15)
  void clearReplaySubscriptionId() => $_clearField(15);
}

class AdminResponse extends $pb.GeneratedMessage {
  factory AdminResponse({
    $0.Status? status,
    $core.Iterable<Topic>? topics,
    $core.Iterable<Subscription>? subscriptions,
    $core.Iterable<Message>? messages,
    $core.Iterable<Delivery>? deliveries,
    $core.Iterable<PartitionStats>? partitions,
    $core.Iterable<Node>? nodes,
    $core.Iterable<Operation>? operations,
    $core.String? nextPageToken,
    $fixnum.Int64? desiredVersion,
    $fixnum.Int64? appliedVersion,
    $fixnum.Int64? storedBytes,
    $fixnum.Int64? collectedAtMs,
    $core.bool? complete,
  }) {
    final result = AdminResponse._();
    if (status != null) result.status = status;
    if (topics != null) result.topics.addAll(topics);
    if (subscriptions != null) result.subscriptions.addAll(subscriptions);
    if (messages != null) result.messages.addAll(messages);
    if (deliveries != null) result.deliveries.addAll(deliveries);
    if (partitions != null) result.partitions.addAll(partitions);
    if (nodes != null) result.nodes.addAll(nodes);
    if (operations != null) result.operations.addAll(operations);
    if (nextPageToken != null) result.nextPageToken = nextPageToken;
    if (desiredVersion != null) result.desiredVersion = desiredVersion;
    if (appliedVersion != null) result.appliedVersion = appliedVersion;
    if (storedBytes != null) result.storedBytes = storedBytes;
    if (collectedAtMs != null) result.collectedAtMs = collectedAtMs;
    if (complete != null) result.complete = complete;
    return result;
  }

  AdminResponse._();

  factory AdminResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminResponse()..mergeFromBuffer(data, registry);
  factory AdminResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: AdminResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Topic>(2, _omitFieldNames ? '' : 'topics',
        subBuilder: Topic.$_createMessage)
    ..pPM<Subscription>(3, _omitFieldNames ? '' : 'subscriptions',
        subBuilder: Subscription.$_createMessage)
    ..pPM<Message>(4, _omitFieldNames ? '' : 'messages',
        subBuilder: Message.$_createMessage)
    ..pPM<Delivery>(5, _omitFieldNames ? '' : 'deliveries',
        subBuilder: Delivery.$_createMessage)
    ..pPM<PartitionStats>(6, _omitFieldNames ? '' : 'partitions',
        subBuilder: PartitionStats.$_createMessage)
    ..pPM<Node>(7, _omitFieldNames ? '' : 'nodes',
        subBuilder: Node.$_createMessage)
    ..pPM<Operation>(8, _omitFieldNames ? '' : 'operations',
        subBuilder: Operation.$_createMessage)
    ..aOS(9, _omitFieldNames ? '' : 'nextPageToken')
    ..a<$fixnum.Int64>(
        10, _omitFieldNames ? '' : 'desiredVersion', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        11, _omitFieldNames ? '' : 'appliedVersion', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        12, _omitFieldNames ? '' : 'storedBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aInt64(13, _omitFieldNames ? '' : 'collectedAtMs')
    ..aOB(14, _omitFieldNames ? '' : 'complete')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminResponse copyWith(void Function(AdminResponse) updates) =>
      super.copyWith((message) => updates(message as AdminResponse))
          as AdminResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AdminResponse() / AdminResponse.new instead')
  static AdminResponse create() => AdminResponse._();
  static $pb.GeneratedMessage $_createMessage() => AdminResponse._();
  @$core.override
  AdminResponse createEmptyInstance() => AdminResponse._();
  @$core.pragma('dart2js:noInline')
  static AdminResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AdminResponse>(
          AdminResponse.$_createMessage);
  static AdminResponse? _defaultInstance;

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
  $pb.PbList<Topic> get topics => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<Subscription> get subscriptions => $_getList(2);

  @$pb.TagNumber(4)
  $pb.PbList<Message> get messages => $_getList(3);

  @$pb.TagNumber(5)
  $pb.PbList<Delivery> get deliveries => $_getList(4);

  @$pb.TagNumber(6)
  $pb.PbList<PartitionStats> get partitions => $_getList(5);

  @$pb.TagNumber(7)
  $pb.PbList<Node> get nodes => $_getList(6);

  @$pb.TagNumber(8)
  $pb.PbList<Operation> get operations => $_getList(7);

  @$pb.TagNumber(9)
  $core.String get nextPageToken => $_getSZ(8);
  @$pb.TagNumber(9)
  set nextPageToken($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasNextPageToken() => $_has(8);
  @$pb.TagNumber(9)
  void clearNextPageToken() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get desiredVersion => $_getI64(9);
  @$pb.TagNumber(10)
  set desiredVersion($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasDesiredVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearDesiredVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get appliedVersion => $_getI64(10);
  @$pb.TagNumber(11)
  set appliedVersion($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasAppliedVersion() => $_has(10);
  @$pb.TagNumber(11)
  void clearAppliedVersion() => $_clearField(11);

  @$pb.TagNumber(12)
  $fixnum.Int64 get storedBytes => $_getI64(11);
  @$pb.TagNumber(12)
  set storedBytes($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasStoredBytes() => $_has(11);
  @$pb.TagNumber(12)
  void clearStoredBytes() => $_clearField(12);

  @$pb.TagNumber(13)
  $fixnum.Int64 get collectedAtMs => $_getI64(12);
  @$pb.TagNumber(13)
  set collectedAtMs($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasCollectedAtMs() => $_has(12);
  @$pb.TagNumber(13)
  void clearCollectedAtMs() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.bool get complete => $_getBF(13);
  @$pb.TagNumber(14)
  set complete($core.bool value) => $_setBool(13, value);
  @$pb.TagNumber(14)
  $core.bool hasComplete() => $_has(13);
  @$pb.TagNumber(14)
  void clearComplete() => $_clearField(14);
}

/// Internal durable metadata; the catalog is one versioned metakv value so
/// configuration, audit and operation idempotency commit atomically.
class Catalog extends $pb.GeneratedMessage {
  factory Catalog({
    $core.Iterable<Topic>? topics,
    $core.Iterable<Subscription>? subscriptions,
    $core.Iterable<Operation>? operations,
  }) {
    final result = Catalog._();
    if (topics != null) result.topics.addAll(topics);
    if (subscriptions != null) result.subscriptions.addAll(subscriptions);
    if (operations != null) result.operations.addAll(operations);
    return result;
  }

  Catalog._();

  factory Catalog.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Catalog()..mergeFromBuffer(data, registry);
  factory Catalog.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Catalog()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Catalog',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: Catalog.$_createMessage)
    ..pPM<Topic>(1, _omitFieldNames ? '' : 'topics',
        subBuilder: Topic.$_createMessage)
    ..pPM<Subscription>(2, _omitFieldNames ? '' : 'subscriptions',
        subBuilder: Subscription.$_createMessage)
    ..pPM<Operation>(3, _omitFieldNames ? '' : 'operations',
        subBuilder: Operation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Catalog clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Catalog copyWith(void Function(Catalog) updates) =>
      super.copyWith((message) => updates(message as Catalog)) as Catalog;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Catalog() / Catalog.new instead')
  static Catalog create() => Catalog._();
  static $pb.GeneratedMessage $_createMessage() => Catalog._();
  @$core.override
  Catalog createEmptyInstance() => Catalog._();
  @$core.pragma('dart2js:noInline')
  static Catalog getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Catalog>(Catalog.$_createMessage);
  static Catalog? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Topic> get topics => $_getList(0);

  @$pb.TagNumber(2)
  $pb.PbList<Subscription> get subscriptions => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<Operation> get operations => $_getList(2);
}

class EpochRecord extends $pb.GeneratedMessage {
  factory EpochRecord({
    $fixnum.Int64? ownerEpoch,
  }) {
    final result = EpochRecord._();
    if (ownerEpoch != null) result.ownerEpoch = ownerEpoch;
    return result;
  }

  EpochRecord._();

  factory EpochRecord.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EpochRecord()..mergeFromBuffer(data, registry);
  factory EpochRecord.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EpochRecord()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EpochRecord',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: EpochRecord.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'ownerEpoch', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EpochRecord clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EpochRecord copyWith(void Function(EpochRecord) updates) =>
      super.copyWith((message) => updates(message as EpochRecord))
          as EpochRecord;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EpochRecord() / EpochRecord.new instead')
  static EpochRecord create() => EpochRecord._();
  static $pb.GeneratedMessage $_createMessage() => EpochRecord._();
  @$core.override
  EpochRecord createEmptyInstance() => EpochRecord._();
  @$core.pragma('dart2js:noInline')
  static EpochRecord getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EpochRecord>(
          EpochRecord.$_createMessage);
  static EpochRecord? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get ownerEpoch => $_getI64(0);
  @$pb.TagNumber(1)
  set ownerEpoch($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOwnerEpoch() => $_has(0);
  @$pb.TagNumber(1)
  void clearOwnerEpoch() => $_clearField(1);
}

class PublishIndex extends $pb.GeneratedMessage {
  factory PublishIndex({
    $core.List<$core.int>? hash,
    Location? location,
  }) {
    final result = PublishIndex._();
    if (hash != null) result.hash = hash;
    if (location != null) result.location = location;
    return result;
  }

  PublishIndex._();

  factory PublishIndex.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishIndex()..mergeFromBuffer(data, registry);
  factory PublishIndex.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishIndex()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishIndex',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: PublishIndex.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'hash', $pb.PbFieldType.OY)
    ..aOM<Location>(2, _omitFieldNames ? '' : 'location',
        subBuilder: Location.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishIndex clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishIndex copyWith(void Function(PublishIndex) updates) =>
      super.copyWith((message) => updates(message as PublishIndex))
          as PublishIndex;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PublishIndex() / PublishIndex.new instead')
  static PublishIndex create() => PublishIndex._();
  static $pb.GeneratedMessage $_createMessage() => PublishIndex._();
  @$core.override
  PublishIndex createEmptyInstance() => PublishIndex._();
  @$core.pragma('dart2js:noInline')
  static PublishIndex getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PublishIndex>(
          PublishIndex.$_createMessage);
  static PublishIndex? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get hash => $_getN(0);
  @$pb.TagNumber(1)
  set hash($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearHash() => $_clearField(1);

  @$pb.TagNumber(2)
  Location get location => $_getN(1);
  @$pb.TagNumber(2)
  set location(Location value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasLocation() => $_has(1);
  @$pb.TagNumber(2)
  void clearLocation() => $_clearField(2);
  @$pb.TagNumber(2)
  Location ensureLocation() => $_ensure(1);
}

/// Runtime records are appended atomically to the retained nsqd state journal.
/// A batch can commit delivery completion and channel cursor progress together.
class StateEntry extends $pb.GeneratedMessage {
  factory StateEntry({
    $core.String? key,
    $core.List<$core.int>? value,
  }) {
    final result = StateEntry._();
    if (key != null) result.key = key;
    if (value != null) result.value = value;
    return result;
  }

  StateEntry._();

  factory StateEntry.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StateEntry()..mergeFromBuffer(data, registry);
  factory StateEntry.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StateEntry()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StateEntry',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: StateEntry.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'value', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StateEntry clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StateEntry copyWith(void Function(StateEntry) updates) =>
      super.copyWith((message) => updates(message as StateEntry)) as StateEntry;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StateEntry() / StateEntry.new instead')
  static StateEntry create() => StateEntry._();
  static $pb.GeneratedMessage $_createMessage() => StateEntry._();
  @$core.override
  StateEntry createEmptyInstance() => StateEntry._();
  @$core.pragma('dart2js:noInline')
  static StateEntry getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StateEntry>(StateEntry.$_createMessage);
  static StateEntry? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get value => $_getN(1);
  @$pb.TagNumber(2)
  set value($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasValue() => $_has(1);
  @$pb.TagNumber(2)
  void clearValue() => $_clearField(2);
}

class StateBatch extends $pb.GeneratedMessage {
  factory StateBatch({
    $core.Iterable<StateEntry>? updates,
  }) {
    final result = StateBatch._();
    if (updates != null) result.updates.addAll(updates);
    return result;
  }

  StateBatch._();

  factory StateBatch.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StateBatch()..mergeFromBuffer(data, registry);
  factory StateBatch.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StateBatch()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StateBatch',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.mq'),
      createEmptyInstance: StateBatch.$_createMessage)
    ..pPM<StateEntry>(1, _omitFieldNames ? '' : 'updates',
        subBuilder: StateEntry.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StateBatch clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StateBatch copyWith(void Function(StateBatch) updates) =>
      super.copyWith((message) => updates(message as StateBatch)) as StateBatch;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StateBatch() / StateBatch.new instead')
  static StateBatch create() => StateBatch._();
  static $pb.GeneratedMessage $_createMessage() => StateBatch._();
  @$core.override
  StateBatch createEmptyInstance() => StateBatch._();
  @$core.pragma('dart2js:noInline')
  static StateBatch getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StateBatch>(StateBatch.$_createMessage);
  static StateBatch? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<StateEntry> get updates => $_getList(0);
}

class mqApi {
  final $pb.RpcClient _client;

  mqApi(this._client);

  $async.Future<PublishResponse> publish(
          $pb.ClientContext? ctx, PublishRequest request) =>
      _client.invoke<PublishResponse>(
          ctx, 'mq', 'Publish', request, PublishResponse());
  $async.Future<PublishBatchResponse> publishBatch(
          $pb.ClientContext? ctx, PublishBatchRequest request) =>
      _client.invoke<PublishBatchResponse>(
          ctx, 'mq', 'PublishBatch', request, PublishBatchResponse());
  $async.Future<AdminResponse> createTopic(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'CreateTopic', request, AdminResponse());
  $async.Future<AdminResponse> getTopic(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetTopic', request, AdminResponse());
  $async.Future<AdminResponse> listTopics(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListTopics', request, AdminResponse());
  $async.Future<AdminResponse> updateTopic(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'UpdateTopic', request, AdminResponse());
  $async.Future<AdminResponse> deleteTopic(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'DeleteTopic', request, AdminResponse());
  $async.Future<AdminResponse> createSubscription(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'CreateSubscription', request, AdminResponse());
  $async.Future<AdminResponse> getSubscription(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetSubscription', request, AdminResponse());
  $async.Future<AdminResponse> listSubscriptions(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListSubscriptions', request, AdminResponse());
  $async.Future<AdminResponse> updateSubscription(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'UpdateSubscription', request, AdminResponse());
  $async.Future<AdminResponse> deleteSubscription(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'DeleteSubscription', request, AdminResponse());
  $async.Future<AdminResponse> getTopicStats(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetTopicStats', request, AdminResponse());
  $async.Future<AdminResponse> listPartitions(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListPartitions', request, AdminResponse());
  $async.Future<AdminResponse> getSubscriptionStats(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetSubscriptionStats', request, AdminResponse());
  $async.Future<AdminResponse> listDeliveries(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListDeliveries', request, AdminResponse());
  $async.Future<AdminResponse> getDelivery(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetDelivery', request, AdminResponse());
  $async.Future<AdminResponse> getMessage(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetMessage', request, AdminResponse());
  $async.Future<AdminResponse> listMessages(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListMessages', request, AdminResponse());
  $async.Future<AdminResponse> pausePublish(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'PausePublish', request, AdminResponse());
  $async.Future<AdminResponse> resumePublish(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ResumePublish', request, AdminResponse());
  $async.Future<AdminResponse> pauseDelivery(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'PauseDelivery', request, AdminResponse());
  $async.Future<AdminResponse> resumeDelivery(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ResumeDelivery', request, AdminResponse());
  $async.Future<AdminResponse> retryDelivery(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'RetryDelivery', request, AdminResponse());
  $async.Future<AdminResponse> createReplay(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'CreateReplay', request, AdminResponse());
  $async.Future<AdminResponse> getOperation(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetOperation', request, AdminResponse());
  $async.Future<AdminResponse> listOperations(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListOperations', request, AdminResponse());
  $async.Future<AdminResponse> listAdminOperations(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListAdminOperations', request, AdminResponse());
  $async.Future<AdminResponse> listNodes(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'ListNodes', request, AdminResponse());
  $async.Future<AdminResponse> getNodeStatus(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'GetNodeStatus', request, AdminResponse());
  $async.Future<AdminResponse> drainNode(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'mq', 'DrainNode', request, AdminResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
