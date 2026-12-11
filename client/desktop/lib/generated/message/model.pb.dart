// This is a generated file - do not edit.
//
// Generated from message/model.proto.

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

class ModelConversation extends $pb.GeneratedMessage {
  factory ModelConversation({
    $fixnum.Int64? id,
    $fixnum.Int64? lowId,
    $fixnum.Int64? highId,
    $fixnum.Int64? latestMsgId,
  }) {
    final result = ModelConversation._();
    if (id != null) result.id = id;
    if (lowId != null) result.lowId = lowId;
    if (highId != null) result.highId = highId;
    if (latestMsgId != null) result.latestMsgId = latestMsgId;
    return result;
  }

  ModelConversation._();

  factory ModelConversation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelConversation()..mergeFromBuffer(data, registry);
  factory ModelConversation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelConversation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelConversation',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelConversation.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'lowId')
    ..aInt64(3, _omitFieldNames ? '' : 'highId')
    ..aInt64(4, _omitFieldNames ? '' : 'latestMsgId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelConversation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelConversation copyWith(void Function(ModelConversation) updates) =>
      super.copyWith((message) => updates(message as ModelConversation))
          as ModelConversation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelConversation() / ModelConversation.new instead')
  static ModelConversation create() => ModelConversation._();
  static $pb.GeneratedMessage $_createMessage() => ModelConversation._();
  @$core.override
  ModelConversation createEmptyInstance() => ModelConversation._();
  @$core.pragma('dart2js:noInline')
  static ModelConversation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelConversation>(
          ModelConversation.$_createMessage);
  static ModelConversation? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get lowId => $_getI64(1);
  @$pb.TagNumber(2)
  set lowId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLowId() => $_has(1);
  @$pb.TagNumber(2)
  void clearLowId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get highId => $_getI64(2);
  @$pb.TagNumber(3)
  set highId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHighId() => $_has(2);
  @$pb.TagNumber(3)
  void clearHighId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get latestMsgId => $_getI64(3);
  @$pb.TagNumber(4)
  set latestMsgId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLatestMsgId() => $_has(3);
  @$pb.TagNumber(4)
  void clearLatestMsgId() => $_clearField(4);
}

class ModelMeta extends $pb.GeneratedMessage {
  factory ModelMeta({
    $core.String? key,
    $fixnum.Int64? conversationId,
    $fixnum.Int64? msgId,
    $fixnum.Int64? senderId,
    $core.String? clientMsgId,
    $fixnum.Int64? kind,
    $core.String? fingerprint,
    $fixnum.Int64? sentAtMs,
    $fixnum.Int64? revokedAtMs,
  }) {
    final result = ModelMeta._();
    if (key != null) result.key = key;
    if (conversationId != null) result.conversationId = conversationId;
    if (msgId != null) result.msgId = msgId;
    if (senderId != null) result.senderId = senderId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (kind != null) result.kind = kind;
    if (fingerprint != null) result.fingerprint = fingerprint;
    if (sentAtMs != null) result.sentAtMs = sentAtMs;
    if (revokedAtMs != null) result.revokedAtMs = revokedAtMs;
    return result;
  }

  ModelMeta._();

  factory ModelMeta.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelMeta()..mergeFromBuffer(data, registry);
  factory ModelMeta.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelMeta()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelMeta',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelMeta.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aInt64(2, _omitFieldNames ? '' : 'conversationId')
    ..aInt64(3, _omitFieldNames ? '' : 'msgId')
    ..aInt64(4, _omitFieldNames ? '' : 'senderId')
    ..aOS(5, _omitFieldNames ? '' : 'clientMsgId')
    ..aInt64(6, _omitFieldNames ? '' : 'kind')
    ..aOS(7, _omitFieldNames ? '' : 'fingerprint')
    ..aInt64(8, _omitFieldNames ? '' : 'sentAtMs')
    ..aInt64(9, _omitFieldNames ? '' : 'revokedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelMeta clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelMeta copyWith(void Function(ModelMeta) updates) =>
      super.copyWith((message) => updates(message as ModelMeta)) as ModelMeta;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelMeta() / ModelMeta.new instead')
  static ModelMeta create() => ModelMeta._();
  static $pb.GeneratedMessage $_createMessage() => ModelMeta._();
  @$core.override
  ModelMeta createEmptyInstance() => ModelMeta._();
  @$core.pragma('dart2js:noInline')
  static ModelMeta getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelMeta>(ModelMeta.$_createMessage);
  static ModelMeta? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get conversationId => $_getI64(1);
  @$pb.TagNumber(2)
  set conversationId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConversationId() => $_has(1);
  @$pb.TagNumber(2)
  void clearConversationId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get msgId => $_getI64(2);
  @$pb.TagNumber(3)
  set msgId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get senderId => $_getI64(3);
  @$pb.TagNumber(4)
  set senderId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSenderId() => $_has(3);
  @$pb.TagNumber(4)
  void clearSenderId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get clientMsgId => $_getSZ(4);
  @$pb.TagNumber(5)
  set clientMsgId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasClientMsgId() => $_has(4);
  @$pb.TagNumber(5)
  void clearClientMsgId() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get kind => $_getI64(5);
  @$pb.TagNumber(6)
  set kind($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasKind() => $_has(5);
  @$pb.TagNumber(6)
  void clearKind() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get fingerprint => $_getSZ(6);
  @$pb.TagNumber(7)
  set fingerprint($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasFingerprint() => $_has(6);
  @$pb.TagNumber(7)
  void clearFingerprint() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get sentAtMs => $_getI64(7);
  @$pb.TagNumber(8)
  set sentAtMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasSentAtMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearSentAtMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get revokedAtMs => $_getI64(8);
  @$pb.TagNumber(9)
  set revokedAtMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRevokedAtMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearRevokedAtMs() => $_clearField(9);
}

class ModelPayload extends $pb.GeneratedMessage {
  factory ModelPayload({
    $core.String? key,
    $core.List<$core.int>? data,
  }) {
    final result = ModelPayload._();
    if (key != null) result.key = key;
    if (data != null) result.data = data;
    return result;
  }

  ModelPayload._();

  factory ModelPayload.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPayload()..mergeFromBuffer(data, registry);
  factory ModelPayload.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPayload()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPayload',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelPayload.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPayload clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPayload copyWith(void Function(ModelPayload) updates) =>
      super.copyWith((message) => updates(message as ModelPayload))
          as ModelPayload;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelPayload() / ModelPayload.new instead')
  static ModelPayload create() => ModelPayload._();
  static $pb.GeneratedMessage $_createMessage() => ModelPayload._();
  @$core.override
  ModelPayload createEmptyInstance() => ModelPayload._();
  @$core.pragma('dart2js:noInline')
  static ModelPayload getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelPayload>(
          ModelPayload.$_createMessage);
  static ModelPayload? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get data => $_getN(1);
  @$pb.TagNumber(2)
  set data($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasData() => $_has(1);
  @$pb.TagNumber(2)
  void clearData() => $_clearField(2);
}

class ModelGroupStream extends $pb.GeneratedMessage {
  factory ModelGroupStream({
    $fixnum.Int64? id,
    $core.String? groupId,
    $fixnum.Int64? latestMsgId,
  }) {
    final result = ModelGroupStream._();
    if (id != null) result.id = id;
    if (groupId != null) result.groupId = groupId;
    if (latestMsgId != null) result.latestMsgId = latestMsgId;
    return result;
  }

  ModelGroupStream._();

  factory ModelGroupStream.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelGroupStream()..mergeFromBuffer(data, registry);
  factory ModelGroupStream.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelGroupStream()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelGroupStream',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelGroupStream.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'latestMsgId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelGroupStream clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelGroupStream copyWith(void Function(ModelGroupStream) updates) =>
      super.copyWith((message) => updates(message as ModelGroupStream))
          as ModelGroupStream;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelGroupStream() / ModelGroupStream.new instead')
  static ModelGroupStream create() => ModelGroupStream._();
  static $pb.GeneratedMessage $_createMessage() => ModelGroupStream._();
  @$core.override
  ModelGroupStream createEmptyInstance() => ModelGroupStream._();
  @$core.pragma('dart2js:noInline')
  static ModelGroupStream getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelGroupStream>(
          ModelGroupStream.$_createMessage);
  static ModelGroupStream? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get latestMsgId => $_getI64(2);
  @$pb.TagNumber(3)
  set latestMsgId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLatestMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearLatestMsgId() => $_clearField(3);
}

class ModelGroupHint extends $pb.GeneratedMessage {
  factory ModelGroupHint({
    $core.String? id,
    $core.String? groupId,
    $fixnum.Int64? msgId,
    $core.String? eventType,
    $fixnum.Int64? dueAtMs,
    $fixnum.Int64? afterUserId,
  }) {
    final result = ModelGroupHint._();
    if (id != null) result.id = id;
    if (groupId != null) result.groupId = groupId;
    if (msgId != null) result.msgId = msgId;
    if (eventType != null) result.eventType = eventType;
    if (dueAtMs != null) result.dueAtMs = dueAtMs;
    if (afterUserId != null) result.afterUserId = afterUserId;
    return result;
  }

  ModelGroupHint._();

  factory ModelGroupHint.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelGroupHint()..mergeFromBuffer(data, registry);
  factory ModelGroupHint.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelGroupHint()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelGroupHint',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelGroupHint.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'msgId')
    ..aOS(4, _omitFieldNames ? '' : 'eventType')
    ..aInt64(5, _omitFieldNames ? '' : 'dueAtMs')
    ..aInt64(6, _omitFieldNames ? '' : 'afterUserId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelGroupHint clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelGroupHint copyWith(void Function(ModelGroupHint) updates) =>
      super.copyWith((message) => updates(message as ModelGroupHint))
          as ModelGroupHint;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelGroupHint() / ModelGroupHint.new instead')
  static ModelGroupHint create() => ModelGroupHint._();
  static $pb.GeneratedMessage $_createMessage() => ModelGroupHint._();
  @$core.override
  ModelGroupHint createEmptyInstance() => ModelGroupHint._();
  @$core.pragma('dart2js:noInline')
  static ModelGroupHint getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelGroupHint>(
          ModelGroupHint.$_createMessage);
  static ModelGroupHint? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get msgId => $_getI64(2);
  @$pb.TagNumber(3)
  set msgId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get eventType => $_getSZ(3);
  @$pb.TagNumber(4)
  set eventType($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEventType() => $_has(3);
  @$pb.TagNumber(4)
  void clearEventType() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get dueAtMs => $_getI64(4);
  @$pb.TagNumber(5)
  set dueAtMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDueAtMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearDueAtMs() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get afterUserId => $_getI64(5);
  @$pb.TagNumber(6)
  set afterUserId($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAfterUserId() => $_has(5);
  @$pb.TagNumber(6)
  void clearAfterUserId() => $_clearField(6);
}

class ModelCursor extends $pb.GeneratedMessage {
  factory ModelCursor({
    $core.String? key,
    $fixnum.Int64? syncedThrough,
  }) {
    final result = ModelCursor._();
    if (key != null) result.key = key;
    if (syncedThrough != null) result.syncedThrough = syncedThrough;
    return result;
  }

  ModelCursor._();

  factory ModelCursor.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelCursor()..mergeFromBuffer(data, registry);
  factory ModelCursor.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelCursor()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelCursor',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelCursor.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aInt64(2, _omitFieldNames ? '' : 'syncedThrough')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelCursor clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelCursor copyWith(void Function(ModelCursor) updates) =>
      super.copyWith((message) => updates(message as ModelCursor))
          as ModelCursor;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelCursor() / ModelCursor.new instead')
  static ModelCursor create() => ModelCursor._();
  static $pb.GeneratedMessage $_createMessage() => ModelCursor._();
  @$core.override
  ModelCursor createEmptyInstance() => ModelCursor._();
  @$core.pragma('dart2js:noInline')
  static ModelCursor getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelCursor>(
          ModelCursor.$_createMessage);
  static ModelCursor? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get syncedThrough => $_getI64(1);
  @$pb.TagNumber(2)
  set syncedThrough($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSyncedThrough() => $_has(1);
  @$pb.TagNumber(2)
  void clearSyncedThrough() => $_clearField(2);
}

class ModelRead extends $pb.GeneratedMessage {
  factory ModelRead({
    $core.String? key,
    $core.List<$core.int>? state,
  }) {
    final result = ModelRead._();
    if (key != null) result.key = key;
    if (state != null) result.state = state;
    return result;
  }

  ModelRead._();

  factory ModelRead.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelRead()..mergeFromBuffer(data, registry);
  factory ModelRead.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelRead()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelRead',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelRead.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'state', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelRead clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelRead copyWith(void Function(ModelRead) updates) =>
      super.copyWith((message) => updates(message as ModelRead)) as ModelRead;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelRead() / ModelRead.new instead')
  static ModelRead create() => ModelRead._();
  static $pb.GeneratedMessage $_createMessage() => ModelRead._();
  @$core.override
  ModelRead createEmptyInstance() => ModelRead._();
  @$core.pragma('dart2js:noInline')
  static ModelRead getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelRead>(ModelRead.$_createMessage);
  static ModelRead? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get state => $_getN(1);
  @$pb.TagNumber(2)
  set state($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasState() => $_has(1);
  @$pb.TagNumber(2)
  void clearState() => $_clearField(2);
}

class ModelOutbox extends $pb.GeneratedMessage {
  factory ModelOutbox({
    $core.String? id,
    $fixnum.Int64? userId,
    $fixnum.Int64? peerId,
    $fixnum.Int64? msgId,
    $core.String? eventType,
    $fixnum.Int64? dueAtMs,
  }) {
    final result = ModelOutbox._();
    if (id != null) result.id = id;
    if (userId != null) result.userId = userId;
    if (peerId != null) result.peerId = peerId;
    if (msgId != null) result.msgId = msgId;
    if (eventType != null) result.eventType = eventType;
    if (dueAtMs != null) result.dueAtMs = dueAtMs;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelOutbox.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aInt64(3, _omitFieldNames ? '' : 'peerId')
    ..aInt64(4, _omitFieldNames ? '' : 'msgId')
    ..aOS(5, _omitFieldNames ? '' : 'eventType')
    ..aInt64(6, _omitFieldNames ? '' : 'dueAtMs')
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
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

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
  $fixnum.Int64 get msgId => $_getI64(3);
  @$pb.TagNumber(4)
  set msgId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMsgId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMsgId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get eventType => $_getSZ(4);
  @$pb.TagNumber(5)
  set eventType($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEventType() => $_has(4);
  @$pb.TagNumber(5)
  void clearEventType() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get dueAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set dueAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDueAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearDueAtMs() => $_clearField(6);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
