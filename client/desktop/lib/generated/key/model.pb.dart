// This is a generated file - do not edit.
//
// Generated from key/model.proto.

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

class ModelBundle extends $pb.GeneratedMessage {
  factory ModelBundle({
    $core.String? deviceId,
    $fixnum.Int64? userId,
    $fixnum.Int64? version,
    $core.List<$core.int>? identityKey,
    $core.List<$core.int>? agreementKey,
    $core.List<$core.int>? signature,
    $core.bool? revoked,
  }) {
    final result = ModelBundle._();
    if (deviceId != null) result.deviceId = deviceId;
    if (userId != null) result.userId = userId;
    if (version != null) result.version = version;
    if (identityKey != null) result.identityKey = identityKey;
    if (agreementKey != null) result.agreementKey = agreementKey;
    if (signature != null) result.signature = signature;
    if (revoked != null) result.revoked = revoked;
    return result;
  }

  ModelBundle._();

  factory ModelBundle.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBundle()..mergeFromBuffer(data, registry);
  factory ModelBundle.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelBundle()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelBundle',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.key'),
      createEmptyInstance: ModelBundle.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..aInt64(3, _omitFieldNames ? '' : 'version')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'identityKey', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'agreementKey', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'signature', $pb.PbFieldType.OY)
    ..aOB(7, _omitFieldNames ? '' : 'revoked')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBundle clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelBundle copyWith(void Function(ModelBundle) updates) =>
      super.copyWith((message) => updates(message as ModelBundle))
          as ModelBundle;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelBundle() / ModelBundle.new instead')
  static ModelBundle create() => ModelBundle._();
  static $pb.GeneratedMessage $_createMessage() => ModelBundle._();
  @$core.override
  ModelBundle createEmptyInstance() => ModelBundle._();
  @$core.pragma('dart2js:noInline')
  static ModelBundle getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelBundle>(
          ModelBundle.$_createMessage);
  static ModelBundle? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get deviceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set deviceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get version => $_getI64(2);
  @$pb.TagNumber(3)
  set version($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get identityKey => $_getN(3);
  @$pb.TagNumber(4)
  set identityKey($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIdentityKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearIdentityKey() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get agreementKey => $_getN(4);
  @$pb.TagNumber(5)
  set agreementKey($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAgreementKey() => $_has(4);
  @$pb.TagNumber(5)
  void clearAgreementKey() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get signature => $_getN(5);
  @$pb.TagNumber(6)
  set signature($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSignature() => $_has(5);
  @$pb.TagNumber(6)
  void clearSignature() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get revoked => $_getBF(6);
  @$pb.TagNumber(7)
  set revoked($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRevoked() => $_has(6);
  @$pb.TagNumber(7)
  void clearRevoked() => $_clearField(7);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
