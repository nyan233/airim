// This is a generated file - do not edit.
//
// Generated from message/api.proto.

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
import '../infra/cronjob/api.pb.dart' as $2;
import '../infra/mq/api.pb.dart' as $1;
import 'api.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class TextContent extends $pb.GeneratedMessage {
  factory TextContent({
    $core.String? text,
  }) {
    final result = TextContent._();
    if (text != null) result.text = text;
    return result;
  }

  TextContent._();

  factory TextContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TextContent()..mergeFromBuffer(data, registry);
  factory TextContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TextContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TextContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: TextContent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TextContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TextContent copyWith(void Function(TextContent) updates) =>
      super.copyWith((message) => updates(message as TextContent))
          as TextContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TextContent() / TextContent.new instead')
  static TextContent create() => TextContent._();
  static $pb.GeneratedMessage $_createMessage() => TextContent._();
  @$core.override
  TextContent createEmptyInstance() => TextContent._();
  @$core.pragma('dart2js:noInline')
  static TextContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TextContent>(
          TextContent.$_createMessage);
  static TextContent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);
}

class RichTextNode extends $pb.GeneratedMessage {
  factory RichTextNode({
    $core.String? text,
    $fixnum.Int64? mentionUserId,
  }) {
    final result = RichTextNode._();
    if (text != null) result.text = text;
    if (mentionUserId != null) result.mentionUserId = mentionUserId;
    return result;
  }

  RichTextNode._();

  factory RichTextNode.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RichTextNode()..mergeFromBuffer(data, registry);
  factory RichTextNode.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RichTextNode()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RichTextNode',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: RichTextNode.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..aInt64(2, _omitFieldNames ? '' : 'mentionUserId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RichTextNode clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RichTextNode copyWith(void Function(RichTextNode) updates) =>
      super.copyWith((message) => updates(message as RichTextNode))
          as RichTextNode;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RichTextNode() / RichTextNode.new instead')
  static RichTextNode create() => RichTextNode._();
  static $pb.GeneratedMessage $_createMessage() => RichTextNode._();
  @$core.override
  RichTextNode createEmptyInstance() => RichTextNode._();
  @$core.pragma('dart2js:noInline')
  static RichTextNode getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RichTextNode>(
          RichTextNode.$_createMessage);
  static RichTextNode? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get mentionUserId => $_getI64(1);
  @$pb.TagNumber(2)
  set mentionUserId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMentionUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearMentionUserId() => $_clearField(2);
}

class RichTextContent extends $pb.GeneratedMessage {
  factory RichTextContent({
    $core.Iterable<RichTextNode>? nodes,
  }) {
    final result = RichTextContent._();
    if (nodes != null) result.nodes.addAll(nodes);
    return result;
  }

  RichTextContent._();

  factory RichTextContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RichTextContent()..mergeFromBuffer(data, registry);
  factory RichTextContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RichTextContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RichTextContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: RichTextContent.$_createMessage)
    ..pPM<RichTextNode>(1, _omitFieldNames ? '' : 'nodes',
        subBuilder: RichTextNode.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RichTextContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RichTextContent copyWith(void Function(RichTextContent) updates) =>
      super.copyWith((message) => updates(message as RichTextContent))
          as RichTextContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RichTextContent() / RichTextContent.new instead')
  static RichTextContent create() => RichTextContent._();
  static $pb.GeneratedMessage $_createMessage() => RichTextContent._();
  @$core.override
  RichTextContent createEmptyInstance() => RichTextContent._();
  @$core.pragma('dart2js:noInline')
  static RichTextContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RichTextContent>(
          RichTextContent.$_createMessage);
  static RichTextContent? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<RichTextNode> get nodes => $_getList(0);
}

class MediaContent extends $pb.GeneratedMessage {
  factory MediaContent({
    $core.String? resourceId,
    $core.String? caption,
  }) {
    final result = MediaContent._();
    if (resourceId != null) result.resourceId = resourceId;
    if (caption != null) result.caption = caption;
    return result;
  }

  MediaContent._();

  factory MediaContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaContent()..mergeFromBuffer(data, registry);
  factory MediaContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MediaContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: MediaContent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'resourceId')
    ..aOS(2, _omitFieldNames ? '' : 'caption')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaContent copyWith(void Function(MediaContent) updates) =>
      super.copyWith((message) => updates(message as MediaContent))
          as MediaContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MediaContent() / MediaContent.new instead')
  static MediaContent create() => MediaContent._();
  static $pb.GeneratedMessage $_createMessage() => MediaContent._();
  @$core.override
  MediaContent createEmptyInstance() => MediaContent._();
  @$core.pragma('dart2js:noInline')
  static MediaContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MediaContent>(
          MediaContent.$_createMessage);
  static MediaContent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get resourceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set resourceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasResourceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearResourceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get caption => $_getSZ(1);
  @$pb.TagNumber(2)
  set caption($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCaption() => $_has(1);
  @$pb.TagNumber(2)
  void clearCaption() => $_clearField(2);
}

class LinkContent extends $pb.GeneratedMessage {
  factory LinkContent({
    $core.String? url,
    $core.String? title,
    $core.String? description,
    $core.List<$core.int>? logoPng,
  }) {
    final result = LinkContent._();
    if (url != null) result.url = url;
    if (title != null) result.title = title;
    if (description != null) result.description = description;
    if (logoPng != null) result.logoPng = logoPng;
    return result;
  }

  LinkContent._();

  factory LinkContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinkContent()..mergeFromBuffer(data, registry);
  factory LinkContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinkContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LinkContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: LinkContent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'logoPng', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinkContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinkContent copyWith(void Function(LinkContent) updates) =>
      super.copyWith((message) => updates(message as LinkContent))
          as LinkContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LinkContent() / LinkContent.new instead')
  static LinkContent create() => LinkContent._();
  static $pb.GeneratedMessage $_createMessage() => LinkContent._();
  @$core.override
  LinkContent createEmptyInstance() => LinkContent._();
  @$core.pragma('dart2js:noInline')
  static LinkContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LinkContent>(
          LinkContent.$_createMessage);
  static LinkContent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get logoPng => $_getN(3);
  @$pb.TagNumber(4)
  set logoPng($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLogoPng() => $_has(3);
  @$pb.TagNumber(4)
  void clearLogoPng() => $_clearField(4);
}

class EncryptedContent extends $pb.GeneratedMessage {
  factory EncryptedContent({
    $core.String? protocol,
    $core.Iterable<DeviceEnvelope>? envelopes,
    $core.Iterable<$core.String>? resourceIds,
  }) {
    final result = EncryptedContent._();
    if (protocol != null) result.protocol = protocol;
    if (envelopes != null) result.envelopes.addAll(envelopes);
    if (resourceIds != null) result.resourceIds.addAll(resourceIds);
    return result;
  }

  EncryptedContent._();

  factory EncryptedContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EncryptedContent()..mergeFromBuffer(data, registry);
  factory EncryptedContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EncryptedContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EncryptedContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: EncryptedContent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'protocol')
    ..pPM<DeviceEnvelope>(2, _omitFieldNames ? '' : 'envelopes',
        subBuilder: DeviceEnvelope.$_createMessage)
    ..pPS(3, _omitFieldNames ? '' : 'resourceIds')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncryptedContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncryptedContent copyWith(void Function(EncryptedContent) updates) =>
      super.copyWith((message) => updates(message as EncryptedContent))
          as EncryptedContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EncryptedContent() / EncryptedContent.new instead')
  static EncryptedContent create() => EncryptedContent._();
  static $pb.GeneratedMessage $_createMessage() => EncryptedContent._();
  @$core.override
  EncryptedContent createEmptyInstance() => EncryptedContent._();
  @$core.pragma('dart2js:noInline')
  static EncryptedContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EncryptedContent>(
          EncryptedContent.$_createMessage);
  static EncryptedContent? _defaultInstance;

  /// Each opaque envelope is produced by the sender's selected client protocol.
  @$pb.TagNumber(1)
  $core.String get protocol => $_getSZ(0);
  @$pb.TagNumber(1)
  set protocol($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProtocol() => $_has(0);
  @$pb.TagNumber(1)
  void clearProtocol() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<DeviceEnvelope> get envelopes => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get resourceIds => $_getList(2);
}

class DeviceEnvelope extends $pb.GeneratedMessage {
  factory DeviceEnvelope({
    $core.String? deviceId,
    $core.List<$core.int>? ciphertext,
    $fixnum.Int64? bundleVersion,
  }) {
    final result = DeviceEnvelope._();
    if (deviceId != null) result.deviceId = deviceId;
    if (ciphertext != null) result.ciphertext = ciphertext;
    if (bundleVersion != null) result.bundleVersion = bundleVersion;
    return result;
  }

  DeviceEnvelope._();

  factory DeviceEnvelope.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceEnvelope()..mergeFromBuffer(data, registry);
  factory DeviceEnvelope.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceEnvelope()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeviceEnvelope',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: DeviceEnvelope.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'ciphertext', $pb.PbFieldType.OY)
    ..aInt64(3, _omitFieldNames ? '' : 'bundleVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceEnvelope clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceEnvelope copyWith(void Function(DeviceEnvelope) updates) =>
      super.copyWith((message) => updates(message as DeviceEnvelope))
          as DeviceEnvelope;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeviceEnvelope() / DeviceEnvelope.new instead')
  static DeviceEnvelope create() => DeviceEnvelope._();
  static $pb.GeneratedMessage $_createMessage() => DeviceEnvelope._();
  @$core.override
  DeviceEnvelope createEmptyInstance() => DeviceEnvelope._();
  @$core.pragma('dart2js:noInline')
  static DeviceEnvelope getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeviceEnvelope>(
          DeviceEnvelope.$_createMessage);
  static DeviceEnvelope? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get deviceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set deviceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get ciphertext => $_getN(1);
  @$pb.TagNumber(2)
  set ciphertext($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCiphertext() => $_has(1);
  @$pb.TagNumber(2)
  void clearCiphertext() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get bundleVersion => $_getI64(2);
  @$pb.TagNumber(3)
  set bundleVersion($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBundleVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearBundleVersion() => $_clearField(3);
}

class ContactCardContent extends $pb.GeneratedMessage {
  factory ContactCardContent({
    $fixnum.Int64? contactId,
    $core.String? userAvatar,
    $core.String? userName,
    $core.String? userSign,
  }) {
    final result = ContactCardContent._();
    if (contactId != null) result.contactId = contactId;
    if (userAvatar != null) result.userAvatar = userAvatar;
    if (userName != null) result.userName = userName;
    if (userSign != null) result.userSign = userSign;
    return result;
  }

  ContactCardContent._();

  factory ContactCardContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactCardContent()..mergeFromBuffer(data, registry);
  factory ContactCardContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactCardContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ContactCardContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ContactCardContent.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'contactId')
    ..aOS(2, _omitFieldNames ? '' : 'userAvatar')
    ..aOS(3, _omitFieldNames ? '' : 'userName')
    ..aOS(4, _omitFieldNames ? '' : 'userSign')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactCardContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactCardContent copyWith(void Function(ContactCardContent) updates) =>
      super.copyWith((message) => updates(message as ContactCardContent))
          as ContactCardContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ContactCardContent() / ContactCardContent.new instead')
  static ContactCardContent create() => ContactCardContent._();
  static $pb.GeneratedMessage $_createMessage() => ContactCardContent._();
  @$core.override
  ContactCardContent createEmptyInstance() => ContactCardContent._();
  @$core.pragma('dart2js:noInline')
  static ContactCardContent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ContactCardContent>(
          ContactCardContent.$_createMessage);
  static ContactCardContent? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get contactId => $_getI64(0);
  @$pb.TagNumber(1)
  set contactId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContactId() => $_has(0);
  @$pb.TagNumber(1)
  void clearContactId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get userAvatar => $_getSZ(1);
  @$pb.TagNumber(2)
  set userAvatar($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserAvatar() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserAvatar() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get userName => $_getSZ(2);
  @$pb.TagNumber(3)
  set userName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserName() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get userSign => $_getSZ(3);
  @$pb.TagNumber(4)
  set userSign($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUserSign() => $_has(3);
  @$pb.TagNumber(4)
  void clearUserSign() => $_clearField(4);
}

class CallContent extends $pb.GeneratedMessage {
  factory CallContent({
    $core.String? callId,
    $core.bool? video,
    $core.String? result,
    $fixnum.Int64? durationMs,
  }) {
    final result$ = CallContent._();
    if (callId != null) result$.callId = callId;
    if (video != null) result$.video = video;
    if (result != null) result$.result = result;
    if (durationMs != null) result$.durationMs = durationMs;
    return result$;
  }

  CallContent._();

  factory CallContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CallContent()..mergeFromBuffer(data, registry);
  factory CallContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CallContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CallContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: CallContent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'callId')
    ..aOB(2, _omitFieldNames ? '' : 'video')
    ..aOS(3, _omitFieldNames ? '' : 'result')
    ..aInt64(4, _omitFieldNames ? '' : 'durationMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CallContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CallContent copyWith(void Function(CallContent) updates) =>
      super.copyWith((message) => updates(message as CallContent))
          as CallContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CallContent() / CallContent.new instead')
  static CallContent create() => CallContent._();
  static $pb.GeneratedMessage $_createMessage() => CallContent._();
  @$core.override
  CallContent createEmptyInstance() => CallContent._();
  @$core.pragma('dart2js:noInline')
  static CallContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CallContent>(
          CallContent.$_createMessage);
  static CallContent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get callId => $_getSZ(0);
  @$pb.TagNumber(1)
  set callId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCallId() => $_has(0);
  @$pb.TagNumber(1)
  void clearCallId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get video => $_getBF(1);
  @$pb.TagNumber(2)
  set video($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVideo() => $_has(1);
  @$pb.TagNumber(2)
  void clearVideo() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get result => $_getSZ(2);
  @$pb.TagNumber(3)
  set result($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasResult() => $_has(2);
  @$pb.TagNumber(3)
  void clearResult() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get durationMs => $_getI64(3);
  @$pb.TagNumber(4)
  set durationMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDurationMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearDurationMs() => $_clearField(4);
}

class RecordCallRequest extends $pb.GeneratedMessage {
  factory RecordCallRequest({
    $fixnum.Int64? callerId,
    $fixnum.Int64? calleeId,
    CallContent? call,
  }) {
    final result = RecordCallRequest._();
    if (callerId != null) result.callerId = callerId;
    if (calleeId != null) result.calleeId = calleeId;
    if (call != null) result.call = call;
    return result;
  }

  RecordCallRequest._();

  factory RecordCallRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RecordCallRequest()..mergeFromBuffer(data, registry);
  factory RecordCallRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RecordCallRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RecordCallRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: RecordCallRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'callerId')
    ..aInt64(2, _omitFieldNames ? '' : 'calleeId')
    ..aOM<CallContent>(3, _omitFieldNames ? '' : 'call',
        subBuilder: CallContent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RecordCallRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RecordCallRequest copyWith(void Function(RecordCallRequest) updates) =>
      super.copyWith((message) => updates(message as RecordCallRequest))
          as RecordCallRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RecordCallRequest() / RecordCallRequest.new instead')
  static RecordCallRequest create() => RecordCallRequest._();
  static $pb.GeneratedMessage $_createMessage() => RecordCallRequest._();
  @$core.override
  RecordCallRequest createEmptyInstance() => RecordCallRequest._();
  @$core.pragma('dart2js:noInline')
  static RecordCallRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RecordCallRequest>(
          RecordCallRequest.$_createMessage);
  static RecordCallRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get callerId => $_getI64(0);
  @$pb.TagNumber(1)
  set callerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCallerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearCallerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get calleeId => $_getI64(1);
  @$pb.TagNumber(2)
  set calleeId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCalleeId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCalleeId() => $_clearField(2);

  @$pb.TagNumber(3)
  CallContent get call => $_getN(2);
  @$pb.TagNumber(3)
  set call(CallContent value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasCall() => $_has(2);
  @$pb.TagNumber(3)
  void clearCall() => $_clearField(3);
  @$pb.TagNumber(3)
  CallContent ensureCall() => $_ensure(2);
}

enum MessageContent_Body {
  text,
  richText,
  media,
  link,
  encrypted,
  contactCard,
  call,
  notSet
}

class MessageContent extends $pb.GeneratedMessage {
  factory MessageContent({
    TextContent? text,
    RichTextContent? richText,
    MediaContent? media,
    LinkContent? link,
    EncryptedContent? encrypted,
    ContactCardContent? contactCard,
    CallContent? call,
  }) {
    final result = MessageContent._();
    if (text != null) result.text = text;
    if (richText != null) result.richText = richText;
    if (media != null) result.media = media;
    if (link != null) result.link = link;
    if (encrypted != null) result.encrypted = encrypted;
    if (contactCard != null) result.contactCard = contactCard;
    if (call != null) result.call = call;
    return result;
  }

  MessageContent._();

  factory MessageContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MessageContent()..mergeFromBuffer(data, registry);
  factory MessageContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MessageContent()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, MessageContent_Body>
      _MessageContent_BodyByTag = {
    1: MessageContent_Body.text,
    2: MessageContent_Body.richText,
    3: MessageContent_Body.media,
    4: MessageContent_Body.link,
    5: MessageContent_Body.encrypted,
    6: MessageContent_Body.contactCard,
    7: MessageContent_Body.call,
    0: MessageContent_Body.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MessageContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: MessageContent.$_createMessage)
    ..oo(0, [1, 2, 3, 4, 5, 6, 7])
    ..aOM<TextContent>(1, _omitFieldNames ? '' : 'text',
        subBuilder: TextContent.$_createMessage)
    ..aOM<RichTextContent>(2, _omitFieldNames ? '' : 'richText',
        subBuilder: RichTextContent.$_createMessage)
    ..aOM<MediaContent>(3, _omitFieldNames ? '' : 'media',
        subBuilder: MediaContent.$_createMessage)
    ..aOM<LinkContent>(4, _omitFieldNames ? '' : 'link',
        subBuilder: LinkContent.$_createMessage)
    ..aOM<EncryptedContent>(5, _omitFieldNames ? '' : 'encrypted',
        subBuilder: EncryptedContent.$_createMessage)
    ..aOM<ContactCardContent>(6, _omitFieldNames ? '' : 'contactCard',
        subBuilder: ContactCardContent.$_createMessage)
    ..aOM<CallContent>(7, _omitFieldNames ? '' : 'call',
        subBuilder: CallContent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MessageContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MessageContent copyWith(void Function(MessageContent) updates) =>
      super.copyWith((message) => updates(message as MessageContent))
          as MessageContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MessageContent() / MessageContent.new instead')
  static MessageContent create() => MessageContent._();
  static $pb.GeneratedMessage $_createMessage() => MessageContent._();
  @$core.override
  MessageContent createEmptyInstance() => MessageContent._();
  @$core.pragma('dart2js:noInline')
  static MessageContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MessageContent>(
          MessageContent.$_createMessage);
  static MessageContent? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  @$pb.TagNumber(6)
  @$pb.TagNumber(7)
  MessageContent_Body whichBody() =>
      _MessageContent_BodyByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  @$pb.TagNumber(6)
  @$pb.TagNumber(7)
  void clearBody() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  TextContent get text => $_getN(0);
  @$pb.TagNumber(1)
  set text(TextContent value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);
  @$pb.TagNumber(1)
  TextContent ensureText() => $_ensure(0);

  @$pb.TagNumber(2)
  RichTextContent get richText => $_getN(1);
  @$pb.TagNumber(2)
  set richText(RichTextContent value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasRichText() => $_has(1);
  @$pb.TagNumber(2)
  void clearRichText() => $_clearField(2);
  @$pb.TagNumber(2)
  RichTextContent ensureRichText() => $_ensure(1);

  @$pb.TagNumber(3)
  MediaContent get media => $_getN(2);
  @$pb.TagNumber(3)
  set media(MediaContent value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasMedia() => $_has(2);
  @$pb.TagNumber(3)
  void clearMedia() => $_clearField(3);
  @$pb.TagNumber(3)
  MediaContent ensureMedia() => $_ensure(2);

  @$pb.TagNumber(4)
  LinkContent get link => $_getN(3);
  @$pb.TagNumber(4)
  set link(LinkContent value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasLink() => $_has(3);
  @$pb.TagNumber(4)
  void clearLink() => $_clearField(4);
  @$pb.TagNumber(4)
  LinkContent ensureLink() => $_ensure(3);

  @$pb.TagNumber(5)
  EncryptedContent get encrypted => $_getN(4);
  @$pb.TagNumber(5)
  set encrypted(EncryptedContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasEncrypted() => $_has(4);
  @$pb.TagNumber(5)
  void clearEncrypted() => $_clearField(5);
  @$pb.TagNumber(5)
  EncryptedContent ensureEncrypted() => $_ensure(4);

  @$pb.TagNumber(6)
  ContactCardContent get contactCard => $_getN(5);
  @$pb.TagNumber(6)
  set contactCard(ContactCardContent value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasContactCard() => $_has(5);
  @$pb.TagNumber(6)
  void clearContactCard() => $_clearField(6);
  @$pb.TagNumber(6)
  ContactCardContent ensureContactCard() => $_ensure(5);

  @$pb.TagNumber(7)
  CallContent get call => $_getN(6);
  @$pb.TagNumber(7)
  set call(CallContent value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasCall() => $_has(6);
  @$pb.TagNumber(7)
  void clearCall() => $_clearField(7);
  @$pb.TagNumber(7)
  CallContent ensureCall() => $_ensure(6);
}

class Entry extends $pb.GeneratedMessage {
  factory Entry({
    $fixnum.Int64? msgId,
    $fixnum.Int64? senderId,
    $core.String? clientMsgId,
    Kind? kind,
    MessageContent? content,
    $fixnum.Int64? sentAtMs,
    $fixnum.Int64? revokedAtMs,
    $fixnum.Int64? lastBlockId,
  }) {
    final result = Entry._();
    if (msgId != null) result.msgId = msgId;
    if (senderId != null) result.senderId = senderId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    if (sentAtMs != null) result.sentAtMs = sentAtMs;
    if (revokedAtMs != null) result.revokedAtMs = revokedAtMs;
    if (lastBlockId != null) result.lastBlockId = lastBlockId;
    return result;
  }

  Entry._();

  factory Entry.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Entry()..mergeFromBuffer(data, registry);
  factory Entry.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Entry()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Entry',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: Entry.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'msgId')
    ..aInt64(2, _omitFieldNames ? '' : 'senderId')
    ..aOS(3, _omitFieldNames ? '' : 'clientMsgId')
    ..aE<Kind>(4, _omitFieldNames ? '' : 'kind', enumValues: Kind.values)
    ..aOM<MessageContent>(5, _omitFieldNames ? '' : 'content',
        subBuilder: MessageContent.$_createMessage)
    ..aInt64(6, _omitFieldNames ? '' : 'sentAtMs')
    ..aInt64(7, _omitFieldNames ? '' : 'revokedAtMs')
    ..aInt64(8, _omitFieldNames ? '' : 'lastBlockId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Entry clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Entry copyWith(void Function(Entry) updates) =>
      super.copyWith((message) => updates(message as Entry)) as Entry;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Entry() / Entry.new instead')
  static Entry create() => Entry._();
  static $pb.GeneratedMessage $_createMessage() => Entry._();
  @$core.override
  Entry createEmptyInstance() => Entry._();
  @$core.pragma('dart2js:noInline')
  static Entry getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Entry>(Entry.$_createMessage);
  static Entry? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get msgId => $_getI64(0);
  @$pb.TagNumber(1)
  set msgId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMsgId() => $_has(0);
  @$pb.TagNumber(1)
  void clearMsgId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get senderId => $_getI64(1);
  @$pb.TagNumber(2)
  set senderId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSenderId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSenderId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get clientMsgId => $_getSZ(2);
  @$pb.TagNumber(3)
  set clientMsgId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasClientMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearClientMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  Kind get kind => $_getN(3);
  @$pb.TagNumber(4)
  set kind(Kind value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  MessageContent get content => $_getN(4);
  @$pb.TagNumber(5)
  set content(MessageContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);
  @$pb.TagNumber(5)
  MessageContent ensureContent() => $_ensure(4);

  @$pb.TagNumber(6)
  $fixnum.Int64 get sentAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set sentAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSentAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearSentAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get revokedAtMs => $_getI64(6);
  @$pb.TagNumber(7)
  set revokedAtMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRevokedAtMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearRevokedAtMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get lastBlockId => $_getI64(7);
  @$pb.TagNumber(8)
  set lastBlockId($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLastBlockId() => $_has(7);
  @$pb.TagNumber(8)
  void clearLastBlockId() => $_clearField(8);
}

class SendRequest extends $pb.GeneratedMessage {
  factory SendRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.String? clientMsgId,
    Kind? kind,
    MessageContent? content,
    $core.String? groupId,
  }) {
    final result = SendRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    if (groupId != null) result.groupId = groupId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: SendRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'clientMsgId')
    ..aE<Kind>(4, _omitFieldNames ? '' : 'kind', enumValues: Kind.values)
    ..aOM<MessageContent>(5, _omitFieldNames ? '' : 'content',
        subBuilder: MessageContent.$_createMessage)
    ..aOS(6, _omitFieldNames ? '' : 'groupId')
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
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get clientMsgId => $_getSZ(2);
  @$pb.TagNumber(3)
  set clientMsgId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasClientMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearClientMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  Kind get kind => $_getN(3);
  @$pb.TagNumber(4)
  set kind(Kind value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  MessageContent get content => $_getN(4);
  @$pb.TagNumber(5)
  set content(MessageContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);
  @$pb.TagNumber(5)
  MessageContent ensureContent() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.String get groupId => $_getSZ(5);
  @$pb.TagNumber(6)
  set groupId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasGroupId() => $_has(5);
  @$pb.TagNumber(6)
  void clearGroupId() => $_clearField(6);
}

class MessageRequest extends $pb.GeneratedMessage {
  factory MessageRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $fixnum.Int64? msgId,
    $core.String? groupId,
  }) {
    final result = MessageRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (msgId != null) result.msgId = msgId;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  MessageRequest._();

  factory MessageRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MessageRequest()..mergeFromBuffer(data, registry);
  factory MessageRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MessageRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MessageRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: MessageRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'msgId')
    ..aOS(4, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MessageRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MessageRequest copyWith(void Function(MessageRequest) updates) =>
      super.copyWith((message) => updates(message as MessageRequest))
          as MessageRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MessageRequest() / MessageRequest.new instead')
  static MessageRequest create() => MessageRequest._();
  static $pb.GeneratedMessage $_createMessage() => MessageRequest._();
  @$core.override
  MessageRequest createEmptyInstance() => MessageRequest._();
  @$core.pragma('dart2js:noInline')
  static MessageRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MessageRequest>(
          MessageRequest.$_createMessage);
  static MessageRequest? _defaultInstance;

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
  $fixnum.Int64 get msgId => $_getI64(2);
  @$pb.TagNumber(3)
  set msgId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get groupId => $_getSZ(3);
  @$pb.TagNumber(4)
  set groupId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGroupId() => $_has(3);
  @$pb.TagNumber(4)
  void clearGroupId() => $_clearField(4);
}

class ConversationRequest extends $pb.GeneratedMessage {
  factory ConversationRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.String? groupId,
  }) {
    final result = ConversationRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  ConversationRequest._();

  factory ConversationRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationRequest()..mergeFromBuffer(data, registry);
  factory ConversationRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConversationRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ConversationRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationRequest copyWith(void Function(ConversationRequest) updates) =>
      super.copyWith((message) => updates(message as ConversationRequest))
          as ConversationRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ConversationRequest() / ConversationRequest.new instead')
  static ConversationRequest create() => ConversationRequest._();
  static $pb.GeneratedMessage $_createMessage() => ConversationRequest._();
  @$core.override
  ConversationRequest createEmptyInstance() => ConversationRequest._();
  @$core.pragma('dart2js:noInline')
  static ConversationRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConversationRequest>(
          ConversationRequest.$_createMessage);
  static ConversationRequest? _defaultInstance;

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

class MessageResponse extends $pb.GeneratedMessage {
  factory MessageResponse({
    $0.Status? status,
    Entry? message,
  }) {
    final result = MessageResponse._();
    if (status != null) result.status = status;
    if (message != null) result.message = message;
    return result;
  }

  MessageResponse._();

  factory MessageResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MessageResponse()..mergeFromBuffer(data, registry);
  factory MessageResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MessageResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MessageResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: MessageResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Entry>(2, _omitFieldNames ? '' : 'message',
        subBuilder: Entry.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MessageResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MessageResponse copyWith(void Function(MessageResponse) updates) =>
      super.copyWith((message) => updates(message as MessageResponse))
          as MessageResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MessageResponse() / MessageResponse.new instead')
  static MessageResponse create() => MessageResponse._();
  static $pb.GeneratedMessage $_createMessage() => MessageResponse._();
  @$core.override
  MessageResponse createEmptyInstance() => MessageResponse._();
  @$core.pragma('dart2js:noInline')
  static MessageResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MessageResponse>(
          MessageResponse.$_createMessage);
  static MessageResponse? _defaultInstance;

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
  Entry get message => $_getN(1);
  @$pb.TagNumber(2)
  set message(Entry value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => $_clearField(2);
  @$pb.TagNumber(2)
  Entry ensureMessage() => $_ensure(1);
}

class SyncRequest extends $pb.GeneratedMessage {
  factory SyncRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $fixnum.Int64? after,
    $core.int? limit,
    $core.String? groupId,
  }) {
    final result = SyncRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (after != null) result.after = after;
    if (limit != null) result.limit = limit;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  SyncRequest._();

  factory SyncRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SyncRequest()..mergeFromBuffer(data, registry);
  factory SyncRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SyncRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SyncRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: SyncRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'after')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aOS(5, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SyncRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SyncRequest copyWith(void Function(SyncRequest) updates) =>
      super.copyWith((message) => updates(message as SyncRequest))
          as SyncRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SyncRequest() / SyncRequest.new instead')
  static SyncRequest create() => SyncRequest._();
  static $pb.GeneratedMessage $_createMessage() => SyncRequest._();
  @$core.override
  SyncRequest createEmptyInstance() => SyncRequest._();
  @$core.pragma('dart2js:noInline')
  static SyncRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SyncRequest>(
          SyncRequest.$_createMessage);
  static SyncRequest? _defaultInstance;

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
  $fixnum.Int64 get after => $_getI64(2);
  @$pb.TagNumber(3)
  set after($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAfter() => $_has(2);
  @$pb.TagNumber(3)
  void clearAfter() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get groupId => $_getSZ(4);
  @$pb.TagNumber(5)
  set groupId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasGroupId() => $_has(4);
  @$pb.TagNumber(5)
  void clearGroupId() => $_clearField(5);
}

class HistoryRequest extends $pb.GeneratedMessage {
  factory HistoryRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $fixnum.Int64? beforeMsgId,
    $core.int? limit,
    $core.String? groupId,
  }) {
    final result = HistoryRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (beforeMsgId != null) result.beforeMsgId = beforeMsgId;
    if (limit != null) result.limit = limit;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  HistoryRequest._();

  factory HistoryRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HistoryRequest()..mergeFromBuffer(data, registry);
  factory HistoryRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HistoryRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HistoryRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: HistoryRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'beforeMsgId')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aOS(5, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HistoryRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HistoryRequest copyWith(void Function(HistoryRequest) updates) =>
      super.copyWith((message) => updates(message as HistoryRequest))
          as HistoryRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HistoryRequest() / HistoryRequest.new instead')
  static HistoryRequest create() => HistoryRequest._();
  static $pb.GeneratedMessage $_createMessage() => HistoryRequest._();
  @$core.override
  HistoryRequest createEmptyInstance() => HistoryRequest._();
  @$core.pragma('dart2js:noInline')
  static HistoryRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HistoryRequest>(
          HistoryRequest.$_createMessage);
  static HistoryRequest? _defaultInstance;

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
  $fixnum.Int64 get beforeMsgId => $_getI64(2);
  @$pb.TagNumber(3)
  set beforeMsgId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBeforeMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearBeforeMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get groupId => $_getSZ(4);
  @$pb.TagNumber(5)
  set groupId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasGroupId() => $_has(4);
  @$pb.TagNumber(5)
  void clearGroupId() => $_clearField(5);
}

class PageResponse extends $pb.GeneratedMessage {
  factory PageResponse({
    $0.Status? status,
    $core.Iterable<Entry>? messages,
    $fixnum.Int64? cursor,
    $core.bool? hasMore,
  }) {
    final result = PageResponse._();
    if (status != null) result.status = status;
    if (messages != null) result.messages.addAll(messages);
    if (cursor != null) result.cursor = cursor;
    if (hasMore != null) result.hasMore = hasMore;
    return result;
  }

  PageResponse._();

  factory PageResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PageResponse()..mergeFromBuffer(data, registry);
  factory PageResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PageResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PageResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: PageResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Entry>(2, _omitFieldNames ? '' : 'messages',
        subBuilder: Entry.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'cursor')
    ..aOB(4, _omitFieldNames ? '' : 'hasMore')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PageResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PageResponse copyWith(void Function(PageResponse) updates) =>
      super.copyWith((message) => updates(message as PageResponse))
          as PageResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PageResponse() / PageResponse.new instead')
  static PageResponse create() => PageResponse._();
  static $pb.GeneratedMessage $_createMessage() => PageResponse._();
  @$core.override
  PageResponse createEmptyInstance() => PageResponse._();
  @$core.pragma('dart2js:noInline')
  static PageResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PageResponse>(
          PageResponse.$_createMessage);
  static PageResponse? _defaultInstance;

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
  $pb.PbList<Entry> get messages => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get cursor => $_getI64(2);
  @$pb.TagNumber(3)
  set cursor($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCursor() => $_has(2);
  @$pb.TagNumber(3)
  void clearCursor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get hasMore => $_getBF(3);
  @$pb.TagNumber(4)
  set hasMore($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHasMore() => $_has(3);
  @$pb.TagNumber(4)
  void clearHasMore() => $_clearField(4);
}

/// Only previously committed local cursors can be explicitly confirmed.
class SyncPosition extends $pb.GeneratedMessage {
  factory SyncPosition({
    $fixnum.Int64? peerId,
    $fixnum.Int64? after,
    $core.bool? confirmAfter,
  }) {
    final result = SyncPosition._();
    if (peerId != null) result.peerId = peerId;
    if (after != null) result.after = after;
    if (confirmAfter != null) result.confirmAfter = confirmAfter;
    return result;
  }

  SyncPosition._();

  factory SyncPosition.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SyncPosition()..mergeFromBuffer(data, registry);
  factory SyncPosition.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SyncPosition()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SyncPosition',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: SyncPosition.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aInt64(2, _omitFieldNames ? '' : 'after')
    ..aOB(3, _omitFieldNames ? '' : 'confirmAfter')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SyncPosition clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SyncPosition copyWith(void Function(SyncPosition) updates) =>
      super.copyWith((message) => updates(message as SyncPosition))
          as SyncPosition;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SyncPosition() / SyncPosition.new instead')
  static SyncPosition create() => SyncPosition._();
  static $pb.GeneratedMessage $_createMessage() => SyncPosition._();
  @$core.override
  SyncPosition createEmptyInstance() => SyncPosition._();
  @$core.pragma('dart2js:noInline')
  static SyncPosition getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SyncPosition>(
          SyncPosition.$_createMessage);
  static SyncPosition? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get after => $_getI64(1);
  @$pb.TagNumber(2)
  set after($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfter() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfter() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get confirmAfter => $_getBF(2);
  @$pb.TagNumber(3)
  set confirmAfter($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasConfirmAfter() => $_has(2);
  @$pb.TagNumber(3)
  void clearConfirmAfter() => $_clearField(3);
}

class BatchSyncRequest extends $pb.GeneratedMessage {
  factory BatchSyncRequest({
    $core.String? sessionToken,
    $core.Iterable<SyncPosition>? positions,
  }) {
    final result = BatchSyncRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (positions != null) result.positions.addAll(positions);
    return result;
  }

  BatchSyncRequest._();

  factory BatchSyncRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchSyncRequest()..mergeFromBuffer(data, registry);
  factory BatchSyncRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchSyncRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BatchSyncRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: BatchSyncRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..pPM<SyncPosition>(2, _omitFieldNames ? '' : 'positions',
        subBuilder: SyncPosition.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchSyncRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchSyncRequest copyWith(void Function(BatchSyncRequest) updates) =>
      super.copyWith((message) => updates(message as BatchSyncRequest))
          as BatchSyncRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BatchSyncRequest() / BatchSyncRequest.new instead')
  static BatchSyncRequest create() => BatchSyncRequest._();
  static $pb.GeneratedMessage $_createMessage() => BatchSyncRequest._();
  @$core.override
  BatchSyncRequest createEmptyInstance() => BatchSyncRequest._();
  @$core.pragma('dart2js:noInline')
  static BatchSyncRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BatchSyncRequest>(
          BatchSyncRequest.$_createMessage);
  static BatchSyncRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<SyncPosition> get positions => $_getList(1);
}

class PeerPage extends $pb.GeneratedMessage {
  factory PeerPage({
    $fixnum.Int64? peerId,
    PageResponse? page,
  }) {
    final result = PeerPage._();
    if (peerId != null) result.peerId = peerId;
    if (page != null) result.page = page;
    return result;
  }

  PeerPage._();

  factory PeerPage.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeerPage()..mergeFromBuffer(data, registry);
  factory PeerPage.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeerPage()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PeerPage',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: PeerPage.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aOM<PageResponse>(2, _omitFieldNames ? '' : 'page',
        subBuilder: PageResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeerPage clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeerPage copyWith(void Function(PeerPage) updates) =>
      super.copyWith((message) => updates(message as PeerPage)) as PeerPage;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PeerPage() / PeerPage.new instead')
  static PeerPage create() => PeerPage._();
  static $pb.GeneratedMessage $_createMessage() => PeerPage._();
  @$core.override
  PeerPage createEmptyInstance() => PeerPage._();
  @$core.pragma('dart2js:noInline')
  static PeerPage getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PeerPage>(PeerPage.$_createMessage);
  static PeerPage? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  PageResponse get page => $_getN(1);
  @$pb.TagNumber(2)
  set page(PageResponse value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPage() => $_has(1);
  @$pb.TagNumber(2)
  void clearPage() => $_clearField(2);
  @$pb.TagNumber(2)
  PageResponse ensurePage() => $_ensure(1);
}

class BatchSyncResponse extends $pb.GeneratedMessage {
  factory BatchSyncResponse({
    $0.Status? status,
    $core.Iterable<PeerPage>? pages,
  }) {
    final result = BatchSyncResponse._();
    if (status != null) result.status = status;
    if (pages != null) result.pages.addAll(pages);
    return result;
  }

  BatchSyncResponse._();

  factory BatchSyncResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchSyncResponse()..mergeFromBuffer(data, registry);
  factory BatchSyncResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BatchSyncResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BatchSyncResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: BatchSyncResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<PeerPage>(2, _omitFieldNames ? '' : 'pages',
        subBuilder: PeerPage.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchSyncResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BatchSyncResponse copyWith(void Function(BatchSyncResponse) updates) =>
      super.copyWith((message) => updates(message as BatchSyncResponse))
          as BatchSyncResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BatchSyncResponse() / BatchSyncResponse.new instead')
  static BatchSyncResponse create() => BatchSyncResponse._();
  static $pb.GeneratedMessage $_createMessage() => BatchSyncResponse._();
  @$core.override
  BatchSyncResponse createEmptyInstance() => BatchSyncResponse._();
  @$core.pragma('dart2js:noInline')
  static BatchSyncResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BatchSyncResponse>(
          BatchSyncResponse.$_createMessage);
  static BatchSyncResponse? _defaultInstance;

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
  $pb.PbList<PeerPage> get pages => $_getList(1);
}

class ConfirmSyncRequest extends $pb.GeneratedMessage {
  factory ConfirmSyncRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $fixnum.Int64? syncedThrough,
    $core.String? groupId,
  }) {
    final result = ConfirmSyncRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (syncedThrough != null) result.syncedThrough = syncedThrough;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  ConfirmSyncRequest._();

  factory ConfirmSyncRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConfirmSyncRequest()..mergeFromBuffer(data, registry);
  factory ConfirmSyncRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConfirmSyncRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConfirmSyncRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ConfirmSyncRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'syncedThrough')
    ..aOS(4, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfirmSyncRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfirmSyncRequest copyWith(void Function(ConfirmSyncRequest) updates) =>
      super.copyWith((message) => updates(message as ConfirmSyncRequest))
          as ConfirmSyncRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConfirmSyncRequest() / ConfirmSyncRequest.new instead')
  static ConfirmSyncRequest create() => ConfirmSyncRequest._();
  static $pb.GeneratedMessage $_createMessage() => ConfirmSyncRequest._();
  @$core.override
  ConfirmSyncRequest createEmptyInstance() => ConfirmSyncRequest._();
  @$core.pragma('dart2js:noInline')
  static ConfirmSyncRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConfirmSyncRequest>(
          ConfirmSyncRequest.$_createMessage);
  static ConfirmSyncRequest? _defaultInstance;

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
  $fixnum.Int64 get syncedThrough => $_getI64(2);
  @$pb.TagNumber(3)
  set syncedThrough($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSyncedThrough() => $_has(2);
  @$pb.TagNumber(3)
  void clearSyncedThrough() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get groupId => $_getSZ(3);
  @$pb.TagNumber(4)
  set groupId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGroupId() => $_has(3);
  @$pb.TagNumber(4)
  void clearGroupId() => $_clearField(4);
}

class CursorResponse extends $pb.GeneratedMessage {
  factory CursorResponse({
    $0.Status? status,
    $fixnum.Int64? syncedThrough,
  }) {
    final result = CursorResponse._();
    if (status != null) result.status = status;
    if (syncedThrough != null) result.syncedThrough = syncedThrough;
    return result;
  }

  CursorResponse._();

  factory CursorResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CursorResponse()..mergeFromBuffer(data, registry);
  factory CursorResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CursorResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CursorResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: CursorResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'syncedThrough')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CursorResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CursorResponse copyWith(void Function(CursorResponse) updates) =>
      super.copyWith((message) => updates(message as CursorResponse))
          as CursorResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CursorResponse() / CursorResponse.new instead')
  static CursorResponse create() => CursorResponse._();
  static $pb.GeneratedMessage $_createMessage() => CursorResponse._();
  @$core.override
  CursorResponse createEmptyInstance() => CursorResponse._();
  @$core.pragma('dart2js:noInline')
  static CursorResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CursorResponse>(
          CursorResponse.$_createMessage);
  static CursorResponse? _defaultInstance;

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
  $fixnum.Int64 get syncedThrough => $_getI64(1);
  @$pb.TagNumber(2)
  set syncedThrough($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSyncedThrough() => $_has(1);
  @$pb.TagNumber(2)
  void clearSyncedThrough() => $_clearField(2);
}

class CheckStatusRequest extends $pb.GeneratedMessage {
  factory CheckStatusRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.Iterable<$fixnum.Int64>? msgIds,
    $core.String? groupId,
  }) {
    final result = CheckStatusRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (msgIds != null) result.msgIds.addAll(msgIds);
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  CheckStatusRequest._();

  factory CheckStatusRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckStatusRequest()..mergeFromBuffer(data, registry);
  factory CheckStatusRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckStatusRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CheckStatusRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: CheckStatusRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..p<$fixnum.Int64>(3, _omitFieldNames ? '' : 'msgIds', $pb.PbFieldType.K6)
    ..aOS(4, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckStatusRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckStatusRequest copyWith(void Function(CheckStatusRequest) updates) =>
      super.copyWith((message) => updates(message as CheckStatusRequest))
          as CheckStatusRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CheckStatusRequest() / CheckStatusRequest.new instead')
  static CheckStatusRequest create() => CheckStatusRequest._();
  static $pb.GeneratedMessage $_createMessage() => CheckStatusRequest._();
  @$core.override
  CheckStatusRequest createEmptyInstance() => CheckStatusRequest._();
  @$core.pragma('dart2js:noInline')
  static CheckStatusRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CheckStatusRequest>(
          CheckStatusRequest.$_createMessage);
  static CheckStatusRequest? _defaultInstance;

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
  $pb.PbList<$fixnum.Int64> get msgIds => $_getList(2);

  @$pb.TagNumber(4)
  $core.String get groupId => $_getSZ(3);
  @$pb.TagNumber(4)
  set groupId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGroupId() => $_has(3);
  @$pb.TagNumber(4)
  void clearGroupId() => $_clearField(4);
}

class EntryStatus extends $pb.GeneratedMessage {
  factory EntryStatus({
    $fixnum.Int64? msgId,
    $fixnum.Int64? revokedAtMs,
  }) {
    final result = EntryStatus._();
    if (msgId != null) result.msgId = msgId;
    if (revokedAtMs != null) result.revokedAtMs = revokedAtMs;
    return result;
  }

  EntryStatus._();

  factory EntryStatus.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EntryStatus()..mergeFromBuffer(data, registry);
  factory EntryStatus.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EntryStatus()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EntryStatus',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: EntryStatus.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'msgId')
    ..aInt64(2, _omitFieldNames ? '' : 'revokedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EntryStatus clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EntryStatus copyWith(void Function(EntryStatus) updates) =>
      super.copyWith((message) => updates(message as EntryStatus))
          as EntryStatus;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EntryStatus() / EntryStatus.new instead')
  static EntryStatus create() => EntryStatus._();
  static $pb.GeneratedMessage $_createMessage() => EntryStatus._();
  @$core.override
  EntryStatus createEmptyInstance() => EntryStatus._();
  @$core.pragma('dart2js:noInline')
  static EntryStatus getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EntryStatus>(
          EntryStatus.$_createMessage);
  static EntryStatus? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get msgId => $_getI64(0);
  @$pb.TagNumber(1)
  set msgId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMsgId() => $_has(0);
  @$pb.TagNumber(1)
  void clearMsgId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get revokedAtMs => $_getI64(1);
  @$pb.TagNumber(2)
  set revokedAtMs($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRevokedAtMs() => $_has(1);
  @$pb.TagNumber(2)
  void clearRevokedAtMs() => $_clearField(2);
}

class StatusResponse extends $pb.GeneratedMessage {
  factory StatusResponse({
    $0.Status? status,
    $core.Iterable<EntryStatus>? messages,
    $fixnum.Int64? checkedAtMs,
  }) {
    final result = StatusResponse._();
    if (status != null) result.status = status;
    if (messages != null) result.messages.addAll(messages);
    if (checkedAtMs != null) result.checkedAtMs = checkedAtMs;
    return result;
  }

  StatusResponse._();

  factory StatusResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StatusResponse()..mergeFromBuffer(data, registry);
  factory StatusResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StatusResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StatusResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: StatusResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<EntryStatus>(2, _omitFieldNames ? '' : 'messages',
        subBuilder: EntryStatus.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'checkedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StatusResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StatusResponse copyWith(void Function(StatusResponse) updates) =>
      super.copyWith((message) => updates(message as StatusResponse))
          as StatusResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StatusResponse() / StatusResponse.new instead')
  static StatusResponse create() => StatusResponse._();
  static $pb.GeneratedMessage $_createMessage() => StatusResponse._();
  @$core.override
  StatusResponse createEmptyInstance() => StatusResponse._();
  @$core.pragma('dart2js:noInline')
  static StatusResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StatusResponse>(
          StatusResponse.$_createMessage);
  static StatusResponse? _defaultInstance;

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
  $pb.PbList<EntryStatus> get messages => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get checkedAtMs => $_getI64(2);
  @$pb.TagNumber(3)
  set checkedAtMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCheckedAtMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearCheckedAtMs() => $_clearField(3);
}

class ReadRange extends $pb.GeneratedMessage {
  factory ReadRange({
    $fixnum.Int64? first,
    $fixnum.Int64? last,
  }) {
    final result = ReadRange._();
    if (first != null) result.first = first;
    if (last != null) result.last = last;
    return result;
  }

  ReadRange._();

  factory ReadRange.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadRange()..mergeFromBuffer(data, registry);
  factory ReadRange.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadRange()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReadRange',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ReadRange.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'first')
    ..aInt64(2, _omitFieldNames ? '' : 'last')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadRange clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadRange copyWith(void Function(ReadRange) updates) =>
      super.copyWith((message) => updates(message as ReadRange)) as ReadRange;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReadRange() / ReadRange.new instead')
  static ReadRange create() => ReadRange._();
  static $pb.GeneratedMessage $_createMessage() => ReadRange._();
  @$core.override
  ReadRange createEmptyInstance() => ReadRange._();
  @$core.pragma('dart2js:noInline')
  static ReadRange getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ReadRange>(ReadRange.$_createMessage);
  static ReadRange? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get first => $_getI64(0);
  @$pb.TagNumber(1)
  set first($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasFirst() => $_has(0);
  @$pb.TagNumber(1)
  void clearFirst() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get last => $_getI64(1);
  @$pb.TagNumber(2)
  set last($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLast() => $_has(1);
  @$pb.TagNumber(2)
  void clearLast() => $_clearField(2);
}

class MarkReadRequest extends $pb.GeneratedMessage {
  factory MarkReadRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.Iterable<ReadRange>? ranges,
    $fixnum.Int64? readThrough,
    $core.String? groupId,
  }) {
    final result = MarkReadRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (ranges != null) result.ranges.addAll(ranges);
    if (readThrough != null) result.readThrough = readThrough;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  MarkReadRequest._();

  factory MarkReadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MarkReadRequest()..mergeFromBuffer(data, registry);
  factory MarkReadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MarkReadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MarkReadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: MarkReadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..pPM<ReadRange>(3, _omitFieldNames ? '' : 'ranges',
        subBuilder: ReadRange.$_createMessage)
    ..aInt64(4, _omitFieldNames ? '' : 'readThrough')
    ..aOS(5, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MarkReadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MarkReadRequest copyWith(void Function(MarkReadRequest) updates) =>
      super.copyWith((message) => updates(message as MarkReadRequest))
          as MarkReadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MarkReadRequest() / MarkReadRequest.new instead')
  static MarkReadRequest create() => MarkReadRequest._();
  static $pb.GeneratedMessage $_createMessage() => MarkReadRequest._();
  @$core.override
  MarkReadRequest createEmptyInstance() => MarkReadRequest._();
  @$core.pragma('dart2js:noInline')
  static MarkReadRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MarkReadRequest>(
          MarkReadRequest.$_createMessage);
  static MarkReadRequest? _defaultInstance;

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
  $pb.PbList<ReadRange> get ranges => $_getList(2);

  @$pb.TagNumber(4)
  $fixnum.Int64 get readThrough => $_getI64(3);
  @$pb.TagNumber(4)
  set readThrough($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReadThrough() => $_has(3);
  @$pb.TagNumber(4)
  void clearReadThrough() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get groupId => $_getSZ(4);
  @$pb.TagNumber(5)
  set groupId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasGroupId() => $_has(4);
  @$pb.TagNumber(5)
  void clearGroupId() => $_clearField(5);
}

class ReadState extends $pb.GeneratedMessage {
  factory ReadState({
    $fixnum.Int64? readThrough,
    $core.Iterable<ReadRange>? extra,
  }) {
    final result = ReadState._();
    if (readThrough != null) result.readThrough = readThrough;
    if (extra != null) result.extra.addAll(extra);
    return result;
  }

  ReadState._();

  factory ReadState.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadState()..mergeFromBuffer(data, registry);
  factory ReadState.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadState()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReadState',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ReadState.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'readThrough')
    ..pPM<ReadRange>(2, _omitFieldNames ? '' : 'extra',
        subBuilder: ReadRange.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadState clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadState copyWith(void Function(ReadState) updates) =>
      super.copyWith((message) => updates(message as ReadState)) as ReadState;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReadState() / ReadState.new instead')
  static ReadState create() => ReadState._();
  static $pb.GeneratedMessage $_createMessage() => ReadState._();
  @$core.override
  ReadState createEmptyInstance() => ReadState._();
  @$core.pragma('dart2js:noInline')
  static ReadState getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ReadState>(ReadState.$_createMessage);
  static ReadState? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get readThrough => $_getI64(0);
  @$pb.TagNumber(1)
  set readThrough($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasReadThrough() => $_has(0);
  @$pb.TagNumber(1)
  void clearReadThrough() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<ReadRange> get extra => $_getList(1);
}

class ReadResponse extends $pb.GeneratedMessage {
  factory ReadResponse({
    $0.Status? status,
    ReadState? own,
    ReadState? peer,
  }) {
    final result = ReadResponse._();
    if (status != null) result.status = status;
    if (own != null) result.own = own;
    if (peer != null) result.peer = peer;
    return result;
  }

  ReadResponse._();

  factory ReadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadResponse()..mergeFromBuffer(data, registry);
  factory ReadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ReadResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<ReadState>(2, _omitFieldNames ? '' : 'own',
        subBuilder: ReadState.$_createMessage)
    ..aOM<ReadState>(3, _omitFieldNames ? '' : 'peer',
        subBuilder: ReadState.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadResponse copyWith(void Function(ReadResponse) updates) =>
      super.copyWith((message) => updates(message as ReadResponse))
          as ReadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReadResponse() / ReadResponse.new instead')
  static ReadResponse create() => ReadResponse._();
  static $pb.GeneratedMessage $_createMessage() => ReadResponse._();
  @$core.override
  ReadResponse createEmptyInstance() => ReadResponse._();
  @$core.pragma('dart2js:noInline')
  static ReadResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReadResponse>(
          ReadResponse.$_createMessage);
  static ReadResponse? _defaultInstance;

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
  ReadState get own => $_getN(1);
  @$pb.TagNumber(2)
  set own(ReadState value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasOwn() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwn() => $_clearField(2);
  @$pb.TagNumber(2)
  ReadState ensureOwn() => $_ensure(1);

  @$pb.TagNumber(3)
  ReadState get peer => $_getN(2);
  @$pb.TagNumber(3)
  set peer(ReadState value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasPeer() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeer() => $_clearField(3);
  @$pb.TagNumber(3)
  ReadState ensurePeer() => $_ensure(2);
}

class ListRequest extends $pb.GeneratedMessage {
  factory ListRequest({
    $core.String? sessionToken,
    $fixnum.Int64? afterConversationId,
    $core.int? limit,
  }) {
    final result = ListRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (afterConversationId != null)
      result.afterConversationId = afterConversationId;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListRequest._();

  factory ListRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRequest()..mergeFromBuffer(data, registry);
  factory ListRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ListRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'afterConversationId')
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRequest copyWith(void Function(ListRequest) updates) =>
      super.copyWith((message) => updates(message as ListRequest))
          as ListRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListRequest() / ListRequest.new instead')
  static ListRequest create() => ListRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListRequest._();
  @$core.override
  ListRequest createEmptyInstance() => ListRequest._();
  @$core.pragma('dart2js:noInline')
  static ListRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListRequest>(
          ListRequest.$_createMessage);
  static ListRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get afterConversationId => $_getI64(1);
  @$pb.TagNumber(2)
  set afterConversationId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterConversationId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterConversationId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);
}

class Conversation extends $pb.GeneratedMessage {
  factory Conversation({
    $fixnum.Int64? id,
    $fixnum.Int64? peerId,
    $fixnum.Int64? latestMsgId,
    $fixnum.Int64? syncedThrough,
    ReadState? ownRead,
    $core.String? groupId,
  }) {
    final result = Conversation._();
    if (id != null) result.id = id;
    if (peerId != null) result.peerId = peerId;
    if (latestMsgId != null) result.latestMsgId = latestMsgId;
    if (syncedThrough != null) result.syncedThrough = syncedThrough;
    if (ownRead != null) result.ownRead = ownRead;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  Conversation._();

  factory Conversation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Conversation()..mergeFromBuffer(data, registry);
  factory Conversation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Conversation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Conversation',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: Conversation.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'latestMsgId')
    ..aInt64(4, _omitFieldNames ? '' : 'syncedThrough')
    ..aOM<ReadState>(5, _omitFieldNames ? '' : 'ownRead',
        subBuilder: ReadState.$_createMessage)
    ..aOS(6, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Conversation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Conversation copyWith(void Function(Conversation) updates) =>
      super.copyWith((message) => updates(message as Conversation))
          as Conversation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Conversation() / Conversation.new instead')
  static Conversation create() => Conversation._();
  static $pb.GeneratedMessage $_createMessage() => Conversation._();
  @$core.override
  Conversation createEmptyInstance() => Conversation._();
  @$core.pragma('dart2js:noInline')
  static Conversation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Conversation>(
          Conversation.$_createMessage);
  static Conversation? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get latestMsgId => $_getI64(2);
  @$pb.TagNumber(3)
  set latestMsgId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLatestMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearLatestMsgId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get syncedThrough => $_getI64(3);
  @$pb.TagNumber(4)
  set syncedThrough($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSyncedThrough() => $_has(3);
  @$pb.TagNumber(4)
  void clearSyncedThrough() => $_clearField(4);

  @$pb.TagNumber(5)
  ReadState get ownRead => $_getN(4);
  @$pb.TagNumber(5)
  set ownRead(ReadState value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasOwnRead() => $_has(4);
  @$pb.TagNumber(5)
  void clearOwnRead() => $_clearField(5);
  @$pb.TagNumber(5)
  ReadState ensureOwnRead() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.String get groupId => $_getSZ(5);
  @$pb.TagNumber(6)
  set groupId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasGroupId() => $_has(5);
  @$pb.TagNumber(6)
  void clearGroupId() => $_clearField(6);
}

class ListResponse extends $pb.GeneratedMessage {
  factory ListResponse({
    $0.Status? status,
    $core.Iterable<Conversation>? conversations,
    $fixnum.Int64? nextConversationId,
  }) {
    final result = ListResponse._();
    if (status != null) result.status = status;
    if (conversations != null) result.conversations.addAll(conversations);
    if (nextConversationId != null)
      result.nextConversationId = nextConversationId;
    return result;
  }

  ListResponse._();

  factory ListResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListResponse()..mergeFromBuffer(data, registry);
  factory ListResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ListResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Conversation>(2, _omitFieldNames ? '' : 'conversations',
        subBuilder: Conversation.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextConversationId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListResponse copyWith(void Function(ListResponse) updates) =>
      super.copyWith((message) => updates(message as ListResponse))
          as ListResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListResponse() / ListResponse.new instead')
  static ListResponse create() => ListResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListResponse._();
  @$core.override
  ListResponse createEmptyInstance() => ListResponse._();
  @$core.pragma('dart2js:noInline')
  static ListResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListResponse>(
          ListResponse.$_createMessage);
  static ListResponse? _defaultInstance;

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
  $pb.PbList<Conversation> get conversations => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextConversationId => $_getI64(2);
  @$pb.TagNumber(3)
  set nextConversationId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextConversationId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextConversationId() => $_clearField(3);
}

/// Payload of MQTT notifications. Clients pull authoritative message and read state through the API.
class ConversationUpdate extends $pb.GeneratedMessage {
  factory ConversationUpdate({
    $fixnum.Int64? conversationId,
    $fixnum.Int64? peerId,
    $fixnum.Int64? lastMsgId,
  }) {
    final result = ConversationUpdate._();
    if (conversationId != null) result.conversationId = conversationId;
    if (peerId != null) result.peerId = peerId;
    if (lastMsgId != null) result.lastMsgId = lastMsgId;
    return result;
  }

  ConversationUpdate._();

  factory ConversationUpdate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationUpdate()..mergeFromBuffer(data, registry);
  factory ConversationUpdate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationUpdate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConversationUpdate',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ConversationUpdate.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'conversationId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'lastMsgId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationUpdate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationUpdate copyWith(void Function(ConversationUpdate) updates) =>
      super.copyWith((message) => updates(message as ConversationUpdate))
          as ConversationUpdate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConversationUpdate() / ConversationUpdate.new instead')
  static ConversationUpdate create() => ConversationUpdate._();
  static $pb.GeneratedMessage $_createMessage() => ConversationUpdate._();
  @$core.override
  ConversationUpdate createEmptyInstance() => ConversationUpdate._();
  @$core.pragma('dart2js:noInline')
  static ConversationUpdate getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConversationUpdate>(
          ConversationUpdate.$_createMessage);
  static ConversationUpdate? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get conversationId => $_getI64(0);
  @$pb.TagNumber(1)
  set conversationId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConversationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get lastMsgId => $_getI64(2);
  @$pb.TagNumber(3)
  set lastMsgId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLastMsgId() => $_has(2);
  @$pb.TagNumber(3)
  void clearLastMsgId() => $_clearField(3);
}

class NotificationHint extends $pb.GeneratedMessage {
  factory NotificationHint({
    $fixnum.Int64? peerId,
    $fixnum.Int64? msgId,
    $core.String? groupId,
    $fixnum.Int64? blockId,
    $core.Iterable<ConversationUpdate>? updates,
    $core.String? excludeDeviceId,
  }) {
    final result = NotificationHint._();
    if (peerId != null) result.peerId = peerId;
    if (msgId != null) result.msgId = msgId;
    if (groupId != null) result.groupId = groupId;
    if (blockId != null) result.blockId = blockId;
    if (updates != null) result.updates.addAll(updates);
    if (excludeDeviceId != null) result.excludeDeviceId = excludeDeviceId;
    return result;
  }

  NotificationHint._();

  factory NotificationHint.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NotificationHint()..mergeFromBuffer(data, registry);
  factory NotificationHint.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NotificationHint()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NotificationHint',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: NotificationHint.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aInt64(2, _omitFieldNames ? '' : 'msgId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aInt64(4, _omitFieldNames ? '' : 'blockId')
    ..pPM<ConversationUpdate>(5, _omitFieldNames ? '' : 'updates',
        subBuilder: ConversationUpdate.$_createMessage)
    ..aOS(6, _omitFieldNames ? '' : 'excludeDeviceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NotificationHint clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NotificationHint copyWith(void Function(NotificationHint) updates) =>
      super.copyWith((message) => updates(message as NotificationHint))
          as NotificationHint;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NotificationHint() / NotificationHint.new instead')
  static NotificationHint create() => NotificationHint._();
  static $pb.GeneratedMessage $_createMessage() => NotificationHint._();
  @$core.override
  NotificationHint createEmptyInstance() => NotificationHint._();
  @$core.pragma('dart2js:noInline')
  static NotificationHint getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NotificationHint>(
          NotificationHint.$_createMessage);
  static NotificationHint? _defaultInstance;

  /// Legacy fields identify the first update. Group and other events are unchanged.
  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get msgId => $_getI64(1);
  @$pb.TagNumber(2)
  set msgId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMsgId() => $_has(1);
  @$pb.TagNumber(2)
  void clearMsgId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get groupId => $_getSZ(2);
  @$pb.TagNumber(3)
  set groupId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGroupId() => $_has(2);
  @$pb.TagNumber(3)
  void clearGroupId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get blockId => $_getI64(3);
  @$pb.TagNumber(4)
  set blockId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBlockId() => $_has(3);
  @$pb.TagNumber(4)
  void clearBlockId() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<ConversationUpdate> get updates => $_getList(4);

  /// Internal message.new routing only. Never included in an MQTT payload.
  @$pb.TagNumber(6)
  $core.String get excludeDeviceId => $_getSZ(5);
  @$pb.TagNumber(6)
  set excludeDeviceId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExcludeDeviceId() => $_has(5);
  @$pb.TagNumber(6)
  void clearExcludeDeviceId() => $_clearField(6);
}

class ListGroupConversationsRequest extends $pb.GeneratedMessage {
  factory ListGroupConversationsRequest({
    $core.String? sessionToken,
    $core.String? afterGroupId,
    $core.int? limit,
  }) {
    final result = ListGroupConversationsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (afterGroupId != null) result.afterGroupId = afterGroupId;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListGroupConversationsRequest._();

  factory ListGroupConversationsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListGroupConversationsRequest()..mergeFromBuffer(data, registry);
  factory ListGroupConversationsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListGroupConversationsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListGroupConversationsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ListGroupConversationsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'afterGroupId')
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListGroupConversationsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListGroupConversationsRequest copyWith(
          void Function(ListGroupConversationsRequest) updates) =>
      super.copyWith(
              (message) => updates(message as ListGroupConversationsRequest))
          as ListGroupConversationsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListGroupConversationsRequest() / ListGroupConversationsRequest.new instead')
  static ListGroupConversationsRequest create() =>
      ListGroupConversationsRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListGroupConversationsRequest._();
  @$core.override
  ListGroupConversationsRequest createEmptyInstance() =>
      ListGroupConversationsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListGroupConversationsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListGroupConversationsRequest>(
          ListGroupConversationsRequest.$_createMessage);
  static ListGroupConversationsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get afterGroupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set afterGroupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);
}

class ListGroupConversationsResponse extends $pb.GeneratedMessage {
  factory ListGroupConversationsResponse({
    $0.Status? status,
    $core.Iterable<Conversation>? conversations,
    $core.String? nextGroupId,
  }) {
    final result = ListGroupConversationsResponse._();
    if (status != null) result.status = status;
    if (conversations != null) result.conversations.addAll(conversations);
    if (nextGroupId != null) result.nextGroupId = nextGroupId;
    return result;
  }

  ListGroupConversationsResponse._();

  factory ListGroupConversationsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListGroupConversationsResponse()..mergeFromBuffer(data, registry);
  factory ListGroupConversationsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListGroupConversationsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListGroupConversationsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ListGroupConversationsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Conversation>(2, _omitFieldNames ? '' : 'conversations',
        subBuilder: Conversation.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextGroupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListGroupConversationsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListGroupConversationsResponse copyWith(
          void Function(ListGroupConversationsResponse) updates) =>
      super.copyWith(
              (message) => updates(message as ListGroupConversationsResponse))
          as ListGroupConversationsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListGroupConversationsResponse() / ListGroupConversationsResponse.new instead')
  static ListGroupConversationsResponse create() =>
      ListGroupConversationsResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListGroupConversationsResponse._();
  @$core.override
  ListGroupConversationsResponse createEmptyInstance() =>
      ListGroupConversationsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListGroupConversationsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListGroupConversationsResponse>(
          ListGroupConversationsResponse.$_createMessage);
  static ListGroupConversationsResponse? _defaultInstance;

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
  $pb.PbList<Conversation> get conversations => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextGroupId => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextGroupId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextGroupId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextGroupId() => $_clearField(3);
}

class AuthorizeMediaRequest extends $pb.GeneratedMessage {
  factory AuthorizeMediaRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? msgId,
    $core.String? resourceId,
  }) {
    final result = AuthorizeMediaRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (msgId != null) result.msgId = msgId;
    if (resourceId != null) result.resourceId = resourceId;
    return result;
  }

  AuthorizeMediaRequest._();

  factory AuthorizeMediaRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AuthorizeMediaRequest()..mergeFromBuffer(data, registry);
  factory AuthorizeMediaRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AuthorizeMediaRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthorizeMediaRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: AuthorizeMediaRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aInt64(4, _omitFieldNames ? '' : 'msgId')
    ..aOS(5, _omitFieldNames ? '' : 'resourceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthorizeMediaRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthorizeMediaRequest copyWith(
          void Function(AuthorizeMediaRequest) updates) =>
      super.copyWith((message) => updates(message as AuthorizeMediaRequest))
          as AuthorizeMediaRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AuthorizeMediaRequest() / AuthorizeMediaRequest.new instead')
  static AuthorizeMediaRequest create() => AuthorizeMediaRequest._();
  static $pb.GeneratedMessage $_createMessage() => AuthorizeMediaRequest._();
  @$core.override
  AuthorizeMediaRequest createEmptyInstance() => AuthorizeMediaRequest._();
  @$core.pragma('dart2js:noInline')
  static AuthorizeMediaRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AuthorizeMediaRequest>(
          AuthorizeMediaRequest.$_createMessage);
  static AuthorizeMediaRequest? _defaultInstance;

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

  @$pb.TagNumber(4)
  $fixnum.Int64 get msgId => $_getI64(3);
  @$pb.TagNumber(4)
  set msgId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMsgId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMsgId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get resourceId => $_getSZ(4);
  @$pb.TagNumber(5)
  set resourceId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasResourceId() => $_has(4);
  @$pb.TagNumber(5)
  void clearResourceId() => $_clearField(5);
}

class AuthorizeMediaResponse extends $pb.GeneratedMessage {
  factory AuthorizeMediaResponse({
    $0.Status? status,
    $core.bool? allowed,
  }) {
    final result = AuthorizeMediaResponse._();
    if (status != null) result.status = status;
    if (allowed != null) result.allowed = allowed;
    return result;
  }

  AuthorizeMediaResponse._();

  factory AuthorizeMediaResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AuthorizeMediaResponse()..mergeFromBuffer(data, registry);
  factory AuthorizeMediaResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AuthorizeMediaResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthorizeMediaResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: AuthorizeMediaResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'allowed')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthorizeMediaResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthorizeMediaResponse copyWith(
          void Function(AuthorizeMediaResponse) updates) =>
      super.copyWith((message) => updates(message as AuthorizeMediaResponse))
          as AuthorizeMediaResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AuthorizeMediaResponse() / AuthorizeMediaResponse.new instead')
  static AuthorizeMediaResponse create() => AuthorizeMediaResponse._();
  static $pb.GeneratedMessage $_createMessage() => AuthorizeMediaResponse._();
  @$core.override
  AuthorizeMediaResponse createEmptyInstance() => AuthorizeMediaResponse._();
  @$core.pragma('dart2js:noInline')
  static AuthorizeMediaResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AuthorizeMediaResponse>(
          AuthorizeMediaResponse.$_createMessage);
  static AuthorizeMediaResponse? _defaultInstance;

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
  $core.bool get allowed => $_getBF(1);
  @$pb.TagNumber(2)
  set allowed($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAllowed() => $_has(1);
  @$pb.TagNumber(2)
  void clearAllowed() => $_clearField(2);
}

/// Exactly one new conversation entry. Subsequent writes address this stream.
class BotSendRequest extends $pb.GeneratedMessage {
  factory BotSendRequest({
    $fixnum.Int64? botUserId,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $core.String? clientMsgId,
    Kind? kind,
    MessageContent? content,
    $core.bool? multiBlock,
    $core.String? installationId,
    $fixnum.Int64? initiatorId,
  }) {
    final result = BotSendRequest._();
    if (botUserId != null) result.botUserId = botUserId;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    if (multiBlock != null) result.multiBlock = multiBlock;
    if (installationId != null) result.installationId = installationId;
    if (initiatorId != null) result.initiatorId = initiatorId;
    return result;
  }

  BotSendRequest._();

  factory BotSendRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotSendRequest()..mergeFromBuffer(data, registry);
  factory BotSendRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotSendRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BotSendRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: BotSendRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'botUserId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aOS(4, _omitFieldNames ? '' : 'clientMsgId')
    ..aE<Kind>(5, _omitFieldNames ? '' : 'kind', enumValues: Kind.values)
    ..aOM<MessageContent>(6, _omitFieldNames ? '' : 'content',
        subBuilder: MessageContent.$_createMessage)
    ..aOB(7, _omitFieldNames ? '' : 'multiBlock')
    ..aOS(8, _omitFieldNames ? '' : 'installationId')
    ..aInt64(9, _omitFieldNames ? '' : 'initiatorId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotSendRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotSendRequest copyWith(void Function(BotSendRequest) updates) =>
      super.copyWith((message) => updates(message as BotSendRequest))
          as BotSendRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BotSendRequest() / BotSendRequest.new instead')
  static BotSendRequest create() => BotSendRequest._();
  static $pb.GeneratedMessage $_createMessage() => BotSendRequest._();
  @$core.override
  BotSendRequest createEmptyInstance() => BotSendRequest._();
  @$core.pragma('dart2js:noInline')
  static BotSendRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BotSendRequest>(
          BotSendRequest.$_createMessage);
  static BotSendRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get botUserId => $_getI64(0);
  @$pb.TagNumber(1)
  set botUserId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBotUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearBotUserId() => $_clearField(1);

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

  @$pb.TagNumber(4)
  $core.String get clientMsgId => $_getSZ(3);
  @$pb.TagNumber(4)
  set clientMsgId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasClientMsgId() => $_has(3);
  @$pb.TagNumber(4)
  void clearClientMsgId() => $_clearField(4);

  @$pb.TagNumber(5)
  Kind get kind => $_getN(4);
  @$pb.TagNumber(5)
  set kind(Kind value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasKind() => $_has(4);
  @$pb.TagNumber(5)
  void clearKind() => $_clearField(5);

  @$pb.TagNumber(6)
  MessageContent get content => $_getN(5);
  @$pb.TagNumber(6)
  set content(MessageContent value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasContent() => $_has(5);
  @$pb.TagNumber(6)
  void clearContent() => $_clearField(6);
  @$pb.TagNumber(6)
  MessageContent ensureContent() => $_ensure(5);

  @$pb.TagNumber(7)
  $core.bool get multiBlock => $_getBF(6);
  @$pb.TagNumber(7)
  set multiBlock($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMultiBlock() => $_has(6);
  @$pb.TagNumber(7)
  void clearMultiBlock() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get installationId => $_getSZ(7);
  @$pb.TagNumber(8)
  set installationId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasInstallationId() => $_has(7);
  @$pb.TagNumber(8)
  void clearInstallationId() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get initiatorId => $_getI64(8);
  @$pb.TagNumber(9)
  set initiatorId($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasInitiatorId() => $_has(8);
  @$pb.TagNumber(9)
  void clearInitiatorId() => $_clearField(9);
}

class StreamRef extends $pb.GeneratedMessage {
  factory StreamRef({
    $fixnum.Int64? botUserId,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? msgId,
    $core.String? installationId,
  }) {
    final result = StreamRef._();
    if (botUserId != null) result.botUserId = botUserId;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (msgId != null) result.msgId = msgId;
    if (installationId != null) result.installationId = installationId;
    return result;
  }

  StreamRef._();

  factory StreamRef.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamRef()..mergeFromBuffer(data, registry);
  factory StreamRef.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamRef()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamRef',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: StreamRef.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'botUserId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aInt64(4, _omitFieldNames ? '' : 'msgId')
    ..aOS(5, _omitFieldNames ? '' : 'installationId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamRef clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamRef copyWith(void Function(StreamRef) updates) =>
      super.copyWith((message) => updates(message as StreamRef)) as StreamRef;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StreamRef() / StreamRef.new instead')
  static StreamRef create() => StreamRef._();
  static $pb.GeneratedMessage $_createMessage() => StreamRef._();
  @$core.override
  StreamRef createEmptyInstance() => StreamRef._();
  @$core.pragma('dart2js:noInline')
  static StreamRef getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StreamRef>(StreamRef.$_createMessage);
  static StreamRef? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get botUserId => $_getI64(0);
  @$pb.TagNumber(1)
  set botUserId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBotUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearBotUserId() => $_clearField(1);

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

  @$pb.TagNumber(4)
  $fixnum.Int64 get msgId => $_getI64(3);
  @$pb.TagNumber(4)
  set msgId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMsgId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMsgId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get installationId => $_getSZ(4);
  @$pb.TagNumber(5)
  set installationId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasInstallationId() => $_has(4);
  @$pb.TagNumber(5)
  void clearInstallationId() => $_clearField(5);
}

class AppendBlockRequest extends $pb.GeneratedMessage {
  factory AppendBlockRequest({
    StreamRef? stream,
    $core.String? clientBlockId,
    $fixnum.Int64? expectedLastBlockId,
    Kind? kind,
    MessageContent? content,
  }) {
    final result = AppendBlockRequest._();
    if (stream != null) result.stream = stream;
    if (clientBlockId != null) result.clientBlockId = clientBlockId;
    if (expectedLastBlockId != null)
      result.expectedLastBlockId = expectedLastBlockId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    return result;
  }

  AppendBlockRequest._();

  factory AppendBlockRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AppendBlockRequest()..mergeFromBuffer(data, registry);
  factory AppendBlockRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AppendBlockRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AppendBlockRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: AppendBlockRequest.$_createMessage)
    ..aOM<StreamRef>(1, _omitFieldNames ? '' : 'stream',
        subBuilder: StreamRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'clientBlockId')
    ..aInt64(3, _omitFieldNames ? '' : 'expectedLastBlockId')
    ..aE<Kind>(4, _omitFieldNames ? '' : 'kind', enumValues: Kind.values)
    ..aOM<MessageContent>(5, _omitFieldNames ? '' : 'content',
        subBuilder: MessageContent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppendBlockRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppendBlockRequest copyWith(void Function(AppendBlockRequest) updates) =>
      super.copyWith((message) => updates(message as AppendBlockRequest))
          as AppendBlockRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AppendBlockRequest() / AppendBlockRequest.new instead')
  static AppendBlockRequest create() => AppendBlockRequest._();
  static $pb.GeneratedMessage $_createMessage() => AppendBlockRequest._();
  @$core.override
  AppendBlockRequest createEmptyInstance() => AppendBlockRequest._();
  @$core.pragma('dart2js:noInline')
  static AppendBlockRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AppendBlockRequest>(
          AppendBlockRequest.$_createMessage);
  static AppendBlockRequest? _defaultInstance;

  @$pb.TagNumber(1)
  StreamRef get stream => $_getN(0);
  @$pb.TagNumber(1)
  set stream(StreamRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStream() => $_has(0);
  @$pb.TagNumber(1)
  void clearStream() => $_clearField(1);
  @$pb.TagNumber(1)
  StreamRef ensureStream() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get clientBlockId => $_getSZ(1);
  @$pb.TagNumber(2)
  set clientBlockId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasClientBlockId() => $_has(1);
  @$pb.TagNumber(2)
  void clearClientBlockId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get expectedLastBlockId => $_getI64(2);
  @$pb.TagNumber(3)
  set expectedLastBlockId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasExpectedLastBlockId() => $_has(2);
  @$pb.TagNumber(3)
  void clearExpectedLastBlockId() => $_clearField(3);

  @$pb.TagNumber(4)
  Kind get kind => $_getN(3);
  @$pb.TagNumber(4)
  set kind(Kind value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  MessageContent get content => $_getN(4);
  @$pb.TagNumber(5)
  set content(MessageContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);
  @$pb.TagNumber(5)
  MessageContent ensureContent() => $_ensure(4);
}

class FinishStreamRequest extends $pb.GeneratedMessage {
  factory FinishStreamRequest({
    StreamRef? stream,
    $core.bool? normal,
  }) {
    final result = FinishStreamRequest._();
    if (stream != null) result.stream = stream;
    if (normal != null) result.normal = normal;
    return result;
  }

  FinishStreamRequest._();

  factory FinishStreamRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FinishStreamRequest()..mergeFromBuffer(data, registry);
  factory FinishStreamRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FinishStreamRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FinishStreamRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: FinishStreamRequest.$_createMessage)
    ..aOM<StreamRef>(1, _omitFieldNames ? '' : 'stream',
        subBuilder: StreamRef.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'normal')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FinishStreamRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FinishStreamRequest copyWith(void Function(FinishStreamRequest) updates) =>
      super.copyWith((message) => updates(message as FinishStreamRequest))
          as FinishStreamRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use FinishStreamRequest() / FinishStreamRequest.new instead')
  static FinishStreamRequest create() => FinishStreamRequest._();
  static $pb.GeneratedMessage $_createMessage() => FinishStreamRequest._();
  @$core.override
  FinishStreamRequest createEmptyInstance() => FinishStreamRequest._();
  @$core.pragma('dart2js:noInline')
  static FinishStreamRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FinishStreamRequest>(
          FinishStreamRequest.$_createMessage);
  static FinishStreamRequest? _defaultInstance;

  @$pb.TagNumber(1)
  StreamRef get stream => $_getN(0);
  @$pb.TagNumber(1)
  set stream(StreamRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStream() => $_has(0);
  @$pb.TagNumber(1)
  void clearStream() => $_clearField(1);
  @$pb.TagNumber(1)
  StreamRef ensureStream() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.bool get normal => $_getBF(1);
  @$pb.TagNumber(2)
  set normal($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNormal() => $_has(1);
  @$pb.TagNumber(2)
  void clearNormal() => $_clearField(2);
}

class BlockResponse extends $pb.GeneratedMessage {
  factory BlockResponse({
    $0.Status? status,
    $fixnum.Int64? blockId,
  }) {
    final result = BlockResponse._();
    if (status != null) result.status = status;
    if (blockId != null) result.blockId = blockId;
    return result;
  }

  BlockResponse._();

  factory BlockResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BlockResponse()..mergeFromBuffer(data, registry);
  factory BlockResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BlockResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BlockResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: BlockResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'blockId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BlockResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BlockResponse copyWith(void Function(BlockResponse) updates) =>
      super.copyWith((message) => updates(message as BlockResponse))
          as BlockResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BlockResponse() / BlockResponse.new instead')
  static BlockResponse create() => BlockResponse._();
  static $pb.GeneratedMessage $_createMessage() => BlockResponse._();
  @$core.override
  BlockResponse createEmptyInstance() => BlockResponse._();
  @$core.pragma('dart2js:noInline')
  static BlockResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BlockResponse>(
          BlockResponse.$_createMessage);
  static BlockResponse? _defaultInstance;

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
  $fixnum.Int64 get blockId => $_getI64(1);
  @$pb.TagNumber(2)
  set blockId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBlockId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBlockId() => $_clearField(2);
}

class ListBlocksRequest extends $pb.GeneratedMessage {
  factory ListBlocksRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? msgId,
    $fixnum.Int64? afterBlockId,
    $core.int? limit,
  }) {
    final result = ListBlocksRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (msgId != null) result.msgId = msgId;
    if (afterBlockId != null) result.afterBlockId = afterBlockId;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListBlocksRequest._();

  factory ListBlocksRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListBlocksRequest()..mergeFromBuffer(data, registry);
  factory ListBlocksRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListBlocksRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListBlocksRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: ListBlocksRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aInt64(4, _omitFieldNames ? '' : 'msgId')
    ..aInt64(5, _omitFieldNames ? '' : 'afterBlockId')
    ..aI(6, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListBlocksRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListBlocksRequest copyWith(void Function(ListBlocksRequest) updates) =>
      super.copyWith((message) => updates(message as ListBlocksRequest))
          as ListBlocksRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListBlocksRequest() / ListBlocksRequest.new instead')
  static ListBlocksRequest create() => ListBlocksRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListBlocksRequest._();
  @$core.override
  ListBlocksRequest createEmptyInstance() => ListBlocksRequest._();
  @$core.pragma('dart2js:noInline')
  static ListBlocksRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListBlocksRequest>(
          ListBlocksRequest.$_createMessage);
  static ListBlocksRequest? _defaultInstance;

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

  @$pb.TagNumber(4)
  $fixnum.Int64 get msgId => $_getI64(3);
  @$pb.TagNumber(4)
  set msgId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMsgId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMsgId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get afterBlockId => $_getI64(4);
  @$pb.TagNumber(5)
  set afterBlockId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAfterBlockId() => $_has(4);
  @$pb.TagNumber(5)
  void clearAfterBlockId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get limit => $_getIZ(5);
  @$pb.TagNumber(6)
  set limit($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLimit() => $_has(5);
  @$pb.TagNumber(6)
  void clearLimit() => $_clearField(6);
}

class Block extends $pb.GeneratedMessage {
  factory Block({
    $fixnum.Int64? msgId,
    $fixnum.Int64? blockId,
    $core.String? type,
    Kind? kind,
    MessageContent? content,
  }) {
    final result = Block._();
    if (msgId != null) result.msgId = msgId;
    if (blockId != null) result.blockId = blockId;
    if (type != null) result.type = type;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    return result;
  }

  Block._();

  factory Block.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Block()..mergeFromBuffer(data, registry);
  factory Block.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Block()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Block',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: Block.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'msgId')
    ..aInt64(2, _omitFieldNames ? '' : 'blockId')
    ..aOS(3, _omitFieldNames ? '' : 'type')
    ..aE<Kind>(4, _omitFieldNames ? '' : 'kind', enumValues: Kind.values)
    ..aOM<MessageContent>(5, _omitFieldNames ? '' : 'content',
        subBuilder: MessageContent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Block clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Block copyWith(void Function(Block) updates) =>
      super.copyWith((message) => updates(message as Block)) as Block;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Block() / Block.new instead')
  static Block create() => Block._();
  static $pb.GeneratedMessage $_createMessage() => Block._();
  @$core.override
  Block createEmptyInstance() => Block._();
  @$core.pragma('dart2js:noInline')
  static Block getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Block>(Block.$_createMessage);
  static Block? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get msgId => $_getI64(0);
  @$pb.TagNumber(1)
  set msgId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMsgId() => $_has(0);
  @$pb.TagNumber(1)
  void clearMsgId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get blockId => $_getI64(1);
  @$pb.TagNumber(2)
  set blockId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBlockId() => $_has(1);
  @$pb.TagNumber(2)
  void clearBlockId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get type => $_getSZ(2);
  @$pb.TagNumber(3)
  set type($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasType() => $_has(2);
  @$pb.TagNumber(3)
  void clearType() => $_clearField(3);

  @$pb.TagNumber(4)
  Kind get kind => $_getN(3);
  @$pb.TagNumber(4)
  set kind(Kind value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  MessageContent get content => $_getN(4);
  @$pb.TagNumber(5)
  set content(MessageContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);
  @$pb.TagNumber(5)
  MessageContent ensureContent() => $_ensure(4);
}

class BlocksResponse extends $pb.GeneratedMessage {
  factory BlocksResponse({
    $0.Status? status,
    $core.Iterable<Block>? blocks,
    $core.bool? hasMore,
    $fixnum.Int64? lastBlockId,
  }) {
    final result = BlocksResponse._();
    if (status != null) result.status = status;
    if (blocks != null) result.blocks.addAll(blocks);
    if (hasMore != null) result.hasMore = hasMore;
    if (lastBlockId != null) result.lastBlockId = lastBlockId;
    return result;
  }

  BlocksResponse._();

  factory BlocksResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BlocksResponse()..mergeFromBuffer(data, registry);
  factory BlocksResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BlocksResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BlocksResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: BlocksResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Block>(2, _omitFieldNames ? '' : 'blocks',
        subBuilder: Block.$_createMessage)
    ..aOB(3, _omitFieldNames ? '' : 'hasMore')
    ..aInt64(4, _omitFieldNames ? '' : 'lastBlockId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BlocksResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BlocksResponse copyWith(void Function(BlocksResponse) updates) =>
      super.copyWith((message) => updates(message as BlocksResponse))
          as BlocksResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BlocksResponse() / BlocksResponse.new instead')
  static BlocksResponse create() => BlocksResponse._();
  static $pb.GeneratedMessage $_createMessage() => BlocksResponse._();
  @$core.override
  BlocksResponse createEmptyInstance() => BlocksResponse._();
  @$core.pragma('dart2js:noInline')
  static BlocksResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BlocksResponse>(
          BlocksResponse.$_createMessage);
  static BlocksResponse? _defaultInstance;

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
  $pb.PbList<Block> get blocks => $_getList(1);

  @$pb.TagNumber(3)
  $core.bool get hasMore => $_getBF(2);
  @$pb.TagNumber(3)
  set hasMore($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHasMore() => $_has(2);
  @$pb.TagNumber(3)
  void clearHasMore() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get lastBlockId => $_getI64(3);
  @$pb.TagNumber(4)
  set lastBlockId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLastBlockId() => $_has(3);
  @$pb.TagNumber(4)
  void clearLastBlockId() => $_clearField(4);
}

class BotEvent extends $pb.GeneratedMessage {
  factory BotEvent({
    $fixnum.Int64? senderId,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? msgId,
    $fixnum.Int64? botUserId,
    $fixnum.Int64? sentAtMs,
  }) {
    final result = BotEvent._();
    if (senderId != null) result.senderId = senderId;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (msgId != null) result.msgId = msgId;
    if (botUserId != null) result.botUserId = botUserId;
    if (sentAtMs != null) result.sentAtMs = sentAtMs;
    return result;
  }

  BotEvent._();

  factory BotEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotEvent()..mergeFromBuffer(data, registry);
  factory BotEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotEvent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BotEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: BotEvent.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'senderId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aInt64(4, _omitFieldNames ? '' : 'msgId')
    ..aInt64(5, _omitFieldNames ? '' : 'botUserId')
    ..aInt64(6, _omitFieldNames ? '' : 'sentAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotEvent copyWith(void Function(BotEvent) updates) =>
      super.copyWith((message) => updates(message as BotEvent)) as BotEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BotEvent() / BotEvent.new instead')
  static BotEvent create() => BotEvent._();
  static $pb.GeneratedMessage $_createMessage() => BotEvent._();
  @$core.override
  BotEvent createEmptyInstance() => BotEvent._();
  @$core.pragma('dart2js:noInline')
  static BotEvent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BotEvent>(BotEvent.$_createMessage);
  static BotEvent? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get senderId => $_getI64(0);
  @$pb.TagNumber(1)
  set senderId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSenderId() => $_has(0);
  @$pb.TagNumber(1)
  void clearSenderId() => $_clearField(1);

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

  @$pb.TagNumber(4)
  $fixnum.Int64 get msgId => $_getI64(3);
  @$pb.TagNumber(4)
  set msgId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMsgId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMsgId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get botUserId => $_getI64(4);
  @$pb.TagNumber(5)
  set botUserId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBotUserId() => $_has(4);
  @$pb.TagNumber(5)
  void clearBotUserId() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get sentAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set sentAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSentAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearSentAtMs() => $_clearField(6);
}

class BoundaryResponse extends $pb.GeneratedMessage {
  factory BoundaryResponse({
    $0.Status? status,
    $fixnum.Int64? latestMsgId,
  }) {
    final result = BoundaryResponse._();
    if (status != null) result.status = status;
    if (latestMsgId != null) result.latestMsgId = latestMsgId;
    return result;
  }

  BoundaryResponse._();

  factory BoundaryResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BoundaryResponse()..mergeFromBuffer(data, registry);
  factory BoundaryResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BoundaryResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BoundaryResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: BoundaryResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'latestMsgId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BoundaryResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BoundaryResponse copyWith(void Function(BoundaryResponse) updates) =>
      super.copyWith((message) => updates(message as BoundaryResponse))
          as BoundaryResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BoundaryResponse() / BoundaryResponse.new instead')
  static BoundaryResponse create() => BoundaryResponse._();
  static $pb.GeneratedMessage $_createMessage() => BoundaryResponse._();
  @$core.override
  BoundaryResponse createEmptyInstance() => BoundaryResponse._();
  @$core.pragma('dart2js:noInline')
  static BoundaryResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BoundaryResponse>(
          BoundaryResponse.$_createMessage);
  static BoundaryResponse? _defaultInstance;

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
  $fixnum.Int64 get latestMsgId => $_getI64(1);
  @$pb.TagNumber(2)
  set latestMsgId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLatestMsgId() => $_has(1);
  @$pb.TagNumber(2)
  void clearLatestMsgId() => $_clearField(2);
}

class messageApi {
  final $pb.RpcClient _client;

  messageApi(this._client);

  $async.Future<MessageResponse> recordCall(
          $pb.ClientContext? ctx, RecordCallRequest request) =>
      _client.invoke<MessageResponse>(
          ctx, 'message', 'RecordCall', request, MessageResponse());
  $async.Future<MessageResponse> sendAsBot(
          $pb.ClientContext? ctx, BotSendRequest request) =>
      _client.invoke<MessageResponse>(
          ctx, 'message', 'SendAsBot', request, MessageResponse());
  $async.Future<BlockResponse> appendBlock(
          $pb.ClientContext? ctx, AppendBlockRequest request) =>
      _client.invoke<BlockResponse>(
          ctx, 'message', 'AppendBlock', request, BlockResponse());
  $async.Future<BlockResponse> finishStream(
          $pb.ClientContext? ctx, FinishStreamRequest request) =>
      _client.invoke<BlockResponse>(
          ctx, 'message', 'FinishStream', request, BlockResponse());
  $async.Future<BlocksResponse> listBlocks(
          $pb.ClientContext? ctx, ListBlocksRequest request) =>
      _client.invoke<BlocksResponse>(
          ctx, 'message', 'ListBlocks', request, BlocksResponse());
  $async.Future<BlockResponse> cancelStream(
          $pb.ClientContext? ctx, MessageRequest request) =>
      _client.invoke<BlockResponse>(
          ctx, 'message', 'CancelStream', request, BlockResponse());
  $async.Future<MessageResponse> getBotVisibleMessage(
          $pb.ClientContext? ctx, BotEvent request) =>
      _client.invoke<MessageResponse>(
          ctx, 'message', 'GetBotVisibleMessage', request, MessageResponse());
  $async.Future<BoundaryResponse> getConversationBoundary(
          $pb.ClientContext? ctx, BotEvent request) =>
      _client.invoke<BoundaryResponse>(ctx, 'message',
          'GetConversationBoundary', request, BoundaryResponse());
  $async.Future<MessageResponse> send(
          $pb.ClientContext? ctx, SendRequest request) =>
      _client.invoke<MessageResponse>(
          ctx, 'message', 'Send', request, MessageResponse());
  $async.Future<MessageResponse> revoke(
          $pb.ClientContext? ctx, MessageRequest request) =>
      _client.invoke<MessageResponse>(
          ctx, 'message', 'Revoke', request, MessageResponse());
  $async.Future<PageResponse> sync(
          $pb.ClientContext? ctx, SyncRequest request) =>
      _client.invoke<PageResponse>(
          ctx, 'message', 'Sync', request, PageResponse());
  $async.Future<BatchSyncResponse> batchSync(
          $pb.ClientContext? ctx, BatchSyncRequest request) =>
      _client.invoke<BatchSyncResponse>(
          ctx, 'message', 'BatchSync', request, BatchSyncResponse());
  $async.Future<$1.DeliveryBatchResponse> handlePrivatePush(
          $pb.ClientContext? ctx, $1.DeliveryBatchRequest request) =>
      _client.invoke<$1.DeliveryBatchResponse>(ctx, 'message',
          'HandlePrivatePush', request, $1.DeliveryBatchResponse());
  $async.Future<$1.DeliveryBatchResponse> handleGroupPush(
          $pb.ClientContext? ctx, $1.DeliveryBatchRequest request) =>
      _client.invoke<$1.DeliveryBatchResponse>(ctx, 'message',
          'HandleGroupPush', request, $1.DeliveryBatchResponse());
  $async.Future<PageResponse> history(
          $pb.ClientContext? ctx, HistoryRequest request) =>
      _client.invoke<PageResponse>(
          ctx, 'message', 'History', request, PageResponse());
  $async.Future<CursorResponse> confirmSync(
          $pb.ClientContext? ctx, ConfirmSyncRequest request) =>
      _client.invoke<CursorResponse>(
          ctx, 'message', 'ConfirmSync', request, CursorResponse());
  $async.Future<StatusResponse> checkStatus(
          $pb.ClientContext? ctx, CheckStatusRequest request) =>
      _client.invoke<StatusResponse>(
          ctx, 'message', 'CheckStatus', request, StatusResponse());
  $async.Future<ReadResponse> markRead(
          $pb.ClientContext? ctx, MarkReadRequest request) =>
      _client.invoke<ReadResponse>(
          ctx, 'message', 'MarkRead', request, ReadResponse());
  $async.Future<ReadResponse> getReadState(
          $pb.ClientContext? ctx, ConversationRequest request) =>
      _client.invoke<ReadResponse>(
          ctx, 'message', 'GetReadState', request, ReadResponse());
  $async.Future<ListResponse> listConversations(
          $pb.ClientContext? ctx, ListRequest request) =>
      _client.invoke<ListResponse>(
          ctx, 'message', 'ListConversations', request, ListResponse());
  $async.Future<ListGroupConversationsResponse> listGroupConversations(
          $pb.ClientContext? ctx, ListGroupConversationsRequest request) =>
      _client.invoke<ListGroupConversationsResponse>(ctx, 'message',
          'ListGroupConversations', request, ListGroupConversationsResponse());
  $async.Future<AuthorizeMediaResponse> authorizeMedia(
          $pb.ClientContext? ctx, AuthorizeMediaRequest request) =>
      _client.invoke<AuthorizeMediaResponse>(
          ctx, 'message', 'AuthorizeMedia', request, AuthorizeMediaResponse());
  $async.Future<$2.ExecuteResponse> executeCronJob(
          $pb.ClientContext? ctx, $2.ExecuteRequest request) =>
      _client.invoke<$2.ExecuteResponse>(
          ctx, 'message', 'ExecuteCronJob', request, $2.ExecuteResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
