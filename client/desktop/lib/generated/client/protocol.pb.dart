// This is a generated file - do not edit.
//
// Generated from client/protocol.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;
import 'package:protobuf/well_known_types/google/protobuf/any.pb.dart' as $0;

import '../key/api.pb.dart' as $1;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// InvokeRequest carries a typed public gateway or local operation request.
class InvokeRequest extends $pb.GeneratedMessage {
  factory InvokeRequest({
    $core.String? route,
    $0.Any? request,
  }) {
    final result = InvokeRequest._();
    if (route != null) result.route = route;
    if (request != null) result.request = request;
    return result;
  }

  InvokeRequest._();

  factory InvokeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvokeRequest()..mergeFromBuffer(data, registry);
  factory InvokeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvokeRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvokeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: InvokeRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'route')
    ..aOM<$0.Any>(2, _omitFieldNames ? '' : 'request',
        subBuilder: $0.Any.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvokeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvokeRequest copyWith(void Function(InvokeRequest) updates) =>
      super.copyWith((message) => updates(message as InvokeRequest))
          as InvokeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InvokeRequest() / InvokeRequest.new instead')
  static InvokeRequest create() => InvokeRequest._();
  static $pb.GeneratedMessage $_createMessage() => InvokeRequest._();
  @$core.override
  InvokeRequest createEmptyInstance() => InvokeRequest._();
  @$core.pragma('dart2js:noInline')
  static InvokeRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InvokeRequest>(
          InvokeRequest.$_createMessage);
  static InvokeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get route => $_getSZ(0);
  @$pb.TagNumber(1)
  set route($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRoute() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoute() => $_clearField(1);

  @$pb.TagNumber(2)
  $0.Any get request => $_getN(1);
  @$pb.TagNumber(2)
  set request($0.Any value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasRequest() => $_has(1);
  @$pb.TagNumber(2)
  void clearRequest() => $_clearField(2);
  @$pb.TagNumber(2)
  $0.Any ensureRequest() => $_ensure(1);
}

enum InvokeResponse_Result { response, error, notSet }

class InvokeResponse extends $pb.GeneratedMessage {
  factory InvokeResponse({
    $0.Any? response,
    ServiceError? error,
  }) {
    final result = InvokeResponse._();
    if (response != null) result.response = response;
    if (error != null) result.error = error;
    return result;
  }

  InvokeResponse._();

  factory InvokeResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvokeResponse()..mergeFromBuffer(data, registry);
  factory InvokeResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvokeResponse()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, InvokeResponse_Result>
      _InvokeResponse_ResultByTag = {
    1: InvokeResponse_Result.response,
    2: InvokeResponse_Result.error,
    0: InvokeResponse_Result.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvokeResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: InvokeResponse.$_createMessage)
    ..oo(0, [1, 2])
    ..aOM<$0.Any>(1, _omitFieldNames ? '' : 'response',
        subBuilder: $0.Any.$_createMessage)
    ..aOM<ServiceError>(2, _omitFieldNames ? '' : 'error',
        subBuilder: ServiceError.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvokeResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvokeResponse copyWith(void Function(InvokeResponse) updates) =>
      super.copyWith((message) => updates(message as InvokeResponse))
          as InvokeResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InvokeResponse() / InvokeResponse.new instead')
  static InvokeResponse create() => InvokeResponse._();
  static $pb.GeneratedMessage $_createMessage() => InvokeResponse._();
  @$core.override
  InvokeResponse createEmptyInstance() => InvokeResponse._();
  @$core.pragma('dart2js:noInline')
  static InvokeResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InvokeResponse>(
          InvokeResponse.$_createMessage);
  static InvokeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  InvokeResponse_Result whichResult() =>
      _InvokeResponse_ResultByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  void clearResult() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $0.Any get response => $_getN(0);
  @$pb.TagNumber(1)
  set response($0.Any value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasResponse() => $_has(0);
  @$pb.TagNumber(1)
  void clearResponse() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Any ensureResponse() => $_ensure(0);

  @$pb.TagNumber(2)
  ServiceError get error => $_getN(1);
  @$pb.TagNumber(2)
  set error(ServiceError value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasError() => $_has(1);
  @$pb.TagNumber(2)
  void clearError() => $_clearField(2);
  @$pb.TagNumber(2)
  ServiceError ensureError() => $_ensure(1);
}

/// Errors from a service preserve its protobuf enum value and namespace.
/// Transport and local failures use source "gateway" and "client", respectively.
class ServiceError extends $pb.GeneratedMessage {
  factory ServiceError({
    $core.String? source,
    $core.int? code,
    $core.String? message,
    $core.int? httpStatus,
    $core.String? requestId,
    $core.String? retryAfter,
  }) {
    final result = ServiceError._();
    if (source != null) result.source = source;
    if (code != null) result.code = code;
    if (message != null) result.message = message;
    if (httpStatus != null) result.httpStatus = httpStatus;
    if (requestId != null) result.requestId = requestId;
    if (retryAfter != null) result.retryAfter = retryAfter;
    return result;
  }

  ServiceError._();

  factory ServiceError.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ServiceError()..mergeFromBuffer(data, registry);
  factory ServiceError.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ServiceError()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServiceError',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: ServiceError.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'source')
    ..aI(2, _omitFieldNames ? '' : 'code')
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..aI(4, _omitFieldNames ? '' : 'httpStatus')
    ..aOS(5, _omitFieldNames ? '' : 'requestId')
    ..aOS(6, _omitFieldNames ? '' : 'retryAfter')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceError clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceError copyWith(void Function(ServiceError) updates) =>
      super.copyWith((message) => updates(message as ServiceError))
          as ServiceError;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ServiceError() / ServiceError.new instead')
  static ServiceError create() => ServiceError._();
  static $pb.GeneratedMessage $_createMessage() => ServiceError._();
  @$core.override
  ServiceError createEmptyInstance() => ServiceError._();
  @$core.pragma('dart2js:noInline')
  static ServiceError getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServiceError>(
          ServiceError.$_createMessage);
  static ServiceError? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get source => $_getSZ(0);
  @$pb.TagNumber(1)
  set source($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSource() => $_has(0);
  @$pb.TagNumber(1)
  void clearSource() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get code => $_getIZ(1);
  @$pb.TagNumber(2)
  set code($core.int value) => $_setSignedInt32(1, value);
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

  @$pb.TagNumber(4)
  $core.int get httpStatus => $_getIZ(3);
  @$pb.TagNumber(4)
  set httpStatus($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHttpStatus() => $_has(3);
  @$pb.TagNumber(4)
  void clearHttpStatus() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get requestId => $_getSZ(4);
  @$pb.TagNumber(5)
  set requestId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRequestId() => $_has(4);
  @$pb.TagNumber(5)
  void clearRequestId() => $_clearField(5);

  /// Value of the HTTP Retry-After header, when present.
  @$pb.TagNumber(6)
  $core.String get retryAfter => $_getSZ(5);
  @$pb.TagNumber(6)
  set retryAfter($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRetryAfter() => $_has(5);
  @$pb.TagNumber(6)
  void clearRetryAfter() => $_clearField(6);
}

/// Persist this material in private device storage. Never transmit it to a service.
class DeviceKeys extends $pb.GeneratedMessage {
  factory DeviceKeys({
    $core.List<$core.int>? identitySeed,
    $core.List<$core.int>? agreementPrivateKey,
  }) {
    final result = DeviceKeys._();
    if (identitySeed != null) result.identitySeed = identitySeed;
    if (agreementPrivateKey != null)
      result.agreementPrivateKey = agreementPrivateKey;
    return result;
  }

  DeviceKeys._();

  factory DeviceKeys.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceKeys()..mergeFromBuffer(data, registry);
  factory DeviceKeys.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeviceKeys()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeviceKeys',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DeviceKeys.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'identitySeed', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'agreementPrivateKey', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceKeys clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeviceKeys copyWith(void Function(DeviceKeys) updates) =>
      super.copyWith((message) => updates(message as DeviceKeys)) as DeviceKeys;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeviceKeys() / DeviceKeys.new instead')
  static DeviceKeys create() => DeviceKeys._();
  static $pb.GeneratedMessage $_createMessage() => DeviceKeys._();
  @$core.override
  DeviceKeys createEmptyInstance() => DeviceKeys._();
  @$core.pragma('dart2js:noInline')
  static DeviceKeys getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeviceKeys>(DeviceKeys.$_createMessage);
  static DeviceKeys? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get identitySeed => $_getN(0);
  @$pb.TagNumber(1)
  set identitySeed($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIdentitySeed() => $_has(0);
  @$pb.TagNumber(1)
  void clearIdentitySeed() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get agreementPrivateKey => $_getN(1);
  @$pb.TagNumber(2)
  set agreementPrivateKey($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAgreementPrivateKey() => $_has(1);
  @$pb.TagNumber(2)
  void clearAgreementPrivateKey() => $_clearField(2);
}

class GenerateDeviceKeysRequest extends $pb.GeneratedMessage {
  factory GenerateDeviceKeysRequest() => GenerateDeviceKeysRequest._();

  GenerateDeviceKeysRequest._();

  factory GenerateDeviceKeysRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GenerateDeviceKeysRequest()..mergeFromBuffer(data, registry);
  factory GenerateDeviceKeysRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GenerateDeviceKeysRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GenerateDeviceKeysRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: GenerateDeviceKeysRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateDeviceKeysRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateDeviceKeysRequest copyWith(
          void Function(GenerateDeviceKeysRequest) updates) =>
      super.copyWith((message) => updates(message as GenerateDeviceKeysRequest))
          as GenerateDeviceKeysRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GenerateDeviceKeysRequest() / GenerateDeviceKeysRequest.new instead')
  static GenerateDeviceKeysRequest create() => GenerateDeviceKeysRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GenerateDeviceKeysRequest._();
  @$core.override
  GenerateDeviceKeysRequest createEmptyInstance() =>
      GenerateDeviceKeysRequest._();
  @$core.pragma('dart2js:noInline')
  static GenerateDeviceKeysRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GenerateDeviceKeysRequest>(
          GenerateDeviceKeysRequest.$_createMessage);
  static GenerateDeviceKeysRequest? _defaultInstance;
}

class BuildPublishRequest extends $pb.GeneratedMessage {
  factory BuildPublishRequest({
    DeviceKeys? keys,
    $fixnum.Int64? userId,
    $core.String? deviceId,
    $fixnum.Int64? expectedVersion,
    $core.String? sessionToken,
  }) {
    final result = BuildPublishRequest._();
    if (keys != null) result.keys = keys;
    if (userId != null) result.userId = userId;
    if (deviceId != null) result.deviceId = deviceId;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  BuildPublishRequest._();

  factory BuildPublishRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BuildPublishRequest()..mergeFromBuffer(data, registry);
  factory BuildPublishRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BuildPublishRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BuildPublishRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: BuildPublishRequest.$_createMessage)
    ..aOM<DeviceKeys>(1, _omitFieldNames ? '' : 'keys',
        subBuilder: DeviceKeys.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(4, _omitFieldNames ? '' : 'expectedVersion')
    ..aOS(5, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BuildPublishRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BuildPublishRequest copyWith(void Function(BuildPublishRequest) updates) =>
      super.copyWith((message) => updates(message as BuildPublishRequest))
          as BuildPublishRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use BuildPublishRequest() / BuildPublishRequest.new instead')
  static BuildPublishRequest create() => BuildPublishRequest._();
  static $pb.GeneratedMessage $_createMessage() => BuildPublishRequest._();
  @$core.override
  BuildPublishRequest createEmptyInstance() => BuildPublishRequest._();
  @$core.pragma('dart2js:noInline')
  static BuildPublishRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BuildPublishRequest>(
          BuildPublishRequest.$_createMessage);
  static BuildPublishRequest? _defaultInstance;

  @$pb.TagNumber(1)
  DeviceKeys get keys => $_getN(0);
  @$pb.TagNumber(1)
  set keys(DeviceKeys value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKeys() => $_has(0);
  @$pb.TagNumber(1)
  void clearKeys() => $_clearField(1);
  @$pb.TagNumber(1)
  DeviceKeys ensureKeys() => $_ensure(0);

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

  @$pb.TagNumber(4)
  $fixnum.Int64 get expectedVersion => $_getI64(3);
  @$pb.TagNumber(4)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasExpectedVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearExpectedVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get sessionToken => $_getSZ(4);
  @$pb.TagNumber(5)
  set sessionToken($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSessionToken() => $_has(4);
  @$pb.TagNumber(5)
  void clearSessionToken() => $_clearField(5);
}

class VerifyBundleRequest extends $pb.GeneratedMessage {
  factory VerifyBundleRequest({
    $1.Bundle? bundle,
    $fixnum.Int64? userId,
    $core.String? deviceId,
    $core.List<$core.int>? pinnedFingerprint,
  }) {
    final result = VerifyBundleRequest._();
    if (bundle != null) result.bundle = bundle;
    if (userId != null) result.userId = userId;
    if (deviceId != null) result.deviceId = deviceId;
    if (pinnedFingerprint != null) result.pinnedFingerprint = pinnedFingerprint;
    return result;
  }

  VerifyBundleRequest._();

  factory VerifyBundleRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VerifyBundleRequest()..mergeFromBuffer(data, registry);
  factory VerifyBundleRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VerifyBundleRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VerifyBundleRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: VerifyBundleRequest.$_createMessage)
    ..aOM<$1.Bundle>(1, _omitFieldNames ? '' : 'bundle',
        subBuilder: $1.Bundle.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'deviceId')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'pinnedFingerprint', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VerifyBundleRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VerifyBundleRequest copyWith(void Function(VerifyBundleRequest) updates) =>
      super.copyWith((message) => updates(message as VerifyBundleRequest))
          as VerifyBundleRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use VerifyBundleRequest() / VerifyBundleRequest.new instead')
  static VerifyBundleRequest create() => VerifyBundleRequest._();
  static $pb.GeneratedMessage $_createMessage() => VerifyBundleRequest._();
  @$core.override
  VerifyBundleRequest createEmptyInstance() => VerifyBundleRequest._();
  @$core.pragma('dart2js:noInline')
  static VerifyBundleRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VerifyBundleRequest>(
          VerifyBundleRequest.$_createMessage);
  static VerifyBundleRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Bundle get bundle => $_getN(0);
  @$pb.TagNumber(1)
  set bundle($1.Bundle value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasBundle() => $_has(0);
  @$pb.TagNumber(1)
  void clearBundle() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Bundle ensureBundle() => $_ensure(0);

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

  @$pb.TagNumber(4)
  $core.List<$core.int> get pinnedFingerprint => $_getN(3);
  @$pb.TagNumber(4)
  set pinnedFingerprint($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPinnedFingerprint() => $_has(3);
  @$pb.TagNumber(4)
  void clearPinnedFingerprint() => $_clearField(4);
}

class VerifyBundleResponse extends $pb.GeneratedMessage {
  factory VerifyBundleResponse() => VerifyBundleResponse._();

  VerifyBundleResponse._();

  factory VerifyBundleResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VerifyBundleResponse()..mergeFromBuffer(data, registry);
  factory VerifyBundleResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VerifyBundleResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VerifyBundleResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: VerifyBundleResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VerifyBundleResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VerifyBundleResponse copyWith(void Function(VerifyBundleResponse) updates) =>
      super.copyWith((message) => updates(message as VerifyBundleResponse))
          as VerifyBundleResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use VerifyBundleResponse() / VerifyBundleResponse.new instead')
  static VerifyBundleResponse create() => VerifyBundleResponse._();
  static $pb.GeneratedMessage $_createMessage() => VerifyBundleResponse._();
  @$core.override
  VerifyBundleResponse createEmptyInstance() => VerifyBundleResponse._();
  @$core.pragma('dart2js:noInline')
  static VerifyBundleResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VerifyBundleResponse>(
          VerifyBundleResponse.$_createMessage);
  static VerifyBundleResponse? _defaultInstance;
}

class ExchangeRequest extends $pb.GeneratedMessage {
  factory ExchangeRequest({
    DeviceKeys? keys,
    VerifyBundleRequest? peer,
    $fixnum.Int64? userId,
    $core.String? deviceId,
  }) {
    final result = ExchangeRequest._();
    if (keys != null) result.keys = keys;
    if (peer != null) result.peer = peer;
    if (userId != null) result.userId = userId;
    if (deviceId != null) result.deviceId = deviceId;
    return result;
  }

  ExchangeRequest._();

  factory ExchangeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExchangeRequest()..mergeFromBuffer(data, registry);
  factory ExchangeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExchangeRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExchangeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: ExchangeRequest.$_createMessage)
    ..aOM<DeviceKeys>(1, _omitFieldNames ? '' : 'keys',
        subBuilder: DeviceKeys.$_createMessage)
    ..aOM<VerifyBundleRequest>(2, _omitFieldNames ? '' : 'peer',
        subBuilder: VerifyBundleRequest.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'userId')
    ..aOS(4, _omitFieldNames ? '' : 'deviceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExchangeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExchangeRequest copyWith(void Function(ExchangeRequest) updates) =>
      super.copyWith((message) => updates(message as ExchangeRequest))
          as ExchangeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExchangeRequest() / ExchangeRequest.new instead')
  static ExchangeRequest create() => ExchangeRequest._();
  static $pb.GeneratedMessage $_createMessage() => ExchangeRequest._();
  @$core.override
  ExchangeRequest createEmptyInstance() => ExchangeRequest._();
  @$core.pragma('dart2js:noInline')
  static ExchangeRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExchangeRequest>(
          ExchangeRequest.$_createMessage);
  static ExchangeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  DeviceKeys get keys => $_getN(0);
  @$pb.TagNumber(1)
  set keys(DeviceKeys value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKeys() => $_has(0);
  @$pb.TagNumber(1)
  void clearKeys() => $_clearField(1);
  @$pb.TagNumber(1)
  DeviceKeys ensureKeys() => $_ensure(0);

  @$pb.TagNumber(2)
  VerifyBundleRequest get peer => $_getN(1);
  @$pb.TagNumber(2)
  set peer(VerifyBundleRequest value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPeer() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeer() => $_clearField(2);
  @$pb.TagNumber(2)
  VerifyBundleRequest ensurePeer() => $_ensure(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get userId => $_getI64(2);
  @$pb.TagNumber(3)
  set userId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get deviceId => $_getSZ(3);
  @$pb.TagNumber(4)
  set deviceId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDeviceId() => $_has(3);
  @$pb.TagNumber(4)
  void clearDeviceId() => $_clearField(4);
}

/// A deterministic 32-byte key for this pair of device identities and agreement keys.
class ExchangeResponse extends $pb.GeneratedMessage {
  factory ExchangeResponse({
    $core.List<$core.int>? sessionKey,
  }) {
    final result = ExchangeResponse._();
    if (sessionKey != null) result.sessionKey = sessionKey;
    return result;
  }

  ExchangeResponse._();

  factory ExchangeResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExchangeResponse()..mergeFromBuffer(data, registry);
  factory ExchangeResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExchangeResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExchangeResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: ExchangeResponse.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'sessionKey', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExchangeResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExchangeResponse copyWith(void Function(ExchangeResponse) updates) =>
      super.copyWith((message) => updates(message as ExchangeResponse))
          as ExchangeResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExchangeResponse() / ExchangeResponse.new instead')
  static ExchangeResponse create() => ExchangeResponse._();
  static $pb.GeneratedMessage $_createMessage() => ExchangeResponse._();
  @$core.override
  ExchangeResponse createEmptyInstance() => ExchangeResponse._();
  @$core.pragma('dart2js:noInline')
  static ExchangeResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExchangeResponse>(
          ExchangeResponse.$_createMessage);
  static ExchangeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get sessionKey => $_getN(0);
  @$pb.TagNumber(1)
  set sessionKey($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionKey() => $_clearField(1);
}

/// airim-sealed-text-v1 uses NaCl sealed boxes and an Ed25519 sender signature.
/// Private keys never leave the local boundary. No forward-secrecy claim is made.
class SealTextRequest extends $pb.GeneratedMessage {
  factory SealTextRequest({
    DeviceKeys? keys,
    $1.Bundle? sender,
    $core.Iterable<$1.Bundle>? recipients,
    $fixnum.Int64? peerId,
    $core.String? clientMsgId,
    $core.String? text,
  }) {
    final result = SealTextRequest._();
    if (keys != null) result.keys = keys;
    if (sender != null) result.sender = sender;
    if (recipients != null) result.recipients.addAll(recipients);
    if (peerId != null) result.peerId = peerId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (text != null) result.text = text;
    return result;
  }

  SealTextRequest._();

  factory SealTextRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SealTextRequest()..mergeFromBuffer(data, registry);
  factory SealTextRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SealTextRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SealTextRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: SealTextRequest.$_createMessage)
    ..aOM<DeviceKeys>(1, _omitFieldNames ? '' : 'keys',
        subBuilder: DeviceKeys.$_createMessage)
    ..aOM<$1.Bundle>(2, _omitFieldNames ? '' : 'sender',
        subBuilder: $1.Bundle.$_createMessage)
    ..pPM<$1.Bundle>(3, _omitFieldNames ? '' : 'recipients',
        subBuilder: $1.Bundle.$_createMessage)
    ..aInt64(4, _omitFieldNames ? '' : 'peerId')
    ..aOS(5, _omitFieldNames ? '' : 'clientMsgId')
    ..aOS(6, _omitFieldNames ? '' : 'text')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SealTextRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SealTextRequest copyWith(void Function(SealTextRequest) updates) =>
      super.copyWith((message) => updates(message as SealTextRequest))
          as SealTextRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SealTextRequest() / SealTextRequest.new instead')
  static SealTextRequest create() => SealTextRequest._();
  static $pb.GeneratedMessage $_createMessage() => SealTextRequest._();
  @$core.override
  SealTextRequest createEmptyInstance() => SealTextRequest._();
  @$core.pragma('dart2js:noInline')
  static SealTextRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SealTextRequest>(
          SealTextRequest.$_createMessage);
  static SealTextRequest? _defaultInstance;

  @$pb.TagNumber(1)
  DeviceKeys get keys => $_getN(0);
  @$pb.TagNumber(1)
  set keys(DeviceKeys value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKeys() => $_has(0);
  @$pb.TagNumber(1)
  void clearKeys() => $_clearField(1);
  @$pb.TagNumber(1)
  DeviceKeys ensureKeys() => $_ensure(0);

  @$pb.TagNumber(2)
  $1.Bundle get sender => $_getN(1);
  @$pb.TagNumber(2)
  set sender($1.Bundle value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasSender() => $_has(1);
  @$pb.TagNumber(2)
  void clearSender() => $_clearField(2);
  @$pb.TagNumber(2)
  $1.Bundle ensureSender() => $_ensure(1);

  @$pb.TagNumber(3)
  $pb.PbList<$1.Bundle> get recipients => $_getList(2);

  @$pb.TagNumber(4)
  $fixnum.Int64 get peerId => $_getI64(3);
  @$pb.TagNumber(4)
  set peerId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPeerId() => $_has(3);
  @$pb.TagNumber(4)
  void clearPeerId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get clientMsgId => $_getSZ(4);
  @$pb.TagNumber(5)
  set clientMsgId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasClientMsgId() => $_has(4);
  @$pb.TagNumber(5)
  void clearClientMsgId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get text => $_getSZ(5);
  @$pb.TagNumber(6)
  set text($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasText() => $_has(5);
  @$pb.TagNumber(6)
  void clearText() => $_clearField(6);
}

class SealedEnvelope extends $pb.GeneratedMessage {
  factory SealedEnvelope({
    $1.Bundle? sender,
    $fixnum.Int64? peerId,
    $core.String? clientMsgId,
    $fixnum.Int64? recipientUserId,
    $core.String? recipientDeviceId,
    $core.List<$core.int>? recipientFingerprint,
    $core.List<$core.int>? ciphertext,
    $core.List<$core.int>? signature,
  }) {
    final result = SealedEnvelope._();
    if (sender != null) result.sender = sender;
    if (peerId != null) result.peerId = peerId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (recipientUserId != null) result.recipientUserId = recipientUserId;
    if (recipientDeviceId != null) result.recipientDeviceId = recipientDeviceId;
    if (recipientFingerprint != null)
      result.recipientFingerprint = recipientFingerprint;
    if (ciphertext != null) result.ciphertext = ciphertext;
    if (signature != null) result.signature = signature;
    return result;
  }

  SealedEnvelope._();

  factory SealedEnvelope.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SealedEnvelope()..mergeFromBuffer(data, registry);
  factory SealedEnvelope.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SealedEnvelope()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SealedEnvelope',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: SealedEnvelope.$_createMessage)
    ..aOM<$1.Bundle>(1, _omitFieldNames ? '' : 'sender',
        subBuilder: $1.Bundle.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'clientMsgId')
    ..aInt64(4, _omitFieldNames ? '' : 'recipientUserId')
    ..aOS(5, _omitFieldNames ? '' : 'recipientDeviceId')
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'recipientFingerprint', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'ciphertext', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'signature', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SealedEnvelope clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SealedEnvelope copyWith(void Function(SealedEnvelope) updates) =>
      super.copyWith((message) => updates(message as SealedEnvelope))
          as SealedEnvelope;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SealedEnvelope() / SealedEnvelope.new instead')
  static SealedEnvelope create() => SealedEnvelope._();
  static $pb.GeneratedMessage $_createMessage() => SealedEnvelope._();
  @$core.override
  SealedEnvelope createEmptyInstance() => SealedEnvelope._();
  @$core.pragma('dart2js:noInline')
  static SealedEnvelope getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SealedEnvelope>(
          SealedEnvelope.$_createMessage);
  static SealedEnvelope? _defaultInstance;

  @$pb.TagNumber(1)
  $1.Bundle get sender => $_getN(0);
  @$pb.TagNumber(1)
  set sender($1.Bundle value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSender() => $_has(0);
  @$pb.TagNumber(1)
  void clearSender() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.Bundle ensureSender() => $_ensure(0);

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
  $fixnum.Int64 get recipientUserId => $_getI64(3);
  @$pb.TagNumber(4)
  set recipientUserId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRecipientUserId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRecipientUserId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get recipientDeviceId => $_getSZ(4);
  @$pb.TagNumber(5)
  set recipientDeviceId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRecipientDeviceId() => $_has(4);
  @$pb.TagNumber(5)
  void clearRecipientDeviceId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get recipientFingerprint => $_getN(5);
  @$pb.TagNumber(6)
  set recipientFingerprint($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRecipientFingerprint() => $_has(5);
  @$pb.TagNumber(6)
  void clearRecipientFingerprint() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get ciphertext => $_getN(6);
  @$pb.TagNumber(7)
  set ciphertext($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCiphertext() => $_has(6);
  @$pb.TagNumber(7)
  void clearCiphertext() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get signature => $_getN(7);
  @$pb.TagNumber(8)
  set signature($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(8)
  $core.bool hasSignature() => $_has(7);
  @$pb.TagNumber(8)
  void clearSignature() => $_clearField(8);
}

class SealedText extends $pb.GeneratedMessage {
  factory SealedText({
    $core.Iterable<SealedEnvelope>? envelopes,
  }) {
    final result = SealedText._();
    if (envelopes != null) result.envelopes.addAll(envelopes);
    return result;
  }

  SealedText._();

  factory SealedText.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SealedText()..mergeFromBuffer(data, registry);
  factory SealedText.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SealedText()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SealedText',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: SealedText.$_createMessage)
    ..pPM<SealedEnvelope>(1, _omitFieldNames ? '' : 'envelopes',
        subBuilder: SealedEnvelope.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SealedText clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SealedText copyWith(void Function(SealedText) updates) =>
      super.copyWith((message) => updates(message as SealedText)) as SealedText;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SealedText() / SealedText.new instead')
  static SealedText create() => SealedText._();
  static $pb.GeneratedMessage $_createMessage() => SealedText._();
  @$core.override
  SealedText createEmptyInstance() => SealedText._();
  @$core.pragma('dart2js:noInline')
  static SealedText getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SealedText>(SealedText.$_createMessage);
  static SealedText? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<SealedEnvelope> get envelopes => $_getList(0);
}

class OpenTextRequest extends $pb.GeneratedMessage {
  factory OpenTextRequest({
    DeviceKeys? keys,
    $1.Bundle? local,
    SealedEnvelope? envelope,
    $fixnum.Int64? senderId,
    $fixnum.Int64? peerId,
    $core.List<$core.int>? pinnedFingerprint,
  }) {
    final result = OpenTextRequest._();
    if (keys != null) result.keys = keys;
    if (local != null) result.local = local;
    if (envelope != null) result.envelope = envelope;
    if (senderId != null) result.senderId = senderId;
    if (peerId != null) result.peerId = peerId;
    if (pinnedFingerprint != null) result.pinnedFingerprint = pinnedFingerprint;
    return result;
  }

  OpenTextRequest._();

  factory OpenTextRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OpenTextRequest()..mergeFromBuffer(data, registry);
  factory OpenTextRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OpenTextRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OpenTextRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: OpenTextRequest.$_createMessage)
    ..aOM<DeviceKeys>(1, _omitFieldNames ? '' : 'keys',
        subBuilder: DeviceKeys.$_createMessage)
    ..aOM<$1.Bundle>(2, _omitFieldNames ? '' : 'local',
        subBuilder: $1.Bundle.$_createMessage)
    ..aOM<SealedEnvelope>(3, _omitFieldNames ? '' : 'envelope',
        subBuilder: SealedEnvelope.$_createMessage)
    ..aInt64(4, _omitFieldNames ? '' : 'senderId')
    ..aInt64(5, _omitFieldNames ? '' : 'peerId')
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'pinnedFingerprint', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OpenTextRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OpenTextRequest copyWith(void Function(OpenTextRequest) updates) =>
      super.copyWith((message) => updates(message as OpenTextRequest))
          as OpenTextRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use OpenTextRequest() / OpenTextRequest.new instead')
  static OpenTextRequest create() => OpenTextRequest._();
  static $pb.GeneratedMessage $_createMessage() => OpenTextRequest._();
  @$core.override
  OpenTextRequest createEmptyInstance() => OpenTextRequest._();
  @$core.pragma('dart2js:noInline')
  static OpenTextRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<OpenTextRequest>(
          OpenTextRequest.$_createMessage);
  static OpenTextRequest? _defaultInstance;

  @$pb.TagNumber(1)
  DeviceKeys get keys => $_getN(0);
  @$pb.TagNumber(1)
  set keys(DeviceKeys value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKeys() => $_has(0);
  @$pb.TagNumber(1)
  void clearKeys() => $_clearField(1);
  @$pb.TagNumber(1)
  DeviceKeys ensureKeys() => $_ensure(0);

  @$pb.TagNumber(2)
  $1.Bundle get local => $_getN(1);
  @$pb.TagNumber(2)
  set local($1.Bundle value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasLocal() => $_has(1);
  @$pb.TagNumber(2)
  void clearLocal() => $_clearField(2);
  @$pb.TagNumber(2)
  $1.Bundle ensureLocal() => $_ensure(1);

  @$pb.TagNumber(3)
  SealedEnvelope get envelope => $_getN(2);
  @$pb.TagNumber(3)
  set envelope(SealedEnvelope value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasEnvelope() => $_has(2);
  @$pb.TagNumber(3)
  void clearEnvelope() => $_clearField(3);
  @$pb.TagNumber(3)
  SealedEnvelope ensureEnvelope() => $_ensure(2);

  @$pb.TagNumber(4)
  $fixnum.Int64 get senderId => $_getI64(3);
  @$pb.TagNumber(4)
  set senderId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSenderId() => $_has(3);
  @$pb.TagNumber(4)
  void clearSenderId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get peerId => $_getI64(4);
  @$pb.TagNumber(5)
  set peerId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPeerId() => $_has(4);
  @$pb.TagNumber(5)
  void clearPeerId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get pinnedFingerprint => $_getN(5);
  @$pb.TagNumber(6)
  set pinnedFingerprint($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPinnedFingerprint() => $_has(5);
  @$pb.TagNumber(6)
  void clearPinnedFingerprint() => $_clearField(6);
}

class OpenTextResponse extends $pb.GeneratedMessage {
  factory OpenTextResponse({
    $core.String? text,
  }) {
    final result = OpenTextResponse._();
    if (text != null) result.text = text;
    return result;
  }

  OpenTextResponse._();

  factory OpenTextResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OpenTextResponse()..mergeFromBuffer(data, registry);
  factory OpenTextResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OpenTextResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OpenTextResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: OpenTextResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OpenTextResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OpenTextResponse copyWith(void Function(OpenTextResponse) updates) =>
      super.copyWith((message) => updates(message as OpenTextResponse))
          as OpenTextResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use OpenTextResponse() / OpenTextResponse.new instead')
  static OpenTextResponse create() => OpenTextResponse._();
  static $pb.GeneratedMessage $_createMessage() => OpenTextResponse._();
  @$core.override
  OpenTextResponse createEmptyInstance() => OpenTextResponse._();
  @$core.pragma('dart2js:noInline')
  static OpenTextResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<OpenTextResponse>(
          OpenTextResponse.$_createMessage);
  static OpenTextResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);
}

class LinkPreviewRequest extends $pb.GeneratedMessage {
  factory LinkPreviewRequest({
    $core.String? url,
  }) {
    final result = LinkPreviewRequest._();
    if (url != null) result.url = url;
    return result;
  }

  LinkPreviewRequest._();

  factory LinkPreviewRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinkPreviewRequest()..mergeFromBuffer(data, registry);
  factory LinkPreviewRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinkPreviewRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LinkPreviewRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: LinkPreviewRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinkPreviewRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinkPreviewRequest copyWith(void Function(LinkPreviewRequest) updates) =>
      super.copyWith((message) => updates(message as LinkPreviewRequest))
          as LinkPreviewRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LinkPreviewRequest() / LinkPreviewRequest.new instead')
  static LinkPreviewRequest create() => LinkPreviewRequest._();
  static $pb.GeneratedMessage $_createMessage() => LinkPreviewRequest._();
  @$core.override
  LinkPreviewRequest createEmptyInstance() => LinkPreviewRequest._();
  @$core.pragma('dart2js:noInline')
  static LinkPreviewRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LinkPreviewRequest>(
          LinkPreviewRequest.$_createMessage);
  static LinkPreviewRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);
}

class LinkPreviewResponse extends $pb.GeneratedMessage {
  factory LinkPreviewResponse({
    $core.String? url,
    $core.String? title,
    $core.String? description,
    $core.List<$core.int>? logoPng,
  }) {
    final result = LinkPreviewResponse._();
    if (url != null) result.url = url;
    if (title != null) result.title = title;
    if (description != null) result.description = description;
    if (logoPng != null) result.logoPng = logoPng;
    return result;
  }

  LinkPreviewResponse._();

  factory LinkPreviewResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinkPreviewResponse()..mergeFromBuffer(data, registry);
  factory LinkPreviewResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinkPreviewResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LinkPreviewResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: LinkPreviewResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'logoPng', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinkPreviewResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinkPreviewResponse copyWith(void Function(LinkPreviewResponse) updates) =>
      super.copyWith((message) => updates(message as LinkPreviewResponse))
          as LinkPreviewResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use LinkPreviewResponse() / LinkPreviewResponse.new instead')
  static LinkPreviewResponse create() => LinkPreviewResponse._();
  static $pb.GeneratedMessage $_createMessage() => LinkPreviewResponse._();
  @$core.override
  LinkPreviewResponse createEmptyInstance() => LinkPreviewResponse._();
  @$core.pragma('dart2js:noInline')
  static LinkPreviewResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LinkPreviewResponse>(
          LinkPreviewResponse.$_createMessage);
  static LinkPreviewResponse? _defaultInstance;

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

class GenerateMediaKeyRequest extends $pb.GeneratedMessage {
  factory GenerateMediaKeyRequest() => GenerateMediaKeyRequest._();

  GenerateMediaKeyRequest._();

  factory GenerateMediaKeyRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GenerateMediaKeyRequest()..mergeFromBuffer(data, registry);
  factory GenerateMediaKeyRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GenerateMediaKeyRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GenerateMediaKeyRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: GenerateMediaKeyRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateMediaKeyRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateMediaKeyRequest copyWith(
          void Function(GenerateMediaKeyRequest) updates) =>
      super.copyWith((message) => updates(message as GenerateMediaKeyRequest))
          as GenerateMediaKeyRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GenerateMediaKeyRequest() / GenerateMediaKeyRequest.new instead')
  static GenerateMediaKeyRequest create() => GenerateMediaKeyRequest._();
  static $pb.GeneratedMessage $_createMessage() => GenerateMediaKeyRequest._();
  @$core.override
  GenerateMediaKeyRequest createEmptyInstance() => GenerateMediaKeyRequest._();
  @$core.pragma('dart2js:noInline')
  static GenerateMediaKeyRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GenerateMediaKeyRequest>(
          GenerateMediaKeyRequest.$_createMessage);
  static GenerateMediaKeyRequest? _defaultInstance;
}

class MediaKey extends $pb.GeneratedMessage {
  factory MediaKey({
    $core.List<$core.int>? key,
    $core.List<$core.int>? noncePrefix,
    $core.List<$core.int>? contextId,
  }) {
    final result = MediaKey._();
    if (key != null) result.key = key;
    if (noncePrefix != null) result.noncePrefix = noncePrefix;
    if (contextId != null) result.contextId = contextId;
    return result;
  }

  MediaKey._();

  factory MediaKey.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaKey()..mergeFromBuffer(data, registry);
  factory MediaKey.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaKey()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MediaKey',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: MediaKey.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'key', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'noncePrefix', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'contextId', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaKey clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaKey copyWith(void Function(MediaKey) updates) =>
      super.copyWith((message) => updates(message as MediaKey)) as MediaKey;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MediaKey() / MediaKey.new instead')
  static MediaKey create() => MediaKey._();
  static $pb.GeneratedMessage $_createMessage() => MediaKey._();
  @$core.override
  MediaKey createEmptyInstance() => MediaKey._();
  @$core.pragma('dart2js:noInline')
  static MediaKey getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MediaKey>(MediaKey.$_createMessage);
  static MediaKey? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get key => $_getN(0);
  @$pb.TagNumber(1)
  set key($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get noncePrefix => $_getN(1);
  @$pb.TagNumber(2)
  set noncePrefix($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNoncePrefix() => $_has(1);
  @$pb.TagNumber(2)
  void clearNoncePrefix() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get contextId => $_getN(2);
  @$pb.TagNumber(3)
  set contextId($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasContextId() => $_has(2);
  @$pb.TagNumber(3)
  void clearContextId() => $_clearField(3);
}

class MediaChunkRequest extends $pb.GeneratedMessage {
  factory MediaChunkRequest({
    MediaKey? key,
    $core.int? index,
    $fixnum.Int64? plaintextSize,
    $core.List<$core.int>? data,
    $core.bool? decrypt,
  }) {
    final result = MediaChunkRequest._();
    if (key != null) result.key = key;
    if (index != null) result.index = index;
    if (plaintextSize != null) result.plaintextSize = plaintextSize;
    if (data != null) result.data = data;
    if (decrypt != null) result.decrypt = decrypt;
    return result;
  }

  MediaChunkRequest._();

  factory MediaChunkRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaChunkRequest()..mergeFromBuffer(data, registry);
  factory MediaChunkRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaChunkRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MediaChunkRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: MediaChunkRequest.$_createMessage)
    ..aOM<MediaKey>(1, _omitFieldNames ? '' : 'key',
        subBuilder: MediaKey.$_createMessage)
    ..aI(2, _omitFieldNames ? '' : 'index', fieldType: $pb.PbFieldType.OU3)
    ..aInt64(3, _omitFieldNames ? '' : 'plaintextSize')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..aOB(5, _omitFieldNames ? '' : 'decrypt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaChunkRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaChunkRequest copyWith(void Function(MediaChunkRequest) updates) =>
      super.copyWith((message) => updates(message as MediaChunkRequest))
          as MediaChunkRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MediaChunkRequest() / MediaChunkRequest.new instead')
  static MediaChunkRequest create() => MediaChunkRequest._();
  static $pb.GeneratedMessage $_createMessage() => MediaChunkRequest._();
  @$core.override
  MediaChunkRequest createEmptyInstance() => MediaChunkRequest._();
  @$core.pragma('dart2js:noInline')
  static MediaChunkRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MediaChunkRequest>(
          MediaChunkRequest.$_createMessage);
  static MediaChunkRequest? _defaultInstance;

  @$pb.TagNumber(1)
  MediaKey get key => $_getN(0);
  @$pb.TagNumber(1)
  set key(MediaKey value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);
  @$pb.TagNumber(1)
  MediaKey ensureKey() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.int get index => $_getIZ(1);
  @$pb.TagNumber(2)
  set index($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIndex() => $_has(1);
  @$pb.TagNumber(2)
  void clearIndex() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get plaintextSize => $_getI64(2);
  @$pb.TagNumber(3)
  set plaintextSize($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPlaintextSize() => $_has(2);
  @$pb.TagNumber(3)
  void clearPlaintextSize() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get data => $_getN(3);
  @$pb.TagNumber(4)
  set data($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasData() => $_has(3);
  @$pb.TagNumber(4)
  void clearData() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get decrypt => $_getBF(4);
  @$pb.TagNumber(5)
  set decrypt($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDecrypt() => $_has(4);
  @$pb.TagNumber(5)
  void clearDecrypt() => $_clearField(5);
}

class MediaChunkResponse extends $pb.GeneratedMessage {
  factory MediaChunkResponse({
    $core.List<$core.int>? data,
  }) {
    final result = MediaChunkResponse._();
    if (data != null) result.data = data;
    return result;
  }

  MediaChunkResponse._();

  factory MediaChunkResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaChunkResponse()..mergeFromBuffer(data, registry);
  factory MediaChunkResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaChunkResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MediaChunkResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: MediaChunkResponse.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaChunkResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaChunkResponse copyWith(void Function(MediaChunkResponse) updates) =>
      super.copyWith((message) => updates(message as MediaChunkResponse))
          as MediaChunkResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MediaChunkResponse() / MediaChunkResponse.new instead')
  static MediaChunkResponse create() => MediaChunkResponse._();
  static $pb.GeneratedMessage $_createMessage() => MediaChunkResponse._();
  @$core.override
  MediaChunkResponse createEmptyInstance() => MediaChunkResponse._();
  @$core.pragma('dart2js:noInline')
  static MediaChunkResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MediaChunkResponse>(
          MediaChunkResponse.$_createMessage);
  static MediaChunkResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get data => $_getN(0);
  @$pb.TagNumber(1)
  set data($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);
}

/// runtime/UploadAvatar uploads and saves an avatar for the active account,
/// returning airim.user.ProfileResponse and persisting the session profile.
/// PNG or original animated GIF, <= 5 MiB, <= 1024x1024. GIF also requires
/// <= 500 frames and canvas width * height * frame count <= 32 * 1024 * 1024.
/// MIME is detected from the bytes; GIF frames, timing and looping are preserved.
class UploadAvatarRequest extends $pb.GeneratedMessage {
  factory UploadAvatarRequest({
    $core.List<$core.int>? data,
  }) {
    final result = UploadAvatarRequest._();
    if (data != null) result.data = data;
    return result;
  }

  UploadAvatarRequest._();

  factory UploadAvatarRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadAvatarRequest()..mergeFromBuffer(data, registry);
  factory UploadAvatarRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadAvatarRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadAvatarRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: UploadAvatarRequest.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadAvatarRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadAvatarRequest copyWith(void Function(UploadAvatarRequest) updates) =>
      super.copyWith((message) => updates(message as UploadAvatarRequest))
          as UploadAvatarRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use UploadAvatarRequest() / UploadAvatarRequest.new instead')
  static UploadAvatarRequest create() => UploadAvatarRequest._();
  static $pb.GeneratedMessage $_createMessage() => UploadAvatarRequest._();
  @$core.override
  UploadAvatarRequest createEmptyInstance() => UploadAvatarRequest._();
  @$core.pragma('dart2js:noInline')
  static UploadAvatarRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UploadAvatarRequest>(
          UploadAvatarRequest.$_createMessage);
  static UploadAvatarRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get data => $_getN(0);
  @$pb.TagNumber(1)
  set data($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);
}

/// Local to one native host. Only completed parts are durable on resume.
class UploadControl extends $pb.GeneratedMessage {
  factory UploadControl({
    $core.String? sessionToken,
    $core.String? requestId,
    $core.bool? cancel,
  }) {
    final result = UploadControl._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (requestId != null) result.requestId = requestId;
    if (cancel != null) result.cancel = cancel;
    return result;
  }

  UploadControl._();

  factory UploadControl.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadControl()..mergeFromBuffer(data, registry);
  factory UploadControl.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadControl()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadControl',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: UploadControl.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'requestId')
    ..aOB(3, _omitFieldNames ? '' : 'cancel')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadControl clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadControl copyWith(void Function(UploadControl) updates) =>
      super.copyWith((message) => updates(message as UploadControl))
          as UploadControl;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadControl() / UploadControl.new instead')
  static UploadControl create() => UploadControl._();
  static $pb.GeneratedMessage $_createMessage() => UploadControl._();
  @$core.override
  UploadControl createEmptyInstance() => UploadControl._();
  @$core.pragma('dart2js:noInline')
  static UploadControl getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UploadControl>(
          UploadControl.$_createMessage);
  static UploadControl? _defaultInstance;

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
  $core.bool get cancel => $_getBF(2);
  @$pb.TagNumber(3)
  set cancel($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCancel() => $_has(2);
  @$pb.TagNumber(3)
  void clearCancel() => $_clearField(3);
}

class UploadProgress extends $pb.GeneratedMessage {
  factory UploadProgress({
    $fixnum.Int64? transferredBytes,
    $fixnum.Int64? totalBytes,
  }) {
    final result = UploadProgress._();
    if (transferredBytes != null) result.transferredBytes = transferredBytes;
    if (totalBytes != null) result.totalBytes = totalBytes;
    return result;
  }

  UploadProgress._();

  factory UploadProgress.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadProgress()..mergeFromBuffer(data, registry);
  factory UploadProgress.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadProgress()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadProgress',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: UploadProgress.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'transferredBytes')
    ..aInt64(2, _omitFieldNames ? '' : 'totalBytes')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadProgress clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadProgress copyWith(void Function(UploadProgress) updates) =>
      super.copyWith((message) => updates(message as UploadProgress))
          as UploadProgress;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadProgress() / UploadProgress.new instead')
  static UploadProgress create() => UploadProgress._();
  static $pb.GeneratedMessage $_createMessage() => UploadProgress._();
  @$core.override
  UploadProgress createEmptyInstance() => UploadProgress._();
  @$core.pragma('dart2js:noInline')
  static UploadProgress getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UploadProgress>(
          UploadProgress.$_createMessage);
  static UploadProgress? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get transferredBytes => $_getI64(0);
  @$pb.TagNumber(1)
  set transferredBytes($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTransferredBytes() => $_has(0);
  @$pb.TagNumber(1)
  void clearTransferredBytes() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get totalBytes => $_getI64(1);
  @$pb.TagNumber(2)
  set totalBytes($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTotalBytes() => $_has(1);
  @$pb.TagNumber(2)
  void clearTotalBytes() => $_clearField(2);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
