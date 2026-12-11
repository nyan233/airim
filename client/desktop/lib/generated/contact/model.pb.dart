// This is a generated file - do not edit.
//
// Generated from contact/model.proto.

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

class ModelPair extends $pb.GeneratedMessage {
  factory ModelPair({
    $core.String? key,
    $fixnum.Int64? lowId,
    $fixnum.Int64? highId,
    $fixnum.Int64? requestedBy,
    $fixnum.Int64? applicationVersion,
    $fixnum.Int64? state,
    $core.String? lowRemark,
    $core.String? lowLabel,
    $core.String? highRemark,
    $core.String? highLabel,
  }) {
    final result = ModelPair._();
    if (key != null) result.key = key;
    if (lowId != null) result.lowId = lowId;
    if (highId != null) result.highId = highId;
    if (requestedBy != null) result.requestedBy = requestedBy;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    if (state != null) result.state = state;
    if (lowRemark != null) result.lowRemark = lowRemark;
    if (lowLabel != null) result.lowLabel = lowLabel;
    if (highRemark != null) result.highRemark = highRemark;
    if (highLabel != null) result.highLabel = highLabel;
    return result;
  }

  ModelPair._();

  factory ModelPair.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPair()..mergeFromBuffer(data, registry);
  factory ModelPair.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPair()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPair',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: ModelPair.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aInt64(2, _omitFieldNames ? '' : 'lowId')
    ..aInt64(3, _omitFieldNames ? '' : 'highId')
    ..aInt64(4, _omitFieldNames ? '' : 'requestedBy')
    ..aInt64(5, _omitFieldNames ? '' : 'applicationVersion')
    ..aInt64(6, _omitFieldNames ? '' : 'state')
    ..aOS(7, _omitFieldNames ? '' : 'lowRemark')
    ..aOS(8, _omitFieldNames ? '' : 'lowLabel')
    ..aOS(9, _omitFieldNames ? '' : 'highRemark')
    ..aOS(10, _omitFieldNames ? '' : 'highLabel')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPair clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPair copyWith(void Function(ModelPair) updates) =>
      super.copyWith((message) => updates(message as ModelPair)) as ModelPair;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelPair() / ModelPair.new instead')
  static ModelPair create() => ModelPair._();
  static $pb.GeneratedMessage $_createMessage() => ModelPair._();
  @$core.override
  ModelPair createEmptyInstance() => ModelPair._();
  @$core.pragma('dart2js:noInline')
  static ModelPair getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelPair>(ModelPair.$_createMessage);
  static ModelPair? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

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
  $fixnum.Int64 get requestedBy => $_getI64(3);
  @$pb.TagNumber(4)
  set requestedBy($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestedBy() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestedBy() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get applicationVersion => $_getI64(4);
  @$pb.TagNumber(5)
  set applicationVersion($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasApplicationVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearApplicationVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get state => $_getI64(5);
  @$pb.TagNumber(6)
  set state($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasState() => $_has(5);
  @$pb.TagNumber(6)
  void clearState() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get lowRemark => $_getSZ(6);
  @$pb.TagNumber(7)
  set lowRemark($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasLowRemark() => $_has(6);
  @$pb.TagNumber(7)
  void clearLowRemark() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get lowLabel => $_getSZ(7);
  @$pb.TagNumber(8)
  set lowLabel($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLowLabel() => $_has(7);
  @$pb.TagNumber(8)
  void clearLowLabel() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get highRemark => $_getSZ(8);
  @$pb.TagNumber(9)
  set highRemark($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasHighRemark() => $_has(8);
  @$pb.TagNumber(9)
  void clearHighRemark() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get highLabel => $_getSZ(9);
  @$pb.TagNumber(10)
  set highLabel($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasHighLabel() => $_has(9);
  @$pb.TagNumber(10)
  void clearHighLabel() => $_clearField(10);
}

/// Transactional hints are retried with a stable event ID until publication succeeds.
class ModelOutbox extends $pb.GeneratedMessage {
  factory ModelOutbox({
    $core.String? id,
    $fixnum.Int64? userId,
    $fixnum.Int64? peerId,
    $fixnum.Int64? dueAtMs,
  }) {
    final result = ModelOutbox._();
    if (id != null) result.id = id;
    if (userId != null) result.userId = userId;
    if (peerId != null) result.peerId = peerId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: ModelOutbox.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aInt64(3, _omitFieldNames ? '' : 'peerId')
    ..aInt64(4, _omitFieldNames ? '' : 'dueAtMs')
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
  $fixnum.Int64 get dueAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set dueAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDueAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearDueAtMs() => $_clearField(4);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
