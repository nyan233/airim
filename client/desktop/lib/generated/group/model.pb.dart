// This is a generated file - do not edit.
//
// Generated from group/model.proto.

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

class ModelGroup extends $pb.GeneratedMessage {
  factory ModelGroup({
    $core.String? id,
    $core.String? name,
    $core.String? description,
    $fixnum.Int64? ownerId,
    $fixnum.Int64? memberCount,
    $core.bool? muted,
    $core.String? requestId,
    $core.String? fingerprint,
  }) {
    final result = ModelGroup._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (ownerId != null) result.ownerId = ownerId;
    if (memberCount != null) result.memberCount = memberCount;
    if (muted != null) result.muted = muted;
    if (requestId != null) result.requestId = requestId;
    if (fingerprint != null) result.fingerprint = fingerprint;
    return result;
  }

  ModelGroup._();

  factory ModelGroup.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelGroup()..mergeFromBuffer(data, registry);
  factory ModelGroup.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelGroup()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelGroup',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: ModelGroup.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..aInt64(4, _omitFieldNames ? '' : 'ownerId')
    ..aInt64(5, _omitFieldNames ? '' : 'memberCount')
    ..aOB(6, _omitFieldNames ? '' : 'muted')
    ..aOS(7, _omitFieldNames ? '' : 'requestId')
    ..aOS(8, _omitFieldNames ? '' : 'fingerprint')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelGroup clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelGroup copyWith(void Function(ModelGroup) updates) =>
      super.copyWith((message) => updates(message as ModelGroup)) as ModelGroup;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelGroup() / ModelGroup.new instead')
  static ModelGroup create() => ModelGroup._();
  static $pb.GeneratedMessage $_createMessage() => ModelGroup._();
  @$core.override
  ModelGroup createEmptyInstance() => ModelGroup._();
  @$core.pragma('dart2js:noInline')
  static ModelGroup getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelGroup>(ModelGroup.$_createMessage);
  static ModelGroup? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get ownerId => $_getI64(3);
  @$pb.TagNumber(4)
  set ownerId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOwnerId() => $_has(3);
  @$pb.TagNumber(4)
  void clearOwnerId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get memberCount => $_getI64(4);
  @$pb.TagNumber(5)
  set memberCount($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMemberCount() => $_has(4);
  @$pb.TagNumber(5)
  void clearMemberCount() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get muted => $_getBF(5);
  @$pb.TagNumber(6)
  set muted($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMuted() => $_has(5);
  @$pb.TagNumber(6)
  void clearMuted() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get requestId => $_getSZ(6);
  @$pb.TagNumber(7)
  set requestId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRequestId() => $_has(6);
  @$pb.TagNumber(7)
  void clearRequestId() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get fingerprint => $_getSZ(7);
  @$pb.TagNumber(8)
  set fingerprint($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasFingerprint() => $_has(7);
  @$pb.TagNumber(8)
  void clearFingerprint() => $_clearField(8);
}

class ModelMember extends $pb.GeneratedMessage {
  factory ModelMember({
    $core.String? key,
    $core.String? groupId,
    $fixnum.Int64? userId,
    $fixnum.Int64? role,
    $core.bool? muted,
  }) {
    final result = ModelMember._();
    if (key != null) result.key = key;
    if (groupId != null) result.groupId = groupId;
    if (userId != null) result.userId = userId;
    if (role != null) result.role = role;
    if (muted != null) result.muted = muted;
    return result;
  }

  ModelMember._();

  factory ModelMember.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelMember()..mergeFromBuffer(data, registry);
  factory ModelMember.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelMember()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelMember',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: ModelMember.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'userId')
    ..aInt64(4, _omitFieldNames ? '' : 'role')
    ..aOB(5, _omitFieldNames ? '' : 'muted')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelMember clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelMember copyWith(void Function(ModelMember) updates) =>
      super.copyWith((message) => updates(message as ModelMember))
          as ModelMember;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelMember() / ModelMember.new instead')
  static ModelMember create() => ModelMember._();
  static $pb.GeneratedMessage $_createMessage() => ModelMember._();
  @$core.override
  ModelMember createEmptyInstance() => ModelMember._();
  @$core.pragma('dart2js:noInline')
  static ModelMember getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelMember>(
          ModelMember.$_createMessage);
  static ModelMember? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get userId => $_getI64(2);
  @$pb.TagNumber(3)
  set userId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get role => $_getI64(3);
  @$pb.TagNumber(4)
  set role($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRole() => $_has(3);
  @$pb.TagNumber(4)
  void clearRole() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get muted => $_getBF(4);
  @$pb.TagNumber(5)
  set muted($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMuted() => $_has(4);
  @$pb.TagNumber(5)
  void clearMuted() => $_clearField(5);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
