// This is a generated file - do not edit.
//
// Generated from bot/model.proto.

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

class ModelMerchant extends $pb.GeneratedMessage {
  factory ModelMerchant({
    $fixnum.Int64? id,
    $core.String? account,
    $core.String? passwordHash,
    $core.String? name,
    $core.bool? disabled,
    $fixnum.Int64? epoch,
  }) {
    final result = ModelMerchant._();
    if (id != null) result.id = id;
    if (account != null) result.account = account;
    if (passwordHash != null) result.passwordHash = passwordHash;
    if (name != null) result.name = name;
    if (disabled != null) result.disabled = disabled;
    if (epoch != null) result.epoch = epoch;
    return result;
  }

  ModelMerchant._();

  factory ModelMerchant.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelMerchant()..mergeFromBuffer(data, registry);
  factory ModelMerchant.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelMerchant()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelMerchant',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ModelMerchant.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'account')
    ..aOS(3, _omitFieldNames ? '' : 'passwordHash')
    ..aOS(4, _omitFieldNames ? '' : 'name')
    ..aOB(5, _omitFieldNames ? '' : 'disabled')
    ..aInt64(6, _omitFieldNames ? '' : 'epoch')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelMerchant clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelMerchant copyWith(void Function(ModelMerchant) updates) =>
      super.copyWith((message) => updates(message as ModelMerchant))
          as ModelMerchant;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelMerchant() / ModelMerchant.new instead')
  static ModelMerchant create() => ModelMerchant._();
  static $pb.GeneratedMessage $_createMessage() => ModelMerchant._();
  @$core.override
  ModelMerchant createEmptyInstance() => ModelMerchant._();
  @$core.pragma('dart2js:noInline')
  static ModelMerchant getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelMerchant>(
          ModelMerchant.$_createMessage);
  static ModelMerchant? _defaultInstance;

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
  $core.bool get disabled => $_getBF(4);
  @$pb.TagNumber(5)
  set disabled($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDisabled() => $_has(4);
  @$pb.TagNumber(5)
  void clearDisabled() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get epoch => $_getI64(5);
  @$pb.TagNumber(6)
  set epoch($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasEpoch() => $_has(5);
  @$pb.TagNumber(6)
  void clearEpoch() => $_clearField(6);
}

class ModelSession extends $pb.GeneratedMessage {
  factory ModelSession({
    $core.String? digest,
    $fixnum.Int64? merchantId,
    $fixnum.Int64? epoch,
    $fixnum.Int64? expiresAt,
  }) {
    final result = ModelSession._();
    if (digest != null) result.digest = digest;
    if (merchantId != null) result.merchantId = merchantId;
    if (epoch != null) result.epoch = epoch;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ModelSession.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'digest')
    ..aInt64(2, _omitFieldNames ? '' : 'merchantId')
    ..aInt64(3, _omitFieldNames ? '' : 'epoch')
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
  $core.String get digest => $_getSZ(0);
  @$pb.TagNumber(1)
  set digest($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDigest() => $_has(0);
  @$pb.TagNumber(1)
  void clearDigest() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get merchantId => $_getI64(1);
  @$pb.TagNumber(2)
  set merchantId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMerchantId() => $_has(1);
  @$pb.TagNumber(2)
  void clearMerchantId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get epoch => $_getI64(2);
  @$pb.TagNumber(3)
  set epoch($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEpoch() => $_has(2);
  @$pb.TagNumber(3)
  void clearEpoch() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get expiresAt => $_getI64(3);
  @$pb.TagNumber(4)
  set expiresAt($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasExpiresAt() => $_has(3);
  @$pb.TagNumber(4)
  void clearExpiresAt() => $_clearField(4);
}

class ModelBot extends $pb.GeneratedMessage {
  factory ModelBot({
    $core.String? id,
    $core.String? username,
    $fixnum.Int64? userId,
    $fixnum.Int64? merchantId,
    $core.String? name,
    $core.String? description,
    $core.String? avatarUrl,
    $core.String? category,
    $core.String? webhookUrl,
    $core.String? tokenHash,
    $core.bool? listed,
    $core.bool? disabled,
    $core.bool? banned,
    $core.bool? canReadAll,
    $core.bool? canSendMessage,
    $fixnum.Int64? epoch,
    $core.List<$core.int>? commands,
    $core.List<$core.int>? menu,
  }) {
    final result = ModelBot._();
    if (id != null) result.id = id;
    if (username != null) result.username = username;
    if (userId != null) result.userId = userId;
    if (merchantId != null) result.merchantId = merchantId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (category != null) result.category = category;
    if (webhookUrl != null) result.webhookUrl = webhookUrl;
    if (tokenHash != null) result.tokenHash = tokenHash;
    if (listed != null) result.listed = listed;
    if (disabled != null) result.disabled = disabled;
    if (banned != null) result.banned = banned;
    if (canReadAll != null) result.canReadAll = canReadAll;
    if (canSendMessage != null) result.canSendMessage = canSendMessage;
    if (epoch != null) result.epoch = epoch;
    if (commands != null) result.commands = commands;
    if (menu != null) result.menu = menu;
    return result;
  }

  ModelBot._();

  factory ModelBot.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBot()..mergeFromBuffer(data, registry);
  factory ModelBot.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBot()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelBot',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ModelBot.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'username')
    ..aInt64(3, _omitFieldNames ? '' : 'userId')
    ..aInt64(4, _omitFieldNames ? '' : 'merchantId')
    ..aOS(5, _omitFieldNames ? '' : 'name')
    ..aOS(6, _omitFieldNames ? '' : 'description')
    ..aOS(7, _omitFieldNames ? '' : 'avatarUrl')
    ..aOS(8, _omitFieldNames ? '' : 'category')
    ..aOS(9, _omitFieldNames ? '' : 'webhookUrl')
    ..aOS(10, _omitFieldNames ? '' : 'tokenHash')
    ..aOB(11, _omitFieldNames ? '' : 'listed')
    ..aOB(12, _omitFieldNames ? '' : 'disabled')
    ..aOB(13, _omitFieldNames ? '' : 'banned')
    ..aOB(14, _omitFieldNames ? '' : 'canReadAll')
    ..aOB(15, _omitFieldNames ? '' : 'canSendMessage')
    ..aInt64(16, _omitFieldNames ? '' : 'epoch')
    ..a<$core.List<$core.int>>(
        17, _omitFieldNames ? '' : 'commands', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        18, _omitFieldNames ? '' : 'menu', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBot clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBot copyWith(void Function(ModelBot) updates) =>
      super.copyWith((message) => updates(message as ModelBot)) as ModelBot;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelBot() / ModelBot.new instead')
  static ModelBot create() => ModelBot._();
  static $pb.GeneratedMessage $_createMessage() => ModelBot._();
  @$core.override
  ModelBot createEmptyInstance() => ModelBot._();
  @$core.pragma('dart2js:noInline')
  static ModelBot getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelBot>(ModelBot.$_createMessage);
  static ModelBot? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get username => $_getSZ(1);
  @$pb.TagNumber(2)
  set username($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUsername() => $_has(1);
  @$pb.TagNumber(2)
  void clearUsername() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get userId => $_getI64(2);
  @$pb.TagNumber(3)
  set userId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get merchantId => $_getI64(3);
  @$pb.TagNumber(4)
  set merchantId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMerchantId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMerchantId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get name => $_getSZ(4);
  @$pb.TagNumber(5)
  set name($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasName() => $_has(4);
  @$pb.TagNumber(5)
  void clearName() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get description => $_getSZ(5);
  @$pb.TagNumber(6)
  set description($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDescription() => $_has(5);
  @$pb.TagNumber(6)
  void clearDescription() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get avatarUrl => $_getSZ(6);
  @$pb.TagNumber(7)
  set avatarUrl($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAvatarUrl() => $_has(6);
  @$pb.TagNumber(7)
  void clearAvatarUrl() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get category => $_getSZ(7);
  @$pb.TagNumber(8)
  set category($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasCategory() => $_has(7);
  @$pb.TagNumber(8)
  void clearCategory() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get webhookUrl => $_getSZ(8);
  @$pb.TagNumber(9)
  set webhookUrl($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasWebhookUrl() => $_has(8);
  @$pb.TagNumber(9)
  void clearWebhookUrl() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get tokenHash => $_getSZ(9);
  @$pb.TagNumber(10)
  set tokenHash($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasTokenHash() => $_has(9);
  @$pb.TagNumber(10)
  void clearTokenHash() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.bool get listed => $_getBF(10);
  @$pb.TagNumber(11)
  set listed($core.bool value) => $_setBool(10, value);
  @$pb.TagNumber(11)
  $core.bool hasListed() => $_has(10);
  @$pb.TagNumber(11)
  void clearListed() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.bool get disabled => $_getBF(11);
  @$pb.TagNumber(12)
  set disabled($core.bool value) => $_setBool(11, value);
  @$pb.TagNumber(12)
  $core.bool hasDisabled() => $_has(11);
  @$pb.TagNumber(12)
  void clearDisabled() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.bool get banned => $_getBF(12);
  @$pb.TagNumber(13)
  set banned($core.bool value) => $_setBool(12, value);
  @$pb.TagNumber(13)
  $core.bool hasBanned() => $_has(12);
  @$pb.TagNumber(13)
  void clearBanned() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.bool get canReadAll => $_getBF(13);
  @$pb.TagNumber(14)
  set canReadAll($core.bool value) => $_setBool(13, value);
  @$pb.TagNumber(14)
  $core.bool hasCanReadAll() => $_has(13);
  @$pb.TagNumber(14)
  void clearCanReadAll() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.bool get canSendMessage => $_getBF(14);
  @$pb.TagNumber(15)
  set canSendMessage($core.bool value) => $_setBool(14, value);
  @$pb.TagNumber(15)
  $core.bool hasCanSendMessage() => $_has(14);
  @$pb.TagNumber(15)
  void clearCanSendMessage() => $_clearField(15);

  @$pb.TagNumber(16)
  $fixnum.Int64 get epoch => $_getI64(15);
  @$pb.TagNumber(16)
  set epoch($fixnum.Int64 value) => $_setInt64(15, value);
  @$pb.TagNumber(16)
  $core.bool hasEpoch() => $_has(15);
  @$pb.TagNumber(16)
  void clearEpoch() => $_clearField(16);

  @$pb.TagNumber(17)
  $core.List<$core.int> get commands => $_getN(16);
  @$pb.TagNumber(17)
  set commands($core.List<$core.int> value) => $_setBytes(16, value);
  @$pb.TagNumber(17)
  $core.bool hasCommands() => $_has(16);
  @$pb.TagNumber(17)
  void clearCommands() => $_clearField(17);

  @$pb.TagNumber(18)
  $core.List<$core.int> get menu => $_getN(17);
  @$pb.TagNumber(18)
  set menu($core.List<$core.int> value) => $_setBytes(17, value);
  @$pb.TagNumber(18)
  $core.bool hasMenu() => $_has(17);
  @$pb.TagNumber(18)
  void clearMenu() => $_clearField(18);
}

class ModelInvite extends $pb.GeneratedMessage {
  factory ModelInvite({
    $core.String? digest,
    $core.String? botId,
    $core.String? scope,
    $fixnum.Int64? maxUses,
    $fixnum.Int64? uses,
    $fixnum.Int64? expiresAtMs,
    $core.bool? disabled,
  }) {
    final result = ModelInvite._();
    if (digest != null) result.digest = digest;
    if (botId != null) result.botId = botId;
    if (scope != null) result.scope = scope;
    if (maxUses != null) result.maxUses = maxUses;
    if (uses != null) result.uses = uses;
    if (expiresAtMs != null) result.expiresAtMs = expiresAtMs;
    if (disabled != null) result.disabled = disabled;
    return result;
  }

  ModelInvite._();

  factory ModelInvite.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInvite()..mergeFromBuffer(data, registry);
  factory ModelInvite.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInvite()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelInvite',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ModelInvite.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'digest')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..aOS(3, _omitFieldNames ? '' : 'scope')
    ..aInt64(4, _omitFieldNames ? '' : 'maxUses')
    ..aInt64(5, _omitFieldNames ? '' : 'uses')
    ..aInt64(6, _omitFieldNames ? '' : 'expiresAtMs')
    ..aOB(7, _omitFieldNames ? '' : 'disabled')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInvite clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInvite copyWith(void Function(ModelInvite) updates) =>
      super.copyWith((message) => updates(message as ModelInvite))
          as ModelInvite;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelInvite() / ModelInvite.new instead')
  static ModelInvite create() => ModelInvite._();
  static $pb.GeneratedMessage $_createMessage() => ModelInvite._();
  @$core.override
  ModelInvite createEmptyInstance() => ModelInvite._();
  @$core.pragma('dart2js:noInline')
  static ModelInvite getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelInvite>(
          ModelInvite.$_createMessage);
  static ModelInvite? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get digest => $_getSZ(0);
  @$pb.TagNumber(1)
  set digest($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDigest() => $_has(0);
  @$pb.TagNumber(1)
  void clearDigest() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get scope => $_getSZ(2);
  @$pb.TagNumber(3)
  set scope($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasScope() => $_has(2);
  @$pb.TagNumber(3)
  void clearScope() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get maxUses => $_getI64(3);
  @$pb.TagNumber(4)
  set maxUses($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMaxUses() => $_has(3);
  @$pb.TagNumber(4)
  void clearMaxUses() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get uses => $_getI64(4);
  @$pb.TagNumber(5)
  set uses($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasUses() => $_has(4);
  @$pb.TagNumber(5)
  void clearUses() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get expiresAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set expiresAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExpiresAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearExpiresAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get disabled => $_getBF(6);
  @$pb.TagNumber(7)
  set disabled($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDisabled() => $_has(6);
  @$pb.TagNumber(7)
  void clearDisabled() => $_clearField(7);
}

class ModelInstallation extends $pb.GeneratedMessage {
  factory ModelInstallation({
    $core.String? recordKey,
    $core.String? id,
    $core.String? botId,
    $fixnum.Int64? targetId,
    $core.String? groupId,
    $core.String? conversationId,
    $fixnum.Int64? mode,
    $core.bool? canSendMessage,
    $core.bool? active,
    $core.String? requestId,
    $core.String? fingerprint,
    $core.String? inviteDigest,
    $fixnum.Int64? boundary,
    $fixnum.Int64? epoch,
    $fixnum.Int64? createdAtMs,
  }) {
    final result = ModelInstallation._();
    if (recordKey != null) result.recordKey = recordKey;
    if (id != null) result.id = id;
    if (botId != null) result.botId = botId;
    if (targetId != null) result.targetId = targetId;
    if (groupId != null) result.groupId = groupId;
    if (conversationId != null) result.conversationId = conversationId;
    if (mode != null) result.mode = mode;
    if (canSendMessage != null) result.canSendMessage = canSendMessage;
    if (active != null) result.active = active;
    if (requestId != null) result.requestId = requestId;
    if (fingerprint != null) result.fingerprint = fingerprint;
    if (inviteDigest != null) result.inviteDigest = inviteDigest;
    if (boundary != null) result.boundary = boundary;
    if (epoch != null) result.epoch = epoch;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    return result;
  }

  ModelInstallation._();

  factory ModelInstallation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInstallation()..mergeFromBuffer(data, registry);
  factory ModelInstallation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInstallation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelInstallation',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ModelInstallation.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aOS(2, _omitFieldNames ? '' : 'id')
    ..aOS(3, _omitFieldNames ? '' : 'botId')
    ..aInt64(4, _omitFieldNames ? '' : 'targetId')
    ..aOS(5, _omitFieldNames ? '' : 'groupId')
    ..aOS(6, _omitFieldNames ? '' : 'conversationId')
    ..aInt64(7, _omitFieldNames ? '' : 'mode')
    ..aOB(8, _omitFieldNames ? '' : 'canSendMessage')
    ..aOB(9, _omitFieldNames ? '' : 'active')
    ..aOS(10, _omitFieldNames ? '' : 'requestId')
    ..aOS(11, _omitFieldNames ? '' : 'fingerprint')
    ..aOS(12, _omitFieldNames ? '' : 'inviteDigest')
    ..aInt64(13, _omitFieldNames ? '' : 'boundary')
    ..aInt64(14, _omitFieldNames ? '' : 'epoch')
    ..aInt64(15, _omitFieldNames ? '' : 'createdAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInstallation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInstallation copyWith(void Function(ModelInstallation) updates) =>
      super.copyWith((message) => updates(message as ModelInstallation))
          as ModelInstallation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelInstallation() / ModelInstallation.new instead')
  static ModelInstallation create() => ModelInstallation._();
  static $pb.GeneratedMessage $_createMessage() => ModelInstallation._();
  @$core.override
  ModelInstallation createEmptyInstance() => ModelInstallation._();
  @$core.pragma('dart2js:noInline')
  static ModelInstallation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelInstallation>(
          ModelInstallation.$_createMessage);
  static ModelInstallation? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get id => $_getSZ(1);
  @$pb.TagNumber(2)
  set id($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasId() => $_has(1);
  @$pb.TagNumber(2)
  void clearId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get botId => $_getSZ(2);
  @$pb.TagNumber(3)
  set botId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBotId() => $_has(2);
  @$pb.TagNumber(3)
  void clearBotId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get targetId => $_getI64(3);
  @$pb.TagNumber(4)
  set targetId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTargetId() => $_has(3);
  @$pb.TagNumber(4)
  void clearTargetId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get groupId => $_getSZ(4);
  @$pb.TagNumber(5)
  set groupId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasGroupId() => $_has(4);
  @$pb.TagNumber(5)
  void clearGroupId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get conversationId => $_getSZ(5);
  @$pb.TagNumber(6)
  set conversationId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasConversationId() => $_has(5);
  @$pb.TagNumber(6)
  void clearConversationId() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get mode => $_getI64(6);
  @$pb.TagNumber(7)
  set mode($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMode() => $_has(6);
  @$pb.TagNumber(7)
  void clearMode() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get canSendMessage => $_getBF(7);
  @$pb.TagNumber(8)
  set canSendMessage($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasCanSendMessage() => $_has(7);
  @$pb.TagNumber(8)
  void clearCanSendMessage() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get active => $_getBF(8);
  @$pb.TagNumber(9)
  set active($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasActive() => $_has(8);
  @$pb.TagNumber(9)
  void clearActive() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get requestId => $_getSZ(9);
  @$pb.TagNumber(10)
  set requestId($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasRequestId() => $_has(9);
  @$pb.TagNumber(10)
  void clearRequestId() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get fingerprint => $_getSZ(10);
  @$pb.TagNumber(11)
  set fingerprint($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasFingerprint() => $_has(10);
  @$pb.TagNumber(11)
  void clearFingerprint() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get inviteDigest => $_getSZ(11);
  @$pb.TagNumber(12)
  set inviteDigest($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasInviteDigest() => $_has(11);
  @$pb.TagNumber(12)
  void clearInviteDigest() => $_clearField(12);

  @$pb.TagNumber(13)
  $fixnum.Int64 get boundary => $_getI64(12);
  @$pb.TagNumber(13)
  set boundary($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasBoundary() => $_has(12);
  @$pb.TagNumber(13)
  void clearBoundary() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get epoch => $_getI64(13);
  @$pb.TagNumber(14)
  set epoch($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasEpoch() => $_has(13);
  @$pb.TagNumber(14)
  void clearEpoch() => $_clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get createdAtMs => $_getI64(14);
  @$pb.TagNumber(15)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(14, value);
  @$pb.TagNumber(15)
  $core.bool hasCreatedAtMs() => $_has(14);
  @$pb.TagNumber(15)
  void clearCreatedAtMs() => $_clearField(15);
}

class ModelDelivery extends $pb.GeneratedMessage {
  factory ModelDelivery({
    $core.String? recordKey,
    $core.String? eventId,
    $core.String? eventType,
    $core.String? installationId,
    $core.String? botId,
    $fixnum.Int64? botEpoch,
    $fixnum.Int64? merchantEpoch,
    $fixnum.Int64? permissionEpoch,
    $fixnum.Int64? actorId,
    $fixnum.Int64? msgId,
    $fixnum.Int64? eventTime,
    $core.List<$core.int>? payload,
    $core.String? state,
    $fixnum.Int64? attempts,
    $fixnum.Int64? dueAtMs,
    $core.String? streamKey,
  }) {
    final result = ModelDelivery._();
    if (recordKey != null) result.recordKey = recordKey;
    if (eventId != null) result.eventId = eventId;
    if (eventType != null) result.eventType = eventType;
    if (installationId != null) result.installationId = installationId;
    if (botId != null) result.botId = botId;
    if (botEpoch != null) result.botEpoch = botEpoch;
    if (merchantEpoch != null) result.merchantEpoch = merchantEpoch;
    if (permissionEpoch != null) result.permissionEpoch = permissionEpoch;
    if (actorId != null) result.actorId = actorId;
    if (msgId != null) result.msgId = msgId;
    if (eventTime != null) result.eventTime = eventTime;
    if (payload != null) result.payload = payload;
    if (state != null) result.state = state;
    if (attempts != null) result.attempts = attempts;
    if (dueAtMs != null) result.dueAtMs = dueAtMs;
    if (streamKey != null) result.streamKey = streamKey;
    return result;
  }

  ModelDelivery._();

  factory ModelDelivery.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelDelivery()..mergeFromBuffer(data, registry);
  factory ModelDelivery.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelDelivery()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelDelivery',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ModelDelivery.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aOS(2, _omitFieldNames ? '' : 'eventId')
    ..aOS(3, _omitFieldNames ? '' : 'eventType')
    ..aOS(4, _omitFieldNames ? '' : 'installationId')
    ..aOS(5, _omitFieldNames ? '' : 'botId')
    ..aInt64(6, _omitFieldNames ? '' : 'botEpoch')
    ..aInt64(7, _omitFieldNames ? '' : 'merchantEpoch')
    ..aInt64(8, _omitFieldNames ? '' : 'permissionEpoch')
    ..aInt64(9, _omitFieldNames ? '' : 'actorId')
    ..aInt64(10, _omitFieldNames ? '' : 'msgId')
    ..aInt64(11, _omitFieldNames ? '' : 'eventTime')
    ..a<$core.List<$core.int>>(
        12, _omitFieldNames ? '' : 'payload', $pb.PbFieldType.OY)
    ..aOS(13, _omitFieldNames ? '' : 'state')
    ..aInt64(14, _omitFieldNames ? '' : 'attempts')
    ..aInt64(15, _omitFieldNames ? '' : 'dueAtMs')
    ..aOS(16, _omitFieldNames ? '' : 'streamKey')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelDelivery clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelDelivery copyWith(void Function(ModelDelivery) updates) =>
      super.copyWith((message) => updates(message as ModelDelivery))
          as ModelDelivery;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelDelivery() / ModelDelivery.new instead')
  static ModelDelivery create() => ModelDelivery._();
  static $pb.GeneratedMessage $_createMessage() => ModelDelivery._();
  @$core.override
  ModelDelivery createEmptyInstance() => ModelDelivery._();
  @$core.pragma('dart2js:noInline')
  static ModelDelivery getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelDelivery>(
          ModelDelivery.$_createMessage);
  static ModelDelivery? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get eventId => $_getSZ(1);
  @$pb.TagNumber(2)
  set eventId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEventId() => $_has(1);
  @$pb.TagNumber(2)
  void clearEventId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get eventType => $_getSZ(2);
  @$pb.TagNumber(3)
  set eventType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEventType() => $_has(2);
  @$pb.TagNumber(3)
  void clearEventType() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get installationId => $_getSZ(3);
  @$pb.TagNumber(4)
  set installationId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasInstallationId() => $_has(3);
  @$pb.TagNumber(4)
  void clearInstallationId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get botId => $_getSZ(4);
  @$pb.TagNumber(5)
  set botId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBotId() => $_has(4);
  @$pb.TagNumber(5)
  void clearBotId() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get botEpoch => $_getI64(5);
  @$pb.TagNumber(6)
  set botEpoch($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasBotEpoch() => $_has(5);
  @$pb.TagNumber(6)
  void clearBotEpoch() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get merchantEpoch => $_getI64(6);
  @$pb.TagNumber(7)
  set merchantEpoch($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMerchantEpoch() => $_has(6);
  @$pb.TagNumber(7)
  void clearMerchantEpoch() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get permissionEpoch => $_getI64(7);
  @$pb.TagNumber(8)
  set permissionEpoch($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPermissionEpoch() => $_has(7);
  @$pb.TagNumber(8)
  void clearPermissionEpoch() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get actorId => $_getI64(8);
  @$pb.TagNumber(9)
  set actorId($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasActorId() => $_has(8);
  @$pb.TagNumber(9)
  void clearActorId() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get msgId => $_getI64(9);
  @$pb.TagNumber(10)
  set msgId($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasMsgId() => $_has(9);
  @$pb.TagNumber(10)
  void clearMsgId() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get eventTime => $_getI64(10);
  @$pb.TagNumber(11)
  set eventTime($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasEventTime() => $_has(10);
  @$pb.TagNumber(11)
  void clearEventTime() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.List<$core.int> get payload => $_getN(11);
  @$pb.TagNumber(12)
  set payload($core.List<$core.int> value) => $_setBytes(11, value);
  @$pb.TagNumber(12)
  $core.bool hasPayload() => $_has(11);
  @$pb.TagNumber(12)
  void clearPayload() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get state => $_getSZ(12);
  @$pb.TagNumber(13)
  set state($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasState() => $_has(12);
  @$pb.TagNumber(13)
  void clearState() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get attempts => $_getI64(13);
  @$pb.TagNumber(14)
  set attempts($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasAttempts() => $_has(13);
  @$pb.TagNumber(14)
  void clearAttempts() => $_clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get dueAtMs => $_getI64(14);
  @$pb.TagNumber(15)
  set dueAtMs($fixnum.Int64 value) => $_setInt64(14, value);
  @$pb.TagNumber(15)
  $core.bool hasDueAtMs() => $_has(14);
  @$pb.TagNumber(15)
  void clearDueAtMs() => $_clearField(15);

  @$pb.TagNumber(16)
  $core.String get streamKey => $_getSZ(15);
  @$pb.TagNumber(16)
  set streamKey($core.String value) => $_setString(15, value);
  @$pb.TagNumber(16)
  $core.bool hasStreamKey() => $_has(15);
  @$pb.TagNumber(16)
  void clearStreamKey() => $_clearField(16);
}

/// Temporary delivery target. Kept only in Valkey, never in a database table.
class ReplyRoute extends $pb.GeneratedMessage {
  factory ReplyRoute({
    $fixnum.Int64? merchantId,
    $core.String? botId,
    $fixnum.Int64? botUserId,
    $core.String? installationId,
    $core.String? conversationId,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? actorId,
    $core.String? eventId,
    $fixnum.Int64? sourceMsgId,
    $fixnum.Int64? expiresAtMs,
  }) {
    final result = ReplyRoute._();
    if (merchantId != null) result.merchantId = merchantId;
    if (botId != null) result.botId = botId;
    if (botUserId != null) result.botUserId = botUserId;
    if (installationId != null) result.installationId = installationId;
    if (conversationId != null) result.conversationId = conversationId;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (actorId != null) result.actorId = actorId;
    if (eventId != null) result.eventId = eventId;
    if (sourceMsgId != null) result.sourceMsgId = sourceMsgId;
    if (expiresAtMs != null) result.expiresAtMs = expiresAtMs;
    return result;
  }

  ReplyRoute._();

  factory ReplyRoute.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReplyRoute()..mergeFromBuffer(data, registry);
  factory ReplyRoute.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReplyRoute()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReplyRoute',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ReplyRoute.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'merchantId')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..aInt64(3, _omitFieldNames ? '' : 'botUserId')
    ..aOS(4, _omitFieldNames ? '' : 'installationId')
    ..aOS(5, _omitFieldNames ? '' : 'conversationId')
    ..aInt64(6, _omitFieldNames ? '' : 'peerId')
    ..aOS(7, _omitFieldNames ? '' : 'groupId')
    ..aInt64(8, _omitFieldNames ? '' : 'actorId')
    ..aOS(9, _omitFieldNames ? '' : 'eventId')
    ..aInt64(10, _omitFieldNames ? '' : 'sourceMsgId')
    ..aInt64(11, _omitFieldNames ? '' : 'expiresAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReplyRoute clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReplyRoute copyWith(void Function(ReplyRoute) updates) =>
      super.copyWith((message) => updates(message as ReplyRoute)) as ReplyRoute;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReplyRoute() / ReplyRoute.new instead')
  static ReplyRoute create() => ReplyRoute._();
  static $pb.GeneratedMessage $_createMessage() => ReplyRoute._();
  @$core.override
  ReplyRoute createEmptyInstance() => ReplyRoute._();
  @$core.pragma('dart2js:noInline')
  static ReplyRoute getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ReplyRoute>(ReplyRoute.$_createMessage);
  static ReplyRoute? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get merchantId => $_getI64(0);
  @$pb.TagNumber(1)
  set merchantId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMerchantId() => $_has(0);
  @$pb.TagNumber(1)
  void clearMerchantId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get botUserId => $_getI64(2);
  @$pb.TagNumber(3)
  set botUserId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBotUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearBotUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get installationId => $_getSZ(3);
  @$pb.TagNumber(4)
  set installationId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasInstallationId() => $_has(3);
  @$pb.TagNumber(4)
  void clearInstallationId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get conversationId => $_getSZ(4);
  @$pb.TagNumber(5)
  set conversationId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasConversationId() => $_has(4);
  @$pb.TagNumber(5)
  void clearConversationId() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get peerId => $_getI64(5);
  @$pb.TagNumber(6)
  set peerId($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPeerId() => $_has(5);
  @$pb.TagNumber(6)
  void clearPeerId() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get groupId => $_getSZ(6);
  @$pb.TagNumber(7)
  set groupId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasGroupId() => $_has(6);
  @$pb.TagNumber(7)
  void clearGroupId() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get actorId => $_getI64(7);
  @$pb.TagNumber(8)
  set actorId($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasActorId() => $_has(7);
  @$pb.TagNumber(8)
  void clearActorId() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get eventId => $_getSZ(8);
  @$pb.TagNumber(9)
  set eventId($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasEventId() => $_has(8);
  @$pb.TagNumber(9)
  void clearEventId() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get sourceMsgId => $_getI64(9);
  @$pb.TagNumber(10)
  set sourceMsgId($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasSourceMsgId() => $_has(9);
  @$pb.TagNumber(10)
  void clearSourceMsgId() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get expiresAtMs => $_getI64(10);
  @$pb.TagNumber(11)
  set expiresAtMs($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasExpiresAtMs() => $_has(10);
  @$pb.TagNumber(11)
  void clearExpiresAtMs() => $_clearField(11);
}

class ModelResource extends $pb.GeneratedMessage {
  factory ModelResource({
    $core.String? id,
    $core.String? botId,
    $core.String? resourceId,
  }) {
    final result = ModelResource._();
    if (id != null) result.id = id;
    if (botId != null) result.botId = botId;
    if (resourceId != null) result.resourceId = resourceId;
    return result;
  }

  ModelResource._();

  factory ModelResource.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelResource()..mergeFromBuffer(data, registry);
  factory ModelResource.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelResource()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelResource',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.bot'),
      createEmptyInstance: ModelResource.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'botId')
    ..aOS(3, _omitFieldNames ? '' : 'resourceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelResource clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelResource copyWith(void Function(ModelResource) updates) =>
      super.copyWith((message) => updates(message as ModelResource))
          as ModelResource;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelResource() / ModelResource.new instead')
  static ModelResource create() => ModelResource._();
  static $pb.GeneratedMessage $_createMessage() => ModelResource._();
  @$core.override
  ModelResource createEmptyInstance() => ModelResource._();
  @$core.pragma('dart2js:noInline')
  static ModelResource getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelResource>(
          ModelResource.$_createMessage);
  static ModelResource? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get botId => $_getSZ(1);
  @$pb.TagNumber(2)
  set botId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBotId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBotId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get resourceId => $_getSZ(2);
  @$pb.TagNumber(3)
  set resourceId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasResourceId() => $_has(2);
  @$pb.TagNumber(3)
  void clearResourceId() => $_clearField(3);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
