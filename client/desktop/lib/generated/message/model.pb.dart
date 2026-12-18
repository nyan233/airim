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
    $fixnum.Int64? lastBlockId,
    $core.bool? isFinished,
    $core.bool? finishedNormally,
    $core.String? installationId,
    $fixnum.Int64? initiatorId,
    $fixnum.Int64? totalBytes,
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
    if (lastBlockId != null) result.lastBlockId = lastBlockId;
    if (isFinished != null) result.isFinished = isFinished;
    if (finishedNormally != null) result.finishedNormally = finishedNormally;
    if (installationId != null) result.installationId = installationId;
    if (initiatorId != null) result.initiatorId = initiatorId;
    if (totalBytes != null) result.totalBytes = totalBytes;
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
    ..aInt64(10, _omitFieldNames ? '' : 'lastBlockId')
    ..aOB(11, _omitFieldNames ? '' : 'isFinished')
    ..aOB(12, _omitFieldNames ? '' : 'finishedNormally')
    ..aOS(13, _omitFieldNames ? '' : 'installationId')
    ..aInt64(14, _omitFieldNames ? '' : 'initiatorId')
    ..aInt64(15, _omitFieldNames ? '' : 'totalBytes')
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

  @$pb.TagNumber(10)
  $fixnum.Int64 get lastBlockId => $_getI64(9);
  @$pb.TagNumber(10)
  set lastBlockId($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasLastBlockId() => $_has(9);
  @$pb.TagNumber(10)
  void clearLastBlockId() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.bool get isFinished => $_getBF(10);
  @$pb.TagNumber(11)
  set isFinished($core.bool value) => $_setBool(10, value);
  @$pb.TagNumber(11)
  $core.bool hasIsFinished() => $_has(10);
  @$pb.TagNumber(11)
  void clearIsFinished() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.bool get finishedNormally => $_getBF(11);
  @$pb.TagNumber(12)
  set finishedNormally($core.bool value) => $_setBool(11, value);
  @$pb.TagNumber(12)
  $core.bool hasFinishedNormally() => $_has(11);
  @$pb.TagNumber(12)
  void clearFinishedNormally() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get installationId => $_getSZ(12);
  @$pb.TagNumber(13)
  set installationId($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasInstallationId() => $_has(12);
  @$pb.TagNumber(13)
  void clearInstallationId() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get initiatorId => $_getI64(13);
  @$pb.TagNumber(14)
  set initiatorId($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasInitiatorId() => $_has(13);
  @$pb.TagNumber(14)
  void clearInitiatorId() => $_clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get totalBytes => $_getI64(14);
  @$pb.TagNumber(15)
  set totalBytes($fixnum.Int64 value) => $_setInt64(14, value);
  @$pb.TagNumber(15)
  $core.bool hasTotalBytes() => $_has(14);
  @$pb.TagNumber(15)
  void clearTotalBytes() => $_clearField(15);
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
    $fixnum.Int64? blockId,
  }) {
    final result = ModelGroupHint._();
    if (id != null) result.id = id;
    if (groupId != null) result.groupId = groupId;
    if (msgId != null) result.msgId = msgId;
    if (eventType != null) result.eventType = eventType;
    if (dueAtMs != null) result.dueAtMs = dueAtMs;
    if (afterUserId != null) result.afterUserId = afterUserId;
    if (blockId != null) result.blockId = blockId;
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
    ..aInt64(7, _omitFieldNames ? '' : 'blockId')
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

  @$pb.TagNumber(7)
  $fixnum.Int64 get blockId => $_getI64(6);
  @$pb.TagNumber(7)
  set blockId($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasBlockId() => $_has(6);
  @$pb.TagNumber(7)
  void clearBlockId() => $_clearField(7);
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

class ModelBlock extends $pb.GeneratedMessage {
  factory ModelBlock({
    $core.String? recordKey,
    $fixnum.Int64? conversationId,
    $fixnum.Int64? msgId,
    $fixnum.Int64? blockId,
    $core.String? clientBlockId,
    $core.String? fingerprint,
    $fixnum.Int64? kind,
    $core.List<$core.int>? content,
    $core.String? resourceId,
    $core.bool? isEnd,
    $fixnum.Int64? createdAtMs,
  }) {
    final result = ModelBlock._();
    if (recordKey != null) result.recordKey = recordKey;
    if (conversationId != null) result.conversationId = conversationId;
    if (msgId != null) result.msgId = msgId;
    if (blockId != null) result.blockId = blockId;
    if (clientBlockId != null) result.clientBlockId = clientBlockId;
    if (fingerprint != null) result.fingerprint = fingerprint;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    if (resourceId != null) result.resourceId = resourceId;
    if (isEnd != null) result.isEnd = isEnd;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    return result;
  }

  ModelBlock._();

  factory ModelBlock.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBlock()..mergeFromBuffer(data, registry);
  factory ModelBlock.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBlock()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelBlock',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelBlock.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aInt64(2, _omitFieldNames ? '' : 'conversationId')
    ..aInt64(3, _omitFieldNames ? '' : 'msgId')
    ..aInt64(4, _omitFieldNames ? '' : 'blockId')
    ..aOS(5, _omitFieldNames ? '' : 'clientBlockId')
    ..aOS(6, _omitFieldNames ? '' : 'fingerprint')
    ..aInt64(7, _omitFieldNames ? '' : 'kind')
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOS(9, _omitFieldNames ? '' : 'resourceId')
    ..aOB(10, _omitFieldNames ? '' : 'isEnd')
    ..aInt64(11, _omitFieldNames ? '' : 'createdAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBlock clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBlock copyWith(void Function(ModelBlock) updates) =>
      super.copyWith((message) => updates(message as ModelBlock)) as ModelBlock;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelBlock() / ModelBlock.new instead')
  static ModelBlock create() => ModelBlock._();
  static $pb.GeneratedMessage $_createMessage() => ModelBlock._();
  @$core.override
  ModelBlock createEmptyInstance() => ModelBlock._();
  @$core.pragma('dart2js:noInline')
  static ModelBlock getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelBlock>(ModelBlock.$_createMessage);
  static ModelBlock? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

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
  $fixnum.Int64 get blockId => $_getI64(3);
  @$pb.TagNumber(4)
  set blockId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBlockId() => $_has(3);
  @$pb.TagNumber(4)
  void clearBlockId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get clientBlockId => $_getSZ(4);
  @$pb.TagNumber(5)
  set clientBlockId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasClientBlockId() => $_has(4);
  @$pb.TagNumber(5)
  void clearClientBlockId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get fingerprint => $_getSZ(5);
  @$pb.TagNumber(6)
  set fingerprint($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasFingerprint() => $_has(5);
  @$pb.TagNumber(6)
  void clearFingerprint() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get kind => $_getI64(6);
  @$pb.TagNumber(7)
  set kind($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasKind() => $_has(6);
  @$pb.TagNumber(7)
  void clearKind() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get content => $_getN(7);
  @$pb.TagNumber(8)
  set content($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(8)
  $core.bool hasContent() => $_has(7);
  @$pb.TagNumber(8)
  void clearContent() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get resourceId => $_getSZ(8);
  @$pb.TagNumber(9)
  set resourceId($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasResourceId() => $_has(8);
  @$pb.TagNumber(9)
  void clearResourceId() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.bool get isEnd => $_getBF(9);
  @$pb.TagNumber(10)
  set isEnd($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasIsEnd() => $_has(9);
  @$pb.TagNumber(10)
  void clearIsEnd() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get createdAtMs => $_getI64(10);
  @$pb.TagNumber(11)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasCreatedAtMs() => $_has(10);
  @$pb.TagNumber(11)
  void clearCreatedAtMs() => $_clearField(11);
}

class ModelBotEvent extends $pb.GeneratedMessage {
  factory ModelBotEvent({
    $core.String? recordKey,
    $core.String? eventType,
    $core.List<$core.int>? payload,
    $fixnum.Int64? dueAtMs,
  }) {
    final result = ModelBotEvent._();
    if (recordKey != null) result.recordKey = recordKey;
    if (eventType != null) result.eventType = eventType;
    if (payload != null) result.payload = payload;
    if (dueAtMs != null) result.dueAtMs = dueAtMs;
    return result;
  }

  ModelBotEvent._();

  factory ModelBotEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBotEvent()..mergeFromBuffer(data, registry);
  factory ModelBotEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBotEvent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelBotEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelBotEvent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aOS(2, _omitFieldNames ? '' : 'eventType')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'payload', $pb.PbFieldType.OY)
    ..aInt64(4, _omitFieldNames ? '' : 'dueAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBotEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBotEvent copyWith(void Function(ModelBotEvent) updates) =>
      super.copyWith((message) => updates(message as ModelBotEvent))
          as ModelBotEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelBotEvent() / ModelBotEvent.new instead')
  static ModelBotEvent create() => ModelBotEvent._();
  static $pb.GeneratedMessage $_createMessage() => ModelBotEvent._();
  @$core.override
  ModelBotEvent createEmptyInstance() => ModelBotEvent._();
  @$core.pragma('dart2js:noInline')
  static ModelBotEvent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelBotEvent>(
          ModelBotEvent.$_createMessage);
  static ModelBotEvent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get eventType => $_getSZ(1);
  @$pb.TagNumber(2)
  set eventType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEventType() => $_has(1);
  @$pb.TagNumber(2)
  void clearEventType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get payload => $_getN(2);
  @$pb.TagNumber(3)
  set payload($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPayload() => $_has(2);
  @$pb.TagNumber(3)
  void clearPayload() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get dueAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set dueAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDueAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearDueAtMs() => $_clearField(4);
}

/// Failed handoffs only. Successful publications never write to this table.
class ModelPushRetry extends $pb.GeneratedMessage {
  factory ModelPushRetry({
    $core.String? id,
    $core.List<$core.int>? payload,
  }) {
    final result = ModelPushRetry._();
    if (id != null) result.id = id;
    if (payload != null) result.payload = payload;
    return result;
  }

  ModelPushRetry._();

  factory ModelPushRetry.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPushRetry()..mergeFromBuffer(data, registry);
  factory ModelPushRetry.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPushRetry()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPushRetry',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ModelPushRetry.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'payload', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPushRetry clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPushRetry copyWith(void Function(ModelPushRetry) updates) =>
      super.copyWith((message) => updates(message as ModelPushRetry))
          as ModelPushRetry;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelPushRetry() / ModelPushRetry.new instead')
  static ModelPushRetry create() => ModelPushRetry._();
  static $pb.GeneratedMessage $_createMessage() => ModelPushRetry._();
  @$core.override
  ModelPushRetry createEmptyInstance() => ModelPushRetry._();
  @$core.pragma('dart2js:noInline')
  static ModelPushRetry getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelPushRetry>(
          ModelPushRetry.$_createMessage);
  static ModelPushRetry? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get payload => $_getN(1);
  @$pb.TagNumber(2)
  set payload($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPayload() => $_has(1);
  @$pb.TagNumber(2)
  void clearPayload() => $_clearField(2);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
