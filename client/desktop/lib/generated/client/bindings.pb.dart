// This is a generated file - do not edit.
//
// Generated from client/bindings.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../contact/api.pb.dart' as $1;
import '../user/api.pb.dart' as $0;
import 'bindings.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'bindings.pbenum.dart';

class RuntimeCredentials extends $pb.GeneratedMessage {
  factory RuntimeCredentials({
    $core.String? account,
    $core.String? password,
    $core.String? name,
    $core.String? invitationCode,
  }) {
    final result = RuntimeCredentials._();
    if (account != null) result.account = account;
    if (password != null) result.password = password;
    if (name != null) result.name = name;
    if (invitationCode != null) result.invitationCode = invitationCode;
    return result;
  }

  RuntimeCredentials._();

  factory RuntimeCredentials.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeCredentials()..mergeFromBuffer(data, registry);
  factory RuntimeCredentials.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeCredentials()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeCredentials',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeCredentials.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'account')
    ..aOS(2, _omitFieldNames ? '' : 'password')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'invitationCode')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeCredentials clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeCredentials copyWith(void Function(RuntimeCredentials) updates) =>
      super.copyWith((message) => updates(message as RuntimeCredentials))
          as RuntimeCredentials;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuntimeCredentials() / RuntimeCredentials.new instead')
  static RuntimeCredentials create() => RuntimeCredentials._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeCredentials._();
  @$core.override
  RuntimeCredentials createEmptyInstance() => RuntimeCredentials._();
  @$core.pragma('dart2js:noInline')
  static RuntimeCredentials getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuntimeCredentials>(
          RuntimeCredentials.$_createMessage);
  static RuntimeCredentials? _defaultInstance;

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

  /// Used by runtime/Register only.
  @$pb.TagNumber(4)
  $core.String get invitationCode => $_getSZ(3);
  @$pb.TagNumber(4)
  set invitationCode($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasInvitationCode() => $_has(3);
  @$pb.TagNumber(4)
  void clearInvitationCode() => $_clearField(4);
}

class RuntimeSendText extends $pb.GeneratedMessage {
  factory RuntimeSendText({
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $core.String? text,
  }) {
    final result = RuntimeSendText._();
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (text != null) result.text = text;
    return result;
  }

  RuntimeSendText._();

  factory RuntimeSendText.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeSendText()..mergeFromBuffer(data, registry);
  factory RuntimeSendText.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeSendText()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeSendText',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeSendText.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aOS(3, _omitFieldNames ? '' : 'text')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeSendText clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeSendText copyWith(void Function(RuntimeSendText) updates) =>
      super.copyWith((message) => updates(message as RuntimeSendText))
          as RuntimeSendText;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuntimeSendText() / RuntimeSendText.new instead')
  static RuntimeSendText create() => RuntimeSendText._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeSendText._();
  @$core.override
  RuntimeSendText createEmptyInstance() => RuntimeSendText._();
  @$core.pragma('dart2js:noInline')
  static RuntimeSendText getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RuntimeSendText>(
          RuntimeSendText.$_createMessage);
  static RuntimeSendText? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get text => $_getSZ(2);
  @$pb.TagNumber(3)
  set text($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasText() => $_has(2);
  @$pb.TagNumber(3)
  void clearText() => $_clearField(3);
}

class RuntimeRealtimeMode extends $pb.GeneratedMessage {
  factory RuntimeRealtimeMode({
    RealtimeMode? mode,
  }) {
    final result = RuntimeRealtimeMode._();
    if (mode != null) result.mode = mode;
    return result;
  }

  RuntimeRealtimeMode._();

  factory RuntimeRealtimeMode.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeRealtimeMode()..mergeFromBuffer(data, registry);
  factory RuntimeRealtimeMode.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeRealtimeMode()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeRealtimeMode',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeRealtimeMode.$_createMessage)
    ..aE<RealtimeMode>(1, _omitFieldNames ? '' : 'mode',
        enumValues: RealtimeMode.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeRealtimeMode clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeRealtimeMode copyWith(void Function(RuntimeRealtimeMode) updates) =>
      super.copyWith((message) => updates(message as RuntimeRealtimeMode))
          as RuntimeRealtimeMode;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use RuntimeRealtimeMode() / RuntimeRealtimeMode.new instead')
  static RuntimeRealtimeMode create() => RuntimeRealtimeMode._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeRealtimeMode._();
  @$core.override
  RuntimeRealtimeMode createEmptyInstance() => RuntimeRealtimeMode._();
  @$core.pragma('dart2js:noInline')
  static RuntimeRealtimeMode getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuntimeRealtimeMode>(
          RuntimeRealtimeMode.$_createMessage);
  static RuntimeRealtimeMode? _defaultInstance;

  @$pb.TagNumber(1)
  RealtimeMode get mode => $_getN(0);
  @$pb.TagNumber(1)
  set mode(RealtimeMode value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearMode() => $_clearField(1);
}

class RuntimeActive extends $pb.GeneratedMessage {
  factory RuntimeActive({
    $core.bool? active,
  }) {
    final result = RuntimeActive._();
    if (active != null) result.active = active;
    return result;
  }

  RuntimeActive._();

  factory RuntimeActive.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeActive()..mergeFromBuffer(data, registry);
  factory RuntimeActive.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeActive()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeActive',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeActive.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'active')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeActive clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeActive copyWith(void Function(RuntimeActive) updates) =>
      super.copyWith((message) => updates(message as RuntimeActive))
          as RuntimeActive;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuntimeActive() / RuntimeActive.new instead')
  static RuntimeActive create() => RuntimeActive._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeActive._();
  @$core.override
  RuntimeActive createEmptyInstance() => RuntimeActive._();
  @$core.pragma('dart2js:noInline')
  static RuntimeActive getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RuntimeActive>(
          RuntimeActive.$_createMessage);
  static RuntimeActive? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get active => $_getBF(0);
  @$pb.TagNumber(1)
  set active($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasActive() => $_has(0);
  @$pb.TagNumber(1)
  void clearActive() => $_clearField(1);
}

/// Local UI operations are pinned to the account that opened the preview.
class RuntimeContactTarget extends $pb.GeneratedMessage {
  factory RuntimeContactTarget({
    $fixnum.Int64? ownerId,
    $fixnum.Int64? peerId,
  }) {
    final result = RuntimeContactTarget._();
    if (ownerId != null) result.ownerId = ownerId;
    if (peerId != null) result.peerId = peerId;
    return result;
  }

  RuntimeContactTarget._();

  factory RuntimeContactTarget.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeContactTarget()..mergeFromBuffer(data, registry);
  factory RuntimeContactTarget.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeContactTarget()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeContactTarget',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeContactTarget.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'ownerId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeContactTarget clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeContactTarget copyWith(void Function(RuntimeContactTarget) updates) =>
      super.copyWith((message) => updates(message as RuntimeContactTarget))
          as RuntimeContactTarget;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RuntimeContactTarget() / RuntimeContactTarget.new instead')
  static RuntimeContactTarget create() => RuntimeContactTarget._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeContactTarget._();
  @$core.override
  RuntimeContactTarget createEmptyInstance() => RuntimeContactTarget._();
  @$core.pragma('dart2js:noInline')
  static RuntimeContactTarget getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuntimeContactTarget>(
          RuntimeContactTarget.$_createMessage);
  static RuntimeContactTarget? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get ownerId => $_getI64(0);
  @$pb.TagNumber(1)
  set ownerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOwnerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearOwnerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);
}

class RuntimeContactPreview extends $pb.GeneratedMessage {
  factory RuntimeContactPreview({
    $0.Profile? profile,
    $1.Contact? contact,
  }) {
    final result = RuntimeContactPreview._();
    if (profile != null) result.profile = profile;
    if (contact != null) result.contact = contact;
    return result;
  }

  RuntimeContactPreview._();

  factory RuntimeContactPreview.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeContactPreview()..mergeFromBuffer(data, registry);
  factory RuntimeContactPreview.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeContactPreview()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeContactPreview',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeContactPreview.$_createMessage)
    ..aOM<$0.Profile>(1, _omitFieldNames ? '' : 'profile',
        subBuilder: $0.Profile.$_createMessage)
    ..aOM<$1.Contact>(2, _omitFieldNames ? '' : 'contact',
        subBuilder: $1.Contact.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeContactPreview clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeContactPreview copyWith(
          void Function(RuntimeContactPreview) updates) =>
      super.copyWith((message) => updates(message as RuntimeContactPreview))
          as RuntimeContactPreview;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RuntimeContactPreview() / RuntimeContactPreview.new instead')
  static RuntimeContactPreview create() => RuntimeContactPreview._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeContactPreview._();
  @$core.override
  RuntimeContactPreview createEmptyInstance() => RuntimeContactPreview._();
  @$core.pragma('dart2js:noInline')
  static RuntimeContactPreview getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuntimeContactPreview>(
          RuntimeContactPreview.$_createMessage);
  static RuntimeContactPreview? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Profile get profile => $_getN(0);
  @$pb.TagNumber(1)
  set profile($0.Profile value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasProfile() => $_has(0);
  @$pb.TagNumber(1)
  void clearProfile() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Profile ensureProfile() => $_ensure(0);

  @$pb.TagNumber(2)
  $1.Contact get contact => $_getN(1);
  @$pb.TagNumber(2)
  set contact($1.Contact value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasContact() => $_has(1);
  @$pb.TagNumber(2)
  void clearContact() => $_clearField(2);
  @$pb.TagNumber(2)
  $1.Contact ensureContact() => $_ensure(1);
}

/// The QR payload itself remains the binary airim.user.ContactQRCode.
class RuntimeContactImage extends $pb.GeneratedMessage {
  factory RuntimeContactImage({
    $core.List<$core.int>? image,
    $fixnum.Int64? expiresAt,
  }) {
    final result = RuntimeContactImage._();
    if (image != null) result.image = image;
    if (expiresAt != null) result.expiresAt = expiresAt;
    return result;
  }

  RuntimeContactImage._();

  factory RuntimeContactImage.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeContactImage()..mergeFromBuffer(data, registry);
  factory RuntimeContactImage.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeContactImage()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeContactImage',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeContactImage.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'image', $pb.PbFieldType.OY)
    ..aInt64(2, _omitFieldNames ? '' : 'expiresAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeContactImage clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeContactImage copyWith(void Function(RuntimeContactImage) updates) =>
      super.copyWith((message) => updates(message as RuntimeContactImage))
          as RuntimeContactImage;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use RuntimeContactImage() / RuntimeContactImage.new instead')
  static RuntimeContactImage create() => RuntimeContactImage._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeContactImage._();
  @$core.override
  RuntimeContactImage createEmptyInstance() => RuntimeContactImage._();
  @$core.pragma('dart2js:noInline')
  static RuntimeContactImage getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuntimeContactImage>(
          RuntimeContactImage.$_createMessage);
  static RuntimeContactImage? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get image => $_getN(0);
  @$pb.TagNumber(1)
  set image($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasImage() => $_has(0);
  @$pb.TagNumber(1)
  void clearImage() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get expiresAt => $_getI64(1);
  @$pb.TagNumber(2)
  set expiresAt($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpiresAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpiresAt() => $_clearField(2);
}

/// Desktop-only connection preferences. An empty address disables the override.
/// The endpoint is host:port (with brackets for IPv6), never a gateway URL.
class RuntimeProxy extends $pb.GeneratedMessage {
  factory RuntimeProxy({
    $core.String? address,
  }) {
    final result = RuntimeProxy._();
    if (address != null) result.address = address;
    return result;
  }

  RuntimeProxy._();

  factory RuntimeProxy.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeProxy()..mergeFromBuffer(data, registry);
  factory RuntimeProxy.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeProxy()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeProxy',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeProxy.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'address')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeProxy clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeProxy copyWith(void Function(RuntimeProxy) updates) =>
      super.copyWith((message) => updates(message as RuntimeProxy))
          as RuntimeProxy;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuntimeProxy() / RuntimeProxy.new instead')
  static RuntimeProxy create() => RuntimeProxy._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeProxy._();
  @$core.override
  RuntimeProxy createEmptyInstance() => RuntimeProxy._();
  @$core.pragma('dart2js:noInline')
  static RuntimeProxy getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RuntimeProxy>(
          RuntimeProxy.$_createMessage);
  static RuntimeProxy? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get address => $_getSZ(0);
  @$pb.TagNumber(1)
  set address($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAddress() => $_has(0);
  @$pb.TagNumber(1)
  void clearAddress() => $_clearField(1);
}

/// Public profile images are fetched without session headers.
class RuntimeAvatarRequest extends $pb.GeneratedMessage {
  factory RuntimeAvatarRequest({
    $core.String? url,
  }) {
    final result = RuntimeAvatarRequest._();
    if (url != null) result.url = url;
    return result;
  }

  RuntimeAvatarRequest._();

  factory RuntimeAvatarRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeAvatarRequest()..mergeFromBuffer(data, registry);
  factory RuntimeAvatarRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeAvatarRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeAvatarRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeAvatarRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeAvatarRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeAvatarRequest copyWith(void Function(RuntimeAvatarRequest) updates) =>
      super.copyWith((message) => updates(message as RuntimeAvatarRequest))
          as RuntimeAvatarRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RuntimeAvatarRequest() / RuntimeAvatarRequest.new instead')
  static RuntimeAvatarRequest create() => RuntimeAvatarRequest._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeAvatarRequest._();
  @$core.override
  RuntimeAvatarRequest createEmptyInstance() => RuntimeAvatarRequest._();
  @$core.pragma('dart2js:noInline')
  static RuntimeAvatarRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuntimeAvatarRequest>(
          RuntimeAvatarRequest.$_createMessage);
  static RuntimeAvatarRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);
}

class RuntimeAvatarResponse extends $pb.GeneratedMessage {
  factory RuntimeAvatarResponse({
    $core.List<$core.int>? data,
  }) {
    final result = RuntimeAvatarResponse._();
    if (data != null) result.data = data;
    return result;
  }

  RuntimeAvatarResponse._();

  factory RuntimeAvatarResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeAvatarResponse()..mergeFromBuffer(data, registry);
  factory RuntimeAvatarResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeAvatarResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeAvatarResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeAvatarResponse.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeAvatarResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeAvatarResponse copyWith(
          void Function(RuntimeAvatarResponse) updates) =>
      super.copyWith((message) => updates(message as RuntimeAvatarResponse))
          as RuntimeAvatarResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RuntimeAvatarResponse() / RuntimeAvatarResponse.new instead')
  static RuntimeAvatarResponse create() => RuntimeAvatarResponse._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeAvatarResponse._();
  @$core.override
  RuntimeAvatarResponse createEmptyInstance() => RuntimeAvatarResponse._();
  @$core.pragma('dart2js:noInline')
  static RuntimeAvatarResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuntimeAvatarResponse>(
          RuntimeAvatarResponse.$_createMessage);
  static RuntimeAvatarResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get data => $_getN(0);
  @$pb.TagNumber(1)
  set data($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
