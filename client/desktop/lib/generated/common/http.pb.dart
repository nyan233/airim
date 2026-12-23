// This is a generated file - do not edit.
//
// Generated from common/http.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'error.pb.dart' as $0;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

class RawHeader extends $pb.GeneratedMessage {
  factory RawHeader({
    $core.String? name,
    $core.String? value,
  }) {
    final result = RawHeader._();
    if (name != null) result.name = name;
    if (value != null) result.value = value;
    return result;
  }

  RawHeader._();

  factory RawHeader.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RawHeader()..mergeFromBuffer(data, registry);
  factory RawHeader.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RawHeader()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RawHeader',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.common'),
      createEmptyInstance: RawHeader.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'value')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RawHeader clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RawHeader copyWith(void Function(RawHeader) updates) =>
      super.copyWith((message) => updates(message as RawHeader)) as RawHeader;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RawHeader() / RawHeader.new instead')
  static RawHeader create() => RawHeader._();
  static $pb.GeneratedMessage $_createMessage() => RawHeader._();
  @$core.override
  RawHeader createEmptyInstance() => RawHeader._();
  @$core.pragma('dart2js:noInline')
  static RawHeader getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RawHeader>(RawHeader.$_createMessage);
  static RawHeader? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get value => $_getSZ(1);
  @$pb.TagNumber(2)
  set value($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasValue() => $_has(1);
  @$pb.TagNumber(2)
  void clearValue() => $_clearField(2);
}

class RawReq extends $pb.GeneratedMessage {
  factory RawReq({
    $core.String? contentType,
    $core.List<$core.int>? body,
    $core.String? method,
    $core.String? requestUri,
    $core.Iterable<RawHeader>? headers,
    $core.String? host,
  }) {
    final result = RawReq._();
    if (contentType != null) result.contentType = contentType;
    if (body != null) result.body = body;
    if (method != null) result.method = method;
    if (requestUri != null) result.requestUri = requestUri;
    if (headers != null) result.headers.addAll(headers);
    if (host != null) result.host = host;
    return result;
  }

  RawReq._();

  factory RawReq.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RawReq()..mergeFromBuffer(data, registry);
  factory RawReq.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RawReq()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RawReq',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.common'),
      createEmptyInstance: RawReq.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'contentType')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'body', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'method')
    ..aOS(4, _omitFieldNames ? '' : 'requestUri')
    ..pPM<RawHeader>(5, _omitFieldNames ? '' : 'headers',
        subBuilder: RawHeader.$_createMessage)
    ..aOS(6, _omitFieldNames ? '' : 'host')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RawReq clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RawReq copyWith(void Function(RawReq) updates) =>
      super.copyWith((message) => updates(message as RawReq)) as RawReq;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RawReq() / RawReq.new instead')
  static RawReq create() => RawReq._();
  static $pb.GeneratedMessage $_createMessage() => RawReq._();
  @$core.override
  RawReq createEmptyInstance() => RawReq._();
  @$core.pragma('dart2js:noInline')
  static RawReq getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RawReq>(RawReq.$_createMessage);
  static RawReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get contentType => $_getSZ(0);
  @$pb.TagNumber(1)
  set contentType($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContentType() => $_has(0);
  @$pb.TagNumber(1)
  void clearContentType() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get body => $_getN(1);
  @$pb.TagNumber(2)
  set body($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBody() => $_has(1);
  @$pb.TagNumber(2)
  void clearBody() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get method => $_getSZ(2);
  @$pb.TagNumber(3)
  set method($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMethod() => $_has(2);
  @$pb.TagNumber(3)
  void clearMethod() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestUri => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestUri($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestUri() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestUri() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<RawHeader> get headers => $_getList(4);

  @$pb.TagNumber(6)
  $core.String get host => $_getSZ(5);
  @$pb.TagNumber(6)
  set host($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHost() => $_has(5);
  @$pb.TagNumber(6)
  void clearHost() => $_clearField(6);
}

class RawRsp extends $pb.GeneratedMessage {
  factory RawRsp({
    $core.int? httpCode,
    $core.Iterable<RawHeader>? headers,
    $core.String? contentType,
    $core.List<$core.int>? body,
    $0.Status? status,
  }) {
    final result = RawRsp._();
    if (httpCode != null) result.httpCode = httpCode;
    if (headers != null) result.headers.addAll(headers);
    if (contentType != null) result.contentType = contentType;
    if (body != null) result.body = body;
    if (status != null) result.status = status;
    return result;
  }

  RawRsp._();

  factory RawRsp.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RawRsp()..mergeFromBuffer(data, registry);
  factory RawRsp.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RawRsp()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RawRsp',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.common'),
      createEmptyInstance: RawRsp.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'httpCode')
    ..pPM<RawHeader>(2, _omitFieldNames ? '' : 'headers',
        subBuilder: RawHeader.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'contentType')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'body', $pb.PbFieldType.OY)
    ..aOM<$0.Status>(5, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RawRsp clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RawRsp copyWith(void Function(RawRsp) updates) =>
      super.copyWith((message) => updates(message as RawRsp)) as RawRsp;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RawRsp() / RawRsp.new instead')
  static RawRsp create() => RawRsp._();
  static $pb.GeneratedMessage $_createMessage() => RawRsp._();
  @$core.override
  RawRsp createEmptyInstance() => RawRsp._();
  @$core.pragma('dart2js:noInline')
  static RawRsp getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RawRsp>(RawRsp.$_createMessage);
  static RawRsp? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get httpCode => $_getIZ(0);
  @$pb.TagNumber(1)
  set httpCode($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHttpCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearHttpCode() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<RawHeader> get headers => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get contentType => $_getSZ(2);
  @$pb.TagNumber(3)
  set contentType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasContentType() => $_has(2);
  @$pb.TagNumber(3)
  void clearContentType() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get body => $_getN(3);
  @$pb.TagNumber(4)
  set body($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBody() => $_has(3);
  @$pb.TagNumber(4)
  void clearBody() => $_clearField(4);

  @$pb.TagNumber(5)
  $0.Status get status => $_getN(4);
  @$pb.TagNumber(5)
  set status($0.Status value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasStatus() => $_has(4);
  @$pb.TagNumber(5)
  void clearStatus() => $_clearField(5);
  @$pb.TagNumber(5)
  $0.Status ensureStatus() => $_ensure(4);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
