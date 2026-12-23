// This is a generated file - do not edit.
//
// Generated from bot/api.proto.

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
import '../infra/mq/api.pb.dart' as $3;
import '../media/api.pb.dart' as $1;
import '../message/api.pb.dart' as $2;
import 'api.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class AdminRequest extends $pb.GeneratedMessage {
  factory AdminRequest({
    $core.String? account,
    $core.String? password,
    $core.String? name,
    $fixnum.Int64? merchantId,
    $core.String? botId,
    $core.bool? disabled,
    $core.String? eventId,
  }) {
    final result = AdminRequest._();
    if (account != null) result.account = account;
    if (password != null) result.password = password;
    if (name != null) result.name = name;
    if (merchantId != null) result.merchantId = merchantId;
    if (botId != null) result.botId = botId;
    if (disabled != null) result.disabled = disabled;
    if (eventId != null) result.eventId = eventId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: AdminRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'account')
    ..aOS(2, _omitFieldNames ? '' : 'password')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aInt64(4, _omitFieldNames ? '' : 'merchantId')
    ..aOS(5, _omitFieldNames ? '' : 'botId')
    ..aOB(6, _omitFieldNames ? '' : 'disabled')
    ..aOS(7, _omitFieldNames ? '' : 'eventId')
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
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get merchantId => $_getI64(3);
  @$pb.TagNumber(4)
  set merchantId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMerchantId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMerchantId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get botId => $_getSZ(4);
  @$pb.TagNumber(5)
  set botId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBotId() => $_has(4);
  @$pb.TagNumber(5)
  void clearBotId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get disabled => $_getBF(5);
  @$pb.TagNumber(6)
  set disabled($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDisabled() => $_has(5);
  @$pb.TagNumber(6)
  void clearDisabled() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get eventId => $_getSZ(6);
  @$pb.TagNumber(7)
  set eventId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasEventId() => $_has(6);
  @$pb.TagNumber(7)
  void clearEventId() => $_clearField(7);
}

class AdminResponse extends $pb.GeneratedMessage {
  factory AdminResponse({
    $0.Status? status,
    $fixnum.Int64? merchantId,
  }) {
    final result = AdminResponse._();
    if (status != null) result.status = status;
    if (merchantId != null) result.merchantId = merchantId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: AdminResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'merchantId')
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
  $fixnum.Int64 get merchantId => $_getI64(1);
  @$pb.TagNumber(2)
  set merchantId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMerchantId() => $_has(1);
  @$pb.TagNumber(2)
  void clearMerchantId() => $_clearField(2);
}

class SessionRequest extends $pb.GeneratedMessage {
  factory SessionRequest({
    $core.String? sessionToken,
  }) {
    final result = SessionRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  SessionRequest._();

  factory SessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionRequest()..mergeFromBuffer(data, registry);
  factory SessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SessionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: SessionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionRequest copyWith(void Function(SessionRequest) updates) =>
      super.copyWith((message) => updates(message as SessionRequest))
          as SessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SessionRequest() / SessionRequest.new instead')
  static SessionRequest create() => SessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => SessionRequest._();
  @$core.override
  SessionRequest createEmptyInstance() => SessionRequest._();
  @$core.pragma('dart2js:noInline')
  static SessionRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SessionRequest>(
          SessionRequest.$_createMessage);
  static SessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

class MerchantLoginRequest extends $pb.GeneratedMessage {
  factory MerchantLoginRequest({
    $core.String? account,
    $core.String? password,
  }) {
    final result = MerchantLoginRequest._();
    if (account != null) result.account = account;
    if (password != null) result.password = password;
    return result;
  }

  MerchantLoginRequest._();

  factory MerchantLoginRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MerchantLoginRequest()..mergeFromBuffer(data, registry);
  factory MerchantLoginRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MerchantLoginRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MerchantLoginRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: MerchantLoginRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'account')
    ..aOS(2, _omitFieldNames ? '' : 'password')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MerchantLoginRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MerchantLoginRequest copyWith(void Function(MerchantLoginRequest) updates) =>
      super.copyWith((message) => updates(message as MerchantLoginRequest))
          as MerchantLoginRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use MerchantLoginRequest() / MerchantLoginRequest.new instead')
  static MerchantLoginRequest create() => MerchantLoginRequest._();
  static $pb.GeneratedMessage $_createMessage() => MerchantLoginRequest._();
  @$core.override
  MerchantLoginRequest createEmptyInstance() => MerchantLoginRequest._();
  @$core.pragma('dart2js:noInline')
  static MerchantLoginRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MerchantLoginRequest>(
          MerchantLoginRequest.$_createMessage);
  static MerchantLoginRequest? _defaultInstance;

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
}

class CredentialResponse extends $pb.GeneratedMessage {
  factory CredentialResponse({
    $0.Status? status,
    $core.String? sessionToken,
    $fixnum.Int64? id,
  }) {
    final result = CredentialResponse._();
    if (status != null) result.status = status;
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (id != null) result.id = id;
    return result;
  }

  CredentialResponse._();

  factory CredentialResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CredentialResponse()..mergeFromBuffer(data, registry);
  factory CredentialResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CredentialResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CredentialResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: CredentialResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(3, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CredentialResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CredentialResponse copyWith(void Function(CredentialResponse) updates) =>
      super.copyWith((message) => updates(message as CredentialResponse))
          as CredentialResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CredentialResponse() / CredentialResponse.new instead')
  static CredentialResponse create() => CredentialResponse._();
  static $pb.GeneratedMessage $_createMessage() => CredentialResponse._();
  @$core.override
  CredentialResponse createEmptyInstance() => CredentialResponse._();
  @$core.pragma('dart2js:noInline')
  static CredentialResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CredentialResponse>(
          CredentialResponse.$_createMessage);
  static CredentialResponse? _defaultInstance;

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
  $core.String get sessionToken => $_getSZ(1);
  @$pb.TagNumber(2)
  set sessionToken($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSessionToken() => $_has(1);
  @$pb.TagNumber(2)
  void clearSessionToken() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get id => $_getI64(2);
  @$pb.TagNumber(3)
  set id($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasId() => $_has(2);
  @$pb.TagNumber(3)
  void clearId() => $_clearField(3);
}

class Bot extends $pb.GeneratedMessage {
  factory Bot({
    $core.String? botId,
    $core.String? username,
    $core.String? name,
    $core.String? description,
    $core.String? merchant,
    $core.String? avatarUrl,
    $core.bool? listed,
    $core.bool? disabled,
    $core.bool? canReadAll,
    $core.bool? canSendMessage,
    $core.String? category,
  }) {
    final result = Bot._();
    if (botId != null) result.botId = botId;
    if (username != null) result.username = username;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (merchant != null) result.merchant = merchant;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (listed != null) result.listed = listed;
    if (disabled != null) result.disabled = disabled;
    if (canReadAll != null) result.canReadAll = canReadAll;
    if (canSendMessage != null) result.canSendMessage = canSendMessage;
    if (category != null) result.category = category;
    return result;
  }

  Bot._();

  factory Bot.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Bot()..mergeFromBuffer(data, registry);
  factory Bot.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Bot()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Bot',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: Bot.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'botId')
    ..aOS(2, _omitFieldNames ? '' : 'username')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'description')
    ..aOS(5, _omitFieldNames ? '' : 'merchant')
    ..aOS(6, _omitFieldNames ? '' : 'avatarUrl')
    ..aOB(7, _omitFieldNames ? '' : 'listed')
    ..aOB(8, _omitFieldNames ? '' : 'disabled')
    ..aOB(9, _omitFieldNames ? '' : 'canReadAll')
    ..aOB(10, _omitFieldNames ? '' : 'canSendMessage')
    ..aOS(11, _omitFieldNames ? '' : 'category')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Bot clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Bot copyWith(void Function(Bot) updates) =>
      super.copyWith((message) => updates(message as Bot)) as Bot;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Bot() / Bot.new instead')
  static Bot create() => Bot._();
  static $pb.GeneratedMessage $_createMessage() => Bot._();
  @$core.override
  Bot createEmptyInstance() => Bot._();
  @$core.pragma('dart2js:noInline')
  static Bot getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Bot>(Bot.$_createMessage);
  static Bot? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get botId => $_getSZ(0);
  @$pb.TagNumber(1)
  set botId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBotId() => $_has(0);
  @$pb.TagNumber(1)
  void clearBotId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get username => $_getSZ(1);
  @$pb.TagNumber(2)
  set username($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUsername() => $_has(1);
  @$pb.TagNumber(2)
  void clearUsername() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get description => $_getSZ(3);
  @$pb.TagNumber(4)
  set description($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDescription() => $_has(3);
  @$pb.TagNumber(4)
  void clearDescription() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get merchant => $_getSZ(4);
  @$pb.TagNumber(5)
  set merchant($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMerchant() => $_has(4);
  @$pb.TagNumber(5)
  void clearMerchant() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get avatarUrl => $_getSZ(5);
  @$pb.TagNumber(6)
  set avatarUrl($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAvatarUrl() => $_has(5);
  @$pb.TagNumber(6)
  void clearAvatarUrl() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get listed => $_getBF(6);
  @$pb.TagNumber(7)
  set listed($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasListed() => $_has(6);
  @$pb.TagNumber(7)
  void clearListed() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get disabled => $_getBF(7);
  @$pb.TagNumber(8)
  set disabled($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDisabled() => $_has(7);
  @$pb.TagNumber(8)
  void clearDisabled() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get canReadAll => $_getBF(8);
  @$pb.TagNumber(9)
  set canReadAll($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasCanReadAll() => $_has(8);
  @$pb.TagNumber(9)
  void clearCanReadAll() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.bool get canSendMessage => $_getBF(9);
  @$pb.TagNumber(10)
  set canSendMessage($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasCanSendMessage() => $_has(9);
  @$pb.TagNumber(10)
  void clearCanSendMessage() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get category => $_getSZ(10);
  @$pb.TagNumber(11)
  set category($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasCategory() => $_has(10);
  @$pb.TagNumber(11)
  void clearCategory() => $_clearField(11);
}

class CreateBotRequest extends $pb.GeneratedMessage {
  factory CreateBotRequest({
    $core.String? sessionToken,
    $core.String? username,
    $core.String? name,
    $core.String? description,
    $core.String? avatarUrl,
    $core.String? webhookUrl,
    $core.bool? canReadAll,
    $core.bool? canSendMessage,
    $core.String? category,
  }) {
    final result = CreateBotRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (username != null) result.username = username;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (webhookUrl != null) result.webhookUrl = webhookUrl;
    if (canReadAll != null) result.canReadAll = canReadAll;
    if (canSendMessage != null) result.canSendMessage = canSendMessage;
    if (category != null) result.category = category;
    return result;
  }

  CreateBotRequest._();

  factory CreateBotRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBotRequest()..mergeFromBuffer(data, registry);
  factory CreateBotRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateBotRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateBotRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: CreateBotRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'username')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'description')
    ..aOS(5, _omitFieldNames ? '' : 'avatarUrl')
    ..aOS(6, _omitFieldNames ? '' : 'webhookUrl')
    ..aOB(7, _omitFieldNames ? '' : 'canReadAll')
    ..aOB(8, _omitFieldNames ? '' : 'canSendMessage')
    ..aOS(9, _omitFieldNames ? '' : 'category')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBotRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateBotRequest copyWith(void Function(CreateBotRequest) updates) =>
      super.copyWith((message) => updates(message as CreateBotRequest))
          as CreateBotRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CreateBotRequest() / CreateBotRequest.new instead')
  static CreateBotRequest create() => CreateBotRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateBotRequest._();
  @$core.override
  CreateBotRequest createEmptyInstance() => CreateBotRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateBotRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CreateBotRequest>(
          CreateBotRequest.$_createMessage);
  static CreateBotRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get username => $_getSZ(1);
  @$pb.TagNumber(2)
  set username($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUsername() => $_has(1);
  @$pb.TagNumber(2)
  void clearUsername() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get description => $_getSZ(3);
  @$pb.TagNumber(4)
  set description($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDescription() => $_has(3);
  @$pb.TagNumber(4)
  void clearDescription() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get avatarUrl => $_getSZ(4);
  @$pb.TagNumber(5)
  set avatarUrl($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAvatarUrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearAvatarUrl() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get webhookUrl => $_getSZ(5);
  @$pb.TagNumber(6)
  set webhookUrl($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasWebhookUrl() => $_has(5);
  @$pb.TagNumber(6)
  void clearWebhookUrl() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get canReadAll => $_getBF(6);
  @$pb.TagNumber(7)
  set canReadAll($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCanReadAll() => $_has(6);
  @$pb.TagNumber(7)
  void clearCanReadAll() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get canSendMessage => $_getBF(7);
  @$pb.TagNumber(8)
  set canSendMessage($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasCanSendMessage() => $_has(7);
  @$pb.TagNumber(8)
  void clearCanSendMessage() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get category => $_getSZ(8);
  @$pb.TagNumber(9)
  set category($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasCategory() => $_has(8);
  @$pb.TagNumber(9)
  void clearCategory() => $_clearField(9);
}

class UpdateBotRequest extends $pb.GeneratedMessage {
  factory UpdateBotRequest({
    $core.String? sessionToken,
    $core.String? botId,
    $core.String? name,
    $core.String? description,
    $core.String? avatarUrl,
    $core.String? category,
  }) {
    final result = UpdateBotRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (botId != null) result.botId = botId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (category != null) result.category = category;
    return result;
  }

  UpdateBotRequest._();

  factory UpdateBotRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateBotRequest()..mergeFromBuffer(data, registry);
  factory UpdateBotRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateBotRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateBotRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: UpdateBotRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'description')
    ..aOS(5, _omitFieldNames ? '' : 'avatarUrl')
    ..aOS(6, _omitFieldNames ? '' : 'category')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateBotRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateBotRequest copyWith(void Function(UpdateBotRequest) updates) =>
      super.copyWith((message) => updates(message as UpdateBotRequest))
          as UpdateBotRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UpdateBotRequest() / UpdateBotRequest.new instead')
  static UpdateBotRequest create() => UpdateBotRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpdateBotRequest._();
  @$core.override
  UpdateBotRequest createEmptyInstance() => UpdateBotRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateBotRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UpdateBotRequest>(
          UpdateBotRequest.$_createMessage);
  static UpdateBotRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get description => $_getSZ(3);
  @$pb.TagNumber(4)
  set description($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDescription() => $_has(3);
  @$pb.TagNumber(4)
  void clearDescription() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get avatarUrl => $_getSZ(4);
  @$pb.TagNumber(5)
  set avatarUrl($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAvatarUrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearAvatarUrl() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get category => $_getSZ(5);
  @$pb.TagNumber(6)
  set category($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCategory() => $_has(5);
  @$pb.TagNumber(6)
  void clearCategory() => $_clearField(6);
}

class ManageRequest extends $pb.GeneratedMessage {
  factory ManageRequest({
    $core.String? sessionToken,
    $core.String? botId,
  }) {
    final result = ManageRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (botId != null) result.botId = botId;
    return result;
  }

  ManageRequest._();

  factory ManageRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ManageRequest()..mergeFromBuffer(data, registry);
  factory ManageRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ManageRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ManageRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ManageRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ManageRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ManageRequest copyWith(void Function(ManageRequest) updates) =>
      super.copyWith((message) => updates(message as ManageRequest))
          as ManageRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ManageRequest() / ManageRequest.new instead')
  static ManageRequest create() => ManageRequest._();
  static $pb.GeneratedMessage $_createMessage() => ManageRequest._();
  @$core.override
  ManageRequest createEmptyInstance() => ManageRequest._();
  @$core.pragma('dart2js:noInline')
  static ManageRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ManageRequest>(
          ManageRequest.$_createMessage);
  static ManageRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);
}

class ListingRequest extends $pb.GeneratedMessage {
  factory ListingRequest({
    $core.String? sessionToken,
    $core.String? botId,
    $core.bool? listed,
    $core.bool? disabled,
    $core.String? webhookUrl,
  }) {
    final result = ListingRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (botId != null) result.botId = botId;
    if (listed != null) result.listed = listed;
    if (disabled != null) result.disabled = disabled;
    if (webhookUrl != null) result.webhookUrl = webhookUrl;
    return result;
  }

  ListingRequest._();

  factory ListingRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListingRequest()..mergeFromBuffer(data, registry);
  factory ListingRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListingRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListingRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ListingRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..aOB(3, _omitFieldNames ? '' : 'listed')
    ..aOB(4, _omitFieldNames ? '' : 'disabled')
    ..aOS(5, _omitFieldNames ? '' : 'webhookUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListingRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListingRequest copyWith(void Function(ListingRequest) updates) =>
      super.copyWith((message) => updates(message as ListingRequest))
          as ListingRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListingRequest() / ListingRequest.new instead')
  static ListingRequest create() => ListingRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListingRequest._();
  @$core.override
  ListingRequest createEmptyInstance() => ListingRequest._();
  @$core.pragma('dart2js:noInline')
  static ListingRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListingRequest>(
          ListingRequest.$_createMessage);
  static ListingRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get listed => $_getBF(2);
  @$pb.TagNumber(3)
  set listed($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasListed() => $_has(2);
  @$pb.TagNumber(3)
  void clearListed() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get disabled => $_getBF(3);
  @$pb.TagNumber(4)
  set disabled($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDisabled() => $_has(3);
  @$pb.TagNumber(4)
  void clearDisabled() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get webhookUrl => $_getSZ(4);
  @$pb.TagNumber(5)
  set webhookUrl($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasWebhookUrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearWebhookUrl() => $_clearField(5);
}

class MarketRequest extends $pb.GeneratedMessage {
  factory MarketRequest({
    $core.String? sessionToken,
    $core.String? query,
    $core.String? category,
  }) {
    final result = MarketRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (query != null) result.query = query;
    if (category != null) result.category = category;
    return result;
  }

  MarketRequest._();

  factory MarketRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MarketRequest()..mergeFromBuffer(data, registry);
  factory MarketRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MarketRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MarketRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: MarketRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'query')
    ..aOS(3, _omitFieldNames ? '' : 'category')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MarketRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MarketRequest copyWith(void Function(MarketRequest) updates) =>
      super.copyWith((message) => updates(message as MarketRequest))
          as MarketRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MarketRequest() / MarketRequest.new instead')
  static MarketRequest create() => MarketRequest._();
  static $pb.GeneratedMessage $_createMessage() => MarketRequest._();
  @$core.override
  MarketRequest createEmptyInstance() => MarketRequest._();
  @$core.pragma('dart2js:noInline')
  static MarketRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MarketRequest>(
          MarketRequest.$_createMessage);
  static MarketRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get query => $_getSZ(1);
  @$pb.TagNumber(2)
  set query($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasQuery() => $_has(1);
  @$pb.TagNumber(2)
  void clearQuery() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get category => $_getSZ(2);
  @$pb.TagNumber(3)
  set category($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCategory() => $_has(2);
  @$pb.TagNumber(3)
  void clearCategory() => $_clearField(3);
}

class BotResponse extends $pb.GeneratedMessage {
  factory BotResponse({
    $0.Status? status,
    Bot? bot,
    $core.String? token,
    $core.String? webhookSecret,
  }) {
    final result = BotResponse._();
    if (status != null) result.status = status;
    if (bot != null) result.bot = bot;
    if (token != null) result.token = token;
    if (webhookSecret != null) result.webhookSecret = webhookSecret;
    return result;
  }

  BotResponse._();

  factory BotResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotResponse()..mergeFromBuffer(data, registry);
  factory BotResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BotResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: BotResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Bot>(2, _omitFieldNames ? '' : 'bot', subBuilder: Bot.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'token')
    ..aOS(4, _omitFieldNames ? '' : 'webhookSecret')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotResponse copyWith(void Function(BotResponse) updates) =>
      super.copyWith((message) => updates(message as BotResponse))
          as BotResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BotResponse() / BotResponse.new instead')
  static BotResponse create() => BotResponse._();
  static $pb.GeneratedMessage $_createMessage() => BotResponse._();
  @$core.override
  BotResponse createEmptyInstance() => BotResponse._();
  @$core.pragma('dart2js:noInline')
  static BotResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BotResponse>(
          BotResponse.$_createMessage);
  static BotResponse? _defaultInstance;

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
  Bot get bot => $_getN(1);
  @$pb.TagNumber(2)
  set bot(Bot value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasBot() => $_has(1);
  @$pb.TagNumber(2)
  void clearBot() => $_clearField(2);
  @$pb.TagNumber(2)
  Bot ensureBot() => $_ensure(1);

  @$pb.TagNumber(3)
  $core.String get token => $_getSZ(2);
  @$pb.TagNumber(3)
  set token($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasToken() => $_has(2);
  @$pb.TagNumber(3)
  void clearToken() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get webhookSecret => $_getSZ(3);
  @$pb.TagNumber(4)
  set webhookSecret($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasWebhookSecret() => $_has(3);
  @$pb.TagNumber(4)
  void clearWebhookSecret() => $_clearField(4);
}

class BotsResponse extends $pb.GeneratedMessage {
  factory BotsResponse({
    $0.Status? status,
    $core.Iterable<Bot>? bots,
  }) {
    final result = BotsResponse._();
    if (status != null) result.status = status;
    if (bots != null) result.bots.addAll(bots);
    return result;
  }

  BotsResponse._();

  factory BotsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotsResponse()..mergeFromBuffer(data, registry);
  factory BotsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BotsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: BotsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Bot>(2, _omitFieldNames ? '' : 'bots',
        subBuilder: Bot.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotsResponse copyWith(void Function(BotsResponse) updates) =>
      super.copyWith((message) => updates(message as BotsResponse))
          as BotsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BotsResponse() / BotsResponse.new instead')
  static BotsResponse create() => BotsResponse._();
  static $pb.GeneratedMessage $_createMessage() => BotsResponse._();
  @$core.override
  BotsResponse createEmptyInstance() => BotsResponse._();
  @$core.pragma('dart2js:noInline')
  static BotsResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BotsResponse>(
          BotsResponse.$_createMessage);
  static BotsResponse? _defaultInstance;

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
  $pb.PbList<Bot> get bots => $_getList(1);
}

class InviteRequest extends $pb.GeneratedMessage {
  factory InviteRequest({
    $core.String? sessionToken,
    $core.String? botId,
    $core.String? invitationCode,
    $fixnum.Int64? maxUses,
    $fixnum.Int64? expiresAtMs,
    $core.String? scope,
  }) {
    final result = InviteRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (botId != null) result.botId = botId;
    if (invitationCode != null) result.invitationCode = invitationCode;
    if (maxUses != null) result.maxUses = maxUses;
    if (expiresAtMs != null) result.expiresAtMs = expiresAtMs;
    if (scope != null) result.scope = scope;
    return result;
  }

  InviteRequest._();

  factory InviteRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InviteRequest()..mergeFromBuffer(data, registry);
  factory InviteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InviteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InviteRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: InviteRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..aOS(3, _omitFieldNames ? '' : 'invitationCode')
    ..aInt64(4, _omitFieldNames ? '' : 'maxUses')
    ..aInt64(5, _omitFieldNames ? '' : 'expiresAtMs')
    ..aOS(6, _omitFieldNames ? '' : 'scope')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InviteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InviteRequest copyWith(void Function(InviteRequest) updates) =>
      super.copyWith((message) => updates(message as InviteRequest))
          as InviteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InviteRequest() / InviteRequest.new instead')
  static InviteRequest create() => InviteRequest._();
  static $pb.GeneratedMessage $_createMessage() => InviteRequest._();
  @$core.override
  InviteRequest createEmptyInstance() => InviteRequest._();
  @$core.pragma('dart2js:noInline')
  static InviteRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InviteRequest>(
          InviteRequest.$_createMessage);
  static InviteRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get invitationCode => $_getSZ(2);
  @$pb.TagNumber(3)
  set invitationCode($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInvitationCode() => $_has(2);
  @$pb.TagNumber(3)
  void clearInvitationCode() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get maxUses => $_getI64(3);
  @$pb.TagNumber(4)
  set maxUses($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMaxUses() => $_has(3);
  @$pb.TagNumber(4)
  void clearMaxUses() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get expiresAtMs => $_getI64(4);
  @$pb.TagNumber(5)
  set expiresAtMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExpiresAtMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpiresAtMs() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get scope => $_getSZ(5);
  @$pb.TagNumber(6)
  set scope($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasScope() => $_has(5);
  @$pb.TagNumber(6)
  void clearScope() => $_clearField(6);
}

class InvitationResponse extends $pb.GeneratedMessage {
  factory InvitationResponse({
    $0.Status? status,
    $core.String? invitationCode,
  }) {
    final result = InvitationResponse._();
    if (status != null) result.status = status;
    if (invitationCode != null) result.invitationCode = invitationCode;
    return result;
  }

  InvitationResponse._();

  factory InvitationResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationResponse()..mergeFromBuffer(data, registry);
  factory InvitationResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvitationResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvitationResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: InvitationResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'invitationCode')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvitationResponse copyWith(void Function(InvitationResponse) updates) =>
      super.copyWith((message) => updates(message as InvitationResponse))
          as InvitationResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InvitationResponse() / InvitationResponse.new instead')
  static InvitationResponse create() => InvitationResponse._();
  static $pb.GeneratedMessage $_createMessage() => InvitationResponse._();
  @$core.override
  InvitationResponse createEmptyInstance() => InvitationResponse._();
  @$core.pragma('dart2js:noInline')
  static InvitationResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InvitationResponse>(
          InvitationResponse.$_createMessage);
  static InvitationResponse? _defaultInstance;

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
  $core.String get invitationCode => $_getSZ(1);
  @$pb.TagNumber(2)
  set invitationCode($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInvitationCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearInvitationCode() => $_clearField(2);
}

class InstallRequest extends $pb.GeneratedMessage {
  factory InstallRequest({
    $core.String? sessionToken,
    $core.String? botId,
    $core.String? groupId,
    $core.String? invitationCode,
    ReceiveMode? receiveMode,
    $core.bool? canSendMessage,
    $core.String? requestId,
    $core.String? installationId,
  }) {
    final result = InstallRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (botId != null) result.botId = botId;
    if (groupId != null) result.groupId = groupId;
    if (invitationCode != null) result.invitationCode = invitationCode;
    if (receiveMode != null) result.receiveMode = receiveMode;
    if (canSendMessage != null) result.canSendMessage = canSendMessage;
    if (requestId != null) result.requestId = requestId;
    if (installationId != null) result.installationId = installationId;
    return result;
  }

  InstallRequest._();

  factory InstallRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InstallRequest()..mergeFromBuffer(data, registry);
  factory InstallRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InstallRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InstallRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: InstallRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aOS(4, _omitFieldNames ? '' : 'invitationCode')
    ..aE<ReceiveMode>(5, _omitFieldNames ? '' : 'receiveMode',
        enumValues: ReceiveMode.values)
    ..aOB(6, _omitFieldNames ? '' : 'canSendMessage')
    ..aOS(7, _omitFieldNames ? '' : 'requestId')
    ..aOS(8, _omitFieldNames ? '' : 'installationId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InstallRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InstallRequest copyWith(void Function(InstallRequest) updates) =>
      super.copyWith((message) => updates(message as InstallRequest))
          as InstallRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InstallRequest() / InstallRequest.new instead')
  static InstallRequest create() => InstallRequest._();
  static $pb.GeneratedMessage $_createMessage() => InstallRequest._();
  @$core.override
  InstallRequest createEmptyInstance() => InstallRequest._();
  @$core.pragma('dart2js:noInline')
  static InstallRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InstallRequest>(
          InstallRequest.$_createMessage);
  static InstallRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get groupId => $_getSZ(2);
  @$pb.TagNumber(3)
  set groupId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGroupId() => $_has(2);
  @$pb.TagNumber(3)
  void clearGroupId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get invitationCode => $_getSZ(3);
  @$pb.TagNumber(4)
  set invitationCode($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasInvitationCode() => $_has(3);
  @$pb.TagNumber(4)
  void clearInvitationCode() => $_clearField(4);

  @$pb.TagNumber(5)
  ReceiveMode get receiveMode => $_getN(4);
  @$pb.TagNumber(5)
  set receiveMode(ReceiveMode value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasReceiveMode() => $_has(4);
  @$pb.TagNumber(5)
  void clearReceiveMode() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get canSendMessage => $_getBF(5);
  @$pb.TagNumber(6)
  set canSendMessage($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCanSendMessage() => $_has(5);
  @$pb.TagNumber(6)
  void clearCanSendMessage() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get requestId => $_getSZ(6);
  @$pb.TagNumber(7)
  set requestId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRequestId() => $_has(6);
  @$pb.TagNumber(7)
  void clearRequestId() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get installationId => $_getSZ(7);
  @$pb.TagNumber(8)
  set installationId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasInstallationId() => $_has(7);
  @$pb.TagNumber(8)
  void clearInstallationId() => $_clearField(8);
}

class Installation extends $pb.GeneratedMessage {
  factory Installation({
    $core.String? installationId,
    Bot? bot,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    ReceiveMode? receiveMode,
    $core.bool? canSendMessage,
    $core.String? conversationId,
    $core.String? conversationType,
  }) {
    final result = Installation._();
    if (installationId != null) result.installationId = installationId;
    if (bot != null) result.bot = bot;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (receiveMode != null) result.receiveMode = receiveMode;
    if (canSendMessage != null) result.canSendMessage = canSendMessage;
    if (conversationId != null) result.conversationId = conversationId;
    if (conversationType != null) result.conversationType = conversationType;
    return result;
  }

  Installation._();

  factory Installation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Installation()..mergeFromBuffer(data, registry);
  factory Installation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Installation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Installation',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: Installation.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'installationId')
    ..aOM<Bot>(2, _omitFieldNames ? '' : 'bot', subBuilder: Bot.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'peerId')
    ..aOS(4, _omitFieldNames ? '' : 'groupId')
    ..aE<ReceiveMode>(5, _omitFieldNames ? '' : 'receiveMode',
        enumValues: ReceiveMode.values)
    ..aOB(6, _omitFieldNames ? '' : 'canSendMessage')
    ..aOS(7, _omitFieldNames ? '' : 'conversationId')
    ..aOS(8, _omitFieldNames ? '' : 'conversationType')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Installation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Installation copyWith(void Function(Installation) updates) =>
      super.copyWith((message) => updates(message as Installation))
          as Installation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Installation() / Installation.new instead')
  static Installation create() => Installation._();
  static $pb.GeneratedMessage $_createMessage() => Installation._();
  @$core.override
  Installation createEmptyInstance() => Installation._();
  @$core.pragma('dart2js:noInline')
  static Installation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Installation>(
          Installation.$_createMessage);
  static Installation? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get installationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set installationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInstallationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearInstallationId() => $_clearField(1);

  @$pb.TagNumber(2)
  Bot get bot => $_getN(1);
  @$pb.TagNumber(2)
  set bot(Bot value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasBot() => $_has(1);
  @$pb.TagNumber(2)
  void clearBot() => $_clearField(2);
  @$pb.TagNumber(2)
  Bot ensureBot() => $_ensure(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get peerId => $_getI64(2);
  @$pb.TagNumber(3)
  set peerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeerId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get groupId => $_getSZ(3);
  @$pb.TagNumber(4)
  set groupId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGroupId() => $_has(3);
  @$pb.TagNumber(4)
  void clearGroupId() => $_clearField(4);

  @$pb.TagNumber(5)
  ReceiveMode get receiveMode => $_getN(4);
  @$pb.TagNumber(5)
  set receiveMode(ReceiveMode value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasReceiveMode() => $_has(4);
  @$pb.TagNumber(5)
  void clearReceiveMode() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get canSendMessage => $_getBF(5);
  @$pb.TagNumber(6)
  set canSendMessage($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCanSendMessage() => $_has(5);
  @$pb.TagNumber(6)
  void clearCanSendMessage() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get conversationId => $_getSZ(6);
  @$pb.TagNumber(7)
  set conversationId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasConversationId() => $_has(6);
  @$pb.TagNumber(7)
  void clearConversationId() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get conversationType => $_getSZ(7);
  @$pb.TagNumber(8)
  set conversationType($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasConversationType() => $_has(7);
  @$pb.TagNumber(8)
  void clearConversationType() => $_clearField(8);
}

class InstallationResponse extends $pb.GeneratedMessage {
  factory InstallationResponse({
    $0.Status? status,
    Installation? installation,
  }) {
    final result = InstallationResponse._();
    if (status != null) result.status = status;
    if (installation != null) result.installation = installation;
    return result;
  }

  InstallationResponse._();

  factory InstallationResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InstallationResponse()..mergeFromBuffer(data, registry);
  factory InstallationResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InstallationResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InstallationResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: InstallationResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Installation>(2, _omitFieldNames ? '' : 'installation',
        subBuilder: Installation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InstallationResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InstallationResponse copyWith(void Function(InstallationResponse) updates) =>
      super.copyWith((message) => updates(message as InstallationResponse))
          as InstallationResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InstallationResponse() / InstallationResponse.new instead')
  static InstallationResponse create() => InstallationResponse._();
  static $pb.GeneratedMessage $_createMessage() => InstallationResponse._();
  @$core.override
  InstallationResponse createEmptyInstance() => InstallationResponse._();
  @$core.pragma('dart2js:noInline')
  static InstallationResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InstallationResponse>(
          InstallationResponse.$_createMessage);
  static InstallationResponse? _defaultInstance;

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
  Installation get installation => $_getN(1);
  @$pb.TagNumber(2)
  set installation(Installation value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasInstallation() => $_has(1);
  @$pb.TagNumber(2)
  void clearInstallation() => $_clearField(2);
  @$pb.TagNumber(2)
  Installation ensureInstallation() => $_ensure(1);
}

class InstallationsResponse extends $pb.GeneratedMessage {
  factory InstallationsResponse({
    $0.Status? status,
    $core.Iterable<Installation>? installations,
  }) {
    final result = InstallationsResponse._();
    if (status != null) result.status = status;
    if (installations != null) result.installations.addAll(installations);
    return result;
  }

  InstallationsResponse._();

  factory InstallationsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InstallationsResponse()..mergeFromBuffer(data, registry);
  factory InstallationsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InstallationsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InstallationsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: InstallationsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Installation>(2, _omitFieldNames ? '' : 'installations',
        subBuilder: Installation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InstallationsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InstallationsResponse copyWith(
          void Function(InstallationsResponse) updates) =>
      super.copyWith((message) => updates(message as InstallationsResponse))
          as InstallationsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InstallationsResponse() / InstallationsResponse.new instead')
  static InstallationsResponse create() => InstallationsResponse._();
  static $pb.GeneratedMessage $_createMessage() => InstallationsResponse._();
  @$core.override
  InstallationsResponse createEmptyInstance() => InstallationsResponse._();
  @$core.pragma('dart2js:noInline')
  static InstallationsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InstallationsResponse>(
          InstallationsResponse.$_createMessage);
  static InstallationsResponse? _defaultInstance;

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
  $pb.PbList<Installation> get installations => $_getList(1);
}

class UploadResponse extends $pb.GeneratedMessage {
  factory UploadResponse({
    $0.Status? status,
    $1.Asset? asset,
    $fixnum.Int64? nextChunk,
    $core.String? uploadId,
    $fixnum.Int64? uploadDeadline,
    $fixnum.Int64? expiresAt,
    $core.List<$core.int>? aesKey,
    $1.Encryption? encryption,
    $core.Iterable<$1.UploadPart>? parts,
  }) {
    final result = UploadResponse._();
    if (status != null) result.status = status;
    if (asset != null) result.asset = asset;
    if (nextChunk != null) result.nextChunk = nextChunk;
    if (uploadId != null) result.uploadId = uploadId;
    if (uploadDeadline != null) result.uploadDeadline = uploadDeadline;
    if (expiresAt != null) result.expiresAt = expiresAt;
    if (aesKey != null) result.aesKey = aesKey;
    if (encryption != null) result.encryption = encryption;
    if (parts != null) result.parts.addAll(parts);
    return result;
  }

  UploadResponse._();

  factory UploadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadResponse()..mergeFromBuffer(data, registry);
  factory UploadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: UploadResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<$1.Asset>(2, _omitFieldNames ? '' : 'asset',
        subBuilder: $1.Asset.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextChunk')
    ..aOS(4, _omitFieldNames ? '' : 'uploadId')
    ..aInt64(5, _omitFieldNames ? '' : 'uploadDeadline')
    ..aInt64(6, _omitFieldNames ? '' : 'expiresAt')
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'aesKey', $pb.PbFieldType.OY)
    ..aOM<$1.Encryption>(8, _omitFieldNames ? '' : 'encryption',
        subBuilder: $1.Encryption.$_createMessage)
    ..pPM<$1.UploadPart>(9, _omitFieldNames ? '' : 'parts',
        subBuilder: $1.UploadPart.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadResponse copyWith(void Function(UploadResponse) updates) =>
      super.copyWith((message) => updates(message as UploadResponse))
          as UploadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadResponse() / UploadResponse.new instead')
  static UploadResponse create() => UploadResponse._();
  static $pb.GeneratedMessage $_createMessage() => UploadResponse._();
  @$core.override
  UploadResponse createEmptyInstance() => UploadResponse._();
  @$core.pragma('dart2js:noInline')
  static UploadResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UploadResponse>(
          UploadResponse.$_createMessage);
  static UploadResponse? _defaultInstance;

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
  $1.Asset get asset => $_getN(1);
  @$pb.TagNumber(2)
  set asset($1.Asset value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasAsset() => $_has(1);
  @$pb.TagNumber(2)
  void clearAsset() => $_clearField(2);
  @$pb.TagNumber(2)
  $1.Asset ensureAsset() => $_ensure(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextChunk => $_getI64(2);
  @$pb.TagNumber(3)
  set nextChunk($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextChunk() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextChunk() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get uploadId => $_getSZ(3);
  @$pb.TagNumber(4)
  set uploadId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUploadId() => $_has(3);
  @$pb.TagNumber(4)
  void clearUploadId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get uploadDeadline => $_getI64(4);
  @$pb.TagNumber(5)
  set uploadDeadline($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasUploadDeadline() => $_has(4);
  @$pb.TagNumber(5)
  void clearUploadDeadline() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get expiresAt => $_getI64(5);
  @$pb.TagNumber(6)
  set expiresAt($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExpiresAt() => $_has(5);
  @$pb.TagNumber(6)
  void clearExpiresAt() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get aesKey => $_getN(6);
  @$pb.TagNumber(7)
  set aesKey($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAesKey() => $_has(6);
  @$pb.TagNumber(7)
  void clearAesKey() => $_clearField(7);

  @$pb.TagNumber(8)
  $1.Encryption get encryption => $_getN(7);
  @$pb.TagNumber(8)
  set encryption($1.Encryption value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasEncryption() => $_has(7);
  @$pb.TagNumber(8)
  void clearEncryption() => $_clearField(8);
  @$pb.TagNumber(8)
  $1.Encryption ensureEncryption() => $_ensure(7);

  @$pb.TagNumber(9)
  $pb.PbList<$1.UploadPart> get parts => $_getList(8);
}

class SendRequest extends $pb.GeneratedMessage {
  factory SendRequest({
    $core.String? sessionToken,
    $core.String? conversationId,
    $core.String? clientMsgId,
    $2.Kind? kind,
    $2.MessageContent? content,
    $core.String? replyToken,
  }) {
    final result = SendRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (conversationId != null) result.conversationId = conversationId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    if (replyToken != null) result.replyToken = replyToken;
    return result;
  }

  SendRequest._();

  factory SendRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SendRequest()..mergeFromBuffer(data, registry);
  factory SendRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SendRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SendRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: SendRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'conversationId')
    ..aOS(3, _omitFieldNames ? '' : 'clientMsgId')
    ..aE<$2.Kind>(4, _omitFieldNames ? '' : 'kind', enumValues: $2.Kind.values)
    ..aOM<$2.MessageContent>(5, _omitFieldNames ? '' : 'content',
        subBuilder: $2.MessageContent.$_createMessage)
    ..aOS(6, _omitFieldNames ? '' : 'replyToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SendRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SendRequest copyWith(void Function(SendRequest) updates) =>
      super.copyWith((message) => updates(message as SendRequest))
          as SendRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SendRequest() / SendRequest.new instead')
  static SendRequest create() => SendRequest._();
  static $pb.GeneratedMessage $_createMessage() => SendRequest._();
  @$core.override
  SendRequest createEmptyInstance() => SendRequest._();
  @$core.pragma('dart2js:noInline')
  static SendRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SendRequest>(
          SendRequest.$_createMessage);
  static SendRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get conversationId => $_getSZ(1);
  @$pb.TagNumber(2)
  set conversationId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConversationId() => $_has(1);
  @$pb.TagNumber(2)
  void clearConversationId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get clientMsgId => $_getSZ(2);
  @$pb.TagNumber(3)
  set clientMsgId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasClientMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearClientMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  $2.Kind get kind => $_getN(3);
  @$pb.TagNumber(4)
  set kind($2.Kind value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  $2.MessageContent get content => $_getN(4);
  @$pb.TagNumber(5)
  set content($2.MessageContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);
  @$pb.TagNumber(5)
  $2.MessageContent ensureContent() => $_ensure(4);

  /// For a user reply, supply this instead of conversation_id.
  @$pb.TagNumber(6)
  $core.String get replyToken => $_getSZ(5);
  @$pb.TagNumber(6)
  set replyToken($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasReplyToken() => $_has(5);
  @$pb.TagNumber(6)
  void clearReplyToken() => $_clearField(6);
}

class AppendRequest extends $pb.GeneratedMessage {
  factory AppendRequest({
    $core.String? sessionToken,
    $core.String? streamId,
    $core.String? clientBlockId,
    $2.Kind? kind,
    $2.MessageContent? content,
    $core.String? replyToken,
  }) {
    final result = AppendRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (streamId != null) result.streamId = streamId;
    if (clientBlockId != null) result.clientBlockId = clientBlockId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    if (replyToken != null) result.replyToken = replyToken;
    return result;
  }

  AppendRequest._();

  factory AppendRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AppendRequest()..mergeFromBuffer(data, registry);
  factory AppendRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AppendRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AppendRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: AppendRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'streamId')
    ..aOS(3, _omitFieldNames ? '' : 'clientBlockId')
    ..aE<$2.Kind>(4, _omitFieldNames ? '' : 'kind', enumValues: $2.Kind.values)
    ..aOM<$2.MessageContent>(5, _omitFieldNames ? '' : 'content',
        subBuilder: $2.MessageContent.$_createMessage)
    ..aOS(6, _omitFieldNames ? '' : 'replyToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppendRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppendRequest copyWith(void Function(AppendRequest) updates) =>
      super.copyWith((message) => updates(message as AppendRequest))
          as AppendRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AppendRequest() / AppendRequest.new instead')
  static AppendRequest create() => AppendRequest._();
  static $pb.GeneratedMessage $_createMessage() => AppendRequest._();
  @$core.override
  AppendRequest createEmptyInstance() => AppendRequest._();
  @$core.pragma('dart2js:noInline')
  static AppendRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AppendRequest>(
          AppendRequest.$_createMessage);
  static AppendRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get streamId => $_getSZ(1);
  @$pb.TagNumber(2)
  set streamId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStreamId() => $_has(1);
  @$pb.TagNumber(2)
  void clearStreamId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get clientBlockId => $_getSZ(2);
  @$pb.TagNumber(3)
  set clientBlockId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasClientBlockId() => $_has(2);
  @$pb.TagNumber(3)
  void clearClientBlockId() => $_clearField(3);

  @$pb.TagNumber(4)
  $2.Kind get kind => $_getN(3);
  @$pb.TagNumber(4)
  set kind($2.Kind value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  $2.MessageContent get content => $_getN(4);
  @$pb.TagNumber(5)
  set content($2.MessageContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);
  @$pb.TagNumber(5)
  $2.MessageContent ensureContent() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.String get replyToken => $_getSZ(5);
  @$pb.TagNumber(6)
  set replyToken($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasReplyToken() => $_has(5);
  @$pb.TagNumber(6)
  void clearReplyToken() => $_clearField(6);
}

class FinishRequest extends $pb.GeneratedMessage {
  factory FinishRequest({
    $core.String? sessionToken,
    $core.String? streamId,
    $core.String? replyToken,
  }) {
    final result = FinishRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (streamId != null) result.streamId = streamId;
    if (replyToken != null) result.replyToken = replyToken;
    return result;
  }

  FinishRequest._();

  factory FinishRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FinishRequest()..mergeFromBuffer(data, registry);
  factory FinishRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FinishRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FinishRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: FinishRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'streamId')
    ..aOS(3, _omitFieldNames ? '' : 'replyToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FinishRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FinishRequest copyWith(void Function(FinishRequest) updates) =>
      super.copyWith((message) => updates(message as FinishRequest))
          as FinishRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FinishRequest() / FinishRequest.new instead')
  static FinishRequest create() => FinishRequest._();
  static $pb.GeneratedMessage $_createMessage() => FinishRequest._();
  @$core.override
  FinishRequest createEmptyInstance() => FinishRequest._();
  @$core.pragma('dart2js:noInline')
  static FinishRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FinishRequest>(
          FinishRequest.$_createMessage);
  static FinishRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get streamId => $_getSZ(1);
  @$pb.TagNumber(2)
  set streamId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStreamId() => $_has(1);
  @$pb.TagNumber(2)
  void clearStreamId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get replyToken => $_getSZ(2);
  @$pb.TagNumber(3)
  set replyToken($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasReplyToken() => $_has(2);
  @$pb.TagNumber(3)
  void clearReplyToken() => $_clearField(3);
}

class SentResponse extends $pb.GeneratedMessage {
  factory SentResponse({
    $0.Status? status,
    $core.String? messageId,
    $core.String? streamId,
  }) {
    final result = SentResponse._();
    if (status != null) result.status = status;
    if (messageId != null) result.messageId = messageId;
    if (streamId != null) result.streamId = streamId;
    return result;
  }

  SentResponse._();

  factory SentResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SentResponse()..mergeFromBuffer(data, registry);
  factory SentResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SentResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SentResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: SentResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'messageId')
    ..aOS(3, _omitFieldNames ? '' : 'streamId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SentResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SentResponse copyWith(void Function(SentResponse) updates) =>
      super.copyWith((message) => updates(message as SentResponse))
          as SentResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SentResponse() / SentResponse.new instead')
  static SentResponse create() => SentResponse._();
  static $pb.GeneratedMessage $_createMessage() => SentResponse._();
  @$core.override
  SentResponse createEmptyInstance() => SentResponse._();
  @$core.pragma('dart2js:noInline')
  static SentResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SentResponse>(
          SentResponse.$_createMessage);
  static SentResponse? _defaultInstance;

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
  $core.String get messageId => $_getSZ(1);
  @$pb.TagNumber(2)
  set messageId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessageId() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessageId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get streamId => $_getSZ(2);
  @$pb.TagNumber(3)
  set streamId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStreamId() => $_has(2);
  @$pb.TagNumber(3)
  void clearStreamId() => $_clearField(3);
}

class Command extends $pb.GeneratedMessage {
  factory Command({
    $core.String? name,
    $core.String? description,
  }) {
    final result = Command._();
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    return result;
  }

  Command._();

  factory Command.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Command()..mergeFromBuffer(data, registry);
  factory Command.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Command()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Command',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: Command.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'description')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Command clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Command copyWith(void Function(Command) updates) =>
      super.copyWith((message) => updates(message as Command)) as Command;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Command() / Command.new instead')
  static Command create() => Command._();
  static $pb.GeneratedMessage $_createMessage() => Command._();
  @$core.override
  Command createEmptyInstance() => Command._();
  @$core.pragma('dart2js:noInline')
  static Command getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Command>(Command.$_createMessage);
  static Command? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get description => $_getSZ(1);
  @$pb.TagNumber(2)
  set description($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDescription() => $_has(1);
  @$pb.TagNumber(2)
  void clearDescription() => $_clearField(2);
}

class Button extends $pb.GeneratedMessage {
  factory Button({
    $core.String? title,
    $core.String? value,
  }) {
    final result = Button._();
    if (title != null) result.title = title;
    if (value != null) result.value = value;
    return result;
  }

  Button._();

  factory Button.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Button()..mergeFromBuffer(data, registry);
  factory Button.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Button()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Button',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: Button.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aOS(2, _omitFieldNames ? '' : 'value')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Button clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Button copyWith(void Function(Button) updates) =>
      super.copyWith((message) => updates(message as Button)) as Button;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Button() / Button.new instead')
  static Button create() => Button._();
  static $pb.GeneratedMessage $_createMessage() => Button._();
  @$core.override
  Button createEmptyInstance() => Button._();
  @$core.pragma('dart2js:noInline')
  static Button getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Button>(Button.$_createMessage);
  static Button? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get value => $_getSZ(1);
  @$pb.TagNumber(2)
  set value($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasValue() => $_has(1);
  @$pb.TagNumber(2)
  void clearValue() => $_clearField(2);
}

class MenuRequest extends $pb.GeneratedMessage {
  factory MenuRequest({
    $core.String? sessionToken,
    $core.Iterable<Command>? commands,
    $core.Iterable<Button>? menu,
  }) {
    final result = MenuRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (commands != null) result.commands.addAll(commands);
    if (menu != null) result.menu.addAll(menu);
    return result;
  }

  MenuRequest._();

  factory MenuRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenuRequest()..mergeFromBuffer(data, registry);
  factory MenuRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenuRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MenuRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: MenuRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..pPM<Command>(2, _omitFieldNames ? '' : 'commands',
        subBuilder: Command.$_createMessage)
    ..pPM<Button>(3, _omitFieldNames ? '' : 'menu',
        subBuilder: Button.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenuRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenuRequest copyWith(void Function(MenuRequest) updates) =>
      super.copyWith((message) => updates(message as MenuRequest))
          as MenuRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MenuRequest() / MenuRequest.new instead')
  static MenuRequest create() => MenuRequest._();
  static $pb.GeneratedMessage $_createMessage() => MenuRequest._();
  @$core.override
  MenuRequest createEmptyInstance() => MenuRequest._();
  @$core.pragma('dart2js:noInline')
  static MenuRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MenuRequest>(
          MenuRequest.$_createMessage);
  static MenuRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<Command> get commands => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<Button> get menu => $_getList(2);
}

class InteractionRequest extends $pb.GeneratedMessage {
  factory InteractionRequest({
    $core.String? sessionToken,
    $core.String? installationId,
    $core.String? name,
    $core.String? arguments,
    $core.String? requestId,
  }) {
    final result = InteractionRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (installationId != null) result.installationId = installationId;
    if (name != null) result.name = name;
    if (arguments != null) result.arguments = arguments;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  InteractionRequest._();

  factory InteractionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InteractionRequest()..mergeFromBuffer(data, registry);
  factory InteractionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InteractionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InteractionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: InteractionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'installationId')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'arguments')
    ..aOS(5, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InteractionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InteractionRequest copyWith(void Function(InteractionRequest) updates) =>
      super.copyWith((message) => updates(message as InteractionRequest))
          as InteractionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InteractionRequest() / InteractionRequest.new instead')
  static InteractionRequest create() => InteractionRequest._();
  static $pb.GeneratedMessage $_createMessage() => InteractionRequest._();
  @$core.override
  InteractionRequest createEmptyInstance() => InteractionRequest._();
  @$core.pragma('dart2js:noInline')
  static InteractionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InteractionRequest>(
          InteractionRequest.$_createMessage);
  static InteractionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get installationId => $_getSZ(1);
  @$pb.TagNumber(2)
  set installationId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInstallationId() => $_has(1);
  @$pb.TagNumber(2)
  void clearInstallationId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get arguments => $_getSZ(3);
  @$pb.TagNumber(4)
  set arguments($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasArguments() => $_has(3);
  @$pb.TagNumber(4)
  void clearArguments() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get requestId => $_getSZ(4);
  @$pb.TagNumber(5)
  set requestId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRequestId() => $_has(4);
  @$pb.TagNumber(5)
  void clearRequestId() => $_clearField(5);
}

class MenuResponse extends $pb.GeneratedMessage {
  factory MenuResponse({
    $0.Status? status,
    $core.Iterable<Command>? commands,
    $core.Iterable<Button>? menu,
  }) {
    final result = MenuResponse._();
    if (status != null) result.status = status;
    if (commands != null) result.commands.addAll(commands);
    if (menu != null) result.menu.addAll(menu);
    return result;
  }

  MenuResponse._();

  factory MenuResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenuResponse()..mergeFromBuffer(data, registry);
  factory MenuResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenuResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MenuResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: MenuResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Command>(2, _omitFieldNames ? '' : 'commands',
        subBuilder: Command.$_createMessage)
    ..pPM<Button>(3, _omitFieldNames ? '' : 'menu',
        subBuilder: Button.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenuResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenuResponse copyWith(void Function(MenuResponse) updates) =>
      super.copyWith((message) => updates(message as MenuResponse))
          as MenuResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MenuResponse() / MenuResponse.new instead')
  static MenuResponse create() => MenuResponse._();
  static $pb.GeneratedMessage $_createMessage() => MenuResponse._();
  @$core.override
  MenuResponse createEmptyInstance() => MenuResponse._();
  @$core.pragma('dart2js:noInline')
  static MenuResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MenuResponse>(
          MenuResponse.$_createMessage);
  static MenuResponse? _defaultInstance;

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
  $pb.PbList<Command> get commands => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<Button> get menu => $_getList(2);
}

class InteractionResponse extends $pb.GeneratedMessage {
  factory InteractionResponse({
    $0.Status? status,
    $core.String? eventId,
  }) {
    final result = InteractionResponse._();
    if (status != null) result.status = status;
    if (eventId != null) result.eventId = eventId;
    return result;
  }

  InteractionResponse._();

  factory InteractionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InteractionResponse()..mergeFromBuffer(data, registry);
  factory InteractionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InteractionResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InteractionResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: InteractionResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'eventId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InteractionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InteractionResponse copyWith(void Function(InteractionResponse) updates) =>
      super.copyWith((message) => updates(message as InteractionResponse))
          as InteractionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use InteractionResponse() / InteractionResponse.new instead')
  static InteractionResponse create() => InteractionResponse._();
  static $pb.GeneratedMessage $_createMessage() => InteractionResponse._();
  @$core.override
  InteractionResponse createEmptyInstance() => InteractionResponse._();
  @$core.pragma('dart2js:noInline')
  static InteractionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InteractionResponse>(
          InteractionResponse.$_createMessage);
  static InteractionResponse? _defaultInstance;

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
  $core.String get eventId => $_getSZ(1);
  @$pb.TagNumber(2)
  set eventId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEventId() => $_has(1);
  @$pb.TagNumber(2)
  void clearEventId() => $_clearField(2);
}

class Delivery extends $pb.GeneratedMessage {
  factory Delivery({
    $core.String? eventId,
    $core.String? eventType,
    $core.String? state,
    $fixnum.Int64? attempts,
    $fixnum.Int64? eventTimeMs,
  }) {
    final result = Delivery._();
    if (eventId != null) result.eventId = eventId;
    if (eventType != null) result.eventType = eventType;
    if (state != null) result.state = state;
    if (attempts != null) result.attempts = attempts;
    if (eventTimeMs != null) result.eventTimeMs = eventTimeMs;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: Delivery.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'eventId')
    ..aOS(2, _omitFieldNames ? '' : 'eventType')
    ..aOS(3, _omitFieldNames ? '' : 'state')
    ..aInt64(4, _omitFieldNames ? '' : 'attempts')
    ..aInt64(5, _omitFieldNames ? '' : 'eventTimeMs')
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
  $core.String get eventId => $_getSZ(0);
  @$pb.TagNumber(1)
  set eventId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEventId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEventId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get eventType => $_getSZ(1);
  @$pb.TagNumber(2)
  set eventType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEventType() => $_has(1);
  @$pb.TagNumber(2)
  void clearEventType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get state => $_getSZ(2);
  @$pb.TagNumber(3)
  set state($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasState() => $_has(2);
  @$pb.TagNumber(3)
  void clearState() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get attempts => $_getI64(3);
  @$pb.TagNumber(4)
  set attempts($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAttempts() => $_has(3);
  @$pb.TagNumber(4)
  void clearAttempts() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get eventTimeMs => $_getI64(4);
  @$pb.TagNumber(5)
  set eventTimeMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEventTimeMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearEventTimeMs() => $_clearField(5);
}

class DeliveriesResponse extends $pb.GeneratedMessage {
  factory DeliveriesResponse({
    $0.Status? status,
    $core.Iterable<Delivery>? deliveries,
  }) {
    final result = DeliveriesResponse._();
    if (status != null) result.status = status;
    if (deliveries != null) result.deliveries.addAll(deliveries);
    return result;
  }

  DeliveriesResponse._();

  factory DeliveriesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveriesResponse()..mergeFromBuffer(data, registry);
  factory DeliveriesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveriesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveriesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: DeliveriesResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Delivery>(2, _omitFieldNames ? '' : 'deliveries',
        subBuilder: Delivery.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveriesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveriesResponse copyWith(void Function(DeliveriesResponse) updates) =>
      super.copyWith((message) => updates(message as DeliveriesResponse))
          as DeliveriesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeliveriesResponse() / DeliveriesResponse.new instead')
  static DeliveriesResponse create() => DeliveriesResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeliveriesResponse._();
  @$core.override
  DeliveriesResponse createEmptyInstance() => DeliveriesResponse._();
  @$core.pragma('dart2js:noInline')
  static DeliveriesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeliveriesResponse>(
          DeliveriesResponse.$_createMessage);
  static DeliveriesResponse? _defaultInstance;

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
  $pb.PbList<Delivery> get deliveries => $_getList(1);
}

/// Message sends only a committed reference and routing metadata, never the body.
class PublishMessageRequest extends $pb.GeneratedMessage {
  factory PublishMessageRequest({
    PublishMessageRequest_Kind? kind,
    $2.BotEvent? event,
    $core.Iterable<$fixnum.Int64>? mentionedUserIds,
  }) {
    final result = PublishMessageRequest._();
    if (kind != null) result.kind = kind;
    if (event != null) result.event = event;
    if (mentionedUserIds != null)
      result.mentionedUserIds.addAll(mentionedUserIds);
    return result;
  }

  PublishMessageRequest._();

  factory PublishMessageRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishMessageRequest()..mergeFromBuffer(data, registry);
  factory PublishMessageRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishMessageRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishMessageRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: PublishMessageRequest.$_createMessage)
    ..aE<PublishMessageRequest_Kind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: PublishMessageRequest_Kind.values)
    ..aOM<$2.BotEvent>(2, _omitFieldNames ? '' : 'event',
        subBuilder: $2.BotEvent.$_createMessage)
    ..p<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'mentionedUserIds', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishMessageRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishMessageRequest copyWith(
          void Function(PublishMessageRequest) updates) =>
      super.copyWith((message) => updates(message as PublishMessageRequest))
          as PublishMessageRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PublishMessageRequest() / PublishMessageRequest.new instead')
  static PublishMessageRequest create() => PublishMessageRequest._();
  static $pb.GeneratedMessage $_createMessage() => PublishMessageRequest._();
  @$core.override
  PublishMessageRequest createEmptyInstance() => PublishMessageRequest._();
  @$core.pragma('dart2js:noInline')
  static PublishMessageRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PublishMessageRequest>(
          PublishMessageRequest.$_createMessage);
  static PublishMessageRequest? _defaultInstance;

  @$pb.TagNumber(1)
  PublishMessageRequest_Kind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(PublishMessageRequest_Kind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  @$pb.TagNumber(2)
  $2.BotEvent get event => $_getN(1);
  @$pb.TagNumber(2)
  set event($2.BotEvent value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasEvent() => $_has(1);
  @$pb.TagNumber(2)
  void clearEvent() => $_clearField(2);
  @$pb.TagNumber(2)
  $2.BotEvent ensureEvent() => $_ensure(1);

  @$pb.TagNumber(3)
  $pb.PbList<$fixnum.Int64> get mentionedUserIds => $_getList(2);
}

class PublishMessageResponse extends $pb.GeneratedMessage {
  factory PublishMessageResponse({
    $0.Status? status,
  }) {
    final result = PublishMessageResponse._();
    if (status != null) result.status = status;
    return result;
  }

  PublishMessageResponse._();

  factory PublishMessageResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishMessageResponse()..mergeFromBuffer(data, registry);
  factory PublishMessageResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishMessageResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishMessageResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: PublishMessageResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishMessageResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishMessageResponse copyWith(
          void Function(PublishMessageResponse) updates) =>
      super.copyWith((message) => updates(message as PublishMessageResponse))
          as PublishMessageResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PublishMessageResponse() / PublishMessageResponse.new instead')
  static PublishMessageResponse create() => PublishMessageResponse._();
  static $pb.GeneratedMessage $_createMessage() => PublishMessageResponse._();
  @$core.override
  PublishMessageResponse createEmptyInstance() => PublishMessageResponse._();
  @$core.pragma('dart2js:noInline')
  static PublishMessageResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PublishMessageResponse>(
          PublishMessageResponse.$_createMessage);
  static PublishMessageResponse? _defaultInstance;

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

class botApi {
  final $pb.RpcClient _client;

  botApi(this._client);

  $async.Future<AdminResponse> adminCreateMerchant(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'bot', 'AdminCreateMerchant', request, AdminResponse());
  $async.Future<AdminResponse> adminSetMerchantStatus(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'bot', 'AdminSetMerchantStatus', request, AdminResponse());
  $async.Future<AdminResponse> adminBanBot(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<AdminResponse>(
          ctx, 'bot', 'AdminBanBot', request, AdminResponse());
  $async.Future<DeliveriesResponse> adminListDeliveries(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<DeliveriesResponse>(
          ctx, 'bot', 'AdminListDeliveries', request, DeliveriesResponse());
  $async.Future<DeliveriesResponse> adminRetryDelivery(
          $pb.ClientContext? ctx, AdminRequest request) =>
      _client.invoke<DeliveriesResponse>(
          ctx, 'bot', 'AdminRetryDelivery', request, DeliveriesResponse());
  $async.Future<CredentialResponse> merchantLogin(
          $pb.ClientContext? ctx, MerchantLoginRequest request) =>
      _client.invoke<CredentialResponse>(
          ctx, 'bot', 'MerchantLogin', request, CredentialResponse());
  $async.Future<CredentialResponse> merchantLogout(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<CredentialResponse>(
          ctx, 'bot', 'MerchantLogout', request, CredentialResponse());
  $async.Future<CredentialResponse> inspectCredential(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<CredentialResponse>(
          ctx, 'bot', 'InspectCredential', request, CredentialResponse());
  $async.Future<BotResponse> createBot(
          $pb.ClientContext? ctx, CreateBotRequest request) =>
      _client.invoke<BotResponse>(
          ctx, 'bot', 'CreateBot', request, BotResponse());
  $async.Future<BotResponse> updateBot(
          $pb.ClientContext? ctx, UpdateBotRequest request) =>
      _client.invoke<BotResponse>(
          ctx, 'bot', 'UpdateBot', request, BotResponse());
  $async.Future<BotResponse> setListing(
          $pb.ClientContext? ctx, ListingRequest request) =>
      _client.invoke<BotResponse>(
          ctx, 'bot', 'SetListing', request, BotResponse());
  $async.Future<BotResponse> rotateToken(
          $pb.ClientContext? ctx, ManageRequest request) =>
      _client.invoke<BotResponse>(
          ctx, 'bot', 'RotateToken', request, BotResponse());
  $async.Future<InvitationResponse> createInvitation(
          $pb.ClientContext? ctx, InviteRequest request) =>
      _client.invoke<InvitationResponse>(
          ctx, 'bot', 'CreateInvitation', request, InvitationResponse());
  $async.Future<InvitationResponse> disableInvitation(
          $pb.ClientContext? ctx, InviteRequest request) =>
      _client.invoke<InvitationResponse>(
          ctx, 'bot', 'DisableInvitation', request, InvitationResponse());
  $async.Future<BotsResponse> listOwnedBots(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<BotsResponse>(
          ctx, 'bot', 'ListOwnedBots', request, BotsResponse());
  $async.Future<BotsResponse> listMarket(
          $pb.ClientContext? ctx, MarketRequest request) =>
      _client.invoke<BotsResponse>(
          ctx, 'bot', 'ListMarket', request, BotsResponse());
  $async.Future<BotResponse> getBot(
          $pb.ClientContext? ctx, ManageRequest request) =>
      _client.invoke<BotResponse>(ctx, 'bot', 'GetBot', request, BotResponse());
  $async.Future<BotResponse> previewInvitation(
          $pb.ClientContext? ctx, InstallRequest request) =>
      _client.invoke<BotResponse>(
          ctx, 'bot', 'PreviewInvitation', request, BotResponse());
  $async.Future<InstallationResponse> installBot(
          $pb.ClientContext? ctx, InstallRequest request) =>
      _client.invoke<InstallationResponse>(
          ctx, 'bot', 'InstallBot', request, InstallationResponse());
  $async.Future<InstallationResponse> updatePermissions(
          $pb.ClientContext? ctx, InstallRequest request) =>
      _client.invoke<InstallationResponse>(
          ctx, 'bot', 'UpdatePermissions', request, InstallationResponse());
  $async.Future<InstallationResponse> removeBot(
          $pb.ClientContext? ctx, InstallRequest request) =>
      _client.invoke<InstallationResponse>(
          ctx, 'bot', 'RemoveBot', request, InstallationResponse());
  $async.Future<InstallationsResponse> listInstallations(
          $pb.ClientContext? ctx, InstallRequest request) =>
      _client.invoke<InstallationsResponse>(
          ctx, 'bot', 'ListInstallations', request, InstallationsResponse());
  $async.Future<InstallationsResponse> listMyInstallations(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<InstallationsResponse>(
          ctx, 'bot', 'ListMyInstallations', request, InstallationsResponse());
  $async.Future<UploadResponse> beginUpload(
          $pb.ClientContext? ctx, $1.BeginUploadRequest request) =>
      _client.invoke<UploadResponse>(
          ctx, 'bot', 'BeginUpload', request, UploadResponse());
  $async.Future<UploadResponse> completeUpload(
          $pb.ClientContext? ctx, $1.CompleteUploadRequest request) =>
      _client.invoke<UploadResponse>(
          ctx, 'bot', 'CompleteUpload', request, UploadResponse());
  $async.Future<SentResponse> sendMessage(
          $pb.ClientContext? ctx, SendRequest request) =>
      _client.invoke<SentResponse>(
          ctx, 'bot', 'SendMessage', request, SentResponse());
  $async.Future<SentResponse> startStream(
          $pb.ClientContext? ctx, SendRequest request) =>
      _client.invoke<SentResponse>(
          ctx, 'bot', 'StartStream', request, SentResponse());
  $async.Future<SentResponse> appendStream(
          $pb.ClientContext? ctx, AppendRequest request) =>
      _client.invoke<SentResponse>(
          ctx, 'bot', 'AppendStream', request, SentResponse());
  $async.Future<SentResponse> finishStream(
          $pb.ClientContext? ctx, FinishRequest request) =>
      _client.invoke<SentResponse>(
          ctx, 'bot', 'FinishStream', request, SentResponse());
  $async.Future<MenuResponse> setCommands(
          $pb.ClientContext? ctx, MenuRequest request) =>
      _client.invoke<MenuResponse>(
          ctx, 'bot', 'SetCommands', request, MenuResponse());
  $async.Future<MenuResponse> setMenu(
          $pb.ClientContext? ctx, MenuRequest request) =>
      _client.invoke<MenuResponse>(
          ctx, 'bot', 'SetMenu', request, MenuResponse());
  $async.Future<MenuResponse> getCommands(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<MenuResponse>(
          ctx, 'bot', 'GetCommands', request, MenuResponse());
  $async.Future<MenuResponse> getMenu(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<MenuResponse>(
          ctx, 'bot', 'GetMenu', request, MenuResponse());
  $async.Future<MenuResponse> deleteCommands(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<MenuResponse>(
          ctx, 'bot', 'DeleteCommands', request, MenuResponse());
  $async.Future<MenuResponse> deleteMenu(
          $pb.ClientContext? ctx, SessionRequest request) =>
      _client.invoke<MenuResponse>(
          ctx, 'bot', 'DeleteMenu', request, MenuResponse());
  $async.Future<MenuResponse> getInteractions(
          $pb.ClientContext? ctx, InteractionRequest request) =>
      _client.invoke<MenuResponse>(
          ctx, 'bot', 'GetInteractions', request, MenuResponse());
  $async.Future<InteractionResponse> invokeCommand(
          $pb.ClientContext? ctx, InteractionRequest request) =>
      _client.invoke<InteractionResponse>(
          ctx, 'bot', 'InvokeCommand', request, InteractionResponse());
  $async.Future<InteractionResponse> invokeCallback(
          $pb.ClientContext? ctx, InteractionRequest request) =>
      _client.invoke<InteractionResponse>(
          ctx, 'bot', 'InvokeCallback', request, InteractionResponse());
  $async.Future<DeliveriesResponse> listDeliveries(
          $pb.ClientContext? ctx, ManageRequest request) =>
      _client.invoke<DeliveriesResponse>(
          ctx, 'bot', 'ListDeliveries', request, DeliveriesResponse());
  $async.Future<PublishMessageResponse> publishMessage(
          $pb.ClientContext? ctx, PublishMessageRequest request) =>
      _client.invoke<PublishMessageResponse>(
          ctx, 'bot', 'PublishMessage', request, PublishMessageResponse());
  $async.Future<$3.DeliveryResponse> handleWebhook(
          $pb.ClientContext? ctx, $3.DeliveryRequest request) =>
      _client.invoke<$3.DeliveryResponse>(
          ctx, 'bot', 'HandleWebhook', request, $3.DeliveryResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
