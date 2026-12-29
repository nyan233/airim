// This is a generated file - do not edit.
//
// Generated from bot/api.proto.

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
import 'api.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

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

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
