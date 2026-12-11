// This is a generated file - do not edit.
//
// Generated from media/model.proto.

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

class ModelAsset extends $pb.GeneratedMessage {
  factory ModelAsset({
    $core.String? id,
    $fixnum.Int64? ownerId,
    $core.String? requestId,
    $fixnum.Int64? size,
    $core.String? mediaType,
    $core.String? filename,
    $fixnum.Int64? mode,
    $fixnum.Int64? nextChunk,
    $core.bool? ready,
    $core.String? keyId,
  }) {
    final result = ModelAsset._();
    if (id != null) result.id = id;
    if (ownerId != null) result.ownerId = ownerId;
    if (requestId != null) result.requestId = requestId;
    if (size != null) result.size = size;
    if (mediaType != null) result.mediaType = mediaType;
    if (filename != null) result.filename = filename;
    if (mode != null) result.mode = mode;
    if (nextChunk != null) result.nextChunk = nextChunk;
    if (ready != null) result.ready = ready;
    if (keyId != null) result.keyId = keyId;
    return result;
  }

  ModelAsset._();

  factory ModelAsset.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelAsset()..mergeFromBuffer(data, registry);
  factory ModelAsset.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelAsset()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelAsset',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: ModelAsset.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'ownerId')
    ..aOS(3, _omitFieldNames ? '' : 'requestId')
    ..aInt64(4, _omitFieldNames ? '' : 'size')
    ..aOS(5, _omitFieldNames ? '' : 'mediaType')
    ..aOS(6, _omitFieldNames ? '' : 'filename')
    ..aInt64(7, _omitFieldNames ? '' : 'mode')
    ..aInt64(8, _omitFieldNames ? '' : 'nextChunk')
    ..aOB(9, _omitFieldNames ? '' : 'ready')
    ..aOS(10, _omitFieldNames ? '' : 'keyId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelAsset clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelAsset copyWith(void Function(ModelAsset) updates) =>
      super.copyWith((message) => updates(message as ModelAsset)) as ModelAsset;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelAsset() / ModelAsset.new instead')
  static ModelAsset create() => ModelAsset._();
  static $pb.GeneratedMessage $_createMessage() => ModelAsset._();
  @$core.override
  ModelAsset createEmptyInstance() => ModelAsset._();
  @$core.pragma('dart2js:noInline')
  static ModelAsset getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelAsset>(ModelAsset.$_createMessage);
  static ModelAsset? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get ownerId => $_getI64(1);
  @$pb.TagNumber(2)
  set ownerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOwnerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwnerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get requestId => $_getSZ(2);
  @$pb.TagNumber(3)
  set requestId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRequestId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRequestId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get size => $_getI64(3);
  @$pb.TagNumber(4)
  set size($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get mediaType => $_getSZ(4);
  @$pb.TagNumber(5)
  set mediaType($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMediaType() => $_has(4);
  @$pb.TagNumber(5)
  void clearMediaType() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get filename => $_getSZ(5);
  @$pb.TagNumber(6)
  set filename($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasFilename() => $_has(5);
  @$pb.TagNumber(6)
  void clearFilename() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get mode => $_getI64(6);
  @$pb.TagNumber(7)
  set mode($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMode() => $_has(6);
  @$pb.TagNumber(7)
  void clearMode() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get nextChunk => $_getI64(7);
  @$pb.TagNumber(8)
  set nextChunk($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasNextChunk() => $_has(7);
  @$pb.TagNumber(8)
  void clearNextChunk() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get ready => $_getBF(8);
  @$pb.TagNumber(9)
  set ready($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasReady() => $_has(8);
  @$pb.TagNumber(9)
  void clearReady() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get keyId => $_getSZ(9);
  @$pb.TagNumber(10)
  set keyId($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasKeyId() => $_has(9);
  @$pb.TagNumber(10)
  void clearKeyId() => $_clearField(10);
}

class ModelChunk extends $pb.GeneratedMessage {
  factory ModelChunk({
    $core.String? key,
    $core.List<$core.int>? data,
  }) {
    final result = ModelChunk._();
    if (key != null) result.key = key;
    if (data != null) result.data = data;
    return result;
  }

  ModelChunk._();

  factory ModelChunk.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelChunk()..mergeFromBuffer(data, registry);
  factory ModelChunk.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelChunk()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelChunk',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: ModelChunk.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelChunk clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelChunk copyWith(void Function(ModelChunk) updates) =>
      super.copyWith((message) => updates(message as ModelChunk)) as ModelChunk;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelChunk() / ModelChunk.new instead')
  static ModelChunk create() => ModelChunk._();
  static $pb.GeneratedMessage $_createMessage() => ModelChunk._();
  @$core.override
  ModelChunk createEmptyInstance() => ModelChunk._();
  @$core.pragma('dart2js:noInline')
  static ModelChunk getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelChunk>(ModelChunk.$_createMessage);
  static ModelChunk? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get data => $_getN(1);
  @$pb.TagNumber(2)
  set data($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasData() => $_has(1);
  @$pb.TagNumber(2)
  void clearData() => $_clearField(2);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
