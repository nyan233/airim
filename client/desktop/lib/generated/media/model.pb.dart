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
    $core.String? uploadId,
    $core.String? purpose,
    $core.String? state,
    $core.String? sealedKey,
    $core.String? sealedAuth,
    $core.String? fileUrl,
    $core.String? fileSha256,
    $core.String? coverFileId,
    $core.String? thumbnailUrl,
    $fixnum.Int64? duration,
    $fixnum.Int64? width,
    $fixnum.Int64? height,
    $fixnum.Int64? nextCheckAt,
    $core.bool? direct,
    $fixnum.Int64? uploadDeadline,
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
    if (uploadId != null) result.uploadId = uploadId;
    if (purpose != null) result.purpose = purpose;
    if (state != null) result.state = state;
    if (sealedKey != null) result.sealedKey = sealedKey;
    if (sealedAuth != null) result.sealedAuth = sealedAuth;
    if (fileUrl != null) result.fileUrl = fileUrl;
    if (fileSha256 != null) result.fileSha256 = fileSha256;
    if (coverFileId != null) result.coverFileId = coverFileId;
    if (thumbnailUrl != null) result.thumbnailUrl = thumbnailUrl;
    if (duration != null) result.duration = duration;
    if (width != null) result.width = width;
    if (height != null) result.height = height;
    if (nextCheckAt != null) result.nextCheckAt = nextCheckAt;
    if (direct != null) result.direct = direct;
    if (uploadDeadline != null) result.uploadDeadline = uploadDeadline;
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
    ..aOS(11, _omitFieldNames ? '' : 'uploadId')
    ..aOS(12, _omitFieldNames ? '' : 'purpose')
    ..aOS(13, _omitFieldNames ? '' : 'state')
    ..aOS(14, _omitFieldNames ? '' : 'sealedKey')
    ..aOS(15, _omitFieldNames ? '' : 'sealedAuth')
    ..aOS(16, _omitFieldNames ? '' : 'fileUrl')
    ..aOS(17, _omitFieldNames ? '' : 'fileSha256')
    ..aOS(18, _omitFieldNames ? '' : 'coverFileId')
    ..aOS(19, _omitFieldNames ? '' : 'thumbnailUrl')
    ..aInt64(20, _omitFieldNames ? '' : 'duration')
    ..aInt64(21, _omitFieldNames ? '' : 'width')
    ..aInt64(22, _omitFieldNames ? '' : 'height')
    ..aInt64(23, _omitFieldNames ? '' : 'nextCheckAt')
    ..aOB(24, _omitFieldNames ? '' : 'direct')
    ..aInt64(25, _omitFieldNames ? '' : 'uploadDeadline')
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

  @$pb.TagNumber(11)
  $core.String get uploadId => $_getSZ(10);
  @$pb.TagNumber(11)
  set uploadId($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasUploadId() => $_has(10);
  @$pb.TagNumber(11)
  void clearUploadId() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get purpose => $_getSZ(11);
  @$pb.TagNumber(12)
  set purpose($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasPurpose() => $_has(11);
  @$pb.TagNumber(12)
  void clearPurpose() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get state => $_getSZ(12);
  @$pb.TagNumber(13)
  set state($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasState() => $_has(12);
  @$pb.TagNumber(13)
  void clearState() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.String get sealedKey => $_getSZ(13);
  @$pb.TagNumber(14)
  set sealedKey($core.String value) => $_setString(13, value);
  @$pb.TagNumber(14)
  $core.bool hasSealedKey() => $_has(13);
  @$pb.TagNumber(14)
  void clearSealedKey() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.String get sealedAuth => $_getSZ(14);
  @$pb.TagNumber(15)
  set sealedAuth($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasSealedAuth() => $_has(14);
  @$pb.TagNumber(15)
  void clearSealedAuth() => $_clearField(15);

  @$pb.TagNumber(16)
  $core.String get fileUrl => $_getSZ(15);
  @$pb.TagNumber(16)
  set fileUrl($core.String value) => $_setString(15, value);
  @$pb.TagNumber(16)
  $core.bool hasFileUrl() => $_has(15);
  @$pb.TagNumber(16)
  void clearFileUrl() => $_clearField(16);

  @$pb.TagNumber(17)
  $core.String get fileSha256 => $_getSZ(16);
  @$pb.TagNumber(17)
  set fileSha256($core.String value) => $_setString(16, value);
  @$pb.TagNumber(17)
  $core.bool hasFileSha256() => $_has(16);
  @$pb.TagNumber(17)
  void clearFileSha256() => $_clearField(17);

  @$pb.TagNumber(18)
  $core.String get coverFileId => $_getSZ(17);
  @$pb.TagNumber(18)
  set coverFileId($core.String value) => $_setString(17, value);
  @$pb.TagNumber(18)
  $core.bool hasCoverFileId() => $_has(17);
  @$pb.TagNumber(18)
  void clearCoverFileId() => $_clearField(18);

  @$pb.TagNumber(19)
  $core.String get thumbnailUrl => $_getSZ(18);
  @$pb.TagNumber(19)
  set thumbnailUrl($core.String value) => $_setString(18, value);
  @$pb.TagNumber(19)
  $core.bool hasThumbnailUrl() => $_has(18);
  @$pb.TagNumber(19)
  void clearThumbnailUrl() => $_clearField(19);

  @$pb.TagNumber(20)
  $fixnum.Int64 get duration => $_getI64(19);
  @$pb.TagNumber(20)
  set duration($fixnum.Int64 value) => $_setInt64(19, value);
  @$pb.TagNumber(20)
  $core.bool hasDuration() => $_has(19);
  @$pb.TagNumber(20)
  void clearDuration() => $_clearField(20);

  @$pb.TagNumber(21)
  $fixnum.Int64 get width => $_getI64(20);
  @$pb.TagNumber(21)
  set width($fixnum.Int64 value) => $_setInt64(20, value);
  @$pb.TagNumber(21)
  $core.bool hasWidth() => $_has(20);
  @$pb.TagNumber(21)
  void clearWidth() => $_clearField(21);

  @$pb.TagNumber(22)
  $fixnum.Int64 get height => $_getI64(21);
  @$pb.TagNumber(22)
  set height($fixnum.Int64 value) => $_setInt64(21, value);
  @$pb.TagNumber(22)
  $core.bool hasHeight() => $_has(21);
  @$pb.TagNumber(22)
  void clearHeight() => $_clearField(22);

  @$pb.TagNumber(23)
  $fixnum.Int64 get nextCheckAt => $_getI64(22);
  @$pb.TagNumber(23)
  set nextCheckAt($fixnum.Int64 value) => $_setInt64(22, value);
  @$pb.TagNumber(23)
  $core.bool hasNextCheckAt() => $_has(22);
  @$pb.TagNumber(23)
  void clearNextCheckAt() => $_clearField(23);

  @$pb.TagNumber(24)
  $core.bool get direct => $_getBF(23);
  @$pb.TagNumber(24)
  set direct($core.bool value) => $_setBool(23, value);
  @$pb.TagNumber(24)
  $core.bool hasDirect() => $_has(23);
  @$pb.TagNumber(24)
  void clearDirect() => $_clearField(24);

  @$pb.TagNumber(25)
  $fixnum.Int64 get uploadDeadline => $_getI64(24);
  @$pb.TagNumber(25)
  set uploadDeadline($fixnum.Int64 value) => $_setInt64(24, value);
  @$pb.TagNumber(25)
  $core.bool hasUploadDeadline() => $_has(24);
  @$pb.TagNumber(25)
  void clearUploadDeadline() => $_clearField(25);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
