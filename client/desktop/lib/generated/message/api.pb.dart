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

import 'api.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

/// code belongs to the protobuf enum of source. Forwarded errors retain its numeric value.
class Status extends $pb.GeneratedMessage {
  factory Status({
    $core.String? source,
    ErrorCode? code,
    $core.String? message,
  }) {
    final result = Status._();
    if (source != null) result.source = source;
    if (code != null) result.code = code;
    if (message != null) result.message = message;
    return result;
  }

  Status._();

  factory Status.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Status()..mergeFromBuffer(data, registry);
  factory Status.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Status()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Status',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: Status.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'source')
    ..aE<ErrorCode>(2, _omitFieldNames ? '' : 'code',
        enumValues: ErrorCode.values)
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Status clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Status copyWith(void Function(Status) updates) =>
      super.copyWith((message) => updates(message as Status)) as Status;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Status() / Status.new instead')
  static Status create() => Status._();
  static $pb.GeneratedMessage $_createMessage() => Status._();
  @$core.override
  Status createEmptyInstance() => Status._();
  @$core.pragma('dart2js:noInline')
  static Status getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Status>(Status.$_createMessage);
  static Status? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get source => $_getSZ(0);
  @$pb.TagNumber(1)
  set source($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSource() => $_has(0);
  @$pb.TagNumber(1)
  void clearSource() => $_clearField(1);

  @$pb.TagNumber(2)
  ErrorCode get code => $_getN(1);
  @$pb.TagNumber(2)
  set code(ErrorCode value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => $_clearField(3);
}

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

enum MessageContent_Body { text, richText, media, link, encrypted, notSet }

class MessageContent extends $pb.GeneratedMessage {
  factory MessageContent({
    TextContent? text,
    RichTextContent? richText,
    MediaContent? media,
    LinkContent? link,
    EncryptedContent? encrypted,
  }) {
    final result = MessageContent._();
    if (text != null) result.text = text;
    if (richText != null) result.richText = richText;
    if (media != null) result.media = media;
    if (link != null) result.link = link;
    if (encrypted != null) result.encrypted = encrypted;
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
    0: MessageContent_Body.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MessageContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.message'),
      createEmptyInstance: MessageContent.$_createMessage)
    ..oo(0, [1, 2, 3, 4, 5])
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
  MessageContent_Body whichBody() =>
      _MessageContent_BodyByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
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
  }) {
    final result = Entry._();
    if (msgId != null) result.msgId = msgId;
    if (senderId != null) result.senderId = senderId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    if (sentAtMs != null) result.sentAtMs = sentAtMs;
    if (revokedAtMs != null) result.revokedAtMs = revokedAtMs;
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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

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
class NotificationHint extends $pb.GeneratedMessage {
  factory NotificationHint({
    $fixnum.Int64? peerId,
    $fixnum.Int64? msgId,
    $core.String? groupId,
  }) {
    final result = NotificationHint._();
    if (peerId != null) result.peerId = peerId;
    if (msgId != null) result.msgId = msgId;
    if (groupId != null) result.groupId = groupId;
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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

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
    Status? status,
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
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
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
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.bool get allowed => $_getBF(1);
  @$pb.TagNumber(2)
  set allowed($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAllowed() => $_has(1);
  @$pb.TagNumber(2)
  void clearAllowed() => $_clearField(2);
}

class messageApi {
  final $pb.RpcClient _client;

  messageApi(this._client);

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
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
