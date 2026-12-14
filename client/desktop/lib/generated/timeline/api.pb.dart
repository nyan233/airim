// This is a generated file - do not edit.
//
// Generated from timeline/api.proto.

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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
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

class SettingsRequest extends $pb.GeneratedMessage {
  factory SettingsRequest({
    $core.String? sessionToken,
  }) {
    final result = SettingsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  SettingsRequest._();

  factory SettingsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsRequest()..mergeFromBuffer(data, registry);
  factory SettingsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: SettingsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsRequest copyWith(void Function(SettingsRequest) updates) =>
      super.copyWith((message) => updates(message as SettingsRequest))
          as SettingsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsRequest() / SettingsRequest.new instead')
  static SettingsRequest create() => SettingsRequest._();
  static $pb.GeneratedMessage $_createMessage() => SettingsRequest._();
  @$core.override
  SettingsRequest createEmptyInstance() => SettingsRequest._();
  @$core.pragma('dart2js:noInline')
  static SettingsRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsRequest>(
          SettingsRequest.$_createMessage);
  static SettingsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

class SetSettingsRequest extends $pb.GeneratedMessage {
  factory SetSettingsRequest({
    $core.String? sessionToken,
    VisibilityWindow? visibilityWindow,
    $fixnum.Int64? expectedVersion,
    $core.String? requestId,
  }) {
    final result = SetSettingsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (visibilityWindow != null) result.visibilityWindow = visibilityWindow;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  SetSettingsRequest._();

  factory SetSettingsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSettingsRequest()..mergeFromBuffer(data, registry);
  factory SetSettingsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSettingsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetSettingsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: SetSettingsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aE<VisibilityWindow>(2, _omitFieldNames ? '' : 'visibilityWindow',
        enumValues: VisibilityWindow.values)
    ..aInt64(3, _omitFieldNames ? '' : 'expectedVersion')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSettingsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSettingsRequest copyWith(void Function(SetSettingsRequest) updates) =>
      super.copyWith((message) => updates(message as SetSettingsRequest))
          as SetSettingsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetSettingsRequest() / SetSettingsRequest.new instead')
  static SetSettingsRequest create() => SetSettingsRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetSettingsRequest._();
  @$core.override
  SetSettingsRequest createEmptyInstance() => SetSettingsRequest._();
  @$core.pragma('dart2js:noInline')
  static SetSettingsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetSettingsRequest>(
          SetSettingsRequest.$_createMessage);
  static SetSettingsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  VisibilityWindow get visibilityWindow => $_getN(1);
  @$pb.TagNumber(2)
  set visibilityWindow(VisibilityWindow value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasVisibilityWindow() => $_has(1);
  @$pb.TagNumber(2)
  void clearVisibilityWindow() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get expectedVersion => $_getI64(2);
  @$pb.TagNumber(3)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasExpectedVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearExpectedVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);
}

class SettingsResponse extends $pb.GeneratedMessage {
  factory SettingsResponse({
    Status? status,
    VisibilityWindow? visibilityWindow,
    $fixnum.Int64? version,
  }) {
    final result = SettingsResponse._();
    if (status != null) result.status = status;
    if (visibilityWindow != null) result.visibilityWindow = visibilityWindow;
    if (version != null) result.version = version;
    return result;
  }

  SettingsResponse._();

  factory SettingsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsResponse()..mergeFromBuffer(data, registry);
  factory SettingsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: SettingsResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aE<VisibilityWindow>(2, _omitFieldNames ? '' : 'visibilityWindow',
        enumValues: VisibilityWindow.values)
    ..aInt64(3, _omitFieldNames ? '' : 'version')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsResponse copyWith(void Function(SettingsResponse) updates) =>
      super.copyWith((message) => updates(message as SettingsResponse))
          as SettingsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsResponse() / SettingsResponse.new instead')
  static SettingsResponse create() => SettingsResponse._();
  static $pb.GeneratedMessage $_createMessage() => SettingsResponse._();
  @$core.override
  SettingsResponse createEmptyInstance() => SettingsResponse._();
  @$core.pragma('dart2js:noInline')
  static SettingsResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsResponse>(
          SettingsResponse.$_createMessage);
  static SettingsResponse? _defaultInstance;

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
  VisibilityWindow get visibilityWindow => $_getN(1);
  @$pb.TagNumber(2)
  set visibilityWindow(VisibilityWindow value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasVisibilityWindow() => $_has(1);
  @$pb.TagNumber(2)
  void clearVisibilityWindow() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get version => $_getI64(2);
  @$pb.TagNumber(3)
  set version($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearVersion() => $_clearField(3);
}

class PeerPermissionRequest extends $pb.GeneratedMessage {
  factory PeerPermissionRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
  }) {
    final result = PeerPermissionRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    return result;
  }

  PeerPermissionRequest._();

  factory PeerPermissionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeerPermissionRequest()..mergeFromBuffer(data, registry);
  factory PeerPermissionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeerPermissionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PeerPermissionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: PeerPermissionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeerPermissionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeerPermissionRequest copyWith(
          void Function(PeerPermissionRequest) updates) =>
      super.copyWith((message) => updates(message as PeerPermissionRequest))
          as PeerPermissionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PeerPermissionRequest() / PeerPermissionRequest.new instead')
  static PeerPermissionRequest create() => PeerPermissionRequest._();
  static $pb.GeneratedMessage $_createMessage() => PeerPermissionRequest._();
  @$core.override
  PeerPermissionRequest createEmptyInstance() => PeerPermissionRequest._();
  @$core.pragma('dart2js:noInline')
  static PeerPermissionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PeerPermissionRequest>(
          PeerPermissionRequest.$_createMessage);
  static PeerPermissionRequest? _defaultInstance;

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
}

class SetPeerPermissionRequest extends $pb.GeneratedMessage {
  factory SetPeerPermissionRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.bool? allowView,
    $fixnum.Int64? expectedVersion,
    $core.String? requestId,
  }) {
    final result = SetPeerPermissionRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (allowView != null) result.allowView = allowView;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  SetPeerPermissionRequest._();

  factory SetPeerPermissionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetPeerPermissionRequest()..mergeFromBuffer(data, registry);
  factory SetPeerPermissionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetPeerPermissionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetPeerPermissionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: SetPeerPermissionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOB(3, _omitFieldNames ? '' : 'allowView')
    ..aInt64(4, _omitFieldNames ? '' : 'expectedVersion')
    ..aOS(5, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetPeerPermissionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetPeerPermissionRequest copyWith(
          void Function(SetPeerPermissionRequest) updates) =>
      super.copyWith((message) => updates(message as SetPeerPermissionRequest))
          as SetPeerPermissionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetPeerPermissionRequest() / SetPeerPermissionRequest.new instead')
  static SetPeerPermissionRequest create() => SetPeerPermissionRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetPeerPermissionRequest._();
  @$core.override
  SetPeerPermissionRequest createEmptyInstance() =>
      SetPeerPermissionRequest._();
  @$core.pragma('dart2js:noInline')
  static SetPeerPermissionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetPeerPermissionRequest>(
          SetPeerPermissionRequest.$_createMessage);
  static SetPeerPermissionRequest? _defaultInstance;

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
  $core.bool get allowView => $_getBF(2);
  @$pb.TagNumber(3)
  set allowView($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAllowView() => $_has(2);
  @$pb.TagNumber(3)
  void clearAllowView() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get expectedVersion => $_getI64(3);
  @$pb.TagNumber(4)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasExpectedVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearExpectedVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get requestId => $_getSZ(4);
  @$pb.TagNumber(5)
  set requestId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRequestId() => $_has(4);
  @$pb.TagNumber(5)
  void clearRequestId() => $_clearField(5);
}

class PermissionResponse extends $pb.GeneratedMessage {
  factory PermissionResponse({
    Status? status,
    $fixnum.Int64? peerId,
    $core.bool? allowView,
    $fixnum.Int64? version,
  }) {
    final result = PermissionResponse._();
    if (status != null) result.status = status;
    if (peerId != null) result.peerId = peerId;
    if (allowView != null) result.allowView = allowView;
    if (version != null) result.version = version;
    return result;
  }

  PermissionResponse._();

  factory PermissionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionResponse()..mergeFromBuffer(data, registry);
  factory PermissionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PermissionResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: PermissionResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOB(3, _omitFieldNames ? '' : 'allowView')
    ..aInt64(4, _omitFieldNames ? '' : 'version')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionResponse copyWith(void Function(PermissionResponse) updates) =>
      super.copyWith((message) => updates(message as PermissionResponse))
          as PermissionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PermissionResponse() / PermissionResponse.new instead')
  static PermissionResponse create() => PermissionResponse._();
  static $pb.GeneratedMessage $_createMessage() => PermissionResponse._();
  @$core.override
  PermissionResponse createEmptyInstance() => PermissionResponse._();
  @$core.pragma('dart2js:noInline')
  static PermissionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PermissionResponse>(
          PermissionResponse.$_createMessage);
  static PermissionResponse? _defaultInstance;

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
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get allowView => $_getBF(2);
  @$pb.TagNumber(3)
  set allowView($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAllowView() => $_has(2);
  @$pb.TagNumber(3)
  void clearAllowView() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get version => $_getI64(3);
  @$pb.TagNumber(4)
  set version($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearVersion() => $_clearField(4);
}

class ImageText extends $pb.GeneratedMessage {
  factory ImageText({
    $core.String? text,
    $core.Iterable<$core.String>? imageIds,
  }) {
    final result = ImageText._();
    if (text != null) result.text = text;
    if (imageIds != null) result.imageIds.addAll(imageIds);
    return result;
  }

  ImageText._();

  factory ImageText.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImageText()..mergeFromBuffer(data, registry);
  factory ImageText.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImageText()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ImageText',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ImageText.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..pPS(2, _omitFieldNames ? '' : 'imageIds')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImageText clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImageText copyWith(void Function(ImageText) updates) =>
      super.copyWith((message) => updates(message as ImageText)) as ImageText;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ImageText() / ImageText.new instead')
  static ImageText create() => ImageText._();
  static $pb.GeneratedMessage $_createMessage() => ImageText._();
  @$core.override
  ImageText createEmptyInstance() => ImageText._();
  @$core.pragma('dart2js:noInline')
  static ImageText getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ImageText>(ImageText.$_createMessage);
  static ImageText? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get imageIds => $_getList(1);
}

class Link extends $pb.GeneratedMessage {
  factory Link({
    $core.String? caption,
    $core.String? url,
    $core.String? title,
    $core.String? description,
    $core.List<$core.int>? logoPng,
  }) {
    final result = Link._();
    if (caption != null) result.caption = caption;
    if (url != null) result.url = url;
    if (title != null) result.title = title;
    if (description != null) result.description = description;
    if (logoPng != null) result.logoPng = logoPng;
    return result;
  }

  Link._();

  factory Link.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Link()..mergeFromBuffer(data, registry);
  factory Link.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Link()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Link',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: Link.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'caption')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..aOS(3, _omitFieldNames ? '' : 'title')
    ..aOS(4, _omitFieldNames ? '' : 'description')
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'logoPng', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Link clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Link copyWith(void Function(Link) updates) =>
      super.copyWith((message) => updates(message as Link)) as Link;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Link() / Link.new instead')
  static Link create() => Link._();
  static $pb.GeneratedMessage $_createMessage() => Link._();
  @$core.override
  Link createEmptyInstance() => Link._();
  @$core.pragma('dart2js:noInline')
  static Link getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Link>(Link.$_createMessage);
  static Link? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get caption => $_getSZ(0);
  @$pb.TagNumber(1)
  set caption($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCaption() => $_has(0);
  @$pb.TagNumber(1)
  void clearCaption() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get title => $_getSZ(2);
  @$pb.TagNumber(3)
  set title($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTitle() => $_has(2);
  @$pb.TagNumber(3)
  void clearTitle() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get description => $_getSZ(3);
  @$pb.TagNumber(4)
  set description($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDescription() => $_has(3);
  @$pb.TagNumber(4)
  void clearDescription() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get logoPng => $_getN(4);
  @$pb.TagNumber(5)
  set logoPng($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLogoPng() => $_has(4);
  @$pb.TagNumber(5)
  void clearLogoPng() => $_clearField(5);
}

class Video extends $pb.GeneratedMessage {
  factory Video({
    $core.String? caption,
    $core.String? videoId,
    $core.String? coverId,
    $fixnum.Int64? durationMs,
  }) {
    final result = Video._();
    if (caption != null) result.caption = caption;
    if (videoId != null) result.videoId = videoId;
    if (coverId != null) result.coverId = coverId;
    if (durationMs != null) result.durationMs = durationMs;
    return result;
  }

  Video._();

  factory Video.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Video()..mergeFromBuffer(data, registry);
  factory Video.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Video()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Video',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: Video.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'caption')
    ..aOS(2, _omitFieldNames ? '' : 'videoId')
    ..aOS(3, _omitFieldNames ? '' : 'coverId')
    ..aInt64(4, _omitFieldNames ? '' : 'durationMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Video clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Video copyWith(void Function(Video) updates) =>
      super.copyWith((message) => updates(message as Video)) as Video;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Video() / Video.new instead')
  static Video create() => Video._();
  static $pb.GeneratedMessage $_createMessage() => Video._();
  @$core.override
  Video createEmptyInstance() => Video._();
  @$core.pragma('dart2js:noInline')
  static Video getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Video>(Video.$_createMessage);
  static Video? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get caption => $_getSZ(0);
  @$pb.TagNumber(1)
  set caption($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCaption() => $_has(0);
  @$pb.TagNumber(1)
  void clearCaption() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get videoId => $_getSZ(1);
  @$pb.TagNumber(2)
  set videoId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVideoId() => $_has(1);
  @$pb.TagNumber(2)
  void clearVideoId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get coverId => $_getSZ(2);
  @$pb.TagNumber(3)
  set coverId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCoverId() => $_has(2);
  @$pb.TagNumber(3)
  void clearCoverId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get durationMs => $_getI64(3);
  @$pb.TagNumber(4)
  set durationMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDurationMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearDurationMs() => $_clearField(4);
}

enum PostContent_Body { imageText, link, video, notSet }

class PostContent extends $pb.GeneratedMessage {
  factory PostContent({
    ImageText? imageText,
    Link? link,
    Video? video,
  }) {
    final result = PostContent._();
    if (imageText != null) result.imageText = imageText;
    if (link != null) result.link = link;
    if (video != null) result.video = video;
    return result;
  }

  PostContent._();

  factory PostContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PostContent()..mergeFromBuffer(data, registry);
  factory PostContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PostContent()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, PostContent_Body> _PostContent_BodyByTag = {
    1: PostContent_Body.imageText,
    2: PostContent_Body.link,
    3: PostContent_Body.video,
    0: PostContent_Body.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PostContent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: PostContent.$_createMessage)
    ..oo(0, [1, 2, 3])
    ..aOM<ImageText>(1, _omitFieldNames ? '' : 'imageText',
        subBuilder: ImageText.$_createMessage)
    ..aOM<Link>(2, _omitFieldNames ? '' : 'link',
        subBuilder: Link.$_createMessage)
    ..aOM<Video>(3, _omitFieldNames ? '' : 'video',
        subBuilder: Video.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PostContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PostContent copyWith(void Function(PostContent) updates) =>
      super.copyWith((message) => updates(message as PostContent))
          as PostContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PostContent() / PostContent.new instead')
  static PostContent create() => PostContent._();
  static $pb.GeneratedMessage $_createMessage() => PostContent._();
  @$core.override
  PostContent createEmptyInstance() => PostContent._();
  @$core.pragma('dart2js:noInline')
  static PostContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PostContent>(
          PostContent.$_createMessage);
  static PostContent? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  PostContent_Body whichBody() => _PostContent_BodyByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  void clearBody() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  ImageText get imageText => $_getN(0);
  @$pb.TagNumber(1)
  set imageText(ImageText value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasImageText() => $_has(0);
  @$pb.TagNumber(1)
  void clearImageText() => $_clearField(1);
  @$pb.TagNumber(1)
  ImageText ensureImageText() => $_ensure(0);

  @$pb.TagNumber(2)
  Link get link => $_getN(1);
  @$pb.TagNumber(2)
  set link(Link value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasLink() => $_has(1);
  @$pb.TagNumber(2)
  void clearLink() => $_clearField(2);
  @$pb.TagNumber(2)
  Link ensureLink() => $_ensure(1);

  @$pb.TagNumber(3)
  Video get video => $_getN(2);
  @$pb.TagNumber(3)
  set video(Video value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasVideo() => $_has(2);
  @$pb.TagNumber(3)
  void clearVideo() => $_clearField(3);
  @$pb.TagNumber(3)
  Video ensureVideo() => $_ensure(2);
}

class Post extends $pb.GeneratedMessage {
  factory Post({
    $core.String? postId,
    $fixnum.Int64? authorId,
    $fixnum.Int64? publishedAtMs,
    $fixnum.Int64? version,
    PostContent? content,
    $fixnum.Int64? revokedAtMs,
    $fixnum.Int64? visibleUntilMs,
    $core.bool? liked,
    $fixnum.Int64? likeCount,
    $fixnum.Int64? commentCount,
  }) {
    final result = Post._();
    if (postId != null) result.postId = postId;
    if (authorId != null) result.authorId = authorId;
    if (publishedAtMs != null) result.publishedAtMs = publishedAtMs;
    if (version != null) result.version = version;
    if (content != null) result.content = content;
    if (revokedAtMs != null) result.revokedAtMs = revokedAtMs;
    if (visibleUntilMs != null) result.visibleUntilMs = visibleUntilMs;
    if (liked != null) result.liked = liked;
    if (likeCount != null) result.likeCount = likeCount;
    if (commentCount != null) result.commentCount = commentCount;
    return result;
  }

  Post._();

  factory Post.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Post()..mergeFromBuffer(data, registry);
  factory Post.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Post()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Post',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: Post.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'postId')
    ..aInt64(2, _omitFieldNames ? '' : 'authorId')
    ..aInt64(3, _omitFieldNames ? '' : 'publishedAtMs')
    ..aInt64(4, _omitFieldNames ? '' : 'version')
    ..aOM<PostContent>(5, _omitFieldNames ? '' : 'content',
        subBuilder: PostContent.$_createMessage)
    ..aInt64(6, _omitFieldNames ? '' : 'revokedAtMs')
    ..aInt64(7, _omitFieldNames ? '' : 'visibleUntilMs')
    ..aOB(8, _omitFieldNames ? '' : 'liked')
    ..aInt64(9, _omitFieldNames ? '' : 'likeCount')
    ..aInt64(10, _omitFieldNames ? '' : 'commentCount')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Post clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Post copyWith(void Function(Post) updates) =>
      super.copyWith((message) => updates(message as Post)) as Post;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Post() / Post.new instead')
  static Post create() => Post._();
  static $pb.GeneratedMessage $_createMessage() => Post._();
  @$core.override
  Post createEmptyInstance() => Post._();
  @$core.pragma('dart2js:noInline')
  static Post getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Post>(Post.$_createMessage);
  static Post? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get postId => $_getSZ(0);
  @$pb.TagNumber(1)
  set postId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPostId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPostId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get authorId => $_getI64(1);
  @$pb.TagNumber(2)
  set authorId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAuthorId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAuthorId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get publishedAtMs => $_getI64(2);
  @$pb.TagNumber(3)
  set publishedAtMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPublishedAtMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearPublishedAtMs() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get version => $_getI64(3);
  @$pb.TagNumber(4)
  set version($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  PostContent get content => $_getN(4);
  @$pb.TagNumber(5)
  set content(PostContent value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);
  @$pb.TagNumber(5)
  PostContent ensureContent() => $_ensure(4);

  @$pb.TagNumber(6)
  $fixnum.Int64 get revokedAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set revokedAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRevokedAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearRevokedAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get visibleUntilMs => $_getI64(6);
  @$pb.TagNumber(7)
  set visibleUntilMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVisibleUntilMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearVisibleUntilMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get liked => $_getBF(7);
  @$pb.TagNumber(8)
  set liked($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLiked() => $_has(7);
  @$pb.TagNumber(8)
  void clearLiked() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get likeCount => $_getI64(8);
  @$pb.TagNumber(9)
  set likeCount($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasLikeCount() => $_has(8);
  @$pb.TagNumber(9)
  void clearLikeCount() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get commentCount => $_getI64(9);
  @$pb.TagNumber(10)
  set commentCount($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasCommentCount() => $_has(9);
  @$pb.TagNumber(10)
  void clearCommentCount() => $_clearField(10);
}

class PublishPostRequest extends $pb.GeneratedMessage {
  factory PublishPostRequest({
    $core.String? sessionToken,
    $core.String? requestId,
    PostContent? content,
  }) {
    final result = PublishPostRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (requestId != null) result.requestId = requestId;
    if (content != null) result.content = content;
    return result;
  }

  PublishPostRequest._();

  factory PublishPostRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishPostRequest()..mergeFromBuffer(data, registry);
  factory PublishPostRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishPostRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishPostRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: PublishPostRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'requestId')
    ..aOM<PostContent>(3, _omitFieldNames ? '' : 'content',
        subBuilder: PostContent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishPostRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishPostRequest copyWith(void Function(PublishPostRequest) updates) =>
      super.copyWith((message) => updates(message as PublishPostRequest))
          as PublishPostRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PublishPostRequest() / PublishPostRequest.new instead')
  static PublishPostRequest create() => PublishPostRequest._();
  static $pb.GeneratedMessage $_createMessage() => PublishPostRequest._();
  @$core.override
  PublishPostRequest createEmptyInstance() => PublishPostRequest._();
  @$core.pragma('dart2js:noInline')
  static PublishPostRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PublishPostRequest>(
          PublishPostRequest.$_createMessage);
  static PublishPostRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get requestId => $_getSZ(1);
  @$pb.TagNumber(2)
  set requestId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRequestId() => $_has(1);
  @$pb.TagNumber(2)
  void clearRequestId() => $_clearField(2);

  @$pb.TagNumber(3)
  PostContent get content => $_getN(2);
  @$pb.TagNumber(3)
  set content(PostContent value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasContent() => $_has(2);
  @$pb.TagNumber(3)
  void clearContent() => $_clearField(3);
  @$pb.TagNumber(3)
  PostContent ensureContent() => $_ensure(2);
}

class RevokePostRequest extends $pb.GeneratedMessage {
  factory RevokePostRequest({
    $core.String? sessionToken,
    $core.String? postId,
    $core.String? requestId,
  }) {
    final result = RevokePostRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (postId != null) result.postId = postId;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  RevokePostRequest._();

  factory RevokePostRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RevokePostRequest()..mergeFromBuffer(data, registry);
  factory RevokePostRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RevokePostRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RevokePostRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: RevokePostRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..aOS(3, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RevokePostRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RevokePostRequest copyWith(void Function(RevokePostRequest) updates) =>
      super.copyWith((message) => updates(message as RevokePostRequest))
          as RevokePostRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RevokePostRequest() / RevokePostRequest.new instead')
  static RevokePostRequest create() => RevokePostRequest._();
  static $pb.GeneratedMessage $_createMessage() => RevokePostRequest._();
  @$core.override
  RevokePostRequest createEmptyInstance() => RevokePostRequest._();
  @$core.pragma('dart2js:noInline')
  static RevokePostRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RevokePostRequest>(
          RevokePostRequest.$_createMessage);
  static RevokePostRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get postId => $_getSZ(1);
  @$pb.TagNumber(2)
  set postId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPostId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPostId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get requestId => $_getSZ(2);
  @$pb.TagNumber(3)
  set requestId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRequestId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRequestId() => $_clearField(3);
}

class GetPostRequest extends $pb.GeneratedMessage {
  factory GetPostRequest({
    $core.String? sessionToken,
    $core.String? postId,
  }) {
    final result = GetPostRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (postId != null) result.postId = postId;
    return result;
  }

  GetPostRequest._();

  factory GetPostRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetPostRequest()..mergeFromBuffer(data, registry);
  factory GetPostRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetPostRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetPostRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: GetPostRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetPostRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetPostRequest copyWith(void Function(GetPostRequest) updates) =>
      super.copyWith((message) => updates(message as GetPostRequest))
          as GetPostRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetPostRequest() / GetPostRequest.new instead')
  static GetPostRequest create() => GetPostRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetPostRequest._();
  @$core.override
  GetPostRequest createEmptyInstance() => GetPostRequest._();
  @$core.pragma('dart2js:noInline')
  static GetPostRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetPostRequest>(
          GetPostRequest.$_createMessage);
  static GetPostRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get postId => $_getSZ(1);
  @$pb.TagNumber(2)
  set postId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPostId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPostId() => $_clearField(2);
}

class PostResponse extends $pb.GeneratedMessage {
  factory PostResponse({
    Status? status,
    Post? post,
    $fixnum.Int64? serverNowMs,
  }) {
    final result = PostResponse._();
    if (status != null) result.status = status;
    if (post != null) result.post = post;
    if (serverNowMs != null) result.serverNowMs = serverNowMs;
    return result;
  }

  PostResponse._();

  factory PostResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PostResponse()..mergeFromBuffer(data, registry);
  factory PostResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PostResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PostResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: PostResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aOM<Post>(2, _omitFieldNames ? '' : 'post',
        subBuilder: Post.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'serverNowMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PostResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PostResponse copyWith(void Function(PostResponse) updates) =>
      super.copyWith((message) => updates(message as PostResponse))
          as PostResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PostResponse() / PostResponse.new instead')
  static PostResponse create() => PostResponse._();
  static $pb.GeneratedMessage $_createMessage() => PostResponse._();
  @$core.override
  PostResponse createEmptyInstance() => PostResponse._();
  @$core.pragma('dart2js:noInline')
  static PostResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PostResponse>(
          PostResponse.$_createMessage);
  static PostResponse? _defaultInstance;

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
  Post get post => $_getN(1);
  @$pb.TagNumber(2)
  set post(Post value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPost() => $_has(1);
  @$pb.TagNumber(2)
  void clearPost() => $_clearField(2);
  @$pb.TagNumber(2)
  Post ensurePost() => $_ensure(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get serverNowMs => $_getI64(2);
  @$pb.TagNumber(3)
  set serverNowMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasServerNowMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearServerNowMs() => $_clearField(3);
}

class ListFeedRequest extends $pb.GeneratedMessage {
  factory ListFeedRequest({
    $core.String? sessionToken,
    $core.String? cursor,
    $core.int? limit,
  }) {
    final result = ListFeedRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (cursor != null) result.cursor = cursor;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListFeedRequest._();

  factory ListFeedRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListFeedRequest()..mergeFromBuffer(data, registry);
  factory ListFeedRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListFeedRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListFeedRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ListFeedRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'cursor')
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListFeedRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListFeedRequest copyWith(void Function(ListFeedRequest) updates) =>
      super.copyWith((message) => updates(message as ListFeedRequest))
          as ListFeedRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListFeedRequest() / ListFeedRequest.new instead')
  static ListFeedRequest create() => ListFeedRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListFeedRequest._();
  @$core.override
  ListFeedRequest createEmptyInstance() => ListFeedRequest._();
  @$core.pragma('dart2js:noInline')
  static ListFeedRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListFeedRequest>(
          ListFeedRequest.$_createMessage);
  static ListFeedRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get cursor => $_getSZ(1);
  @$pb.TagNumber(2)
  set cursor($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCursor() => $_has(1);
  @$pb.TagNumber(2)
  void clearCursor() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);
}

class ListUserPostsRequest extends $pb.GeneratedMessage {
  factory ListUserPostsRequest({
    $core.String? sessionToken,
    $fixnum.Int64? authorId,
    $core.String? cursor,
    $core.int? limit,
  }) {
    final result = ListUserPostsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (authorId != null) result.authorId = authorId;
    if (cursor != null) result.cursor = cursor;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListUserPostsRequest._();

  factory ListUserPostsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListUserPostsRequest()..mergeFromBuffer(data, registry);
  factory ListUserPostsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListUserPostsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListUserPostsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ListUserPostsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'authorId')
    ..aOS(3, _omitFieldNames ? '' : 'cursor')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListUserPostsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListUserPostsRequest copyWith(void Function(ListUserPostsRequest) updates) =>
      super.copyWith((message) => updates(message as ListUserPostsRequest))
          as ListUserPostsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListUserPostsRequest() / ListUserPostsRequest.new instead')
  static ListUserPostsRequest create() => ListUserPostsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListUserPostsRequest._();
  @$core.override
  ListUserPostsRequest createEmptyInstance() => ListUserPostsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListUserPostsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListUserPostsRequest>(
          ListUserPostsRequest.$_createMessage);
  static ListUserPostsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get authorId => $_getI64(1);
  @$pb.TagNumber(2)
  set authorId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAuthorId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAuthorId() => $_clearField(2);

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

class FeedResponse extends $pb.GeneratedMessage {
  factory FeedResponse({
    Status? status,
    $core.Iterable<Post>? posts,
    $core.String? nextCursor,
    $fixnum.Int64? serverNowMs,
  }) {
    final result = FeedResponse._();
    if (status != null) result.status = status;
    if (posts != null) result.posts.addAll(posts);
    if (nextCursor != null) result.nextCursor = nextCursor;
    if (serverNowMs != null) result.serverNowMs = serverNowMs;
    return result;
  }

  FeedResponse._();

  factory FeedResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeedResponse()..mergeFromBuffer(data, registry);
  factory FeedResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeedResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FeedResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: FeedResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Post>(2, _omitFieldNames ? '' : 'posts',
        subBuilder: Post.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextCursor')
    ..aInt64(4, _omitFieldNames ? '' : 'serverNowMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeedResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeedResponse copyWith(void Function(FeedResponse) updates) =>
      super.copyWith((message) => updates(message as FeedResponse))
          as FeedResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FeedResponse() / FeedResponse.new instead')
  static FeedResponse create() => FeedResponse._();
  static $pb.GeneratedMessage $_createMessage() => FeedResponse._();
  @$core.override
  FeedResponse createEmptyInstance() => FeedResponse._();
  @$core.pragma('dart2js:noInline')
  static FeedResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FeedResponse>(
          FeedResponse.$_createMessage);
  static FeedResponse? _defaultInstance;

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
  $pb.PbList<Post> get posts => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextCursor => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextCursor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextCursor() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextCursor() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get serverNowMs => $_getI64(3);
  @$pb.TagNumber(4)
  set serverNowMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasServerNowMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearServerNowMs() => $_clearField(4);
}

class SetLikeRequest extends $pb.GeneratedMessage {
  factory SetLikeRequest({
    $core.String? sessionToken,
    $core.String? postId,
    $core.bool? liked,
    $core.String? requestId,
  }) {
    final result = SetLikeRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (postId != null) result.postId = postId;
    if (liked != null) result.liked = liked;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  SetLikeRequest._();

  factory SetLikeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetLikeRequest()..mergeFromBuffer(data, registry);
  factory SetLikeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetLikeRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetLikeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: SetLikeRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..aOB(3, _omitFieldNames ? '' : 'liked')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetLikeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetLikeRequest copyWith(void Function(SetLikeRequest) updates) =>
      super.copyWith((message) => updates(message as SetLikeRequest))
          as SetLikeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetLikeRequest() / SetLikeRequest.new instead')
  static SetLikeRequest create() => SetLikeRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetLikeRequest._();
  @$core.override
  SetLikeRequest createEmptyInstance() => SetLikeRequest._();
  @$core.pragma('dart2js:noInline')
  static SetLikeRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetLikeRequest>(
          SetLikeRequest.$_createMessage);
  static SetLikeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get postId => $_getSZ(1);
  @$pb.TagNumber(2)
  set postId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPostId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPostId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get liked => $_getBF(2);
  @$pb.TagNumber(3)
  set liked($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLiked() => $_has(2);
  @$pb.TagNumber(3)
  void clearLiked() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);
}

class AddCommentRequest extends $pb.GeneratedMessage {
  factory AddCommentRequest({
    $core.String? sessionToken,
    $core.String? postId,
    $core.String? text,
    $core.String? requestId,
  }) {
    final result = AddCommentRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (postId != null) result.postId = postId;
    if (text != null) result.text = text;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  AddCommentRequest._();

  factory AddCommentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddCommentRequest()..mergeFromBuffer(data, registry);
  factory AddCommentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddCommentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddCommentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: AddCommentRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..aOS(3, _omitFieldNames ? '' : 'text')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddCommentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddCommentRequest copyWith(void Function(AddCommentRequest) updates) =>
      super.copyWith((message) => updates(message as AddCommentRequest))
          as AddCommentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AddCommentRequest() / AddCommentRequest.new instead')
  static AddCommentRequest create() => AddCommentRequest._();
  static $pb.GeneratedMessage $_createMessage() => AddCommentRequest._();
  @$core.override
  AddCommentRequest createEmptyInstance() => AddCommentRequest._();
  @$core.pragma('dart2js:noInline')
  static AddCommentRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AddCommentRequest>(
          AddCommentRequest.$_createMessage);
  static AddCommentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get postId => $_getSZ(1);
  @$pb.TagNumber(2)
  set postId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPostId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPostId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get text => $_getSZ(2);
  @$pb.TagNumber(3)
  set text($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasText() => $_has(2);
  @$pb.TagNumber(3)
  void clearText() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);
}

class Interaction extends $pb.GeneratedMessage {
  factory Interaction({
    $fixnum.Int64? actorId,
    $fixnum.Int64? createdAtMs,
    $core.String? commentId,
    $core.String? text,
  }) {
    final result = Interaction._();
    if (actorId != null) result.actorId = actorId;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (commentId != null) result.commentId = commentId;
    if (text != null) result.text = text;
    return result;
  }

  Interaction._();

  factory Interaction.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Interaction()..mergeFromBuffer(data, registry);
  factory Interaction.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Interaction()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Interaction',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: Interaction.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'actorId')
    ..aInt64(2, _omitFieldNames ? '' : 'createdAtMs')
    ..aOS(3, _omitFieldNames ? '' : 'commentId')
    ..aOS(4, _omitFieldNames ? '' : 'text')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Interaction clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Interaction copyWith(void Function(Interaction) updates) =>
      super.copyWith((message) => updates(message as Interaction))
          as Interaction;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Interaction() / Interaction.new instead')
  static Interaction create() => Interaction._();
  static $pb.GeneratedMessage $_createMessage() => Interaction._();
  @$core.override
  Interaction createEmptyInstance() => Interaction._();
  @$core.pragma('dart2js:noInline')
  static Interaction getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Interaction>(
          Interaction.$_createMessage);
  static Interaction? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get actorId => $_getI64(0);
  @$pb.TagNumber(1)
  set actorId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasActorId() => $_has(0);
  @$pb.TagNumber(1)
  void clearActorId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get createdAtMs => $_getI64(1);
  @$pb.TagNumber(2)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCreatedAtMs() => $_has(1);
  @$pb.TagNumber(2)
  void clearCreatedAtMs() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get commentId => $_getSZ(2);
  @$pb.TagNumber(3)
  set commentId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCommentId() => $_has(2);
  @$pb.TagNumber(3)
  void clearCommentId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get text => $_getSZ(3);
  @$pb.TagNumber(4)
  set text($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasText() => $_has(3);
  @$pb.TagNumber(4)
  void clearText() => $_clearField(4);
}

class InteractionResponse extends $pb.GeneratedMessage {
  factory InteractionResponse({
    Status? status,
    $core.bool? liked,
    Interaction? comment,
  }) {
    final result = InteractionResponse._();
    if (status != null) result.status = status;
    if (liked != null) result.liked = liked;
    if (comment != null) result.comment = comment;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: InteractionResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'liked')
    ..aOM<Interaction>(3, _omitFieldNames ? '' : 'comment',
        subBuilder: Interaction.$_createMessage)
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
  $core.bool get liked => $_getBF(1);
  @$pb.TagNumber(2)
  set liked($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLiked() => $_has(1);
  @$pb.TagNumber(2)
  void clearLiked() => $_clearField(2);

  @$pb.TagNumber(3)
  Interaction get comment => $_getN(2);
  @$pb.TagNumber(3)
  set comment(Interaction value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasComment() => $_has(2);
  @$pb.TagNumber(3)
  void clearComment() => $_clearField(3);
  @$pb.TagNumber(3)
  Interaction ensureComment() => $_ensure(2);
}

class ListInteractionsRequest extends $pb.GeneratedMessage {
  factory ListInteractionsRequest({
    $core.String? sessionToken,
    $core.String? postId,
    $core.String? cursor,
    $core.int? limit,
  }) {
    final result = ListInteractionsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (postId != null) result.postId = postId;
    if (cursor != null) result.cursor = cursor;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListInteractionsRequest._();

  factory ListInteractionsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListInteractionsRequest()..mergeFromBuffer(data, registry);
  factory ListInteractionsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListInteractionsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListInteractionsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ListInteractionsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..aOS(3, _omitFieldNames ? '' : 'cursor')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListInteractionsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListInteractionsRequest copyWith(
          void Function(ListInteractionsRequest) updates) =>
      super.copyWith((message) => updates(message as ListInteractionsRequest))
          as ListInteractionsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListInteractionsRequest() / ListInteractionsRequest.new instead')
  static ListInteractionsRequest create() => ListInteractionsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListInteractionsRequest._();
  @$core.override
  ListInteractionsRequest createEmptyInstance() => ListInteractionsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListInteractionsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListInteractionsRequest>(
          ListInteractionsRequest.$_createMessage);
  static ListInteractionsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get postId => $_getSZ(1);
  @$pb.TagNumber(2)
  set postId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPostId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPostId() => $_clearField(2);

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

class InteractionsResponse extends $pb.GeneratedMessage {
  factory InteractionsResponse({
    Status? status,
    $core.Iterable<Interaction>? items,
    $core.String? nextCursor,
    $fixnum.Int64? serverNowMs,
    $fixnum.Int64? visibleUntilMs,
  }) {
    final result = InteractionsResponse._();
    if (status != null) result.status = status;
    if (items != null) result.items.addAll(items);
    if (nextCursor != null) result.nextCursor = nextCursor;
    if (serverNowMs != null) result.serverNowMs = serverNowMs;
    if (visibleUntilMs != null) result.visibleUntilMs = visibleUntilMs;
    return result;
  }

  InteractionsResponse._();

  factory InteractionsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InteractionsResponse()..mergeFromBuffer(data, registry);
  factory InteractionsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InteractionsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InteractionsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: InteractionsResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Interaction>(2, _omitFieldNames ? '' : 'items',
        subBuilder: Interaction.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextCursor')
    ..aInt64(4, _omitFieldNames ? '' : 'serverNowMs')
    ..aInt64(5, _omitFieldNames ? '' : 'visibleUntilMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InteractionsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InteractionsResponse copyWith(void Function(InteractionsResponse) updates) =>
      super.copyWith((message) => updates(message as InteractionsResponse))
          as InteractionsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use InteractionsResponse() / InteractionsResponse.new instead')
  static InteractionsResponse create() => InteractionsResponse._();
  static $pb.GeneratedMessage $_createMessage() => InteractionsResponse._();
  @$core.override
  InteractionsResponse createEmptyInstance() => InteractionsResponse._();
  @$core.pragma('dart2js:noInline')
  static InteractionsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<InteractionsResponse>(
          InteractionsResponse.$_createMessage);
  static InteractionsResponse? _defaultInstance;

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
  $pb.PbList<Interaction> get items => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextCursor => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextCursor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextCursor() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextCursor() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get serverNowMs => $_getI64(3);
  @$pb.TagNumber(4)
  set serverNowMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasServerNowMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearServerNowMs() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get visibleUntilMs => $_getI64(4);
  @$pb.TagNumber(5)
  set visibleUntilMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasVisibleUntilMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearVisibleUntilMs() => $_clearField(5);
}

class Notification extends $pb.GeneratedMessage {
  factory Notification({
    $core.String? notificationId,
    $fixnum.Int64? seq,
    $core.String? postId,
    $fixnum.Int64? actorId,
    $core.String? eventType,
    $fixnum.Int64? createdAtMs,
    $core.String? commentId,
  }) {
    final result = Notification._();
    if (notificationId != null) result.notificationId = notificationId;
    if (seq != null) result.seq = seq;
    if (postId != null) result.postId = postId;
    if (actorId != null) result.actorId = actorId;
    if (eventType != null) result.eventType = eventType;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (commentId != null) result.commentId = commentId;
    return result;
  }

  Notification._();

  factory Notification.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Notification()..mergeFromBuffer(data, registry);
  factory Notification.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Notification()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Notification',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: Notification.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'notificationId')
    ..aInt64(2, _omitFieldNames ? '' : 'seq')
    ..aOS(3, _omitFieldNames ? '' : 'postId')
    ..aInt64(4, _omitFieldNames ? '' : 'actorId')
    ..aOS(5, _omitFieldNames ? '' : 'eventType')
    ..aInt64(6, _omitFieldNames ? '' : 'createdAtMs')
    ..aOS(7, _omitFieldNames ? '' : 'commentId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Notification clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Notification copyWith(void Function(Notification) updates) =>
      super.copyWith((message) => updates(message as Notification))
          as Notification;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Notification() / Notification.new instead')
  static Notification create() => Notification._();
  static $pb.GeneratedMessage $_createMessage() => Notification._();
  @$core.override
  Notification createEmptyInstance() => Notification._();
  @$core.pragma('dart2js:noInline')
  static Notification getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Notification>(
          Notification.$_createMessage);
  static Notification? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get notificationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set notificationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNotificationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNotificationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get seq => $_getI64(1);
  @$pb.TagNumber(2)
  set seq($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSeq() => $_has(1);
  @$pb.TagNumber(2)
  void clearSeq() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get postId => $_getSZ(2);
  @$pb.TagNumber(3)
  set postId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPostId() => $_has(2);
  @$pb.TagNumber(3)
  void clearPostId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get actorId => $_getI64(3);
  @$pb.TagNumber(4)
  set actorId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasActorId() => $_has(3);
  @$pb.TagNumber(4)
  void clearActorId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get eventType => $_getSZ(4);
  @$pb.TagNumber(5)
  set eventType($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEventType() => $_has(4);
  @$pb.TagNumber(5)
  void clearEventType() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get createdAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCreatedAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearCreatedAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get commentId => $_getSZ(6);
  @$pb.TagNumber(7)
  set commentId($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCommentId() => $_has(6);
  @$pb.TagNumber(7)
  void clearCommentId() => $_clearField(7);
}

class ListNotificationsRequest extends $pb.GeneratedMessage {
  factory ListNotificationsRequest({
    $core.String? sessionToken,
    $fixnum.Int64? afterSeq,
    $fixnum.Int64? beforeSeq,
    $core.int? limit,
  }) {
    final result = ListNotificationsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (afterSeq != null) result.afterSeq = afterSeq;
    if (beforeSeq != null) result.beforeSeq = beforeSeq;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListNotificationsRequest._();

  factory ListNotificationsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListNotificationsRequest()..mergeFromBuffer(data, registry);
  factory ListNotificationsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListNotificationsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListNotificationsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ListNotificationsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'afterSeq')
    ..aInt64(3, _omitFieldNames ? '' : 'beforeSeq')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListNotificationsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListNotificationsRequest copyWith(
          void Function(ListNotificationsRequest) updates) =>
      super.copyWith((message) => updates(message as ListNotificationsRequest))
          as ListNotificationsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListNotificationsRequest() / ListNotificationsRequest.new instead')
  static ListNotificationsRequest create() => ListNotificationsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListNotificationsRequest._();
  @$core.override
  ListNotificationsRequest createEmptyInstance() =>
      ListNotificationsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListNotificationsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListNotificationsRequest>(
          ListNotificationsRequest.$_createMessage);
  static ListNotificationsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get afterSeq => $_getI64(1);
  @$pb.TagNumber(2)
  set afterSeq($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterSeq() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterSeq() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get beforeSeq => $_getI64(2);
  @$pb.TagNumber(3)
  set beforeSeq($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBeforeSeq() => $_has(2);
  @$pb.TagNumber(3)
  void clearBeforeSeq() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);
}

class MarkNotificationsReadRequest extends $pb.GeneratedMessage {
  factory MarkNotificationsReadRequest({
    $core.String? sessionToken,
    $fixnum.Int64? throughSeq,
    $core.String? requestId,
  }) {
    final result = MarkNotificationsReadRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (throughSeq != null) result.throughSeq = throughSeq;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  MarkNotificationsReadRequest._();

  factory MarkNotificationsReadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MarkNotificationsReadRequest()..mergeFromBuffer(data, registry);
  factory MarkNotificationsReadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MarkNotificationsReadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MarkNotificationsReadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: MarkNotificationsReadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'throughSeq')
    ..aOS(3, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MarkNotificationsReadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MarkNotificationsReadRequest copyWith(
          void Function(MarkNotificationsReadRequest) updates) =>
      super.copyWith(
              (message) => updates(message as MarkNotificationsReadRequest))
          as MarkNotificationsReadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use MarkNotificationsReadRequest() / MarkNotificationsReadRequest.new instead')
  static MarkNotificationsReadRequest create() =>
      MarkNotificationsReadRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      MarkNotificationsReadRequest._();
  @$core.override
  MarkNotificationsReadRequest createEmptyInstance() =>
      MarkNotificationsReadRequest._();
  @$core.pragma('dart2js:noInline')
  static MarkNotificationsReadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MarkNotificationsReadRequest>(
          MarkNotificationsReadRequest.$_createMessage);
  static MarkNotificationsReadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get throughSeq => $_getI64(1);
  @$pb.TagNumber(2)
  set throughSeq($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasThroughSeq() => $_has(1);
  @$pb.TagNumber(2)
  void clearThroughSeq() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get requestId => $_getSZ(2);
  @$pb.TagNumber(3)
  set requestId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRequestId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRequestId() => $_clearField(3);
}

class NotificationsResponse extends $pb.GeneratedMessage {
  factory NotificationsResponse({
    Status? status,
    $core.Iterable<Notification>? notifications,
    $fixnum.Int64? nextSeq,
    $core.bool? hasMore,
    $fixnum.Int64? readThrough,
    $fixnum.Int64? unreadCount,
    $fixnum.Int64? latestSeq,
  }) {
    final result = NotificationsResponse._();
    if (status != null) result.status = status;
    if (notifications != null) result.notifications.addAll(notifications);
    if (nextSeq != null) result.nextSeq = nextSeq;
    if (hasMore != null) result.hasMore = hasMore;
    if (readThrough != null) result.readThrough = readThrough;
    if (unreadCount != null) result.unreadCount = unreadCount;
    if (latestSeq != null) result.latestSeq = latestSeq;
    return result;
  }

  NotificationsResponse._();

  factory NotificationsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NotificationsResponse()..mergeFromBuffer(data, registry);
  factory NotificationsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NotificationsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NotificationsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: NotificationsResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Notification>(2, _omitFieldNames ? '' : 'notifications',
        subBuilder: Notification.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextSeq')
    ..aOB(4, _omitFieldNames ? '' : 'hasMore')
    ..aInt64(5, _omitFieldNames ? '' : 'readThrough')
    ..aInt64(6, _omitFieldNames ? '' : 'unreadCount')
    ..aInt64(7, _omitFieldNames ? '' : 'latestSeq')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NotificationsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NotificationsResponse copyWith(
          void Function(NotificationsResponse) updates) =>
      super.copyWith((message) => updates(message as NotificationsResponse))
          as NotificationsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use NotificationsResponse() / NotificationsResponse.new instead')
  static NotificationsResponse create() => NotificationsResponse._();
  static $pb.GeneratedMessage $_createMessage() => NotificationsResponse._();
  @$core.override
  NotificationsResponse createEmptyInstance() => NotificationsResponse._();
  @$core.pragma('dart2js:noInline')
  static NotificationsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NotificationsResponse>(
          NotificationsResponse.$_createMessage);
  static NotificationsResponse? _defaultInstance;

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
  $pb.PbList<Notification> get notifications => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextSeq => $_getI64(2);
  @$pb.TagNumber(3)
  set nextSeq($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextSeq() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextSeq() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get hasMore => $_getBF(3);
  @$pb.TagNumber(4)
  set hasMore($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHasMore() => $_has(3);
  @$pb.TagNumber(4)
  void clearHasMore() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get readThrough => $_getI64(4);
  @$pb.TagNumber(5)
  set readThrough($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasReadThrough() => $_has(4);
  @$pb.TagNumber(5)
  void clearReadThrough() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get unreadCount => $_getI64(5);
  @$pb.TagNumber(6)
  set unreadCount($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasUnreadCount() => $_has(5);
  @$pb.TagNumber(6)
  void clearUnreadCount() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get latestSeq => $_getI64(6);
  @$pb.TagNumber(7)
  set latestSeq($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasLatestSeq() => $_has(6);
  @$pb.TagNumber(7)
  void clearLatestSeq() => $_clearField(7);
}

class CheckVisibilityRequest extends $pb.GeneratedMessage {
  factory CheckVisibilityRequest({
    $core.String? sessionToken,
    $core.Iterable<$core.String>? postIds,
    $core.Iterable<$core.String>? notificationIds,
  }) {
    final result = CheckVisibilityRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (postIds != null) result.postIds.addAll(postIds);
    if (notificationIds != null) result.notificationIds.addAll(notificationIds);
    return result;
  }

  CheckVisibilityRequest._();

  factory CheckVisibilityRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckVisibilityRequest()..mergeFromBuffer(data, registry);
  factory CheckVisibilityRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckVisibilityRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CheckVisibilityRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: CheckVisibilityRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..pPS(2, _omitFieldNames ? '' : 'postIds')
    ..pPS(3, _omitFieldNames ? '' : 'notificationIds')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckVisibilityRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckVisibilityRequest copyWith(
          void Function(CheckVisibilityRequest) updates) =>
      super.copyWith((message) => updates(message as CheckVisibilityRequest))
          as CheckVisibilityRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CheckVisibilityRequest() / CheckVisibilityRequest.new instead')
  static CheckVisibilityRequest create() => CheckVisibilityRequest._();
  static $pb.GeneratedMessage $_createMessage() => CheckVisibilityRequest._();
  @$core.override
  CheckVisibilityRequest createEmptyInstance() => CheckVisibilityRequest._();
  @$core.pragma('dart2js:noInline')
  static CheckVisibilityRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CheckVisibilityRequest>(
          CheckVisibilityRequest.$_createMessage);
  static CheckVisibilityRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get postIds => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get notificationIds => $_getList(2);
}

class Visibility extends $pb.GeneratedMessage {
  factory Visibility({
    $core.String? id,
    $core.bool? visible,
    $fixnum.Int64? version,
    $fixnum.Int64? visibleUntilMs,
  }) {
    final result = Visibility._();
    if (id != null) result.id = id;
    if (visible != null) result.visible = visible;
    if (version != null) result.version = version;
    if (visibleUntilMs != null) result.visibleUntilMs = visibleUntilMs;
    return result;
  }

  Visibility._();

  factory Visibility.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Visibility()..mergeFromBuffer(data, registry);
  factory Visibility.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Visibility()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Visibility',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: Visibility.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOB(2, _omitFieldNames ? '' : 'visible')
    ..aInt64(3, _omitFieldNames ? '' : 'version')
    ..aInt64(4, _omitFieldNames ? '' : 'visibleUntilMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Visibility clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Visibility copyWith(void Function(Visibility) updates) =>
      super.copyWith((message) => updates(message as Visibility)) as Visibility;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Visibility() / Visibility.new instead')
  static Visibility create() => Visibility._();
  static $pb.GeneratedMessage $_createMessage() => Visibility._();
  @$core.override
  Visibility createEmptyInstance() => Visibility._();
  @$core.pragma('dart2js:noInline')
  static Visibility getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Visibility>(Visibility.$_createMessage);
  static Visibility? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get visible => $_getBF(1);
  @$pb.TagNumber(2)
  set visible($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVisible() => $_has(1);
  @$pb.TagNumber(2)
  void clearVisible() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get version => $_getI64(2);
  @$pb.TagNumber(3)
  set version($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get visibleUntilMs => $_getI64(3);
  @$pb.TagNumber(4)
  set visibleUntilMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasVisibleUntilMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearVisibleUntilMs() => $_clearField(4);
}

class VisibilityResponse extends $pb.GeneratedMessage {
  factory VisibilityResponse({
    Status? status,
    $core.Iterable<Visibility>? posts,
    $core.Iterable<Visibility>? notifications,
    $fixnum.Int64? serverNowMs,
  }) {
    final result = VisibilityResponse._();
    if (status != null) result.status = status;
    if (posts != null) result.posts.addAll(posts);
    if (notifications != null) result.notifications.addAll(notifications);
    if (serverNowMs != null) result.serverNowMs = serverNowMs;
    return result;
  }

  VisibilityResponse._();

  factory VisibilityResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisibilityResponse()..mergeFromBuffer(data, registry);
  factory VisibilityResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisibilityResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VisibilityResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: VisibilityResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Visibility>(2, _omitFieldNames ? '' : 'posts',
        subBuilder: Visibility.$_createMessage)
    ..pPM<Visibility>(3, _omitFieldNames ? '' : 'notifications',
        subBuilder: Visibility.$_createMessage)
    ..aInt64(4, _omitFieldNames ? '' : 'serverNowMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisibilityResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisibilityResponse copyWith(void Function(VisibilityResponse) updates) =>
      super.copyWith((message) => updates(message as VisibilityResponse))
          as VisibilityResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use VisibilityResponse() / VisibilityResponse.new instead')
  static VisibilityResponse create() => VisibilityResponse._();
  static $pb.GeneratedMessage $_createMessage() => VisibilityResponse._();
  @$core.override
  VisibilityResponse createEmptyInstance() => VisibilityResponse._();
  @$core.pragma('dart2js:noInline')
  static VisibilityResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VisibilityResponse>(
          VisibilityResponse.$_createMessage);
  static VisibilityResponse? _defaultInstance;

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
  $pb.PbList<Visibility> get posts => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<Visibility> get notifications => $_getList(2);

  @$pb.TagNumber(4)
  $fixnum.Int64 get serverNowMs => $_getI64(3);
  @$pb.TagNumber(4)
  set serverNowMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasServerNowMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearServerNowMs() => $_clearField(4);
}

class AuthorizeMediaRequest extends $pb.GeneratedMessage {
  factory AuthorizeMediaRequest({
    $fixnum.Int64? viewerId,
    $core.String? postId,
    $core.String? resourceId,
  }) {
    final result = AuthorizeMediaRequest._();
    if (viewerId != null) result.viewerId = viewerId;
    if (postId != null) result.postId = postId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: AuthorizeMediaRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'viewerId')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..aOS(3, _omitFieldNames ? '' : 'resourceId')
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
  $fixnum.Int64 get viewerId => $_getI64(0);
  @$pb.TagNumber(1)
  set viewerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasViewerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearViewerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get postId => $_getSZ(1);
  @$pb.TagNumber(2)
  set postId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPostId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPostId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get resourceId => $_getSZ(2);
  @$pb.TagNumber(3)
  set resourceId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasResourceId() => $_has(2);
  @$pb.TagNumber(3)
  void clearResourceId() => $_clearField(3);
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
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

class NotificationHint extends $pb.GeneratedMessage {
  factory NotificationHint({
    $core.String? notificationId,
  }) {
    final result = NotificationHint._();
    if (notificationId != null) result.notificationId = notificationId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: NotificationHint.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'notificationId')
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
  $core.String get notificationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set notificationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNotificationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNotificationId() => $_clearField(1);
}

class timelineApi {
  final $pb.RpcClient _client;

  timelineApi(this._client);

  $async.Future<SettingsResponse> getSettings(
          $pb.ClientContext? ctx, SettingsRequest request) =>
      _client.invoke<SettingsResponse>(
          ctx, 'timeline', 'GetSettings', request, SettingsResponse());
  $async.Future<SettingsResponse> setSettings(
          $pb.ClientContext? ctx, SetSettingsRequest request) =>
      _client.invoke<SettingsResponse>(
          ctx, 'timeline', 'SetSettings', request, SettingsResponse());
  $async.Future<PermissionResponse> getPeerPermission(
          $pb.ClientContext? ctx, PeerPermissionRequest request) =>
      _client.invoke<PermissionResponse>(
          ctx, 'timeline', 'GetPeerPermission', request, PermissionResponse());
  $async.Future<PermissionResponse> setPeerPermission(
          $pb.ClientContext? ctx, SetPeerPermissionRequest request) =>
      _client.invoke<PermissionResponse>(
          ctx, 'timeline', 'SetPeerPermission', request, PermissionResponse());
  $async.Future<PostResponse> publishPost(
          $pb.ClientContext? ctx, PublishPostRequest request) =>
      _client.invoke<PostResponse>(
          ctx, 'timeline', 'PublishPost', request, PostResponse());
  $async.Future<PostResponse> revokePost(
          $pb.ClientContext? ctx, RevokePostRequest request) =>
      _client.invoke<PostResponse>(
          ctx, 'timeline', 'RevokePost', request, PostResponse());
  $async.Future<PostResponse> getPost(
          $pb.ClientContext? ctx, GetPostRequest request) =>
      _client.invoke<PostResponse>(
          ctx, 'timeline', 'GetPost', request, PostResponse());
  $async.Future<FeedResponse> listFeed(
          $pb.ClientContext? ctx, ListFeedRequest request) =>
      _client.invoke<FeedResponse>(
          ctx, 'timeline', 'ListFeed', request, FeedResponse());
  $async.Future<FeedResponse> listUserPosts(
          $pb.ClientContext? ctx, ListUserPostsRequest request) =>
      _client.invoke<FeedResponse>(
          ctx, 'timeline', 'ListUserPosts', request, FeedResponse());
  $async.Future<InteractionsResponse> listLikes(
          $pb.ClientContext? ctx, ListInteractionsRequest request) =>
      _client.invoke<InteractionsResponse>(
          ctx, 'timeline', 'ListLikes', request, InteractionsResponse());
  $async.Future<InteractionsResponse> listComments(
          $pb.ClientContext? ctx, ListInteractionsRequest request) =>
      _client.invoke<InteractionsResponse>(
          ctx, 'timeline', 'ListComments', request, InteractionsResponse());
  $async.Future<InteractionResponse> setLike(
          $pb.ClientContext? ctx, SetLikeRequest request) =>
      _client.invoke<InteractionResponse>(
          ctx, 'timeline', 'SetLike', request, InteractionResponse());
  $async.Future<InteractionResponse> addComment(
          $pb.ClientContext? ctx, AddCommentRequest request) =>
      _client.invoke<InteractionResponse>(
          ctx, 'timeline', 'AddComment', request, InteractionResponse());
  $async.Future<NotificationsResponse> listNotifications(
          $pb.ClientContext? ctx, ListNotificationsRequest request) =>
      _client.invoke<NotificationsResponse>(ctx, 'timeline',
          'ListNotifications', request, NotificationsResponse());
  $async.Future<NotificationsResponse> markNotificationsRead(
          $pb.ClientContext? ctx, MarkNotificationsReadRequest request) =>
      _client.invoke<NotificationsResponse>(ctx, 'timeline',
          'MarkNotificationsRead', request, NotificationsResponse());
  $async.Future<VisibilityResponse> checkVisibility(
          $pb.ClientContext? ctx, CheckVisibilityRequest request) =>
      _client.invoke<VisibilityResponse>(
          ctx, 'timeline', 'CheckVisibility', request, VisibilityResponse());
  $async.Future<AuthorizeMediaResponse> authorizeMedia(
          $pb.ClientContext? ctx, AuthorizeMediaRequest request) =>
      _client.invoke<AuthorizeMediaResponse>(
          ctx, 'timeline', 'AuthorizeMedia', request, AuthorizeMediaResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
