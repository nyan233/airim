// This is a generated file - do not edit.
//
// Generated from user/api.proto.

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

import '../common/error.pb.dart' as $0;
import '../infra/mq/api.pb.dart' as $1;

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
  }) {
    final result = UpdateProfileRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (name != null) result.name = name;
    if (gender != null) result.gender = gender;
    if (signature != null) result.signature = signature;
    if (mood != null) result.mood = mood;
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

class InspectSessionRequest extends $pb.GeneratedMessage {
  factory InspectSessionRequest({
    $core.String? sessionToken,
  }) {
    final result = InspectSessionRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  InspectSessionRequest._();

  factory InspectSessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectSessionRequest()..mergeFromBuffer(data, registry);
  factory InspectSessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectSessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InspectSessionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: InspectSessionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectSessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectSessionRequest copyWith(
          void Function(InspectSessionRequest) updates) =>
      super.copyWith((message) => updates(message as InspectSessionRequest))
          as InspectSessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InspectSessionRequest() / InspectSessionRequest.new instead')
  static InspectSessionRequest create() => InspectSessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => InspectSessionRequest._();
  @$core.override
  InspectSessionRequest createEmptyInstance() => InspectSessionRequest._();
  @$core.pragma('dart2js:noInline')
  static InspectSessionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InspectSessionRequest>(
          InspectSessionRequest.$_createMessage);
  static InspectSessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

class InspectSessionResponse extends $pb.GeneratedMessage {
  factory InspectSessionResponse({
    $0.Status? status,
    $fixnum.Int64? userId,
    $core.String? deviceId,
  }) {
    final result = InspectSessionResponse._();
    if (status != null) result.status = status;
    if (userId != null) result.userId = userId;
    if (deviceId != null) result.deviceId = deviceId;
    return result;
  }

  InspectSessionResponse._();

  factory InspectSessionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectSessionResponse()..mergeFromBuffer(data, registry);
  factory InspectSessionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InspectSessionResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InspectSessionResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: InspectSessionResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'deviceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectSessionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InspectSessionResponse copyWith(
          void Function(InspectSessionResponse) updates) =>
      super.copyWith((message) => updates(message as InspectSessionResponse))
          as InspectSessionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InspectSessionResponse() / InspectSessionResponse.new instead')
  static InspectSessionResponse create() => InspectSessionResponse._();
  static $pb.GeneratedMessage $_createMessage() => InspectSessionResponse._();
  @$core.override
  InspectSessionResponse createEmptyInstance() => InspectSessionResponse._();
  @$core.pragma('dart2js:noInline')
  static InspectSessionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InspectSessionResponse>(
          InspectSessionResponse.$_createMessage);
  static InspectSessionResponse? _defaultInstance;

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
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get deviceId => $_getSZ(2);
  @$pb.TagNumber(3)
  set deviceId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDeviceId() => $_has(2);
  @$pb.TagNumber(3)
  void clearDeviceId() => $_clearField(3);
}

class ActiveSessionDevicesRequest extends $pb.GeneratedMessage {
  factory ActiveSessionDevicesRequest({
    $core.Iterable<$core.String>? deviceIds,
    $core.bool? includeExpiry,
  }) {
    final result = ActiveSessionDevicesRequest._();
    if (deviceIds != null) result.deviceIds.addAll(deviceIds);
    if (includeExpiry != null) result.includeExpiry = includeExpiry;
    return result;
  }

  ActiveSessionDevicesRequest._();

  factory ActiveSessionDevicesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ActiveSessionDevicesRequest()..mergeFromBuffer(data, registry);
  factory ActiveSessionDevicesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ActiveSessionDevicesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ActiveSessionDevicesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ActiveSessionDevicesRequest.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'deviceIds')
    ..aOB(2, _omitFieldNames ? '' : 'includeExpiry')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ActiveSessionDevicesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ActiveSessionDevicesRequest copyWith(
          void Function(ActiveSessionDevicesRequest) updates) =>
      super.copyWith(
              (message) => updates(message as ActiveSessionDevicesRequest))
          as ActiveSessionDevicesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ActiveSessionDevicesRequest() / ActiveSessionDevicesRequest.new instead')
  static ActiveSessionDevicesRequest create() =>
      ActiveSessionDevicesRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      ActiveSessionDevicesRequest._();
  @$core.override
  ActiveSessionDevicesRequest createEmptyInstance() =>
      ActiveSessionDevicesRequest._();
  @$core.pragma('dart2js:noInline')
  static ActiveSessionDevicesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ActiveSessionDevicesRequest>(
          ActiveSessionDevicesRequest.$_createMessage);
  static ActiveSessionDevicesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get deviceIds => $_getList(0);

  @$pb.TagNumber(2)
  $core.bool get includeExpiry => $_getBF(1);
  @$pb.TagNumber(2)
  set includeExpiry($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIncludeExpiry() => $_has(1);
  @$pb.TagNumber(2)
  void clearIncludeExpiry() => $_clearField(2);
}

class ActiveSessionDevicesResponse extends $pb.GeneratedMessage {
  factory ActiveSessionDevicesResponse({
    $0.Status? status,
    $core.Iterable<$core.String>? deviceIds,
    $core.Iterable<$core.MapEntry<$core.String, $fixnum.Int64>>? expiresAt,
  }) {
    final result = ActiveSessionDevicesResponse._();
    if (status != null) result.status = status;
    if (deviceIds != null) result.deviceIds.addAll(deviceIds);
    if (expiresAt != null) result.expiresAt.addEntries(expiresAt);
    return result;
  }

  ActiveSessionDevicesResponse._();

  factory ActiveSessionDevicesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ActiveSessionDevicesResponse()..mergeFromBuffer(data, registry);
  factory ActiveSessionDevicesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ActiveSessionDevicesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ActiveSessionDevicesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ActiveSessionDevicesResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPS(2, _omitFieldNames ? '' : 'deviceIds')
    ..m<$core.String, $fixnum.Int64>(3, _omitFieldNames ? '' : 'expiresAt',
        entryClassName: 'ActiveSessionDevicesResponse.ExpiresAtEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.O6,
        packageName: const $pb.PackageName('airim.user'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ActiveSessionDevicesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ActiveSessionDevicesResponse copyWith(
          void Function(ActiveSessionDevicesResponse) updates) =>
      super.copyWith(
              (message) => updates(message as ActiveSessionDevicesResponse))
          as ActiveSessionDevicesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ActiveSessionDevicesResponse() / ActiveSessionDevicesResponse.new instead')
  static ActiveSessionDevicesResponse create() =>
      ActiveSessionDevicesResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      ActiveSessionDevicesResponse._();
  @$core.override
  ActiveSessionDevicesResponse createEmptyInstance() =>
      ActiveSessionDevicesResponse._();
  @$core.pragma('dart2js:noInline')
  static ActiveSessionDevicesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ActiveSessionDevicesResponse>(
          ActiveSessionDevicesResponse.$_createMessage);
  static ActiveSessionDevicesResponse? _defaultInstance;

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
  $pb.PbList<$core.String> get deviceIds => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, $fixnum.Int64> get expiresAt => $_getMap(2);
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

class ChatPolicyRequest extends $pb.GeneratedMessage {
  factory ChatPolicyRequest({
    $fixnum.Int64? userId,
    $fixnum.Int64? peerId,
  }) {
    final result = ChatPolicyRequest._();
    if (userId != null) result.userId = userId;
    if (peerId != null) result.peerId = peerId;
    return result;
  }

  ChatPolicyRequest._();

  factory ChatPolicyRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatPolicyRequest()..mergeFromBuffer(data, registry);
  factory ChatPolicyRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatPolicyRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChatPolicyRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ChatPolicyRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatPolicyRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatPolicyRequest copyWith(void Function(ChatPolicyRequest) updates) =>
      super.copyWith((message) => updates(message as ChatPolicyRequest))
          as ChatPolicyRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChatPolicyRequest() / ChatPolicyRequest.new instead')
  static ChatPolicyRequest create() => ChatPolicyRequest._();
  static $pb.GeneratedMessage $_createMessage() => ChatPolicyRequest._();
  @$core.override
  ChatPolicyRequest createEmptyInstance() => ChatPolicyRequest._();
  @$core.pragma('dart2js:noInline')
  static ChatPolicyRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChatPolicyRequest>(
          ChatPolicyRequest.$_createMessage);
  static ChatPolicyRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);
}

class ChatPolicyResponse extends $pb.GeneratedMessage {
  factory ChatPolicyResponse({
    $0.Status? status,
    $core.bool? blocked,
    $core.bool? shareReadReceipts,
    $fixnum.Int64? blockVersion,
    $core.bool? peerIsBot,
    $core.bool? requireE2ee,
  }) {
    final result = ChatPolicyResponse._();
    if (status != null) result.status = status;
    if (blocked != null) result.blocked = blocked;
    if (shareReadReceipts != null) result.shareReadReceipts = shareReadReceipts;
    if (blockVersion != null) result.blockVersion = blockVersion;
    if (peerIsBot != null) result.peerIsBot = peerIsBot;
    if (requireE2ee != null) result.requireE2ee = requireE2ee;
    return result;
  }

  ChatPolicyResponse._();

  factory ChatPolicyResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatPolicyResponse()..mergeFromBuffer(data, registry);
  factory ChatPolicyResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatPolicyResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChatPolicyResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ChatPolicyResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'blocked')
    ..aOB(3, _omitFieldNames ? '' : 'shareReadReceipts')
    ..aInt64(4, _omitFieldNames ? '' : 'blockVersion')
    ..aOB(5, _omitFieldNames ? '' : 'peerIsBot')
    ..aOB(6, _omitFieldNames ? '' : 'requireE2ee')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatPolicyResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatPolicyResponse copyWith(void Function(ChatPolicyResponse) updates) =>
      super.copyWith((message) => updates(message as ChatPolicyResponse))
          as ChatPolicyResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChatPolicyResponse() / ChatPolicyResponse.new instead')
  static ChatPolicyResponse create() => ChatPolicyResponse._();
  static $pb.GeneratedMessage $_createMessage() => ChatPolicyResponse._();
  @$core.override
  ChatPolicyResponse createEmptyInstance() => ChatPolicyResponse._();
  @$core.pragma('dart2js:noInline')
  static ChatPolicyResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ChatPolicyResponse>(
          ChatPolicyResponse.$_createMessage);
  static ChatPolicyResponse? _defaultInstance;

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
  $core.bool get blocked => $_getBF(1);
  @$pb.TagNumber(2)
  set blocked($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBlocked() => $_has(1);
  @$pb.TagNumber(2)
  void clearBlocked() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get shareReadReceipts => $_getBF(2);
  @$pb.TagNumber(3)
  set shareReadReceipts($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasShareReadReceipts() => $_has(2);
  @$pb.TagNumber(3)
  void clearShareReadReceipts() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get blockVersion => $_getI64(3);
  @$pb.TagNumber(4)
  set blockVersion($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBlockVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearBlockVersion() => $_clearField(4);

  /// Older User replicas omit this field. An absent value means unknown.
  @$pb.TagNumber(5)
  $core.bool get peerIsBot => $_getBF(4);
  @$pb.TagNumber(5)
  set peerIsBot($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPeerIsBot() => $_has(4);
  @$pb.TagNumber(5)
  void clearPeerIsBot() => $_clearField(5);

  /// Outgoing messages from user_id only. The peer's choice is private.
  @$pb.TagNumber(6)
  $core.bool get requireE2ee => $_getBF(5);
  @$pb.TagNumber(6)
  set requireE2ee($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRequireE2ee() => $_has(5);
  @$pb.TagNumber(6)
  void clearRequireE2ee() => $_clearField(6);
}

class ManagedUser extends $pb.GeneratedMessage {
  factory ManagedUser({
    $core.String? account,
    Profile? profile,
    $core.bool? disabled,
  }) {
    final result = ManagedUser._();
    if (account != null) result.account = account;
    if (profile != null) result.profile = profile;
    if (disabled != null) result.disabled = disabled;
    return result;
  }

  ManagedUser._();

  factory ManagedUser.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ManagedUser()..mergeFromBuffer(data, registry);
  factory ManagedUser.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ManagedUser()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ManagedUser',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ManagedUser.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'account')
    ..aOM<Profile>(2, _omitFieldNames ? '' : 'profile',
        subBuilder: Profile.$_createMessage)
    ..aOB(3, _omitFieldNames ? '' : 'disabled')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ManagedUser clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ManagedUser copyWith(void Function(ManagedUser) updates) =>
      super.copyWith((message) => updates(message as ManagedUser))
          as ManagedUser;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ManagedUser() / ManagedUser.new instead')
  static ManagedUser create() => ManagedUser._();
  static $pb.GeneratedMessage $_createMessage() => ManagedUser._();
  @$core.override
  ManagedUser createEmptyInstance() => ManagedUser._();
  @$core.pragma('dart2js:noInline')
  static ManagedUser getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ManagedUser>(
          ManagedUser.$_createMessage);
  static ManagedUser? _defaultInstance;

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
  $core.bool get disabled => $_getBF(2);
  @$pb.TagNumber(3)
  set disabled($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDisabled() => $_has(2);
  @$pb.TagNumber(3)
  void clearDisabled() => $_clearField(3);
}

class AdminGetUserRequest extends $pb.GeneratedMessage {
  factory AdminGetUserRequest({
    $fixnum.Int64? userId,
  }) {
    final result = AdminGetUserRequest._();
    if (userId != null) result.userId = userId;
    return result;
  }

  AdminGetUserRequest._();

  factory AdminGetUserRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminGetUserRequest()..mergeFromBuffer(data, registry);
  factory AdminGetUserRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminGetUserRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminGetUserRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminGetUserRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminGetUserRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminGetUserRequest copyWith(void Function(AdminGetUserRequest) updates) =>
      super.copyWith((message) => updates(message as AdminGetUserRequest))
          as AdminGetUserRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use AdminGetUserRequest() / AdminGetUserRequest.new instead')
  static AdminGetUserRequest create() => AdminGetUserRequest._();
  static $pb.GeneratedMessage $_createMessage() => AdminGetUserRequest._();
  @$core.override
  AdminGetUserRequest createEmptyInstance() => AdminGetUserRequest._();
  @$core.pragma('dart2js:noInline')
  static AdminGetUserRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdminGetUserRequest>(
          AdminGetUserRequest.$_createMessage);
  static AdminGetUserRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);
}

class AdminListUsersRequest extends $pb.GeneratedMessage {
  factory AdminListUsersRequest({
    $fixnum.Int64? afterId,
    $core.int? limit,
    $core.String? account,
  }) {
    final result = AdminListUsersRequest._();
    if (afterId != null) result.afterId = afterId;
    if (limit != null) result.limit = limit;
    if (account != null) result.account = account;
    return result;
  }

  AdminListUsersRequest._();

  factory AdminListUsersRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminListUsersRequest()..mergeFromBuffer(data, registry);
  factory AdminListUsersRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminListUsersRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminListUsersRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminListUsersRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'afterId')
    ..aI(2, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aOS(3, _omitFieldNames ? '' : 'account')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminListUsersRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminListUsersRequest copyWith(
          void Function(AdminListUsersRequest) updates) =>
      super.copyWith((message) => updates(message as AdminListUsersRequest))
          as AdminListUsersRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AdminListUsersRequest() / AdminListUsersRequest.new instead')
  static AdminListUsersRequest create() => AdminListUsersRequest._();
  static $pb.GeneratedMessage $_createMessage() => AdminListUsersRequest._();
  @$core.override
  AdminListUsersRequest createEmptyInstance() => AdminListUsersRequest._();
  @$core.pragma('dart2js:noInline')
  static AdminListUsersRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdminListUsersRequest>(
          AdminListUsersRequest.$_createMessage);
  static AdminListUsersRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get afterId => $_getI64(0);
  @$pb.TagNumber(1)
  set afterId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAfterId() => $_has(0);
  @$pb.TagNumber(1)
  void clearAfterId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get limit => $_getIZ(1);
  @$pb.TagNumber(2)
  set limit($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get account => $_getSZ(2);
  @$pb.TagNumber(3)
  set account($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAccount() => $_has(2);
  @$pb.TagNumber(3)
  void clearAccount() => $_clearField(3);
}

class AdminUpdateUserRequest extends $pb.GeneratedMessage {
  factory AdminUpdateUserRequest({
    $fixnum.Int64? userId,
    $core.String? name,
    $core.bool? disabled,
    $core.bool? revokeSessions,
  }) {
    final result = AdminUpdateUserRequest._();
    if (userId != null) result.userId = userId;
    if (name != null) result.name = name;
    if (disabled != null) result.disabled = disabled;
    if (revokeSessions != null) result.revokeSessions = revokeSessions;
    return result;
  }

  AdminUpdateUserRequest._();

  factory AdminUpdateUserRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminUpdateUserRequest()..mergeFromBuffer(data, registry);
  factory AdminUpdateUserRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminUpdateUserRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminUpdateUserRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminUpdateUserRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOB(3, _omitFieldNames ? '' : 'disabled')
    ..aOB(4, _omitFieldNames ? '' : 'revokeSessions')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminUpdateUserRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminUpdateUserRequest copyWith(
          void Function(AdminUpdateUserRequest) updates) =>
      super.copyWith((message) => updates(message as AdminUpdateUserRequest))
          as AdminUpdateUserRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AdminUpdateUserRequest() / AdminUpdateUserRequest.new instead')
  static AdminUpdateUserRequest create() => AdminUpdateUserRequest._();
  static $pb.GeneratedMessage $_createMessage() => AdminUpdateUserRequest._();
  @$core.override
  AdminUpdateUserRequest createEmptyInstance() => AdminUpdateUserRequest._();
  @$core.pragma('dart2js:noInline')
  static AdminUpdateUserRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdminUpdateUserRequest>(
          AdminUpdateUserRequest.$_createMessage);
  static AdminUpdateUserRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get disabled => $_getBF(2);
  @$pb.TagNumber(3)
  set disabled($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDisabled() => $_has(2);
  @$pb.TagNumber(3)
  void clearDisabled() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get revokeSessions => $_getBF(3);
  @$pb.TagNumber(4)
  set revokeSessions($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRevokeSessions() => $_has(3);
  @$pb.TagNumber(4)
  void clearRevokeSessions() => $_clearField(4);
}

class AdminUserResponse extends $pb.GeneratedMessage {
  factory AdminUserResponse({
    $0.Status? status,
    ManagedUser? user,
  }) {
    final result = AdminUserResponse._();
    if (status != null) result.status = status;
    if (user != null) result.user = user;
    return result;
  }

  AdminUserResponse._();

  factory AdminUserResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminUserResponse()..mergeFromBuffer(data, registry);
  factory AdminUserResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminUserResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminUserResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminUserResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<ManagedUser>(2, _omitFieldNames ? '' : 'user',
        subBuilder: ManagedUser.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminUserResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminUserResponse copyWith(void Function(AdminUserResponse) updates) =>
      super.copyWith((message) => updates(message as AdminUserResponse))
          as AdminUserResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AdminUserResponse() / AdminUserResponse.new instead')
  static AdminUserResponse create() => AdminUserResponse._();
  static $pb.GeneratedMessage $_createMessage() => AdminUserResponse._();
  @$core.override
  AdminUserResponse createEmptyInstance() => AdminUserResponse._();
  @$core.pragma('dart2js:noInline')
  static AdminUserResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AdminUserResponse>(
          AdminUserResponse.$_createMessage);
  static AdminUserResponse? _defaultInstance;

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
  ManagedUser get user => $_getN(1);
  @$pb.TagNumber(2)
  set user(ManagedUser value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasUser() => $_has(1);
  @$pb.TagNumber(2)
  void clearUser() => $_clearField(2);
  @$pb.TagNumber(2)
  ManagedUser ensureUser() => $_ensure(1);
}

class AdminUsersResponse extends $pb.GeneratedMessage {
  factory AdminUsersResponse({
    $0.Status? status,
    $core.Iterable<ManagedUser>? users,
    $fixnum.Int64? nextAfterId,
  }) {
    final result = AdminUsersResponse._();
    if (status != null) result.status = status;
    if (users != null) result.users.addAll(users);
    if (nextAfterId != null) result.nextAfterId = nextAfterId;
    return result;
  }

  AdminUsersResponse._();

  factory AdminUsersResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminUsersResponse()..mergeFromBuffer(data, registry);
  factory AdminUsersResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminUsersResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminUsersResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminUsersResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<ManagedUser>(2, _omitFieldNames ? '' : 'users',
        subBuilder: ManagedUser.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextAfterId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminUsersResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminUsersResponse copyWith(void Function(AdminUsersResponse) updates) =>
      super.copyWith((message) => updates(message as AdminUsersResponse))
          as AdminUsersResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AdminUsersResponse() / AdminUsersResponse.new instead')
  static AdminUsersResponse create() => AdminUsersResponse._();
  static $pb.GeneratedMessage $_createMessage() => AdminUsersResponse._();
  @$core.override
  AdminUsersResponse createEmptyInstance() => AdminUsersResponse._();
  @$core.pragma('dart2js:noInline')
  static AdminUsersResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdminUsersResponse>(
          AdminUsersResponse.$_createMessage);
  static AdminUsersResponse? _defaultInstance;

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
  $pb.PbList<ManagedUser> get users => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextAfterId => $_getI64(2);
  @$pb.TagNumber(3)
  set nextAfterId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextAfterId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextAfterId() => $_clearField(3);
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

class InvitationCode extends $pb.GeneratedMessage {
  factory InvitationCode({
    $core.String? code,
    $fixnum.Int64? createdAt,
    $fixnum.Int64? createdByAdminId,
    $core.bool? disabled,
    $fixnum.Int64? usedByUserId,
    $fixnum.Int64? usedAt,
    $fixnum.Int64? disabledAt,
  }) {
    final result = InvitationCode._();
    if (code != null) result.code = code;
    if (createdAt != null) result.createdAt = createdAt;
    if (createdByAdminId != null) result.createdByAdminId = createdByAdminId;
    if (disabled != null) result.disabled = disabled;
    if (usedByUserId != null) result.usedByUserId = usedByUserId;
    if (usedAt != null) result.usedAt = usedAt;
    if (disabledAt != null) result.disabledAt = disabledAt;
    return result;
  }

  InvitationCode._();

  factory InvitationCode.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationCode()..mergeFromBuffer(data, registry);
  factory InvitationCode.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationCode()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvitationCode',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: InvitationCode.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'code')
    ..aInt64(2, _omitFieldNames ? '' : 'createdAt')
    ..aInt64(3, _omitFieldNames ? '' : 'createdByAdminId')
    ..aOB(4, _omitFieldNames ? '' : 'disabled')
    ..aInt64(5, _omitFieldNames ? '' : 'usedByUserId')
    ..aInt64(6, _omitFieldNames ? '' : 'usedAt')
    ..aInt64(7, _omitFieldNames ? '' : 'disabledAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationCode clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationCode copyWith(void Function(InvitationCode) updates) =>
      super.copyWith((message) => updates(message as InvitationCode))
          as InvitationCode;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InvitationCode() / InvitationCode.new instead')
  static InvitationCode create() => InvitationCode._();
  static $pb.GeneratedMessage $_createMessage() => InvitationCode._();
  @$core.override
  InvitationCode createEmptyInstance() => InvitationCode._();
  @$core.pragma('dart2js:noInline')
  static InvitationCode getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InvitationCode>(
          InvitationCode.$_createMessage);
  static InvitationCode? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get code => $_getSZ(0);
  @$pb.TagNumber(1)
  set code($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearCode() => $_clearField(1);

  /// All timestamps are Unix time in seconds. Zero indicates an unset timestamp.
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

class AdminGenerateInvitationCodesRequest extends $pb.GeneratedMessage {
  factory AdminGenerateInvitationCodesRequest({
    $core.int? count,
    $fixnum.Int64? createdByAdminId,
  }) {
    final result = AdminGenerateInvitationCodesRequest._();
    if (count != null) result.count = count;
    if (createdByAdminId != null) result.createdByAdminId = createdByAdminId;
    return result;
  }

  AdminGenerateInvitationCodesRequest._();

  factory AdminGenerateInvitationCodesRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminGenerateInvitationCodesRequest()..mergeFromBuffer(data, registry);
  factory AdminGenerateInvitationCodesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminGenerateInvitationCodesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminGenerateInvitationCodesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminGenerateInvitationCodesRequest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'count', fieldType: $pb.PbFieldType.OU3)
    ..aInt64(2, _omitFieldNames ? '' : 'createdByAdminId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminGenerateInvitationCodesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminGenerateInvitationCodesRequest copyWith(
          void Function(AdminGenerateInvitationCodesRequest) updates) =>
      super.copyWith((message) =>
              updates(message as AdminGenerateInvitationCodesRequest))
          as AdminGenerateInvitationCodesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AdminGenerateInvitationCodesRequest() / AdminGenerateInvitationCodesRequest.new instead')
  static AdminGenerateInvitationCodesRequest create() =>
      AdminGenerateInvitationCodesRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      AdminGenerateInvitationCodesRequest._();
  @$core.override
  AdminGenerateInvitationCodesRequest createEmptyInstance() =>
      AdminGenerateInvitationCodesRequest._();
  @$core.pragma('dart2js:noInline')
  static AdminGenerateInvitationCodesRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<
              AdminGenerateInvitationCodesRequest>(
          AdminGenerateInvitationCodesRequest.$_createMessage);
  static AdminGenerateInvitationCodesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get count => $_getIZ(0);
  @$pb.TagNumber(1)
  set count($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCount() => $_has(0);
  @$pb.TagNumber(1)
  void clearCount() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get createdByAdminId => $_getI64(1);
  @$pb.TagNumber(2)
  set createdByAdminId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCreatedByAdminId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCreatedByAdminId() => $_clearField(2);
}

class AdminListInvitationCodesRequest extends $pb.GeneratedMessage {
  factory AdminListInvitationCodesRequest({
    $core.String? afterCode,
    $core.int? limit,
    $core.String? state,
    $core.String? code,
  }) {
    final result = AdminListInvitationCodesRequest._();
    if (afterCode != null) result.afterCode = afterCode;
    if (limit != null) result.limit = limit;
    if (state != null) result.state = state;
    if (code != null) result.code = code;
    return result;
  }

  AdminListInvitationCodesRequest._();

  factory AdminListInvitationCodesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminListInvitationCodesRequest()..mergeFromBuffer(data, registry);
  factory AdminListInvitationCodesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminListInvitationCodesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminListInvitationCodesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminListInvitationCodesRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'afterCode')
    ..aI(2, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aOS(3, _omitFieldNames ? '' : 'state')
    ..aOS(4, _omitFieldNames ? '' : 'code')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminListInvitationCodesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminListInvitationCodesRequest copyWith(
          void Function(AdminListInvitationCodesRequest) updates) =>
      super.copyWith(
              (message) => updates(message as AdminListInvitationCodesRequest))
          as AdminListInvitationCodesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AdminListInvitationCodesRequest() / AdminListInvitationCodesRequest.new instead')
  static AdminListInvitationCodesRequest create() =>
      AdminListInvitationCodesRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      AdminListInvitationCodesRequest._();
  @$core.override
  AdminListInvitationCodesRequest createEmptyInstance() =>
      AdminListInvitationCodesRequest._();
  @$core.pragma('dart2js:noInline')
  static AdminListInvitationCodesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdminListInvitationCodesRequest>(
          AdminListInvitationCodesRequest.$_createMessage);
  static AdminListInvitationCodesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get afterCode => $_getSZ(0);
  @$pb.TagNumber(1)
  set afterCode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAfterCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearAfterCode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get limit => $_getIZ(1);
  @$pb.TagNumber(2)
  set limit($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);

  /// Empty lists all states. Other values are "available", "used", and "disabled".
  @$pb.TagNumber(3)
  $core.String get state => $_getSZ(2);
  @$pb.TagNumber(3)
  set state($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasState() => $_has(2);
  @$pb.TagNumber(3)
  void clearState() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get code => $_getSZ(3);
  @$pb.TagNumber(4)
  set code($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCode() => $_has(3);
  @$pb.TagNumber(4)
  void clearCode() => $_clearField(4);
}

class AdminDisableInvitationCodeRequest extends $pb.GeneratedMessage {
  factory AdminDisableInvitationCodeRequest({
    $core.String? code,
  }) {
    final result = AdminDisableInvitationCodeRequest._();
    if (code != null) result.code = code;
    return result;
  }

  AdminDisableInvitationCodeRequest._();

  factory AdminDisableInvitationCodeRequest.fromBuffer(
          $core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminDisableInvitationCodeRequest()..mergeFromBuffer(data, registry);
  factory AdminDisableInvitationCodeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminDisableInvitationCodeRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminDisableInvitationCodeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AdminDisableInvitationCodeRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'code')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminDisableInvitationCodeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminDisableInvitationCodeRequest copyWith(
          void Function(AdminDisableInvitationCodeRequest) updates) =>
      super.copyWith((message) =>
              updates(message as AdminDisableInvitationCodeRequest))
          as AdminDisableInvitationCodeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AdminDisableInvitationCodeRequest() / AdminDisableInvitationCodeRequest.new instead')
  static AdminDisableInvitationCodeRequest create() =>
      AdminDisableInvitationCodeRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      AdminDisableInvitationCodeRequest._();
  @$core.override
  AdminDisableInvitationCodeRequest createEmptyInstance() =>
      AdminDisableInvitationCodeRequest._();
  @$core.pragma('dart2js:noInline')
  static AdminDisableInvitationCodeRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdminDisableInvitationCodeRequest>(
          AdminDisableInvitationCodeRequest.$_createMessage);
  static AdminDisableInvitationCodeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get code => $_getSZ(0);
  @$pb.TagNumber(1)
  set code($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearCode() => $_clearField(1);
}

class InvitationCodesResponse extends $pb.GeneratedMessage {
  factory InvitationCodesResponse({
    $0.Status? status,
    $core.Iterable<InvitationCode>? invitations,
    $core.String? nextAfterCode,
  }) {
    final result = InvitationCodesResponse._();
    if (status != null) result.status = status;
    if (invitations != null) result.invitations.addAll(invitations);
    if (nextAfterCode != null) result.nextAfterCode = nextAfterCode;
    return result;
  }

  InvitationCodesResponse._();

  factory InvitationCodesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationCodesResponse()..mergeFromBuffer(data, registry);
  factory InvitationCodesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationCodesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvitationCodesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: InvitationCodesResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<InvitationCode>(2, _omitFieldNames ? '' : 'invitations',
        subBuilder: InvitationCode.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextAfterCode')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationCodesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationCodesResponse copyWith(
          void Function(InvitationCodesResponse) updates) =>
      super.copyWith((message) => updates(message as InvitationCodesResponse))
          as InvitationCodesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InvitationCodesResponse() / InvitationCodesResponse.new instead')
  static InvitationCodesResponse create() => InvitationCodesResponse._();
  static $pb.GeneratedMessage $_createMessage() => InvitationCodesResponse._();
  @$core.override
  InvitationCodesResponse createEmptyInstance() => InvitationCodesResponse._();
  @$core.pragma('dart2js:noInline')
  static InvitationCodesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InvitationCodesResponse>(
          InvitationCodesResponse.$_createMessage);
  static InvitationCodesResponse? _defaultInstance;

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
  $pb.PbList<InvitationCode> get invitations => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextAfterCode => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextAfterCode($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextAfterCode() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextAfterCode() => $_clearField(3);
}

class InvitationCodeResponse extends $pb.GeneratedMessage {
  factory InvitationCodeResponse({
    $0.Status? status,
    InvitationCode? invitation,
  }) {
    final result = InvitationCodeResponse._();
    if (status != null) result.status = status;
    if (invitation != null) result.invitation = invitation;
    return result;
  }

  InvitationCodeResponse._();

  factory InvitationCodeResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationCodeResponse()..mergeFromBuffer(data, registry);
  factory InvitationCodeResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationCodeResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvitationCodeResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: InvitationCodeResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<InvitationCode>(2, _omitFieldNames ? '' : 'invitation',
        subBuilder: InvitationCode.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationCodeResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationCodeResponse copyWith(
          void Function(InvitationCodeResponse) updates) =>
      super.copyWith((message) => updates(message as InvitationCodeResponse))
          as InvitationCodeResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InvitationCodeResponse() / InvitationCodeResponse.new instead')
  static InvitationCodeResponse create() => InvitationCodeResponse._();
  static $pb.GeneratedMessage $_createMessage() => InvitationCodeResponse._();
  @$core.override
  InvitationCodeResponse createEmptyInstance() => InvitationCodeResponse._();
  @$core.pragma('dart2js:noInline')
  static InvitationCodeResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InvitationCodeResponse>(
          InvitationCodeResponse.$_createMessage);
  static InvitationCodeResponse? _defaultInstance;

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
  InvitationCode get invitation => $_getN(1);
  @$pb.TagNumber(2)
  set invitation(InvitationCode value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasInvitation() => $_has(1);
  @$pb.TagNumber(2)
  void clearInvitation() => $_clearField(2);
  @$pb.TagNumber(2)
  InvitationCode ensureInvitation() => $_ensure(1);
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

class AllowedPeersRequest extends $pb.GeneratedMessage {
  factory AllowedPeersRequest({
    $fixnum.Int64? userId,
    $core.Iterable<$fixnum.Int64>? peerIds,
  }) {
    final result = AllowedPeersRequest._();
    if (userId != null) result.userId = userId;
    if (peerIds != null) result.peerIds.addAll(peerIds);
    return result;
  }

  AllowedPeersRequest._();

  factory AllowedPeersRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllowedPeersRequest()..mergeFromBuffer(data, registry);
  factory AllowedPeersRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllowedPeersRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AllowedPeersRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AllowedPeersRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..p<$fixnum.Int64>(2, _omitFieldNames ? '' : 'peerIds', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllowedPeersRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllowedPeersRequest copyWith(void Function(AllowedPeersRequest) updates) =>
      super.copyWith((message) => updates(message as AllowedPeersRequest))
          as AllowedPeersRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use AllowedPeersRequest() / AllowedPeersRequest.new instead')
  static AllowedPeersRequest create() => AllowedPeersRequest._();
  static $pb.GeneratedMessage $_createMessage() => AllowedPeersRequest._();
  @$core.override
  AllowedPeersRequest createEmptyInstance() => AllowedPeersRequest._();
  @$core.pragma('dart2js:noInline')
  static AllowedPeersRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AllowedPeersRequest>(
          AllowedPeersRequest.$_createMessage);
  static AllowedPeersRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$fixnum.Int64> get peerIds => $_getList(1);
}

class AllowedPeersResponse extends $pb.GeneratedMessage {
  factory AllowedPeersResponse({
    $0.Status? status,
    $core.Iterable<$fixnum.Int64>? peerIds,
    $core.Iterable<$fixnum.Int64>? blockVersions,
  }) {
    final result = AllowedPeersResponse._();
    if (status != null) result.status = status;
    if (peerIds != null) result.peerIds.addAll(peerIds);
    if (blockVersions != null) result.blockVersions.addAll(blockVersions);
    return result;
  }

  AllowedPeersResponse._();

  factory AllowedPeersResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllowedPeersResponse()..mergeFromBuffer(data, registry);
  factory AllowedPeersResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllowedPeersResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AllowedPeersResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: AllowedPeersResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..p<$fixnum.Int64>(2, _omitFieldNames ? '' : 'peerIds', $pb.PbFieldType.K6)
    ..p<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'blockVersions', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllowedPeersResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllowedPeersResponse copyWith(void Function(AllowedPeersResponse) updates) =>
      super.copyWith((message) => updates(message as AllowedPeersResponse))
          as AllowedPeersResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AllowedPeersResponse() / AllowedPeersResponse.new instead')
  static AllowedPeersResponse create() => AllowedPeersResponse._();
  static $pb.GeneratedMessage $_createMessage() => AllowedPeersResponse._();
  @$core.override
  AllowedPeersResponse createEmptyInstance() => AllowedPeersResponse._();
  @$core.pragma('dart2js:noInline')
  static AllowedPeersResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AllowedPeersResponse>(
          AllowedPeersResponse.$_createMessage);
  static AllowedPeersResponse? _defaultInstance;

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
  $pb.PbList<$fixnum.Int64> get peerIds => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<$fixnum.Int64> get blockVersions => $_getList(2);
}

class CreateBotAccountRequest extends $pb.GeneratedMessage {
  factory CreateBotAccountRequest({
    $core.String? botId,
    $core.String? name,
    $core.String? description,
    $core.String? avatarUrl,
  }) {
    final result = CreateBotAccountRequest._();
    if (botId != null) result.botId = botId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    return result;
  }

  CreateBotAccountRequest._();

  factory CreateBotAccountRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBotAccountRequest()..mergeFromBuffer(data, registry);
  factory CreateBotAccountRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBotAccountRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateBotAccountRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: CreateBotAccountRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'botId')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..aOS(4, _omitFieldNames ? '' : 'avatarUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBotAccountRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBotAccountRequest copyWith(
          void Function(CreateBotAccountRequest) updates) =>
      super.copyWith((message) => updates(message as CreateBotAccountRequest))
          as CreateBotAccountRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateBotAccountRequest() / CreateBotAccountRequest.new instead')
  static CreateBotAccountRequest create() => CreateBotAccountRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateBotAccountRequest._();
  @$core.override
  CreateBotAccountRequest createEmptyInstance() => CreateBotAccountRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateBotAccountRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateBotAccountRequest>(
          CreateBotAccountRequest.$_createMessage);
  static CreateBotAccountRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get botId => $_getSZ(0);
  @$pb.TagNumber(1)
  set botId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBotId() => $_has(0);
  @$pb.TagNumber(1)
  void clearBotId() => $_clearField(1);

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
  $core.String get avatarUrl => $_getSZ(3);
  @$pb.TagNumber(4)
  set avatarUrl($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAvatarUrl() => $_has(3);
  @$pb.TagNumber(4)
  void clearAvatarUrl() => $_clearField(4);
}

/// user 提供账号注册、登录、会话管理以及用户资料维护。
class userApi {
  final $pb.RpcClient _client;

  userApi(this._client);

  $async.Future<ProfileResponse> createBotAccount(
          $pb.ClientContext? ctx, CreateBotAccountRequest request) =>
      _client.invoke<ProfileResponse>(
          ctx, 'user', 'CreateBotAccount', request, ProfileResponse());
  $async.Future<AuthResponse> register(
          $pb.ClientContext? ctx, RegisterRequest request) =>
      _client.invoke<AuthResponse>(
          ctx, 'user', 'Register', request, AuthResponse());
  $async.Future<AuthResponse> login(
          $pb.ClientContext? ctx, LoginRequest request) =>
      _client.invoke<AuthResponse>(
          ctx, 'user', 'Login', request, AuthResponse());
  $async.Future<LogoutResponse> logout(
          $pb.ClientContext? ctx, LogoutRequest request) =>
      _client.invoke<LogoutResponse>(
          ctx, 'user', 'Logout', request, LogoutResponse());
  $async.Future<SearchProfilesResponse> searchProfiles(
          $pb.ClientContext? ctx, SearchProfilesRequest request) =>
      _client.invoke<SearchProfilesResponse>(
          ctx, 'user', 'SearchProfiles', request, SearchProfilesResponse());
  $async.Future<ContactQRResponse> issueContactQR(
          $pb.ClientContext? ctx, IssueContactQRRequest request) =>
      _client.invoke<ContactQRResponse>(
          ctx, 'user', 'IssueContactQR', request, ContactQRResponse());
  $async.Future<ProfileResponse> resolveContactQR(
          $pb.ClientContext? ctx, ResolveContactQRRequest request) =>
      _client.invoke<ProfileResponse>(
          ctx, 'user', 'ResolveContactQR', request, ProfileResponse());
  $async.Future<AllowedPeersResponse> allowedPeers(
          $pb.ClientContext? ctx, AllowedPeersRequest request) =>
      _client.invoke<AllowedPeersResponse>(
          ctx, 'user', 'AllowedPeers', request, AllowedPeersResponse());
  $async.Future<ProfileResponse> getProfile(
          $pb.ClientContext? ctx, GetProfileRequest request) =>
      _client.invoke<ProfileResponse>(
          ctx, 'user', 'GetProfile', request, ProfileResponse());
  $async.Future<MyProfileResponse> getMyProfile(
          $pb.ClientContext? ctx, GetMyProfileRequest request) =>
      _client.invoke<MyProfileResponse>(
          ctx, 'user', 'GetMyProfile', request, MyProfileResponse());
  $async.Future<ProfileResponse> updateProfile(
          $pb.ClientContext? ctx, UpdateProfileRequest request) =>
      _client.invoke<ProfileResponse>(
          ctx, 'user', 'UpdateProfile', request, ProfileResponse());
  $async.Future<ApplyAvatarUploadResponse> applyAvatarUpload(
          $pb.ClientContext? ctx, ApplyAvatarUploadRequest request) =>
      _client.invoke<ApplyAvatarUploadResponse>(ctx, 'user',
          'ApplyAvatarUpload', request, ApplyAvatarUploadResponse());
  $async.Future<ProfileResponse> setAvatar(
          $pb.ClientContext? ctx, SetAvatarRequest request) =>
      _client.invoke<ProfileResponse>(
          ctx, 'user', 'SetAvatar', request, ProfileResponse());
  $async.Future<InspectSessionResponse> inspectSession(
          $pb.ClientContext? ctx, InspectSessionRequest request) =>
      _client.invoke<InspectSessionResponse>(
          ctx, 'user', 'InspectSession', request, InspectSessionResponse());
  $async.Future<ActiveSessionDevicesResponse> listActiveSessionDevices(
          $pb.ClientContext? ctx, ActiveSessionDevicesRequest request) =>
      _client.invoke<ActiveSessionDevicesResponse>(ctx, 'user',
          'ListActiveSessionDevices', request, ActiveSessionDevicesResponse());
  $async.Future<AuthResponse> refreshSession(
          $pb.ClientContext? ctx, RefreshSessionRequest request) =>
      _client.invoke<AuthResponse>(
          ctx, 'user', 'RefreshSession', request, AuthResponse());
  $async.Future<ChatDefaultsResponse> getChatDefaults(
          $pb.ClientContext? ctx, GetChatDefaultsRequest request) =>
      _client.invoke<ChatDefaultsResponse>(
          ctx, 'user', 'GetChatDefaults', request, ChatDefaultsResponse());
  $async.Future<ChatDefaultsResponse> setChatDefaults(
          $pb.ClientContext? ctx, SetChatDefaultsRequest request) =>
      _client.invoke<ChatDefaultsResponse>(
          ctx, 'user', 'SetChatDefaults', request, ChatDefaultsResponse());
  $async.Future<PreferencesResponse> getConversationPreferences(
          $pb.ClientContext? ctx, GetConversationPreferencesRequest request) =>
      _client.invoke<PreferencesResponse>(ctx, 'user',
          'GetConversationPreferences', request, PreferencesResponse());
  $async.Future<PreferencesResponse> setConversationPreferences(
          $pb.ClientContext? ctx, SetConversationPreferencesRequest request) =>
      _client.invoke<PreferencesResponse>(ctx, 'user',
          'SetConversationPreferences', request, PreferencesResponse());
  $async.Future<BlockedUsersResponse> listBlockedUsers(
          $pb.ClientContext? ctx, ListBlockedUsersRequest request) =>
      _client.invoke<BlockedUsersResponse>(
          ctx, 'user', 'ListBlockedUsers', request, BlockedUsersResponse());
  $async.Future<ChatPolicyResponse> getChatPolicy(
          $pb.ClientContext? ctx, ChatPolicyRequest request) =>
      _client.invoke<ChatPolicyResponse>(
          ctx, 'user', 'GetChatPolicy', request, ChatPolicyResponse());
  $async.Future<AdminUserResponse> adminGetUser(
          $pb.ClientContext? ctx, AdminGetUserRequest request) =>
      _client.invoke<AdminUserResponse>(
          ctx, 'user', 'AdminGetUser', request, AdminUserResponse());
  $async.Future<AdminUsersResponse> adminListUsers(
          $pb.ClientContext? ctx, AdminListUsersRequest request) =>
      _client.invoke<AdminUsersResponse>(
          ctx, 'user', 'AdminListUsers', request, AdminUsersResponse());
  $async.Future<AdminUserResponse> adminUpdateUser(
          $pb.ClientContext? ctx, AdminUpdateUserRequest request) =>
      _client.invoke<AdminUserResponse>(
          ctx, 'user', 'AdminUpdateUser', request, AdminUserResponse());
  $async.Future<InvitationCodesResponse> adminGenerateInvitationCodes(
          $pb.ClientContext? ctx,
          AdminGenerateInvitationCodesRequest request) =>
      _client.invoke<InvitationCodesResponse>(ctx, 'user',
          'AdminGenerateInvitationCodes', request, InvitationCodesResponse());
  $async.Future<InvitationCodesResponse> adminListInvitationCodes(
          $pb.ClientContext? ctx, AdminListInvitationCodesRequest request) =>
      _client.invoke<InvitationCodesResponse>(ctx, 'user',
          'AdminListInvitationCodes', request, InvitationCodesResponse());
  $async.Future<InvitationCodeResponse> adminDisableInvitationCode(
          $pb.ClientContext? ctx, AdminDisableInvitationCodeRequest request) =>
      _client.invoke<InvitationCodeResponse>(ctx, 'user',
          'AdminDisableInvitationCode', request, InvitationCodeResponse());
  $async.Future<$1.DeliveryResponse> handleNotification(
          $pb.ClientContext? ctx, $1.DeliveryRequest request) =>
      _client.invoke<$1.DeliveryResponse>(
          ctx, 'user', 'HandleNotification', request, $1.DeliveryResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
