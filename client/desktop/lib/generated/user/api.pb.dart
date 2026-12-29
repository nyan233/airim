// This is a generated file - do not edit.
//
// Generated from user/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../common/error.pb.dart' as $0;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

/// Profile 是对外可见的用户资料。
class Profile extends $pb.GeneratedMessage {
  factory Profile({
    $fixnum.Int64? id,
    $core.String? name,
    $core.String? avatarUrl,
    $core.String? gender,
    $core.String? signature,
    $core.String? mood,
    $fixnum.Int64? createdAt,
    $fixnum.Int64? updatedAt,
    $core.bool? isBot,
    $core.String? avatarFileId,
    ProfileBackground? background,
    $fixnum.Int64? backgroundUpdatedAt,
  }) {
    final result = Profile._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (gender != null) result.gender = gender;
    if (signature != null) result.signature = signature;
    if (mood != null) result.mood = mood;
    if (createdAt != null) result.createdAt = createdAt;
    if (updatedAt != null) result.updatedAt = updatedAt;
    if (isBot != null) result.isBot = isBot;
    if (avatarFileId != null) result.avatarFileId = avatarFileId;
    if (background != null) result.background = background;
    if (backgroundUpdatedAt != null)
      result.backgroundUpdatedAt = backgroundUpdatedAt;
    return result;
  }

  Profile._();

  factory Profile.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Profile()..mergeFromBuffer(data, registry);
  factory Profile.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Profile()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Profile',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: Profile.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'avatarUrl')
    ..aOS(4, _omitFieldNames ? '' : 'gender')
    ..aOS(5, _omitFieldNames ? '' : 'signature')
    ..aOS(6, _omitFieldNames ? '' : 'mood')
    ..aInt64(7, _omitFieldNames ? '' : 'createdAt')
    ..aInt64(8, _omitFieldNames ? '' : 'updatedAt')
    ..aOB(9, _omitFieldNames ? '' : 'isBot')
    ..aOS(10, _omitFieldNames ? '' : 'avatarFileId')
    ..aOM<ProfileBackground>(11, _omitFieldNames ? '' : 'background',
        subBuilder: ProfileBackground.$_createMessage)
    ..aInt64(12, _omitFieldNames ? '' : 'backgroundUpdatedAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Profile clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Profile copyWith(void Function(Profile) updates) =>
      super.copyWith((message) => updates(message as Profile)) as Profile;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Profile() / Profile.new instead')
  static Profile create() => Profile._();
  static $pb.GeneratedMessage $_createMessage() => Profile._();
  @$core.override
  Profile createEmptyInstance() => Profile._();
  @$core.pragma('dart2js:noInline')
  static Profile getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Profile>(Profile.$_createMessage);
  static Profile? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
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
  $core.String get avatarUrl => $_getSZ(2);
  @$pb.TagNumber(3)
  set avatarUrl($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAvatarUrl() => $_has(2);
  @$pb.TagNumber(3)
  void clearAvatarUrl() => $_clearField(3);

  /// gender is one of "", "male", "female", "other".
  @$pb.TagNumber(4)
  $core.String get gender => $_getSZ(3);
  @$pb.TagNumber(4)
  set gender($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGender() => $_has(3);
  @$pb.TagNumber(4)
  void clearGender() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get signature => $_getSZ(4);
  @$pb.TagNumber(5)
  set signature($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSignature() => $_has(4);
  @$pb.TagNumber(5)
  void clearSignature() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get mood => $_getSZ(5);
  @$pb.TagNumber(6)
  set mood($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMood() => $_has(5);
  @$pb.TagNumber(6)
  void clearMood() => $_clearField(6);

  /// Unix time in seconds.
  @$pb.TagNumber(7)
  $fixnum.Int64 get createdAt => $_getI64(6);
  @$pb.TagNumber(7)
  set createdAt($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCreatedAt() => $_has(6);
  @$pb.TagNumber(7)
  void clearCreatedAt() => $_clearField(7);

  /// Unix time in seconds.
  @$pb.TagNumber(8)
  $fixnum.Int64 get updatedAt => $_getI64(7);
  @$pb.TagNumber(8)
  set updatedAt($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasUpdatedAt() => $_has(7);
  @$pb.TagNumber(8)
  void clearUpdatedAt() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get isBot => $_getBF(8);
  @$pb.TagNumber(9)
  set isBot($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasIsBot() => $_has(8);
  @$pb.TagNumber(9)
  void clearIsBot() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get avatarFileId => $_getSZ(9);
  @$pb.TagNumber(10)
  set avatarFileId($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasAvatarFileId() => $_has(9);
  @$pb.TagNumber(10)
  void clearAvatarFileId() => $_clearField(10);

  @$pb.TagNumber(11)
  ProfileBackground get background => $_getN(10);
  @$pb.TagNumber(11)
  set background(ProfileBackground value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasBackground() => $_has(10);
  @$pb.TagNumber(11)
  void clearBackground() => $_clearField(11);
  @$pb.TagNumber(11)
  ProfileBackground ensureBackground() => $_ensure(10);

  /// Microseconds. Distinguishes changes within one updated_at second.
  @$pb.TagNumber(12)
  $fixnum.Int64 get backgroundUpdatedAt => $_getI64(11);
  @$pb.TagNumber(12)
  set backgroundUpdatedAt($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasBackgroundUpdatedAt() => $_has(11);
  @$pb.TagNumber(12)
  void clearBackgroundUpdatedAt() => $_clearField(12);
}

/// Public header. Set palette OR file_id. Only the server supplies preview_url.
class ProfileBackground extends $pb.GeneratedMessage {
  factory ProfileBackground({
    $core.String? palette,
    $core.String? pattern,
    $core.String? fileId,
    $core.String? previewUrl,
  }) {
    final result = ProfileBackground._();
    if (palette != null) result.palette = palette;
    if (pattern != null) result.pattern = pattern;
    if (fileId != null) result.fileId = fileId;
    if (previewUrl != null) result.previewUrl = previewUrl;
    return result;
  }

  ProfileBackground._();

  factory ProfileBackground.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileBackground()..mergeFromBuffer(data, registry);
  factory ProfileBackground.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileBackground()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProfileBackground',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ProfileBackground.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'palette')
    ..aOS(2, _omitFieldNames ? '' : 'pattern')
    ..aOS(3, _omitFieldNames ? '' : 'fileId')
    ..aOS(4, _omitFieldNames ? '' : 'previewUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileBackground clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileBackground copyWith(void Function(ProfileBackground) updates) =>
      super.copyWith((message) => updates(message as ProfileBackground))
          as ProfileBackground;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProfileBackground() / ProfileBackground.new instead')
  static ProfileBackground create() => ProfileBackground._();
  static $pb.GeneratedMessage $_createMessage() => ProfileBackground._();
  @$core.override
  ProfileBackground createEmptyInstance() => ProfileBackground._();
  @$core.pragma('dart2js:noInline')
  static ProfileBackground getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProfileBackground>(
          ProfileBackground.$_createMessage);
  static ProfileBackground? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get palette => $_getSZ(0);
  @$pb.TagNumber(1)
  set palette($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPalette() => $_has(0);
  @$pb.TagNumber(1)
  void clearPalette() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get pattern => $_getSZ(1);
  @$pb.TagNumber(2)
  set pattern($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPattern() => $_has(1);
  @$pb.TagNumber(2)
  void clearPattern() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get fileId => $_getSZ(2);
  @$pb.TagNumber(3)
  set fileId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasFileId() => $_has(2);
  @$pb.TagNumber(3)
  void clearFileId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get previewUrl => $_getSZ(3);
  @$pb.TagNumber(4)
  set previewUrl($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPreviewUrl() => $_has(3);
  @$pb.TagNumber(4)
  void clearPreviewUrl() => $_clearField(4);
}

class RegisterRequest extends $pb.GeneratedMessage {
  factory RegisterRequest({
    $core.String? account,
    $core.String? password,
    $core.String? name,
    $core.String? deviceInstanceId,
    $core.String? invitationCode,
  }) {
    final result = RegisterRequest._();
    if (account != null) result.account = account;
    if (password != null) result.password = password;
    if (name != null) result.name = name;
    if (deviceInstanceId != null) result.deviceInstanceId = deviceInstanceId;
    if (invitationCode != null) result.invitationCode = invitationCode;
    return result;
  }

  RegisterRequest._();

  factory RegisterRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterRequest()..mergeFromBuffer(data, registry);
  factory RegisterRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegisterRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: RegisterRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'account')
    ..aOS(2, _omitFieldNames ? '' : 'password')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'deviceInstanceId')
    ..aOS(5, _omitFieldNames ? '' : 'invitationCode')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterRequest copyWith(void Function(RegisterRequest) updates) =>
      super.copyWith((message) => updates(message as RegisterRequest))
          as RegisterRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RegisterRequest() / RegisterRequest.new instead')
  static RegisterRequest create() => RegisterRequest._();
  static $pb.GeneratedMessage $_createMessage() => RegisterRequest._();
  @$core.override
  RegisterRequest createEmptyInstance() => RegisterRequest._();
  @$core.pragma('dart2js:noInline')
  static RegisterRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RegisterRequest>(
          RegisterRequest.$_createMessage);
  static RegisterRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get account => $_getSZ(0);
  @$pb.TagNumber(1)
  set account($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAccount() => $_has(0);
  @$pb.TagNumber(1)
  void clearAccount() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get password => $_getSZ(1);
  @$pb.TagNumber(2)
  set password($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPassword() => $_has(1);
  @$pb.TagNumber(2)
  void clearPassword() => $_clearField(2);

  /// name is optional; an empty value defaults to account.
  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get deviceInstanceId => $_getSZ(3);
  @$pb.TagNumber(4)
  set deviceInstanceId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDeviceInstanceId() => $_has(3);
  @$pb.TagNumber(4)
  void clearDeviceInstanceId() => $_clearField(4);

  /// Required single-use invitation containing 16 hexadecimal characters.
  @$pb.TagNumber(5)
  $core.String get invitationCode => $_getSZ(4);
  @$pb.TagNumber(5)
  set invitationCode($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasInvitationCode() => $_has(4);
  @$pb.TagNumber(5)
  void clearInvitationCode() => $_clearField(5);
}

class LoginRequest extends $pb.GeneratedMessage {
  factory LoginRequest({
    $core.String? account,
    $core.String? password,
    $core.String? deviceInstanceId,
  }) {
    final result = LoginRequest._();
    if (account != null) result.account = account;
    if (password != null) result.password = password;
    if (deviceInstanceId != null) result.deviceInstanceId = deviceInstanceId;
    return result;
  }

  LoginRequest._();

  factory LoginRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoginRequest()..mergeFromBuffer(data, registry);
  factory LoginRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoginRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LoginRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: LoginRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'account')
    ..aOS(2, _omitFieldNames ? '' : 'password')
    ..aOS(3, _omitFieldNames ? '' : 'deviceInstanceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoginRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoginRequest copyWith(void Function(LoginRequest) updates) =>
      super.copyWith((message) => updates(message as LoginRequest))
          as LoginRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LoginRequest() / LoginRequest.new instead')
  static LoginRequest create() => LoginRequest._();
  static $pb.GeneratedMessage $_createMessage() => LoginRequest._();
  @$core.override
  LoginRequest createEmptyInstance() => LoginRequest._();
  @$core.pragma('dart2js:noInline')
  static LoginRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LoginRequest>(
          LoginRequest.$_createMessage);
  static LoginRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get account => $_getSZ(0);
  @$pb.TagNumber(1)
  set account($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAccount() => $_has(0);
  @$pb.TagNumber(1)
  void clearAccount() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get password => $_getSZ(1);
  @$pb.TagNumber(2)
  set password($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPassword() => $_has(1);
  @$pb.TagNumber(2)
  void clearPassword() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get deviceInstanceId => $_getSZ(2);
  @$pb.TagNumber(3)
  set deviceInstanceId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDeviceInstanceId() => $_has(2);
  @$pb.TagNumber(3)
  void clearDeviceInstanceId() => $_clearField(3);
}

/// AuthResponse 是注册和登录的共同结果。
class AuthResponse extends $pb.GeneratedMessage {
  factory AuthResponse({
    $core.String? sessionToken,
    $fixnum.Int64? expiresAt,
    Profile? profile,
    $0.Status? status,
    $core.String? deviceId,
    $core.String? deviceKey,
    $core.String? mqttTopic,
    $core.String? mqttUrl,
    $core.String? contactIssuer,
  }) {
    final result = AuthResponse._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (expiresAt != null) result.expiresAt = expiresAt;
    if (profile != null) result.profile = profile;
    if (status != null) result.status = status;
    if (deviceId != null) result.deviceId = deviceId;
    if (deviceKey != null) result.deviceKey = deviceKey;
    if (mqttTopic != null) result.mqttTopic = mqttTopic;
    if (mqttUrl != null) result.mqttUrl = mqttUrl;
    if (contactIssuer != null) result.contactIssuer = contactIssuer;
    return result;
  }

  AuthResponse._();

  factory AuthResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AuthResponse()..mergeFromBuffer(data, registry);
  factory AuthResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AuthResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AuthResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'expiresAt')
    ..aOM<Profile>(3, _omitFieldNames ? '' : 'profile',
        subBuilder: Profile.$_createMessage)
    ..aOM<$0.Status>(4, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(5, _omitFieldNames ? '' : 'deviceId')
    ..aOS(6, _omitFieldNames ? '' : 'deviceKey')
    ..aOS(7, _omitFieldNames ? '' : 'mqttTopic')
    ..aOS(8, _omitFieldNames ? '' : 'mqttUrl')
    ..aOS(9, _omitFieldNames ? '' : 'contactIssuer')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthResponse copyWith(void Function(AuthResponse) updates) =>
      super.copyWith((message) => updates(message as AuthResponse))
          as AuthResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AuthResponse() / AuthResponse.new instead')
  static AuthResponse create() => AuthResponse._();
  static $pb.GeneratedMessage $_createMessage() => AuthResponse._();
  @$core.override
  AuthResponse createEmptyInstance() => AuthResponse._();
  @$core.pragma('dart2js:noInline')
  static AuthResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AuthResponse>(
          AuthResponse.$_createMessage);
  static AuthResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  /// Unix time in seconds.
  @$pb.TagNumber(2)
  $fixnum.Int64 get expiresAt => $_getI64(1);
  @$pb.TagNumber(2)
  set expiresAt($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpiresAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpiresAt() => $_clearField(2);

  @$pb.TagNumber(3)
  Profile get profile => $_getN(2);
  @$pb.TagNumber(3)
  set profile(Profile value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasProfile() => $_has(2);
  @$pb.TagNumber(3)
  void clearProfile() => $_clearField(3);
  @$pb.TagNumber(3)
  Profile ensureProfile() => $_ensure(2);

  @$pb.TagNumber(4)
  $0.Status get status => $_getN(3);
  @$pb.TagNumber(4)
  set status($0.Status value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasStatus() => $_has(3);
  @$pb.TagNumber(4)
  void clearStatus() => $_clearField(4);
  @$pb.TagNumber(4)
  $0.Status ensureStatus() => $_ensure(3);

  @$pb.TagNumber(5)
  $core.String get deviceId => $_getSZ(4);
  @$pb.TagNumber(5)
  set deviceId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDeviceId() => $_has(4);
  @$pb.TagNumber(5)
  void clearDeviceId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get deviceKey => $_getSZ(5);
  @$pb.TagNumber(6)
  set deviceKey($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDeviceKey() => $_has(5);
  @$pb.TagNumber(6)
  void clearDeviceKey() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get mqttTopic => $_getSZ(6);
  @$pb.TagNumber(7)
  set mqttTopic($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMqttTopic() => $_has(6);
  @$pb.TagNumber(7)
  void clearMqttTopic() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get mqttUrl => $_getSZ(7);
  @$pb.TagNumber(8)
  set mqttUrl($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasMqttUrl() => $_has(7);
  @$pb.TagNumber(8)
  void clearMqttUrl() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get contactIssuer => $_getSZ(8);
  @$pb.TagNumber(9)
  set contactIssuer($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasContactIssuer() => $_has(8);
  @$pb.TagNumber(9)
  void clearContactIssuer() => $_clearField(9);
}

class LogoutRequest extends $pb.GeneratedMessage {
  factory LogoutRequest({
    $core.String? sessionToken,
  }) {
    final result = LogoutRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  LogoutRequest._();

  factory LogoutRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LogoutRequest()..mergeFromBuffer(data, registry);
  factory LogoutRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LogoutRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LogoutRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: LogoutRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogoutRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogoutRequest copyWith(void Function(LogoutRequest) updates) =>
      super.copyWith((message) => updates(message as LogoutRequest))
          as LogoutRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LogoutRequest() / LogoutRequest.new instead')
  static LogoutRequest create() => LogoutRequest._();
  static $pb.GeneratedMessage $_createMessage() => LogoutRequest._();
  @$core.override
  LogoutRequest createEmptyInstance() => LogoutRequest._();
  @$core.pragma('dart2js:noInline')
  static LogoutRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LogoutRequest>(
          LogoutRequest.$_createMessage);
  static LogoutRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

class LogoutResponse extends $pb.GeneratedMessage {
  factory LogoutResponse({
    $0.Status? status,
  }) {
    final result = LogoutResponse._();
    if (status != null) result.status = status;
    return result;
  }

  LogoutResponse._();

  factory LogoutResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LogoutResponse()..mergeFromBuffer(data, registry);
  factory LogoutResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LogoutResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LogoutResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: LogoutResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogoutResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogoutResponse copyWith(void Function(LogoutResponse) updates) =>
      super.copyWith((message) => updates(message as LogoutResponse))
          as LogoutResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LogoutResponse() / LogoutResponse.new instead')
  static LogoutResponse create() => LogoutResponse._();
  static $pb.GeneratedMessage $_createMessage() => LogoutResponse._();
  @$core.override
  LogoutResponse createEmptyInstance() => LogoutResponse._();
  @$core.pragma('dart2js:noInline')
  static LogoutResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LogoutResponse>(
          LogoutResponse.$_createMessage);
  static LogoutResponse? _defaultInstance;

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
}

class GetProfileRequest extends $pb.GeneratedMessage {
  factory GetProfileRequest({
    $fixnum.Int64? userId,
  }) {
    final result = GetProfileRequest._();
    if (userId != null) result.userId = userId;
    return result;
  }

  GetProfileRequest._();

  factory GetProfileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetProfileRequest()..mergeFromBuffer(data, registry);
  factory GetProfileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetProfileRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetProfileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: GetProfileRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetProfileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetProfileRequest copyWith(void Function(GetProfileRequest) updates) =>
      super.copyWith((message) => updates(message as GetProfileRequest))
          as GetProfileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetProfileRequest() / GetProfileRequest.new instead')
  static GetProfileRequest create() => GetProfileRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetProfileRequest._();
  @$core.override
  GetProfileRequest createEmptyInstance() => GetProfileRequest._();
  @$core.pragma('dart2js:noInline')
  static GetProfileRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetProfileRequest>(
          GetProfileRequest.$_createMessage);
  static GetProfileRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);
}

class ProfileResponse extends $pb.GeneratedMessage {
  factory ProfileResponse({
    Profile? profile,
    $0.Status? status,
  }) {
    final result = ProfileResponse._();
    if (profile != null) result.profile = profile;
    if (status != null) result.status = status;
    return result;
  }

  ProfileResponse._();

  factory ProfileResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileResponse()..mergeFromBuffer(data, registry);
  factory ProfileResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProfileResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ProfileResponse.$_createMessage)
    ..aOM<Profile>(1, _omitFieldNames ? '' : 'profile',
        subBuilder: Profile.$_createMessage)
    ..aOM<$0.Status>(2, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileResponse copyWith(void Function(ProfileResponse) updates) =>
      super.copyWith((message) => updates(message as ProfileResponse))
          as ProfileResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProfileResponse() / ProfileResponse.new instead')
  static ProfileResponse create() => ProfileResponse._();
  static $pb.GeneratedMessage $_createMessage() => ProfileResponse._();
  @$core.override
  ProfileResponse createEmptyInstance() => ProfileResponse._();
  @$core.pragma('dart2js:noInline')
  static ProfileResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProfileResponse>(
          ProfileResponse.$_createMessage);
  static ProfileResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Profile get profile => $_getN(0);
  @$pb.TagNumber(1)
  set profile(Profile value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasProfile() => $_has(0);
  @$pb.TagNumber(1)
  void clearProfile() => $_clearField(1);
  @$pb.TagNumber(1)
  Profile ensureProfile() => $_ensure(0);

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

class GetMyProfileRequest extends $pb.GeneratedMessage {
  factory GetMyProfileRequest({
    $core.String? sessionToken,
  }) {
    final result = GetMyProfileRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  GetMyProfileRequest._();

  factory GetMyProfileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetMyProfileRequest()..mergeFromBuffer(data, registry);
  factory GetMyProfileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetMyProfileRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetMyProfileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: GetMyProfileRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetMyProfileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetMyProfileRequest copyWith(void Function(GetMyProfileRequest) updates) =>
      super.copyWith((message) => updates(message as GetMyProfileRequest))
          as GetMyProfileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use GetMyProfileRequest() / GetMyProfileRequest.new instead')
  static GetMyProfileRequest create() => GetMyProfileRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetMyProfileRequest._();
  @$core.override
  GetMyProfileRequest createEmptyInstance() => GetMyProfileRequest._();
  @$core.pragma('dart2js:noInline')
  static GetMyProfileRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetMyProfileRequest>(
          GetMyProfileRequest.$_createMessage);
  static GetMyProfileRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

class MyProfileResponse extends $pb.GeneratedMessage {
  factory MyProfileResponse({
    $core.String? account,
    Profile? profile,
    $0.Status? status,
  }) {
    final result = MyProfileResponse._();
    if (account != null) result.account = account;
    if (profile != null) result.profile = profile;
    if (status != null) result.status = status;
    return result;
  }

  MyProfileResponse._();

  factory MyProfileResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MyProfileResponse()..mergeFromBuffer(data, registry);
  factory MyProfileResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MyProfileResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MyProfileResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: MyProfileResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'account')
    ..aOM<Profile>(2, _omitFieldNames ? '' : 'profile',
        subBuilder: Profile.$_createMessage)
    ..aOM<$0.Status>(3, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MyProfileResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MyProfileResponse copyWith(void Function(MyProfileResponse) updates) =>
      super.copyWith((message) => updates(message as MyProfileResponse))
          as MyProfileResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MyProfileResponse() / MyProfileResponse.new instead')
  static MyProfileResponse create() => MyProfileResponse._();
  static $pb.GeneratedMessage $_createMessage() => MyProfileResponse._();
  @$core.override
  MyProfileResponse createEmptyInstance() => MyProfileResponse._();
  @$core.pragma('dart2js:noInline')
  static MyProfileResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MyProfileResponse>(
          MyProfileResponse.$_createMessage);
  static MyProfileResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get account => $_getSZ(0);
  @$pb.TagNumber(1)
  set account($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAccount() => $_has(0);
  @$pb.TagNumber(1)
  void clearAccount() => $_clearField(1);

  @$pb.TagNumber(2)
  Profile get profile => $_getN(1);
  @$pb.TagNumber(2)
  set profile(Profile value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasProfile() => $_has(1);
  @$pb.TagNumber(2)
  void clearProfile() => $_clearField(2);
  @$pb.TagNumber(2)
  Profile ensureProfile() => $_ensure(1);

  @$pb.TagNumber(3)
  $0.Status get status => $_getN(2);
  @$pb.TagNumber(3)
  set status($0.Status value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);
  @$pb.TagNumber(3)
  $0.Status ensureStatus() => $_ensure(2);
}

class UpdateProfileRequest extends $pb.GeneratedMessage {
  factory UpdateProfileRequest({
    $core.String? sessionToken,
    $core.String? name,
    $core.String? gender,
    $core.String? signature,
    $core.String? mood,
    ProfileBackground? background,
  }) {
    final result = UpdateProfileRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (name != null) result.name = name;
    if (gender != null) result.gender = gender;
    if (signature != null) result.signature = signature;
    if (mood != null) result.mood = mood;
    if (background != null) result.background = background;
    return result;
  }

  UpdateProfileRequest._();

  factory UpdateProfileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateProfileRequest()..mergeFromBuffer(data, registry);
  factory UpdateProfileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateProfileRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateProfileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: UpdateProfileRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'gender')
    ..aOS(4, _omitFieldNames ? '' : 'signature')
    ..aOS(5, _omitFieldNames ? '' : 'mood')
    ..aOM<ProfileBackground>(6, _omitFieldNames ? '' : 'background',
        subBuilder: ProfileBackground.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateProfileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateProfileRequest copyWith(void Function(UpdateProfileRequest) updates) =>
      super.copyWith((message) => updates(message as UpdateProfileRequest))
          as UpdateProfileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateProfileRequest() / UpdateProfileRequest.new instead')
  static UpdateProfileRequest create() => UpdateProfileRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpdateProfileRequest._();
  @$core.override
  UpdateProfileRequest createEmptyInstance() => UpdateProfileRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateProfileRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateProfileRequest>(
          UpdateProfileRequest.$_createMessage);
  static UpdateProfileRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  /// Unset fields keep their current values.
  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  /// Expected values: "male", "female", "other" or "" to clear.
  @$pb.TagNumber(3)
  $core.String get gender => $_getSZ(2);
  @$pb.TagNumber(3)
  set gender($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGender() => $_has(2);
  @$pb.TagNumber(3)
  void clearGender() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get signature => $_getSZ(3);
  @$pb.TagNumber(4)
  set signature($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSignature() => $_has(3);
  @$pb.TagNumber(4)
  void clearSignature() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get mood => $_getSZ(4);
  @$pb.TagNumber(5)
  set mood($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMood() => $_has(4);
  @$pb.TagNumber(5)
  void clearMood() => $_clearField(5);

  /// Omission preserves the current header. palette="default" clears it.
  @$pb.TagNumber(6)
  ProfileBackground get background => $_getN(5);
  @$pb.TagNumber(6)
  set background(ProfileBackground value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasBackground() => $_has(5);
  @$pb.TagNumber(6)
  void clearBackground() => $_clearField(6);
  @$pb.TagNumber(6)
  ProfileBackground ensureBackground() => $_ensure(5);
}

class ApplyAvatarUploadRequest extends $pb.GeneratedMessage {
  factory ApplyAvatarUploadRequest({
    $core.String? sessionToken,
    $fixnum.Int64? size,
    $core.String? mediaType,
    $core.String? requestId,
  }) {
    final result = ApplyAvatarUploadRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (size != null) result.size = size;
    if (mediaType != null) result.mediaType = mediaType;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  ApplyAvatarUploadRequest._();

  factory ApplyAvatarUploadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApplyAvatarUploadRequest()..mergeFromBuffer(data, registry);
  factory ApplyAvatarUploadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApplyAvatarUploadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ApplyAvatarUploadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ApplyAvatarUploadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'size')
    ..aOS(3, _omitFieldNames ? '' : 'mediaType')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApplyAvatarUploadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApplyAvatarUploadRequest copyWith(
          void Function(ApplyAvatarUploadRequest) updates) =>
      super.copyWith((message) => updates(message as ApplyAvatarUploadRequest))
          as ApplyAvatarUploadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ApplyAvatarUploadRequest() / ApplyAvatarUploadRequest.new instead')
  static ApplyAvatarUploadRequest create() => ApplyAvatarUploadRequest._();
  static $pb.GeneratedMessage $_createMessage() => ApplyAvatarUploadRequest._();
  @$core.override
  ApplyAvatarUploadRequest createEmptyInstance() =>
      ApplyAvatarUploadRequest._();
  @$core.pragma('dart2js:noInline')
  static ApplyAvatarUploadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ApplyAvatarUploadRequest>(
          ApplyAvatarUploadRequest.$_createMessage);
  static ApplyAvatarUploadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get size => $_getI64(1);
  @$pb.TagNumber(2)
  set size($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSize() => $_has(1);
  @$pb.TagNumber(2)
  void clearSize() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get mediaType => $_getSZ(2);
  @$pb.TagNumber(3)
  set mediaType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMediaType() => $_has(2);
  @$pb.TagNumber(3)
  void clearMediaType() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);
}

class ApplyAvatarUploadResponse extends $pb.GeneratedMessage {
  factory ApplyAvatarUploadResponse({
    $core.String? uploadUrl,
    $fixnum.Int64? expiresAt,
    $0.Status? status,
    $core.String? avatarFileId,
    $core.String? uploadId,
    $core.List<$core.int>? aesKey,
    $core.List<$core.int>? noncePrefix,
    $core.List<$core.int>? contextId,
    $fixnum.Int64? plaintextChunkSize,
    $fixnum.Int64? uploadDeadline,
  }) {
    final result = ApplyAvatarUploadResponse._();
    if (uploadUrl != null) result.uploadUrl = uploadUrl;
    if (expiresAt != null) result.expiresAt = expiresAt;
    if (status != null) result.status = status;
    if (avatarFileId != null) result.avatarFileId = avatarFileId;
    if (uploadId != null) result.uploadId = uploadId;
    if (aesKey != null) result.aesKey = aesKey;
    if (noncePrefix != null) result.noncePrefix = noncePrefix;
    if (contextId != null) result.contextId = contextId;
    if (plaintextChunkSize != null)
      result.plaintextChunkSize = plaintextChunkSize;
    if (uploadDeadline != null) result.uploadDeadline = uploadDeadline;
    return result;
  }

  ApplyAvatarUploadResponse._();

  factory ApplyAvatarUploadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApplyAvatarUploadResponse()..mergeFromBuffer(data, registry);
  factory ApplyAvatarUploadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApplyAvatarUploadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ApplyAvatarUploadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ApplyAvatarUploadResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'uploadUrl')
    ..aInt64(2, _omitFieldNames ? '' : 'expiresAt')
    ..aOM<$0.Status>(3, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(4, _omitFieldNames ? '' : 'avatarFileId')
    ..aOS(5, _omitFieldNames ? '' : 'uploadId')
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'aesKey', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'noncePrefix', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        9, _omitFieldNames ? '' : 'contextId', $pb.PbFieldType.OY)
    ..aInt64(10, _omitFieldNames ? '' : 'plaintextChunkSize')
    ..aInt64(11, _omitFieldNames ? '' : 'uploadDeadline')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApplyAvatarUploadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApplyAvatarUploadResponse copyWith(
          void Function(ApplyAvatarUploadResponse) updates) =>
      super.copyWith((message) => updates(message as ApplyAvatarUploadResponse))
          as ApplyAvatarUploadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ApplyAvatarUploadResponse() / ApplyAvatarUploadResponse.new instead')
  static ApplyAvatarUploadResponse create() => ApplyAvatarUploadResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      ApplyAvatarUploadResponse._();
  @$core.override
  ApplyAvatarUploadResponse createEmptyInstance() =>
      ApplyAvatarUploadResponse._();
  @$core.pragma('dart2js:noInline')
  static ApplyAvatarUploadResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ApplyAvatarUploadResponse>(
          ApplyAvatarUploadResponse.$_createMessage);
  static ApplyAvatarUploadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get uploadUrl => $_getSZ(0);
  @$pb.TagNumber(1)
  set uploadUrl($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUploadUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUploadUrl() => $_clearField(1);

  /// Unix time in seconds.
  @$pb.TagNumber(2)
  $fixnum.Int64 get expiresAt => $_getI64(1);
  @$pb.TagNumber(2)
  set expiresAt($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpiresAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpiresAt() => $_clearField(2);

  @$pb.TagNumber(3)
  $0.Status get status => $_getN(2);
  @$pb.TagNumber(3)
  set status($0.Status value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);
  @$pb.TagNumber(3)
  $0.Status ensureStatus() => $_ensure(2);

  @$pb.TagNumber(4)
  $core.String get avatarFileId => $_getSZ(3);
  @$pb.TagNumber(4)
  set avatarFileId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAvatarFileId() => $_has(3);
  @$pb.TagNumber(4)
  void clearAvatarFileId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get uploadId => $_getSZ(4);
  @$pb.TagNumber(5)
  set uploadId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasUploadId() => $_has(4);
  @$pb.TagNumber(5)
  void clearUploadId() => $_clearField(5);

  @$pb.TagNumber(7)
  $core.List<$core.int> get aesKey => $_getN(5);
  @$pb.TagNumber(7)
  set aesKey($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(7)
  $core.bool hasAesKey() => $_has(5);
  @$pb.TagNumber(7)
  void clearAesKey() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get noncePrefix => $_getN(6);
  @$pb.TagNumber(8)
  set noncePrefix($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(8)
  $core.bool hasNoncePrefix() => $_has(6);
  @$pb.TagNumber(8)
  void clearNoncePrefix() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.List<$core.int> get contextId => $_getN(7);
  @$pb.TagNumber(9)
  set contextId($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(9)
  $core.bool hasContextId() => $_has(7);
  @$pb.TagNumber(9)
  void clearContextId() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get plaintextChunkSize => $_getI64(8);
  @$pb.TagNumber(10)
  set plaintextChunkSize($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(10)
  $core.bool hasPlaintextChunkSize() => $_has(8);
  @$pb.TagNumber(10)
  void clearPlaintextChunkSize() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get uploadDeadline => $_getI64(9);
  @$pb.TagNumber(11)
  set uploadDeadline($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(11)
  $core.bool hasUploadDeadline() => $_has(9);
  @$pb.TagNumber(11)
  void clearUploadDeadline() => $_clearField(11);
}

class SetAvatarRequest extends $pb.GeneratedMessage {
  factory SetAvatarRequest({
    $core.String? sessionToken,
    $core.String? avatarUrl,
    $core.String? avatarFileId,
  }) {
    final result = SetAvatarRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (avatarFileId != null) result.avatarFileId = avatarFileId;
    return result;
  }

  SetAvatarRequest._();

  factory SetAvatarRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetAvatarRequest()..mergeFromBuffer(data, registry);
  factory SetAvatarRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetAvatarRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetAvatarRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: SetAvatarRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'avatarUrl')
    ..aOS(3, _omitFieldNames ? '' : 'avatarFileId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetAvatarRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetAvatarRequest copyWith(void Function(SetAvatarRequest) updates) =>
      super.copyWith((message) => updates(message as SetAvatarRequest))
          as SetAvatarRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetAvatarRequest() / SetAvatarRequest.new instead')
  static SetAvatarRequest create() => SetAvatarRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetAvatarRequest._();
  @$core.override
  SetAvatarRequest createEmptyInstance() => SetAvatarRequest._();
  @$core.pragma('dart2js:noInline')
  static SetAvatarRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetAvatarRequest>(
          SetAvatarRequest.$_createMessage);
  static SetAvatarRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  /// Read-only thumbnail URL in Profile.
  @$pb.TagNumber(2)
  $core.String get avatarUrl => $_getSZ(1);
  @$pb.TagNumber(2)
  set avatarUrl($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAvatarUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearAvatarUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get avatarFileId => $_getSZ(2);
  @$pb.TagNumber(3)
  set avatarFileId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAvatarFileId() => $_has(2);
  @$pb.TagNumber(3)
  void clearAvatarFileId() => $_clearField(3);
}

class RefreshSessionRequest extends $pb.GeneratedMessage {
  factory RefreshSessionRequest({
    $core.String? sessionToken,
  }) {
    final result = RefreshSessionRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  RefreshSessionRequest._();

  factory RefreshSessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RefreshSessionRequest()..mergeFromBuffer(data, registry);
  factory RefreshSessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RefreshSessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RefreshSessionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: RefreshSessionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RefreshSessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RefreshSessionRequest copyWith(
          void Function(RefreshSessionRequest) updates) =>
      super.copyWith((message) => updates(message as RefreshSessionRequest))
          as RefreshSessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RefreshSessionRequest() / RefreshSessionRequest.new instead')
  static RefreshSessionRequest create() => RefreshSessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => RefreshSessionRequest._();
  @$core.override
  RefreshSessionRequest createEmptyInstance() => RefreshSessionRequest._();
  @$core.pragma('dart2js:noInline')
  static RefreshSessionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RefreshSessionRequest>(
          RefreshSessionRequest.$_createMessage);
  static RefreshSessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

/// Defaults apply to the caller's direct chats with other people.
class ChatDefaults extends $pb.GeneratedMessage {
  factory ChatDefaults({
    $core.bool? shareReadReceipts,
    $core.bool? e2ee,
  }) {
    final result = ChatDefaults._();
    if (shareReadReceipts != null) result.shareReadReceipts = shareReadReceipts;
    if (e2ee != null) result.e2ee = e2ee;
    return result;
  }

  ChatDefaults._();

  factory ChatDefaults.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatDefaults()..mergeFromBuffer(data, registry);
  factory ChatDefaults.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatDefaults()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChatDefaults',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ChatDefaults.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'shareReadReceipts')
    ..aOB(2, _omitFieldNames ? '' : 'e2ee')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatDefaults clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatDefaults copyWith(void Function(ChatDefaults) updates) =>
      super.copyWith((message) => updates(message as ChatDefaults))
          as ChatDefaults;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChatDefaults() / ChatDefaults.new instead')
  static ChatDefaults create() => ChatDefaults._();
  static $pb.GeneratedMessage $_createMessage() => ChatDefaults._();
  @$core.override
  ChatDefaults createEmptyInstance() => ChatDefaults._();
  @$core.pragma('dart2js:noInline')
  static ChatDefaults getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChatDefaults>(
          ChatDefaults.$_createMessage);
  static ChatDefaults? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get shareReadReceipts => $_getBF(0);
  @$pb.TagNumber(1)
  set shareReadReceipts($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasShareReadReceipts() => $_has(0);
  @$pb.TagNumber(1)
  void clearShareReadReceipts() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get e2ee => $_getBF(1);
  @$pb.TagNumber(2)
  set e2ee($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasE2ee() => $_has(1);
  @$pb.TagNumber(2)
  void clearE2ee() => $_clearField(2);
}

class GetChatDefaultsRequest extends $pb.GeneratedMessage {
  factory GetChatDefaultsRequest({
    $core.String? sessionToken,
  }) {
    final result = GetChatDefaultsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  GetChatDefaultsRequest._();

  factory GetChatDefaultsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetChatDefaultsRequest()..mergeFromBuffer(data, registry);
  factory GetChatDefaultsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetChatDefaultsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetChatDefaultsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: GetChatDefaultsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetChatDefaultsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetChatDefaultsRequest copyWith(
          void Function(GetChatDefaultsRequest) updates) =>
      super.copyWith((message) => updates(message as GetChatDefaultsRequest))
          as GetChatDefaultsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetChatDefaultsRequest() / GetChatDefaultsRequest.new instead')
  static GetChatDefaultsRequest create() => GetChatDefaultsRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetChatDefaultsRequest._();
  @$core.override
  GetChatDefaultsRequest createEmptyInstance() => GetChatDefaultsRequest._();
  @$core.pragma('dart2js:noInline')
  static GetChatDefaultsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetChatDefaultsRequest>(
          GetChatDefaultsRequest.$_createMessage);
  static GetChatDefaultsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

class SetChatDefaultsRequest extends $pb.GeneratedMessage {
  factory SetChatDefaultsRequest({
    $core.String? sessionToken,
    $core.bool? shareReadReceipts,
    $core.bool? e2ee,
  }) {
    final result = SetChatDefaultsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (shareReadReceipts != null) result.shareReadReceipts = shareReadReceipts;
    if (e2ee != null) result.e2ee = e2ee;
    return result;
  }

  SetChatDefaultsRequest._();

  factory SetChatDefaultsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetChatDefaultsRequest()..mergeFromBuffer(data, registry);
  factory SetChatDefaultsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetChatDefaultsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetChatDefaultsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: SetChatDefaultsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOB(2, _omitFieldNames ? '' : 'shareReadReceipts')
    ..aOB(3, _omitFieldNames ? '' : 'e2ee')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetChatDefaultsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetChatDefaultsRequest copyWith(
          void Function(SetChatDefaultsRequest) updates) =>
      super.copyWith((message) => updates(message as SetChatDefaultsRequest))
          as SetChatDefaultsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetChatDefaultsRequest() / SetChatDefaultsRequest.new instead')
  static SetChatDefaultsRequest create() => SetChatDefaultsRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetChatDefaultsRequest._();
  @$core.override
  SetChatDefaultsRequest createEmptyInstance() => SetChatDefaultsRequest._();
  @$core.pragma('dart2js:noInline')
  static SetChatDefaultsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetChatDefaultsRequest>(
          SetChatDefaultsRequest.$_createMessage);
  static SetChatDefaultsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get shareReadReceipts => $_getBF(1);
  @$pb.TagNumber(2)
  set shareReadReceipts($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasShareReadReceipts() => $_has(1);
  @$pb.TagNumber(2)
  void clearShareReadReceipts() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get e2ee => $_getBF(2);
  @$pb.TagNumber(3)
  set e2ee($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasE2ee() => $_has(2);
  @$pb.TagNumber(3)
  void clearE2ee() => $_clearField(3);
}

class ChatDefaultsResponse extends $pb.GeneratedMessage {
  factory ChatDefaultsResponse({
    $0.Status? status,
    ChatDefaults? defaults,
  }) {
    final result = ChatDefaultsResponse._();
    if (status != null) result.status = status;
    if (defaults != null) result.defaults = defaults;
    return result;
  }

  ChatDefaultsResponse._();

  factory ChatDefaultsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatDefaultsResponse()..mergeFromBuffer(data, registry);
  factory ChatDefaultsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatDefaultsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChatDefaultsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ChatDefaultsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<ChatDefaults>(2, _omitFieldNames ? '' : 'defaults',
        subBuilder: ChatDefaults.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatDefaultsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatDefaultsResponse copyWith(void Function(ChatDefaultsResponse) updates) =>
      super.copyWith((message) => updates(message as ChatDefaultsResponse))
          as ChatDefaultsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ChatDefaultsResponse() / ChatDefaultsResponse.new instead')
  static ChatDefaultsResponse create() => ChatDefaultsResponse._();
  static $pb.GeneratedMessage $_createMessage() => ChatDefaultsResponse._();
  @$core.override
  ChatDefaultsResponse createEmptyInstance() => ChatDefaultsResponse._();
  @$core.pragma('dart2js:noInline')
  static ChatDefaultsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ChatDefaultsResponse>(
          ChatDefaultsResponse.$_createMessage);
  static ChatDefaultsResponse? _defaultInstance;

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
  ChatDefaults get defaults => $_getN(1);
  @$pb.TagNumber(2)
  set defaults(ChatDefaults value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasDefaults() => $_has(1);
  @$pb.TagNumber(2)
  void clearDefaults() => $_clearField(2);
  @$pb.TagNumber(2)
  ChatDefaults ensureDefaults() => $_ensure(1);
}

class ConversationPreferences extends $pb.GeneratedMessage {
  factory ConversationPreferences({
    $core.bool? pinned,
    $core.bool? muted,
    $core.bool? hidden,
    $core.bool? blocked,
    $core.bool? shareReadReceipts,
    $core.bool? e2ee,
    $core.bool? shareReadReceiptsOverridden,
    $core.bool? e2eeOverridden,
  }) {
    final result = ConversationPreferences._();
    if (pinned != null) result.pinned = pinned;
    if (muted != null) result.muted = muted;
    if (hidden != null) result.hidden = hidden;
    if (blocked != null) result.blocked = blocked;
    if (shareReadReceipts != null) result.shareReadReceipts = shareReadReceipts;
    if (e2ee != null) result.e2ee = e2ee;
    if (shareReadReceiptsOverridden != null)
      result.shareReadReceiptsOverridden = shareReadReceiptsOverridden;
    if (e2eeOverridden != null) result.e2eeOverridden = e2eeOverridden;
    return result;
  }

  ConversationPreferences._();

  factory ConversationPreferences.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationPreferences()..mergeFromBuffer(data, registry);
  factory ConversationPreferences.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationPreferences()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConversationPreferences',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ConversationPreferences.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'pinned')
    ..aOB(2, _omitFieldNames ? '' : 'muted')
    ..aOB(3, _omitFieldNames ? '' : 'hidden')
    ..aOB(4, _omitFieldNames ? '' : 'blocked')
    ..aOB(5, _omitFieldNames ? '' : 'shareReadReceipts')
    ..aOB(6, _omitFieldNames ? '' : 'e2ee')
    ..aOB(7, _omitFieldNames ? '' : 'shareReadReceiptsOverridden')
    ..aOB(8, _omitFieldNames ? '' : 'e2eeOverridden')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationPreferences clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationPreferences copyWith(
          void Function(ConversationPreferences) updates) =>
      super.copyWith((message) => updates(message as ConversationPreferences))
          as ConversationPreferences;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ConversationPreferences() / ConversationPreferences.new instead')
  static ConversationPreferences create() => ConversationPreferences._();
  static $pb.GeneratedMessage $_createMessage() => ConversationPreferences._();
  @$core.override
  ConversationPreferences createEmptyInstance() => ConversationPreferences._();
  @$core.pragma('dart2js:noInline')
  static ConversationPreferences getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConversationPreferences>(
          ConversationPreferences.$_createMessage);
  static ConversationPreferences? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get pinned => $_getBF(0);
  @$pb.TagNumber(1)
  set pinned($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPinned() => $_has(0);
  @$pb.TagNumber(1)
  void clearPinned() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get muted => $_getBF(1);
  @$pb.TagNumber(2)
  set muted($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMuted() => $_has(1);
  @$pb.TagNumber(2)
  void clearMuted() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get hidden => $_getBF(2);
  @$pb.TagNumber(3)
  set hidden($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHidden() => $_has(2);
  @$pb.TagNumber(3)
  void clearHidden() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get blocked => $_getBF(3);
  @$pb.TagNumber(4)
  set blocked($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBlocked() => $_has(3);
  @$pb.TagNumber(4)
  void clearBlocked() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get shareReadReceipts => $_getBF(4);
  @$pb.TagNumber(5)
  set shareReadReceipts($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasShareReadReceipts() => $_has(4);
  @$pb.TagNumber(5)
  void clearShareReadReceipts() => $_clearField(5);

  /// Effective values above and below include the caller's defaults.
  @$pb.TagNumber(6)
  $core.bool get e2ee => $_getBF(5);
  @$pb.TagNumber(6)
  set e2ee($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasE2ee() => $_has(5);
  @$pb.TagNumber(6)
  void clearE2ee() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get shareReadReceiptsOverridden => $_getBF(6);
  @$pb.TagNumber(7)
  set shareReadReceiptsOverridden($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasShareReadReceiptsOverridden() => $_has(6);
  @$pb.TagNumber(7)
  void clearShareReadReceiptsOverridden() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get e2eeOverridden => $_getBF(7);
  @$pb.TagNumber(8)
  set e2eeOverridden($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasE2eeOverridden() => $_has(7);
  @$pb.TagNumber(8)
  void clearE2eeOverridden() => $_clearField(8);
}

class GetConversationPreferencesRequest extends $pb.GeneratedMessage {
  factory GetConversationPreferencesRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.String? groupId,
  }) {
    final result = GetConversationPreferencesRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  GetConversationPreferencesRequest._();

  factory GetConversationPreferencesRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetConversationPreferencesRequest()..mergeFromBuffer(data, registry);
  factory GetConversationPreferencesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetConversationPreferencesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetConversationPreferencesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: GetConversationPreferencesRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetConversationPreferencesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetConversationPreferencesRequest copyWith(
          void Function(GetConversationPreferencesRequest) updates) =>
      super.copyWith((message) =>
              updates(message as GetConversationPreferencesRequest))
          as GetConversationPreferencesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetConversationPreferencesRequest() / GetConversationPreferencesRequest.new instead')
  static GetConversationPreferencesRequest create() =>
      GetConversationPreferencesRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetConversationPreferencesRequest._();
  @$core.override
  GetConversationPreferencesRequest createEmptyInstance() =>
      GetConversationPreferencesRequest._();
  @$core.pragma('dart2js:noInline')
  static GetConversationPreferencesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetConversationPreferencesRequest>(
          GetConversationPreferencesRequest.$_createMessage);
  static GetConversationPreferencesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get groupId => $_getSZ(2);
  @$pb.TagNumber(3)
  set groupId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGroupId() => $_has(2);
  @$pb.TagNumber(3)
  void clearGroupId() => $_clearField(3);
}

class SetConversationPreferencesRequest extends $pb.GeneratedMessage {
  factory SetConversationPreferencesRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.bool? pinned,
    $core.bool? muted,
    $core.bool? hidden,
    $core.bool? blocked,
    $core.bool? shareReadReceipts,
    $core.String? groupId,
    $core.bool? e2ee,
    $core.bool? inheritShareReadReceipts,
    $core.bool? inheritE2ee,
  }) {
    final result = SetConversationPreferencesRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (pinned != null) result.pinned = pinned;
    if (muted != null) result.muted = muted;
    if (hidden != null) result.hidden = hidden;
    if (blocked != null) result.blocked = blocked;
    if (shareReadReceipts != null) result.shareReadReceipts = shareReadReceipts;
    if (groupId != null) result.groupId = groupId;
    if (e2ee != null) result.e2ee = e2ee;
    if (inheritShareReadReceipts != null)
      result.inheritShareReadReceipts = inheritShareReadReceipts;
    if (inheritE2ee != null) result.inheritE2ee = inheritE2ee;
    return result;
  }

  SetConversationPreferencesRequest._();

  factory SetConversationPreferencesRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetConversationPreferencesRequest()..mergeFromBuffer(data, registry);
  factory SetConversationPreferencesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetConversationPreferencesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetConversationPreferencesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: SetConversationPreferencesRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOB(3, _omitFieldNames ? '' : 'pinned')
    ..aOB(4, _omitFieldNames ? '' : 'muted')
    ..aOB(5, _omitFieldNames ? '' : 'hidden')
    ..aOB(6, _omitFieldNames ? '' : 'blocked')
    ..aOB(7, _omitFieldNames ? '' : 'shareReadReceipts')
    ..aOS(8, _omitFieldNames ? '' : 'groupId')
    ..aOB(9, _omitFieldNames ? '' : 'e2ee')
    ..aOB(10, _omitFieldNames ? '' : 'inheritShareReadReceipts')
    ..aOB(11, _omitFieldNames ? '' : 'inheritE2ee')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetConversationPreferencesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetConversationPreferencesRequest copyWith(
          void Function(SetConversationPreferencesRequest) updates) =>
      super.copyWith((message) =>
              updates(message as SetConversationPreferencesRequest))
          as SetConversationPreferencesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetConversationPreferencesRequest() / SetConversationPreferencesRequest.new instead')
  static SetConversationPreferencesRequest create() =>
      SetConversationPreferencesRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      SetConversationPreferencesRequest._();
  @$core.override
  SetConversationPreferencesRequest createEmptyInstance() =>
      SetConversationPreferencesRequest._();
  @$core.pragma('dart2js:noInline')
  static SetConversationPreferencesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetConversationPreferencesRequest>(
          SetConversationPreferencesRequest.$_createMessage);
  static SetConversationPreferencesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get pinned => $_getBF(2);
  @$pb.TagNumber(3)
  set pinned($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPinned() => $_has(2);
  @$pb.TagNumber(3)
  void clearPinned() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get muted => $_getBF(3);
  @$pb.TagNumber(4)
  set muted($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMuted() => $_has(3);
  @$pb.TagNumber(4)
  void clearMuted() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get hidden => $_getBF(4);
  @$pb.TagNumber(5)
  set hidden($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHidden() => $_has(4);
  @$pb.TagNumber(5)
  void clearHidden() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get blocked => $_getBF(5);
  @$pb.TagNumber(6)
  set blocked($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasBlocked() => $_has(5);
  @$pb.TagNumber(6)
  void clearBlocked() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get shareReadReceipts => $_getBF(6);
  @$pb.TagNumber(7)
  set shareReadReceipts($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasShareReadReceipts() => $_has(6);
  @$pb.TagNumber(7)
  void clearShareReadReceipts() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get groupId => $_getSZ(7);
  @$pb.TagNumber(8)
  set groupId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasGroupId() => $_has(7);
  @$pb.TagNumber(8)
  void clearGroupId() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get e2ee => $_getBF(8);
  @$pb.TagNumber(9)
  set e2ee($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasE2ee() => $_has(8);
  @$pb.TagNumber(9)
  void clearE2ee() => $_clearField(9);

  /// Reset one override even if the account default has changed.
  @$pb.TagNumber(10)
  $core.bool get inheritShareReadReceipts => $_getBF(9);
  @$pb.TagNumber(10)
  set inheritShareReadReceipts($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasInheritShareReadReceipts() => $_has(9);
  @$pb.TagNumber(10)
  void clearInheritShareReadReceipts() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.bool get inheritE2ee => $_getBF(10);
  @$pb.TagNumber(11)
  set inheritE2ee($core.bool value) => $_setBool(10, value);
  @$pb.TagNumber(11)
  $core.bool hasInheritE2ee() => $_has(10);
  @$pb.TagNumber(11)
  void clearInheritE2ee() => $_clearField(11);
}

class PreferencesResponse extends $pb.GeneratedMessage {
  factory PreferencesResponse({
    $0.Status? status,
    ConversationPreferences? preferences,
  }) {
    final result = PreferencesResponse._();
    if (status != null) result.status = status;
    if (preferences != null) result.preferences = preferences;
    return result;
  }

  PreferencesResponse._();

  factory PreferencesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PreferencesResponse()..mergeFromBuffer(data, registry);
  factory PreferencesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PreferencesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PreferencesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: PreferencesResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<ConversationPreferences>(2, _omitFieldNames ? '' : 'preferences',
        subBuilder: ConversationPreferences.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PreferencesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PreferencesResponse copyWith(void Function(PreferencesResponse) updates) =>
      super.copyWith((message) => updates(message as PreferencesResponse))
          as PreferencesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use PreferencesResponse() / PreferencesResponse.new instead')
  static PreferencesResponse create() => PreferencesResponse._();
  static $pb.GeneratedMessage $_createMessage() => PreferencesResponse._();
  @$core.override
  PreferencesResponse createEmptyInstance() => PreferencesResponse._();
  @$core.pragma('dart2js:noInline')
  static PreferencesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PreferencesResponse>(
          PreferencesResponse.$_createMessage);
  static PreferencesResponse? _defaultInstance;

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
  ConversationPreferences get preferences => $_getN(1);
  @$pb.TagNumber(2)
  set preferences(ConversationPreferences value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPreferences() => $_has(1);
  @$pb.TagNumber(2)
  void clearPreferences() => $_clearField(2);
  @$pb.TagNumber(2)
  ConversationPreferences ensurePreferences() => $_ensure(1);
}

class ListBlockedUsersRequest extends $pb.GeneratedMessage {
  factory ListBlockedUsersRequest({
    $core.String? sessionToken,
    $fixnum.Int64? afterPeerId,
    $core.int? limit,
  }) {
    final result = ListBlockedUsersRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (afterPeerId != null) result.afterPeerId = afterPeerId;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListBlockedUsersRequest._();

  factory ListBlockedUsersRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListBlockedUsersRequest()..mergeFromBuffer(data, registry);
  factory ListBlockedUsersRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListBlockedUsersRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListBlockedUsersRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ListBlockedUsersRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'afterPeerId')
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListBlockedUsersRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListBlockedUsersRequest copyWith(
          void Function(ListBlockedUsersRequest) updates) =>
      super.copyWith((message) => updates(message as ListBlockedUsersRequest))
          as ListBlockedUsersRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListBlockedUsersRequest() / ListBlockedUsersRequest.new instead')
  static ListBlockedUsersRequest create() => ListBlockedUsersRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListBlockedUsersRequest._();
  @$core.override
  ListBlockedUsersRequest createEmptyInstance() => ListBlockedUsersRequest._();
  @$core.pragma('dart2js:noInline')
  static ListBlockedUsersRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListBlockedUsersRequest>(
          ListBlockedUsersRequest.$_createMessage);
  static ListBlockedUsersRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get afterPeerId => $_getI64(1);
  @$pb.TagNumber(2)
  set afterPeerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);
}

class BlockedUsersResponse extends $pb.GeneratedMessage {
  factory BlockedUsersResponse({
    $0.Status? status,
    $core.Iterable<$fixnum.Int64>? userIds,
    $fixnum.Int64? nextPeerId,
  }) {
    final result = BlockedUsersResponse._();
    if (status != null) result.status = status;
    if (userIds != null) result.userIds.addAll(userIds);
    if (nextPeerId != null) result.nextPeerId = nextPeerId;
    return result;
  }

  BlockedUsersResponse._();

  factory BlockedUsersResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BlockedUsersResponse()..mergeFromBuffer(data, registry);
  factory BlockedUsersResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BlockedUsersResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BlockedUsersResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: BlockedUsersResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..p<$fixnum.Int64>(2, _omitFieldNames ? '' : 'userIds', $pb.PbFieldType.K6)
    ..aInt64(3, _omitFieldNames ? '' : 'nextPeerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BlockedUsersResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BlockedUsersResponse copyWith(void Function(BlockedUsersResponse) updates) =>
      super.copyWith((message) => updates(message as BlockedUsersResponse))
          as BlockedUsersResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use BlockedUsersResponse() / BlockedUsersResponse.new instead')
  static BlockedUsersResponse create() => BlockedUsersResponse._();
  static $pb.GeneratedMessage $_createMessage() => BlockedUsersResponse._();
  @$core.override
  BlockedUsersResponse createEmptyInstance() => BlockedUsersResponse._();
  @$core.pragma('dart2js:noInline')
  static BlockedUsersResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BlockedUsersResponse>(
          BlockedUsersResponse.$_createMessage);
  static BlockedUsersResponse? _defaultInstance;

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
  $pb.PbList<$fixnum.Int64> get userIds => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextPeerId => $_getI64(2);
  @$pb.TagNumber(3)
  set nextPeerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextPeerId() => $_clearField(3);
}

class SearchProfilesRequest extends $pb.GeneratedMessage {
  factory SearchProfilesRequest({
    $core.String? sessionToken,
    $core.String? name,
    $core.String? cursor,
    $core.int? limit,
  }) {
    final result = SearchProfilesRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (name != null) result.name = name;
    if (cursor != null) result.cursor = cursor;
    if (limit != null) result.limit = limit;
    return result;
  }

  SearchProfilesRequest._();

  factory SearchProfilesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchProfilesRequest()..mergeFromBuffer(data, registry);
  factory SearchProfilesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchProfilesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SearchProfilesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: SearchProfilesRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'cursor')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchProfilesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchProfilesRequest copyWith(
          void Function(SearchProfilesRequest) updates) =>
      super.copyWith((message) => updates(message as SearchProfilesRequest))
          as SearchProfilesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SearchProfilesRequest() / SearchProfilesRequest.new instead')
  static SearchProfilesRequest create() => SearchProfilesRequest._();
  static $pb.GeneratedMessage $_createMessage() => SearchProfilesRequest._();
  @$core.override
  SearchProfilesRequest createEmptyInstance() => SearchProfilesRequest._();
  @$core.pragma('dart2js:noInline')
  static SearchProfilesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SearchProfilesRequest>(
          SearchProfilesRequest.$_createMessage);
  static SearchProfilesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get cursor => $_getSZ(2);
  @$pb.TagNumber(3)
  set cursor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCursor() => $_has(2);
  @$pb.TagNumber(3)
  void clearCursor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);
}

class SearchProfilesResponse extends $pb.GeneratedMessage {
  factory SearchProfilesResponse({
    $0.Status? status,
    $core.Iterable<Profile>? profiles,
    $core.String? nextCursor,
  }) {
    final result = SearchProfilesResponse._();
    if (status != null) result.status = status;
    if (profiles != null) result.profiles.addAll(profiles);
    if (nextCursor != null) result.nextCursor = nextCursor;
    return result;
  }

  SearchProfilesResponse._();

  factory SearchProfilesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchProfilesResponse()..mergeFromBuffer(data, registry);
  factory SearchProfilesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchProfilesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SearchProfilesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: SearchProfilesResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Profile>(2, _omitFieldNames ? '' : 'profiles',
        subBuilder: Profile.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextCursor')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchProfilesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchProfilesResponse copyWith(
          void Function(SearchProfilesResponse) updates) =>
      super.copyWith((message) => updates(message as SearchProfilesResponse))
          as SearchProfilesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SearchProfilesResponse() / SearchProfilesResponse.new instead')
  static SearchProfilesResponse create() => SearchProfilesResponse._();
  static $pb.GeneratedMessage $_createMessage() => SearchProfilesResponse._();
  @$core.override
  SearchProfilesResponse createEmptyInstance() => SearchProfilesResponse._();
  @$core.pragma('dart2js:noInline')
  static SearchProfilesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SearchProfilesResponse>(
          SearchProfilesResponse.$_createMessage);
  static SearchProfilesResponse? _defaultInstance;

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
  $pb.PbList<Profile> get profiles => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextCursor => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextCursor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextCursor() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextCursor() => $_clearField(3);
}

class ContactQRCode extends $pb.GeneratedMessage {
  factory ContactQRCode({
    $core.int? version,
    $core.String? purpose,
    $core.String? issuer,
    $fixnum.Int64? userId,
    $fixnum.Int64? generatedAt,
    $fixnum.Int64? expiresAt,
    $core.List<$core.int>? proof,
  }) {
    final result = ContactQRCode._();
    if (version != null) result.version = version;
    if (purpose != null) result.purpose = purpose;
    if (issuer != null) result.issuer = issuer;
    if (userId != null) result.userId = userId;
    if (generatedAt != null) result.generatedAt = generatedAt;
    if (expiresAt != null) result.expiresAt = expiresAt;
    if (proof != null) result.proof = proof;
    return result;
  }

  ContactQRCode._();

  factory ContactQRCode.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactQRCode()..mergeFromBuffer(data, registry);
  factory ContactQRCode.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactQRCode()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ContactQRCode',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ContactQRCode.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'version', fieldType: $pb.PbFieldType.OU3)
    ..aOS(2, _omitFieldNames ? '' : 'purpose')
    ..aOS(3, _omitFieldNames ? '' : 'issuer')
    ..aInt64(4, _omitFieldNames ? '' : 'userId')
    ..aInt64(5, _omitFieldNames ? '' : 'generatedAt')
    ..aInt64(6, _omitFieldNames ? '' : 'expiresAt')
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'proof', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactQRCode clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactQRCode copyWith(void Function(ContactQRCode) updates) =>
      super.copyWith((message) => updates(message as ContactQRCode))
          as ContactQRCode;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ContactQRCode() / ContactQRCode.new instead')
  static ContactQRCode create() => ContactQRCode._();
  static $pb.GeneratedMessage $_createMessage() => ContactQRCode._();
  @$core.override
  ContactQRCode createEmptyInstance() => ContactQRCode._();
  @$core.pragma('dart2js:noInline')
  static ContactQRCode getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ContactQRCode>(
          ContactQRCode.$_createMessage);
  static ContactQRCode? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get version => $_getIZ(0);
  @$pb.TagNumber(1)
  set version($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasVersion() => $_has(0);
  @$pb.TagNumber(1)
  void clearVersion() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get purpose => $_getSZ(1);
  @$pb.TagNumber(2)
  set purpose($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPurpose() => $_has(1);
  @$pb.TagNumber(2)
  void clearPurpose() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get issuer => $_getSZ(2);
  @$pb.TagNumber(3)
  set issuer($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIssuer() => $_has(2);
  @$pb.TagNumber(3)
  void clearIssuer() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get userId => $_getI64(3);
  @$pb.TagNumber(4)
  set userId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUserId() => $_has(3);
  @$pb.TagNumber(4)
  void clearUserId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get generatedAt => $_getI64(4);
  @$pb.TagNumber(5)
  set generatedAt($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasGeneratedAt() => $_has(4);
  @$pb.TagNumber(5)
  void clearGeneratedAt() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get expiresAt => $_getI64(5);
  @$pb.TagNumber(6)
  set expiresAt($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExpiresAt() => $_has(5);
  @$pb.TagNumber(6)
  void clearExpiresAt() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get proof => $_getN(6);
  @$pb.TagNumber(7)
  set proof($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasProof() => $_has(6);
  @$pb.TagNumber(7)
  void clearProof() => $_clearField(7);
}

class IssueContactQRRequest extends $pb.GeneratedMessage {
  factory IssueContactQRRequest({
    $core.String? sessionToken,
    $core.bool? refresh,
  }) {
    final result = IssueContactQRRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (refresh != null) result.refresh = refresh;
    return result;
  }

  IssueContactQRRequest._();

  factory IssueContactQRRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IssueContactQRRequest()..mergeFromBuffer(data, registry);
  factory IssueContactQRRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IssueContactQRRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IssueContactQRRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: IssueContactQRRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOB(2, _omitFieldNames ? '' : 'refresh')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IssueContactQRRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IssueContactQRRequest copyWith(
          void Function(IssueContactQRRequest) updates) =>
      super.copyWith((message) => updates(message as IssueContactQRRequest))
          as IssueContactQRRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use IssueContactQRRequest() / IssueContactQRRequest.new instead')
  static IssueContactQRRequest create() => IssueContactQRRequest._();
  static $pb.GeneratedMessage $_createMessage() => IssueContactQRRequest._();
  @$core.override
  IssueContactQRRequest createEmptyInstance() => IssueContactQRRequest._();
  @$core.pragma('dart2js:noInline')
  static IssueContactQRRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<IssueContactQRRequest>(
          IssueContactQRRequest.$_createMessage);
  static IssueContactQRRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get refresh => $_getBF(1);
  @$pb.TagNumber(2)
  set refresh($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRefresh() => $_has(1);
  @$pb.TagNumber(2)
  void clearRefresh() => $_clearField(2);
}

class ContactQRResponse extends $pb.GeneratedMessage {
  factory ContactQRResponse({
    $0.Status? status,
    ContactQRCode? code,
  }) {
    final result = ContactQRResponse._();
    if (status != null) result.status = status;
    if (code != null) result.code = code;
    return result;
  }

  ContactQRResponse._();

  factory ContactQRResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactQRResponse()..mergeFromBuffer(data, registry);
  factory ContactQRResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactQRResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ContactQRResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ContactQRResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<ContactQRCode>(2, _omitFieldNames ? '' : 'code',
        subBuilder: ContactQRCode.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactQRResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactQRResponse copyWith(void Function(ContactQRResponse) updates) =>
      super.copyWith((message) => updates(message as ContactQRResponse))
          as ContactQRResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ContactQRResponse() / ContactQRResponse.new instead')
  static ContactQRResponse create() => ContactQRResponse._();
  static $pb.GeneratedMessage $_createMessage() => ContactQRResponse._();
  @$core.override
  ContactQRResponse createEmptyInstance() => ContactQRResponse._();
  @$core.pragma('dart2js:noInline')
  static ContactQRResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ContactQRResponse>(
          ContactQRResponse.$_createMessage);
  static ContactQRResponse? _defaultInstance;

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
  ContactQRCode get code => $_getN(1);
  @$pb.TagNumber(2)
  set code(ContactQRCode value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => $_clearField(2);
  @$pb.TagNumber(2)
  ContactQRCode ensureCode() => $_ensure(1);
}

class ResolveContactQRRequest extends $pb.GeneratedMessage {
  factory ResolveContactQRRequest({
    $core.String? sessionToken,
    ContactQRCode? code,
  }) {
    final result = ResolveContactQRRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (code != null) result.code = code;
    return result;
  }

  ResolveContactQRRequest._();

  factory ResolveContactQRRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResolveContactQRRequest()..mergeFromBuffer(data, registry);
  factory ResolveContactQRRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResolveContactQRRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResolveContactQRRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ResolveContactQRRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOM<ContactQRCode>(2, _omitFieldNames ? '' : 'code',
        subBuilder: ContactQRCode.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResolveContactQRRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResolveContactQRRequest copyWith(
          void Function(ResolveContactQRRequest) updates) =>
      super.copyWith((message) => updates(message as ResolveContactQRRequest))
          as ResolveContactQRRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ResolveContactQRRequest() / ResolveContactQRRequest.new instead')
  static ResolveContactQRRequest create() => ResolveContactQRRequest._();
  static $pb.GeneratedMessage $_createMessage() => ResolveContactQRRequest._();
  @$core.override
  ResolveContactQRRequest createEmptyInstance() => ResolveContactQRRequest._();
  @$core.pragma('dart2js:noInline')
  static ResolveContactQRRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ResolveContactQRRequest>(
          ResolveContactQRRequest.$_createMessage);
  static ResolveContactQRRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  ContactQRCode get code => $_getN(1);
  @$pb.TagNumber(2)
  set code(ContactQRCode value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => $_clearField(2);
  @$pb.TagNumber(2)
  ContactQRCode ensureCode() => $_ensure(1);
}

/// Device and owner are always derived from the authenticated session.
class RegisterPushEndpointRequest extends $pb.GeneratedMessage {
  factory RegisterPushEndpointRequest({
    $core.String? sessionToken,
    $core.String? platform,
    $core.String? appId,
    $core.String? fid,
    $core.bool? permission,
    $core.String? locale,
    $core.String? installationId,
  }) {
    final result = RegisterPushEndpointRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (platform != null) result.platform = platform;
    if (appId != null) result.appId = appId;
    if (fid != null) result.fid = fid;
    if (permission != null) result.permission = permission;
    if (locale != null) result.locale = locale;
    if (installationId != null) result.installationId = installationId;
    return result;
  }

  RegisterPushEndpointRequest._();

  factory RegisterPushEndpointRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterPushEndpointRequest()..mergeFromBuffer(data, registry);
  factory RegisterPushEndpointRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterPushEndpointRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegisterPushEndpointRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: RegisterPushEndpointRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'platform')
    ..aOS(3, _omitFieldNames ? '' : 'appId')
    ..aOS(4, _omitFieldNames ? '' : 'fid')
    ..aOB(5, _omitFieldNames ? '' : 'permission')
    ..aOS(6, _omitFieldNames ? '' : 'locale')
    ..aOS(7, _omitFieldNames ? '' : 'installationId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterPushEndpointRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterPushEndpointRequest copyWith(
          void Function(RegisterPushEndpointRequest) updates) =>
      super.copyWith(
              (message) => updates(message as RegisterPushEndpointRequest))
          as RegisterPushEndpointRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RegisterPushEndpointRequest() / RegisterPushEndpointRequest.new instead')
  static RegisterPushEndpointRequest create() =>
      RegisterPushEndpointRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      RegisterPushEndpointRequest._();
  @$core.override
  RegisterPushEndpointRequest createEmptyInstance() =>
      RegisterPushEndpointRequest._();
  @$core.pragma('dart2js:noInline')
  static RegisterPushEndpointRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RegisterPushEndpointRequest>(
          RegisterPushEndpointRequest.$_createMessage);
  static RegisterPushEndpointRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get platform => $_getSZ(1);
  @$pb.TagNumber(2)
  set platform($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPlatform() => $_has(1);
  @$pb.TagNumber(2)
  void clearPlatform() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get appId => $_getSZ(2);
  @$pb.TagNumber(3)
  set appId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAppId() => $_has(2);
  @$pb.TagNumber(3)
  void clearAppId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get fid => $_getSZ(3);
  @$pb.TagNumber(4)
  set fid($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFid() => $_has(3);
  @$pb.TagNumber(4)
  void clearFid() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get permission => $_getBF(4);
  @$pb.TagNumber(5)
  set permission($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPermission() => $_has(4);
  @$pb.TagNumber(5)
  void clearPermission() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get locale => $_getSZ(5);
  @$pb.TagNumber(6)
  set locale($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLocale() => $_has(5);
  @$pb.TagNumber(6)
  void clearLocale() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get installationId => $_getSZ(6);
  @$pb.TagNumber(7)
  set installationId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasInstallationId() => $_has(6);
  @$pb.TagNumber(7)
  void clearInstallationId() => $_clearField(7);
}

class PushBindingRequest extends $pb.GeneratedMessage {
  factory PushBindingRequest({
    $core.String? sessionToken,
    $core.String? bindingRef,
  }) {
    final result = PushBindingRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (bindingRef != null) result.bindingRef = bindingRef;
    return result;
  }

  PushBindingRequest._();

  factory PushBindingRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushBindingRequest()..mergeFromBuffer(data, registry);
  factory PushBindingRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushBindingRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushBindingRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: PushBindingRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'bindingRef')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushBindingRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushBindingRequest copyWith(void Function(PushBindingRequest) updates) =>
      super.copyWith((message) => updates(message as PushBindingRequest))
          as PushBindingRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PushBindingRequest() / PushBindingRequest.new instead')
  static PushBindingRequest create() => PushBindingRequest._();
  static $pb.GeneratedMessage $_createMessage() => PushBindingRequest._();
  @$core.override
  PushBindingRequest createEmptyInstance() => PushBindingRequest._();
  @$core.pragma('dart2js:noInline')
  static PushBindingRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PushBindingRequest>(
          PushBindingRequest.$_createMessage);
  static PushBindingRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get bindingRef => $_getSZ(1);
  @$pb.TagNumber(2)
  set bindingRef($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBindingRef() => $_has(1);
  @$pb.TagNumber(2)
  void clearBindingRef() => $_clearField(2);
}

class PushEndpointResponse extends $pb.GeneratedMessage {
  factory PushEndpointResponse({
    $0.Status? status,
    $core.String? bindingRef,
  }) {
    final result = PushEndpointResponse._();
    if (status != null) result.status = status;
    if (bindingRef != null) result.bindingRef = bindingRef;
    return result;
  }

  PushEndpointResponse._();

  factory PushEndpointResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEndpointResponse()..mergeFromBuffer(data, registry);
  factory PushEndpointResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEndpointResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushEndpointResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: PushEndpointResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'bindingRef')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEndpointResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEndpointResponse copyWith(void Function(PushEndpointResponse) updates) =>
      super.copyWith((message) => updates(message as PushEndpointResponse))
          as PushEndpointResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PushEndpointResponse() / PushEndpointResponse.new instead')
  static PushEndpointResponse create() => PushEndpointResponse._();
  static $pb.GeneratedMessage $_createMessage() => PushEndpointResponse._();
  @$core.override
  PushEndpointResponse createEmptyInstance() => PushEndpointResponse._();
  @$core.pragma('dart2js:noInline')
  static PushEndpointResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PushEndpointResponse>(
          PushEndpointResponse.$_createMessage);
  static PushEndpointResponse? _defaultInstance;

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
  $core.String get bindingRef => $_getSZ(1);
  @$pb.TagNumber(2)
  set bindingRef($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBindingRef() => $_has(1);
  @$pb.TagNumber(2)
  void clearBindingRef() => $_clearField(2);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
