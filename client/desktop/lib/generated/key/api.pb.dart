// This is a generated file - do not edit.
//
// Generated from key/api.proto.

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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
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

class Bundle extends $pb.GeneratedMessage {
  factory Bundle({
    $fixnum.Int64? userId,
    $core.String? deviceId,
    $fixnum.Int64? version,
    $core.List<$core.int>? identityPublicKey,
    $core.List<$core.int>? agreementPublicKey,
    $core.List<$core.int>? signature,
    $core.List<$core.int>? fingerprint,
    $core.bool? revoked,
    $core.bool? online,
  }) {
    final result = Bundle._();
    if (userId != null) result.userId = userId;
    if (deviceId != null) result.deviceId = deviceId;
    if (version != null) result.version = version;
    if (identityPublicKey != null) result.identityPublicKey = identityPublicKey;
    if (agreementPublicKey != null)
      result.agreementPublicKey = agreementPublicKey;
    if (signature != null) result.signature = signature;
    if (fingerprint != null) result.fingerprint = fingerprint;
    if (revoked != null) result.revoked = revoked;
    if (online != null) result.online = online;
    return result;
  }

  Bundle._();

  factory Bundle.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Bundle()..mergeFromBuffer(data, registry);
  factory Bundle.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Bundle()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Bundle',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: Bundle.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOS(2, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(3, _omitFieldNames ? '' : 'version')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'identityPublicKey', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'agreementPublicKey', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'signature', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'fingerprint', $pb.PbFieldType.OY)
    ..aOB(8, _omitFieldNames ? '' : 'revoked')
    ..aOB(9, _omitFieldNames ? '' : 'online')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Bundle clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Bundle copyWith(void Function(Bundle) updates) =>
      super.copyWith((message) => updates(message as Bundle)) as Bundle;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Bundle() / Bundle.new instead')
  static Bundle create() => Bundle._();
  static $pb.GeneratedMessage $_createMessage() => Bundle._();
  @$core.override
  Bundle createEmptyInstance() => Bundle._();
  @$core.pragma('dart2js:noInline')
  static Bundle getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Bundle>(Bundle.$_createMessage);
  static Bundle? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get deviceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set deviceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDeviceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearDeviceId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get version => $_getI64(2);
  @$pb.TagNumber(3)
  set version($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get identityPublicKey => $_getN(3);
  @$pb.TagNumber(4)
  set identityPublicKey($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIdentityPublicKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearIdentityPublicKey() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get agreementPublicKey => $_getN(4);
  @$pb.TagNumber(5)
  set agreementPublicKey($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAgreementPublicKey() => $_has(4);
  @$pb.TagNumber(5)
  void clearAgreementPublicKey() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get signature => $_getN(5);
  @$pb.TagNumber(6)
  set signature($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSignature() => $_has(5);
  @$pb.TagNumber(6)
  void clearSignature() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get fingerprint => $_getN(6);
  @$pb.TagNumber(7)
  set fingerprint($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasFingerprint() => $_has(6);
  @$pb.TagNumber(7)
  void clearFingerprint() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get revoked => $_getBF(7);
  @$pb.TagNumber(8)
  set revoked($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRevoked() => $_has(7);
  @$pb.TagNumber(8)
  void clearRevoked() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get online => $_getBF(8);
  @$pb.TagNumber(9)
  set online($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasOnline() => $_has(8);
  @$pb.TagNumber(9)
  void clearOnline() => $_clearField(9);
}

class PublishRequest extends $pb.GeneratedMessage {
  factory PublishRequest({
    $core.String? sessionToken,
    $fixnum.Int64? expectedVersion,
    $core.List<$core.int>? identityPublicKey,
    $core.List<$core.int>? agreementPublicKey,
    $core.List<$core.int>? signature,
  }) {
    final result = PublishRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (identityPublicKey != null) result.identityPublicKey = identityPublicKey;
    if (agreementPublicKey != null)
      result.agreementPublicKey = agreementPublicKey;
    if (signature != null) result.signature = signature;
    return result;
  }

  PublishRequest._();

  factory PublishRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishRequest()..mergeFromBuffer(data, registry);
  factory PublishRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PublishRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PublishRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: PublishRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'expectedVersion')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'identityPublicKey', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'agreementPublicKey', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'signature', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PublishRequest copyWith(void Function(PublishRequest) updates) =>
      super.copyWith((message) => updates(message as PublishRequest))
          as PublishRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PublishRequest() / PublishRequest.new instead')
  static PublishRequest create() => PublishRequest._();
  static $pb.GeneratedMessage $_createMessage() => PublishRequest._();
  @$core.override
  PublishRequest createEmptyInstance() => PublishRequest._();
  @$core.pragma('dart2js:noInline')
  static PublishRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PublishRequest>(
          PublishRequest.$_createMessage);
  static PublishRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get expectedVersion => $_getI64(1);
  @$pb.TagNumber(2)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpectedVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpectedVersion() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get identityPublicKey => $_getN(2);
  @$pb.TagNumber(3)
  set identityPublicKey($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIdentityPublicKey() => $_has(2);
  @$pb.TagNumber(3)
  void clearIdentityPublicKey() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get agreementPublicKey => $_getN(3);
  @$pb.TagNumber(4)
  set agreementPublicKey($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAgreementPublicKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearAgreementPublicKey() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get signature => $_getN(4);
  @$pb.TagNumber(5)
  set signature($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSignature() => $_has(4);
  @$pb.TagNumber(5)
  void clearSignature() => $_clearField(5);
}

class RevokeRequest extends $pb.GeneratedMessage {
  factory RevokeRequest({
    $core.String? sessionToken,
    $fixnum.Int64? expectedVersion,
  }) {
    final result = RevokeRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    return result;
  }

  RevokeRequest._();

  factory RevokeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RevokeRequest()..mergeFromBuffer(data, registry);
  factory RevokeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RevokeRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RevokeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: RevokeRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'expectedVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RevokeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RevokeRequest copyWith(void Function(RevokeRequest) updates) =>
      super.copyWith((message) => updates(message as RevokeRequest))
          as RevokeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RevokeRequest() / RevokeRequest.new instead')
  static RevokeRequest create() => RevokeRequest._();
  static $pb.GeneratedMessage $_createMessage() => RevokeRequest._();
  @$core.override
  RevokeRequest createEmptyInstance() => RevokeRequest._();
  @$core.pragma('dart2js:noInline')
  static RevokeRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RevokeRequest>(
          RevokeRequest.$_createMessage);
  static RevokeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get expectedVersion => $_getI64(1);
  @$pb.TagNumber(2)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpectedVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpectedVersion() => $_clearField(2);
}

class ListRequest extends $pb.GeneratedMessage {
  factory ListRequest({
    $core.String? sessionToken,
    $fixnum.Int64? userId,
    $core.String? afterDeviceId,
    $core.int? limit,
  }) {
    final result = ListRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (userId != null) result.userId = userId;
    if (afterDeviceId != null) result.afterDeviceId = afterDeviceId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: ListRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'afterDeviceId')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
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
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get afterDeviceId => $_getSZ(2);
  @$pb.TagNumber(3)
  set afterDeviceId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAfterDeviceId() => $_has(2);
  @$pb.TagNumber(3)
  void clearAfterDeviceId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);
}

class BundleResponse extends $pb.GeneratedMessage {
  factory BundleResponse({
    Status? status,
    Bundle? bundle,
  }) {
    final result = BundleResponse._();
    if (status != null) result.status = status;
    if (bundle != null) result.bundle = bundle;
    return result;
  }

  BundleResponse._();

  factory BundleResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BundleResponse()..mergeFromBuffer(data, registry);
  factory BundleResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BundleResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BundleResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: BundleResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aOM<Bundle>(2, _omitFieldNames ? '' : 'bundle',
        subBuilder: Bundle.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BundleResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BundleResponse copyWith(void Function(BundleResponse) updates) =>
      super.copyWith((message) => updates(message as BundleResponse))
          as BundleResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BundleResponse() / BundleResponse.new instead')
  static BundleResponse create() => BundleResponse._();
  static $pb.GeneratedMessage $_createMessage() => BundleResponse._();
  @$core.override
  BundleResponse createEmptyInstance() => BundleResponse._();
  @$core.pragma('dart2js:noInline')
  static BundleResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BundleResponse>(
          BundleResponse.$_createMessage);
  static BundleResponse? _defaultInstance;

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
  Bundle get bundle => $_getN(1);
  @$pb.TagNumber(2)
  set bundle(Bundle value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasBundle() => $_has(1);
  @$pb.TagNumber(2)
  void clearBundle() => $_clearField(2);
  @$pb.TagNumber(2)
  Bundle ensureBundle() => $_ensure(1);
}

class ListResponse extends $pb.GeneratedMessage {
  factory ListResponse({
    Status? status,
    $core.Iterable<Bundle>? bundles,
    $core.String? nextDeviceId,
  }) {
    final result = ListResponse._();
    if (status != null) result.status = status;
    if (bundles != null) result.bundles.addAll(bundles);
    if (nextDeviceId != null) result.nextDeviceId = nextDeviceId;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: ListResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Bundle>(2, _omitFieldNames ? '' : 'bundles',
        subBuilder: Bundle.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextDeviceId')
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
  $pb.PbList<Bundle> get bundles => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextDeviceId => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextDeviceId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextDeviceId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextDeviceId() => $_clearField(3);
}

class Recipient extends $pb.GeneratedMessage {
  factory Recipient({
    $core.String? deviceId,
    $fixnum.Int64? bundleVersion,
  }) {
    final result = Recipient._();
    if (deviceId != null) result.deviceId = deviceId;
    if (bundleVersion != null) result.bundleVersion = bundleVersion;
    return result;
  }

  Recipient._();

  factory Recipient.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Recipient()..mergeFromBuffer(data, registry);
  factory Recipient.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Recipient()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Recipient',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: Recipient.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(2, _omitFieldNames ? '' : 'bundleVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Recipient clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Recipient copyWith(void Function(Recipient) updates) =>
      super.copyWith((message) => updates(message as Recipient)) as Recipient;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Recipient() / Recipient.new instead')
  static Recipient create() => Recipient._();
  static $pb.GeneratedMessage $_createMessage() => Recipient._();
  @$core.override
  Recipient createEmptyInstance() => Recipient._();
  @$core.pragma('dart2js:noInline')
  static Recipient getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Recipient>(Recipient.$_createMessage);
  static Recipient? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get deviceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set deviceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get bundleVersion => $_getI64(1);
  @$pb.TagNumber(2)
  set bundleVersion($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBundleVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearBundleVersion() => $_clearField(2);
}

class CheckRecipientsRequest extends $pb.GeneratedMessage {
  factory CheckRecipientsRequest({
    $fixnum.Int64? senderId,
    $fixnum.Int64? peerId,
    $core.Iterable<Recipient>? recipients,
  }) {
    final result = CheckRecipientsRequest._();
    if (senderId != null) result.senderId = senderId;
    if (peerId != null) result.peerId = peerId;
    if (recipients != null) result.recipients.addAll(recipients);
    return result;
  }

  CheckRecipientsRequest._();

  factory CheckRecipientsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckRecipientsRequest()..mergeFromBuffer(data, registry);
  factory CheckRecipientsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckRecipientsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CheckRecipientsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: CheckRecipientsRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'senderId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..pPM<Recipient>(3, _omitFieldNames ? '' : 'recipients',
        subBuilder: Recipient.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckRecipientsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckRecipientsRequest copyWith(
          void Function(CheckRecipientsRequest) updates) =>
      super.copyWith((message) => updates(message as CheckRecipientsRequest))
          as CheckRecipientsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CheckRecipientsRequest() / CheckRecipientsRequest.new instead')
  static CheckRecipientsRequest create() => CheckRecipientsRequest._();
  static $pb.GeneratedMessage $_createMessage() => CheckRecipientsRequest._();
  @$core.override
  CheckRecipientsRequest createEmptyInstance() => CheckRecipientsRequest._();
  @$core.pragma('dart2js:noInline')
  static CheckRecipientsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CheckRecipientsRequest>(
          CheckRecipientsRequest.$_createMessage);
  static CheckRecipientsRequest? _defaultInstance;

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
  $pb.PbList<Recipient> get recipients => $_getList(2);
}

class CheckRecipientsResponse extends $pb.GeneratedMessage {
  factory CheckRecipientsResponse({
    Status? status,
  }) {
    final result = CheckRecipientsResponse._();
    if (status != null) result.status = status;
    return result;
  }

  CheckRecipientsResponse._();

  factory CheckRecipientsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckRecipientsResponse()..mergeFromBuffer(data, registry);
  factory CheckRecipientsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckRecipientsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CheckRecipientsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: CheckRecipientsResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckRecipientsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckRecipientsResponse copyWith(
          void Function(CheckRecipientsResponse) updates) =>
      super.copyWith((message) => updates(message as CheckRecipientsResponse))
          as CheckRecipientsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CheckRecipientsResponse() / CheckRecipientsResponse.new instead')
  static CheckRecipientsResponse create() => CheckRecipientsResponse._();
  static $pb.GeneratedMessage $_createMessage() => CheckRecipientsResponse._();
  @$core.override
  CheckRecipientsResponse createEmptyInstance() => CheckRecipientsResponse._();
  @$core.pragma('dart2js:noInline')
  static CheckRecipientsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CheckRecipientsResponse>(
          CheckRecipientsResponse.$_createMessage);
  static CheckRecipientsResponse? _defaultInstance;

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
}

class keyApi {
  final $pb.RpcClient _client;

  keyApi(this._client);

  $async.Future<BundleResponse> publish(
          $pb.ClientContext? ctx, PublishRequest request) =>
      _client.invoke<BundleResponse>(
          ctx, 'key', 'Publish', request, BundleResponse());
  $async.Future<BundleResponse> revoke(
          $pb.ClientContext? ctx, RevokeRequest request) =>
      _client.invoke<BundleResponse>(
          ctx, 'key', 'Revoke', request, BundleResponse());
  $async.Future<ListResponse> list(
          $pb.ClientContext? ctx, ListRequest request) =>
      _client.invoke<ListResponse>(ctx, 'key', 'List', request, ListResponse());
  $async.Future<CheckRecipientsResponse> checkRecipients(
          $pb.ClientContext? ctx, CheckRecipientsRequest request) =>
      _client.invoke<CheckRecipientsResponse>(
          ctx, 'key', 'CheckRecipients', request, CheckRecipientsResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
