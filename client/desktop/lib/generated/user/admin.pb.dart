// This is a generated file - do not edit.
//
// Generated from user/admin.proto.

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

class ModelAccountControl extends $pb.GeneratedMessage {
  factory ModelAccountControl({
    $fixnum.Int64? userId,
    $core.bool? disabled,
    $fixnum.Int64? version,
  }) {
    final result = ModelAccountControl._();
    if (userId != null) result.userId = userId;
    if (disabled != null) result.disabled = disabled;
    if (version != null) result.version = version;
    return result;
  }

  ModelAccountControl._();

  factory ModelAccountControl.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelAccountControl()..mergeFromBuffer(data, registry);
  factory ModelAccountControl.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelAccountControl()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelAccountControl',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.user'),
      createEmptyInstance: ModelAccountControl.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOB(2, _omitFieldNames ? '' : 'disabled')
    ..aInt64(3, _omitFieldNames ? '' : 'version')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelAccountControl clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelAccountControl copyWith(void Function(ModelAccountControl) updates) =>
      super.copyWith((message) => updates(message as ModelAccountControl))
          as ModelAccountControl;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ModelAccountControl() / ModelAccountControl.new instead')
  static ModelAccountControl create() => ModelAccountControl._();
  static $pb.GeneratedMessage $_createMessage() => ModelAccountControl._();
  @$core.override
  ModelAccountControl createEmptyInstance() => ModelAccountControl._();
  @$core.pragma('dart2js:noInline')
  static ModelAccountControl getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelAccountControl>(
          ModelAccountControl.$_createMessage);
  static ModelAccountControl? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get disabled => $_getBF(1);
  @$pb.TagNumber(2)
  set disabled($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDisabled() => $_has(1);
  @$pb.TagNumber(2)
  void clearDisabled() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get version => $_getI64(2);
  @$pb.TagNumber(3)
  set version($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearVersion() => $_clearField(3);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
