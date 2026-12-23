// This is a generated file - do not edit.
//
// Generated from options/method.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'method.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'method.pbenum.dart';

class ServiceMetadata extends $pb.GeneratedMessage {
  factory ServiceMetadata({
    $core.String? service,
    ServiceKind? kind,
    $core.Iterable<MethodMetadata>? methods,
  }) {
    final result = ServiceMetadata._();
    if (service != null) result.service = service;
    if (kind != null) result.kind = kind;
    if (methods != null) result.methods.addAll(methods);
    return result;
  }

  ServiceMetadata._();

  factory ServiceMetadata.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ServiceMetadata()..mergeFromBuffer(data, registry);
  factory ServiceMetadata.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ServiceMetadata()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServiceMetadata',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim'),
      createEmptyInstance: ServiceMetadata.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'service')
    ..aE<ServiceKind>(2, _omitFieldNames ? '' : 'kind',
        enumValues: ServiceKind.values)
    ..pPM<MethodMetadata>(3, _omitFieldNames ? '' : 'methods',
        subBuilder: MethodMetadata.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceMetadata clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceMetadata copyWith(void Function(ServiceMetadata) updates) =>
      super.copyWith((message) => updates(message as ServiceMetadata))
          as ServiceMetadata;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ServiceMetadata() / ServiceMetadata.new instead')
  static ServiceMetadata create() => ServiceMetadata._();
  static $pb.GeneratedMessage $_createMessage() => ServiceMetadata._();
  @$core.override
  ServiceMetadata createEmptyInstance() => ServiceMetadata._();
  @$core.pragma('dart2js:noInline')
  static ServiceMetadata getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServiceMetadata>(
          ServiceMetadata.$_createMessage);
  static ServiceMetadata? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get service => $_getSZ(0);
  @$pb.TagNumber(1)
  set service($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasService() => $_has(0);
  @$pb.TagNumber(1)
  void clearService() => $_clearField(1);

  @$pb.TagNumber(2)
  ServiceKind get kind => $_getN(1);
  @$pb.TagNumber(2)
  set kind(ServiceKind value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<MethodMetadata> get methods => $_getList(2);
}

class MethodMetadata extends $pb.GeneratedMessage {
  factory MethodMetadata({
    $core.String? name,
    MethodVisibility? visibility,
    $core.int? ratePerSecond,
    $core.int? burst,
    $core.String? credential,
    $core.bool? allowAnonymous,
    $core.bool? rawHttp,
  }) {
    final result = MethodMetadata._();
    if (name != null) result.name = name;
    if (visibility != null) result.visibility = visibility;
    if (ratePerSecond != null) result.ratePerSecond = ratePerSecond;
    if (burst != null) result.burst = burst;
    if (credential != null) result.credential = credential;
    if (allowAnonymous != null) result.allowAnonymous = allowAnonymous;
    if (rawHttp != null) result.rawHttp = rawHttp;
    return result;
  }

  MethodMetadata._();

  factory MethodMetadata.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MethodMetadata()..mergeFromBuffer(data, registry);
  factory MethodMetadata.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MethodMetadata()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MethodMetadata',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim'),
      createEmptyInstance: MethodMetadata.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aE<MethodVisibility>(2, _omitFieldNames ? '' : 'visibility',
        enumValues: MethodVisibility.values)
    ..aI(3, _omitFieldNames ? '' : 'ratePerSecond',
        fieldType: $pb.PbFieldType.OU3)
    ..aI(4, _omitFieldNames ? '' : 'burst', fieldType: $pb.PbFieldType.OU3)
    ..aOS(5, _omitFieldNames ? '' : 'credential')
    ..aOB(6, _omitFieldNames ? '' : 'allowAnonymous')
    ..aOB(7, _omitFieldNames ? '' : 'rawHttp')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MethodMetadata clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MethodMetadata copyWith(void Function(MethodMetadata) updates) =>
      super.copyWith((message) => updates(message as MethodMetadata))
          as MethodMetadata;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MethodMetadata() / MethodMetadata.new instead')
  static MethodMetadata create() => MethodMetadata._();
  static $pb.GeneratedMessage $_createMessage() => MethodMetadata._();
  @$core.override
  MethodMetadata createEmptyInstance() => MethodMetadata._();
  @$core.pragma('dart2js:noInline')
  static MethodMetadata getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MethodMetadata>(
          MethodMetadata.$_createMessage);
  static MethodMetadata? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  MethodVisibility get visibility => $_getN(1);
  @$pb.TagNumber(2)
  set visibility(MethodVisibility value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasVisibility() => $_has(1);
  @$pb.TagNumber(2)
  void clearVisibility() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get ratePerSecond => $_getIZ(2);
  @$pb.TagNumber(3)
  set ratePerSecond($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRatePerSecond() => $_has(2);
  @$pb.TagNumber(3)
  void clearRatePerSecond() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get burst => $_getIZ(3);
  @$pb.TagNumber(4)
  set burst($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBurst() => $_has(3);
  @$pb.TagNumber(4)
  void clearBurst() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get credential => $_getSZ(4);
  @$pb.TagNumber(5)
  set credential($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCredential() => $_has(4);
  @$pb.TagNumber(5)
  void clearCredential() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get allowAnonymous => $_getBF(5);
  @$pb.TagNumber(6)
  set allowAnonymous($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAllowAnonymous() => $_has(5);
  @$pb.TagNumber(6)
  void clearAllowAnonymous() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get rawHttp => $_getBF(6);
  @$pb.TagNumber(7)
  set rawHttp($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRawHttp() => $_has(6);
  @$pb.TagNumber(7)
  void clearRawHttp() => $_clearField(7);
}

class Method {
  static final implFile = $pb.Extension<$core.String>(
      _omitMessageNames ? '' : 'google.protobuf.MethodOptions',
      _omitFieldNames ? '' : 'implFile',
      51001,
      $pb.PbFieldType.OS);
  static final credential = $pb.Extension<$core.String>(
      _omitMessageNames ? '' : 'google.protobuf.MethodOptions',
      _omitFieldNames ? '' : 'credential',
      51008,
      $pb.PbFieldType.OS);
  static final allowAnonymous = $pb.Extension<$core.bool>(
      _omitMessageNames ? '' : 'google.protobuf.MethodOptions',
      _omitFieldNames ? '' : 'allowAnonymous',
      51009,
      $pb.PbFieldType.OB);
  static final rawHttp = $pb.Extension<$core.bool>(
      _omitMessageNames ? '' : 'google.protobuf.MethodOptions',
      _omitFieldNames ? '' : 'rawHttp',
      51010,
      $pb.PbFieldType.OB);
  static final visibility = $pb.Extension<MethodVisibility>(
      _omitMessageNames ? '' : 'google.protobuf.MethodOptions',
      _omitFieldNames ? '' : 'visibility',
      51002,
      $pb.PbFieldType.OE,
      defaultOrMaker: MethodVisibility.METHOD_VISIBILITY_UNSPECIFIED,
      valueOf: MethodVisibility.valueOf,
      enumValues: MethodVisibility.values);
  static final ratePerSecond = $pb.Extension<$core.int>(
      _omitMessageNames ? '' : 'google.protobuf.MethodOptions',
      _omitFieldNames ? '' : 'ratePerSecond',
      51003,
      $pb.PbFieldType.OU3);
  static final burst = $pb.Extension<$core.int>(
      _omitMessageNames ? '' : 'google.protobuf.MethodOptions',
      _omitFieldNames ? '' : 'burst',
      51007,
      $pb.PbFieldType.OU3);
  static final mapStatusErrors = $pb.Extension<$core.bool>(
      _omitMessageNames ? '' : 'google.protobuf.ServiceOptions',
      _omitFieldNames ? '' : 'mapStatusErrors',
      51004,
      $pb.PbFieldType.OB);
  static final serviceKind = $pb.Extension<ServiceKind>(
      _omitMessageNames ? '' : 'google.protobuf.ServiceOptions',
      _omitFieldNames ? '' : 'serviceKind',
      51005,
      $pb.PbFieldType.OE,
      defaultOrMaker: ServiceKind.SERVICE_KIND_UNSPECIFIED,
      valueOf: ServiceKind.valueOf,
      enumValues: ServiceKind.values);
  static final defaultRatePerSecond = $pb.Extension<$core.int>(
      _omitMessageNames ? '' : 'google.protobuf.ServiceOptions',
      _omitFieldNames ? '' : 'defaultRatePerSecond',
      51006,
      $pb.PbFieldType.OU3);
  static void registerAllExtensions($pb.ExtensionRegistry registry) {
    registry.add(implFile);
    registry.add(credential);
    registry.add(allowAnonymous);
    registry.add(rawHttp);
    registry.add(visibility);
    registry.add(ratePerSecond);
    registry.add(burst);
    registry.add(mapStatusErrors);
    registry.add(serviceKind);
    registry.add(defaultRatePerSecond);
  }
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
