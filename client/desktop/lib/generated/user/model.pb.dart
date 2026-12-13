// This is a generated file - do not edit.
//
// Generated from user/model.proto.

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

/// ModelUser 映射账号、凭证和资料列。password_hash 不属于对外 Profile。
class ModelUser extends $pb.GeneratedMessage {
  factory ModelUser({
    $fixnum.Int64? id,
    $core.String? account,
    $core.String? passwordHash,
    $core.String? name,
    $core.String? avatarUrl,
    $core.String? gender,
    $core.String? signature,
    $core.String? mood,
    $fixnum.Int64? createdAt,
    $fixnum.Int64? updatedAt,
  }) {
    final result = ModelUser._();
    if (id != null) result.id = id;
    if (account != null) result.account = account;
    if (passwordHash != null) result.passwordHash = passwordHash;
    if (name != null) result.name = name;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (gender != null) result.gender = gender;
    if (signature != null) result.signature = signature;
    if (mood != null) result.mood = mood;
    if (createdAt != null) result.createdAt = createdAt;
    if (updatedAt != null) result.updatedAt = updatedAt;
    return result;
  }

  ModelUser._();

  factory ModelUser.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelUser()..mergeFromBuffer(data, registry);
  factory ModelUser.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelUser()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelUser',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelUser.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'account')
    ..aOS(3, _omitFieldNames ? '' : 'passwordHash')
    ..aOS(4, _omitFieldNames ? '' : 'name')
    ..aOS(5, _omitFieldNames ? '' : 'avatarUrl')
    ..aOS(6, _omitFieldNames ? '' : 'gender')
    ..aOS(7, _omitFieldNames ? '' : 'signature')
    ..aOS(8, _omitFieldNames ? '' : 'mood')
    ..aInt64(9, _omitFieldNames ? '' : 'createdAt')
    ..aInt64(10, _omitFieldNames ? '' : 'updatedAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelUser clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelUser copyWith(void Function(ModelUser) updates) =>
      super.copyWith((message) => updates(message as ModelUser)) as ModelUser;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelUser() / ModelUser.new instead')
  static ModelUser create() => ModelUser._();
  static $pb.GeneratedMessage $_createMessage() => ModelUser._();
  @$core.override
  ModelUser createEmptyInstance() => ModelUser._();
  @$core.pragma('dart2js:noInline')
  static ModelUser getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelUser>(ModelUser.$_createMessage);
  static ModelUser? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get account => $_getSZ(1);
  @$pb.TagNumber(2)
  set account($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAccount() => $_has(1);
  @$pb.TagNumber(2)
  void clearAccount() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get passwordHash => $_getSZ(2);
  @$pb.TagNumber(3)
  set passwordHash($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPasswordHash() => $_has(2);
  @$pb.TagNumber(3)
  void clearPasswordHash() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get name => $_getSZ(3);
  @$pb.TagNumber(4)
  set name($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasName() => $_has(3);
  @$pb.TagNumber(4)
  void clearName() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get avatarUrl => $_getSZ(4);
  @$pb.TagNumber(5)
  set avatarUrl($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAvatarUrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearAvatarUrl() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get gender => $_getSZ(5);
  @$pb.TagNumber(6)
  set gender($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasGender() => $_has(5);
  @$pb.TagNumber(6)
  void clearGender() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get signature => $_getSZ(6);
  @$pb.TagNumber(7)
  set signature($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasSignature() => $_has(6);
  @$pb.TagNumber(7)
  void clearSignature() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get mood => $_getSZ(7);
  @$pb.TagNumber(8)
  set mood($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasMood() => $_has(7);
  @$pb.TagNumber(8)
  void clearMood() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get createdAt => $_getI64(8);
  @$pb.TagNumber(9)
  set createdAt($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasCreatedAt() => $_has(8);
  @$pb.TagNumber(9)
  void clearCreatedAt() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get updatedAt => $_getI64(9);
  @$pb.TagNumber(10)
  set updatedAt($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasUpdatedAt() => $_has(9);
  @$pb.TagNumber(10)
  void clearUpdatedAt() => $_clearField(10);
}

/// ModelSession 把登录会话持久化在 database 服务中；token_hash 是会话令牌的
/// SHA-256 十六进制摘要，数据库泄露时不会直接暴露可用令牌。
class ModelSession extends $pb.GeneratedMessage {
  factory ModelSession({
    $core.String? tokenHash,
    $fixnum.Int64? userId,
    $fixnum.Int64? createdAt,
    $fixnum.Int64? expiresAt,
  }) {
    final result = ModelSession._();
    if (tokenHash != null) result.tokenHash = tokenHash;
    if (userId != null) result.userId = userId;
    if (createdAt != null) result.createdAt = createdAt;
    if (expiresAt != null) result.expiresAt = expiresAt;
    return result;
  }

  ModelSession._();

  factory ModelSession.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelSession()..mergeFromBuffer(data, registry);
  factory ModelSession.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelSession()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelSession',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelSession.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'tokenHash')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aInt64(3, _omitFieldNames ? '' : 'createdAt')
    ..aInt64(4, _omitFieldNames ? '' : 'expiresAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelSession clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelSession copyWith(void Function(ModelSession) updates) =>
      super.copyWith((message) => updates(message as ModelSession))
          as ModelSession;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelSession() / ModelSession.new instead')
  static ModelSession create() => ModelSession._();
  static $pb.GeneratedMessage $_createMessage() => ModelSession._();
  @$core.override
  ModelSession createEmptyInstance() => ModelSession._();
  @$core.pragma('dart2js:noInline')
  static ModelSession getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelSession>(
          ModelSession.$_createMessage);
  static ModelSession? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tokenHash => $_getSZ(0);
  @$pb.TagNumber(1)
  set tokenHash($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTokenHash() => $_has(0);
  @$pb.TagNumber(1)
  void clearTokenHash() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get createdAt => $_getI64(2);
  @$pb.TagNumber(3)
  set createdAt($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCreatedAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearCreatedAt() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get expiresAt => $_getI64(3);
  @$pb.TagNumber(4)
  set expiresAt($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasExpiresAt() => $_has(3);
  @$pb.TagNumber(4)
  void clearExpiresAt() => $_clearField(4);
}

/// ModelInvitationCode records the creation and terminal state of an invitation.
class ModelInvitationCode extends $pb.GeneratedMessage {
  factory ModelInvitationCode({
    $core.String? code,
    $fixnum.Int64? createdAt,
    $fixnum.Int64? createdByAdminId,
    $core.bool? disabled,
    $fixnum.Int64? usedByUserId,
    $fixnum.Int64? usedAt,
    $fixnum.Int64? disabledAt,
  }) {
    final result = ModelInvitationCode._();
    if (code != null) result.code = code;
    if (createdAt != null) result.createdAt = createdAt;
    if (createdByAdminId != null) result.createdByAdminId = createdByAdminId;
    if (disabled != null) result.disabled = disabled;
    if (usedByUserId != null) result.usedByUserId = usedByUserId;
    if (usedAt != null) result.usedAt = usedAt;
    if (disabledAt != null) result.disabledAt = disabledAt;
    return result;
  }

  ModelInvitationCode._();

  factory ModelInvitationCode.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInvitationCode()..mergeFromBuffer(data, registry);
  factory ModelInvitationCode.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInvitationCode()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelInvitationCode',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelInvitationCode.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'code')
    ..aInt64(2, _omitFieldNames ? '' : 'createdAt')
    ..aInt64(3, _omitFieldNames ? '' : 'createdByAdminId')
    ..aOB(4, _omitFieldNames ? '' : 'disabled')
    ..aInt64(5, _omitFieldNames ? '' : 'usedByUserId')
    ..aInt64(6, _omitFieldNames ? '' : 'usedAt')
    ..aInt64(7, _omitFieldNames ? '' : 'disabledAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInvitationCode clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInvitationCode copyWith(void Function(ModelInvitationCode) updates) =>
      super.copyWith((message) => updates(message as ModelInvitationCode))
          as ModelInvitationCode;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ModelInvitationCode() / ModelInvitationCode.new instead')
  static ModelInvitationCode create() => ModelInvitationCode._();
  static $pb.GeneratedMessage $_createMessage() => ModelInvitationCode._();
  @$core.override
  ModelInvitationCode createEmptyInstance() => ModelInvitationCode._();
  @$core.pragma('dart2js:noInline')
  static ModelInvitationCode getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelInvitationCode>(
          ModelInvitationCode.$_createMessage);
  static ModelInvitationCode? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get code => $_getSZ(0);
  @$pb.TagNumber(1)
  set code($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearCode() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get createdAt => $_getI64(1);
  @$pb.TagNumber(2)
  set createdAt($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCreatedAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearCreatedAt() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get createdByAdminId => $_getI64(2);
  @$pb.TagNumber(3)
  set createdByAdminId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCreatedByAdminId() => $_has(2);
  @$pb.TagNumber(3)
  void clearCreatedByAdminId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get disabled => $_getBF(3);
  @$pb.TagNumber(4)
  set disabled($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDisabled() => $_has(3);
  @$pb.TagNumber(4)
  void clearDisabled() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get usedByUserId => $_getI64(4);
  @$pb.TagNumber(5)
  set usedByUserId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasUsedByUserId() => $_has(4);
  @$pb.TagNumber(5)
  void clearUsedByUserId() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get usedAt => $_getI64(5);
  @$pb.TagNumber(6)
  set usedAt($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasUsedAt() => $_has(5);
  @$pb.TagNumber(6)
  void clearUsedAt() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get disabledAt => $_getI64(6);
  @$pb.TagNumber(7)
  set disabledAt($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDisabledAt() => $_has(6);
  @$pb.TagNumber(7)
  void clearDisabledAt() => $_clearField(7);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
