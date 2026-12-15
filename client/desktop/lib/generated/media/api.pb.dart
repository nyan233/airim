// This is a generated file - do not edit.
//
// Generated from media/api.proto.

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

import '../common/error.pb.dart' as $0;
import 'api.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class Asset extends $pb.GeneratedMessage {
  factory Asset({
    $core.String? resourceId,
    $fixnum.Int64? size,
    $core.String? mediaType,
    $core.String? filename,
    Mode? mode,
    $core.bool? ready,
    $fixnum.Int64? chunkSize,
  }) {
    final result = Asset._();
    if (resourceId != null) result.resourceId = resourceId;
    if (size != null) result.size = size;
    if (mediaType != null) result.mediaType = mediaType;
    if (filename != null) result.filename = filename;
    if (mode != null) result.mode = mode;
    if (ready != null) result.ready = ready;
    if (chunkSize != null) result.chunkSize = chunkSize;
    return result;
  }

  Asset._();

  factory Asset.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Asset()..mergeFromBuffer(data, registry);
  factory Asset.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Asset()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Asset',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: Asset.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'resourceId')
    ..aInt64(2, _omitFieldNames ? '' : 'size')
    ..aOS(3, _omitFieldNames ? '' : 'mediaType')
    ..aOS(4, _omitFieldNames ? '' : 'filename')
    ..aE<Mode>(5, _omitFieldNames ? '' : 'mode', enumValues: Mode.values)
    ..aOB(6, _omitFieldNames ? '' : 'ready')
    ..aInt64(7, _omitFieldNames ? '' : 'chunkSize')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Asset clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Asset copyWith(void Function(Asset) updates) =>
      super.copyWith((message) => updates(message as Asset)) as Asset;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Asset() / Asset.new instead')
  static Asset create() => Asset._();
  static $pb.GeneratedMessage $_createMessage() => Asset._();
  @$core.override
  Asset createEmptyInstance() => Asset._();
  @$core.pragma('dart2js:noInline')
  static Asset getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Asset>(Asset.$_createMessage);
  static Asset? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get resourceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set resourceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasResourceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearResourceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get size => $_getI64(1);
  @$pb.TagNumber(2)
  set size($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSize() => $_has(1);
  @$pb.TagNumber(2)
  void clearSize() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get mediaType => $_getSZ(2);
  @$pb.TagNumber(3)
  set mediaType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMediaType() => $_has(2);
  @$pb.TagNumber(3)
  void clearMediaType() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get filename => $_getSZ(3);
  @$pb.TagNumber(4)
  set filename($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFilename() => $_has(3);
  @$pb.TagNumber(4)
  void clearFilename() => $_clearField(4);

  @$pb.TagNumber(5)
  Mode get mode => $_getN(4);
  @$pb.TagNumber(5)
  set mode(Mode value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasMode() => $_has(4);
  @$pb.TagNumber(5)
  void clearMode() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get ready => $_getBF(5);
  @$pb.TagNumber(6)
  set ready($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasReady() => $_has(5);
  @$pb.TagNumber(6)
  void clearReady() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get chunkSize => $_getI64(6);
  @$pb.TagNumber(7)
  set chunkSize($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasChunkSize() => $_has(6);
  @$pb.TagNumber(7)
  void clearChunkSize() => $_clearField(7);
}

class BeginUploadRequest extends $pb.GeneratedMessage {
  factory BeginUploadRequest({
    $core.String? sessionToken,
    $core.String? requestId,
    $fixnum.Int64? size,
    $core.String? mediaType,
    $core.String? filename,
    Mode? mode,
  }) {
    final result = BeginUploadRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (requestId != null) result.requestId = requestId;
    if (size != null) result.size = size;
    if (mediaType != null) result.mediaType = mediaType;
    if (filename != null) result.filename = filename;
    if (mode != null) result.mode = mode;
    return result;
  }

  BeginUploadRequest._();

  factory BeginUploadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BeginUploadRequest()..mergeFromBuffer(data, registry);
  factory BeginUploadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BeginUploadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BeginUploadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: BeginUploadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'requestId')
    ..aInt64(3, _omitFieldNames ? '' : 'size')
    ..aOS(4, _omitFieldNames ? '' : 'mediaType')
    ..aOS(5, _omitFieldNames ? '' : 'filename')
    ..aE<Mode>(6, _omitFieldNames ? '' : 'mode', enumValues: Mode.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BeginUploadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BeginUploadRequest copyWith(void Function(BeginUploadRequest) updates) =>
      super.copyWith((message) => updates(message as BeginUploadRequest))
          as BeginUploadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BeginUploadRequest() / BeginUploadRequest.new instead')
  static BeginUploadRequest create() => BeginUploadRequest._();
  static $pb.GeneratedMessage $_createMessage() => BeginUploadRequest._();
  @$core.override
  BeginUploadRequest createEmptyInstance() => BeginUploadRequest._();
  @$core.pragma('dart2js:noInline')
  static BeginUploadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BeginUploadRequest>(
          BeginUploadRequest.$_createMessage);
  static BeginUploadRequest? _defaultInstance;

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
  $fixnum.Int64 get size => $_getI64(2);
  @$pb.TagNumber(3)
  set size($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSize() => $_has(2);
  @$pb.TagNumber(3)
  void clearSize() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get mediaType => $_getSZ(3);
  @$pb.TagNumber(4)
  set mediaType($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMediaType() => $_has(3);
  @$pb.TagNumber(4)
  void clearMediaType() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get filename => $_getSZ(4);
  @$pb.TagNumber(5)
  set filename($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasFilename() => $_has(4);
  @$pb.TagNumber(5)
  void clearFilename() => $_clearField(5);

  @$pb.TagNumber(6)
  Mode get mode => $_getN(5);
  @$pb.TagNumber(6)
  set mode(Mode value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasMode() => $_has(5);
  @$pb.TagNumber(6)
  void clearMode() => $_clearField(6);
}

class UploadChunkRequest extends $pb.GeneratedMessage {
  factory UploadChunkRequest({
    $core.String? sessionToken,
    $core.String? resourceId,
    $fixnum.Int64? index,
    $core.List<$core.int>? data,
  }) {
    final result = UploadChunkRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (resourceId != null) result.resourceId = resourceId;
    if (index != null) result.index = index;
    if (data != null) result.data = data;
    return result;
  }

  UploadChunkRequest._();

  factory UploadChunkRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadChunkRequest()..mergeFromBuffer(data, registry);
  factory UploadChunkRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadChunkRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadChunkRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: UploadChunkRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'resourceId')
    ..aInt64(3, _omitFieldNames ? '' : 'index')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadChunkRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadChunkRequest copyWith(void Function(UploadChunkRequest) updates) =>
      super.copyWith((message) => updates(message as UploadChunkRequest))
          as UploadChunkRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadChunkRequest() / UploadChunkRequest.new instead')
  static UploadChunkRequest create() => UploadChunkRequest._();
  static $pb.GeneratedMessage $_createMessage() => UploadChunkRequest._();
  @$core.override
  UploadChunkRequest createEmptyInstance() => UploadChunkRequest._();
  @$core.pragma('dart2js:noInline')
  static UploadChunkRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UploadChunkRequest>(
          UploadChunkRequest.$_createMessage);
  static UploadChunkRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get resourceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set resourceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasResourceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearResourceId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get index => $_getI64(2);
  @$pb.TagNumber(3)
  set index($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIndex() => $_has(2);
  @$pb.TagNumber(3)
  void clearIndex() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get data => $_getN(3);
  @$pb.TagNumber(4)
  set data($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasData() => $_has(3);
  @$pb.TagNumber(4)
  void clearData() => $_clearField(4);
}

class CompleteUploadRequest extends $pb.GeneratedMessage {
  factory CompleteUploadRequest({
    $core.String? sessionToken,
    $core.String? resourceId,
  }) {
    final result = CompleteUploadRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (resourceId != null) result.resourceId = resourceId;
    return result;
  }

  CompleteUploadRequest._();

  factory CompleteUploadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CompleteUploadRequest()..mergeFromBuffer(data, registry);
  factory CompleteUploadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CompleteUploadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CompleteUploadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: CompleteUploadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'resourceId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CompleteUploadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CompleteUploadRequest copyWith(
          void Function(CompleteUploadRequest) updates) =>
      super.copyWith((message) => updates(message as CompleteUploadRequest))
          as CompleteUploadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CompleteUploadRequest() / CompleteUploadRequest.new instead')
  static CompleteUploadRequest create() => CompleteUploadRequest._();
  static $pb.GeneratedMessage $_createMessage() => CompleteUploadRequest._();
  @$core.override
  CompleteUploadRequest createEmptyInstance() => CompleteUploadRequest._();
  @$core.pragma('dart2js:noInline')
  static CompleteUploadRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CompleteUploadRequest>(
          CompleteUploadRequest.$_createMessage);
  static CompleteUploadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get resourceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set resourceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasResourceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearResourceId() => $_clearField(2);
}

class UploadResponse extends $pb.GeneratedMessage {
  factory UploadResponse({
    $0.Status? status,
    Asset? asset,
    $fixnum.Int64? nextChunk,
  }) {
    final result = UploadResponse._();
    if (status != null) result.status = status;
    if (asset != null) result.asset = asset;
    if (nextChunk != null) result.nextChunk = nextChunk;
    return result;
  }

  UploadResponse._();

  factory UploadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadResponse()..mergeFromBuffer(data, registry);
  factory UploadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: UploadResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Asset>(2, _omitFieldNames ? '' : 'asset',
        subBuilder: Asset.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextChunk')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadResponse copyWith(void Function(UploadResponse) updates) =>
      super.copyWith((message) => updates(message as UploadResponse))
          as UploadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadResponse() / UploadResponse.new instead')
  static UploadResponse create() => UploadResponse._();
  static $pb.GeneratedMessage $_createMessage() => UploadResponse._();
  @$core.override
  UploadResponse createEmptyInstance() => UploadResponse._();
  @$core.pragma('dart2js:noInline')
  static UploadResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UploadResponse>(
          UploadResponse.$_createMessage);
  static UploadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  Asset get asset => $_getN(1);
  @$pb.TagNumber(2)
  set asset(Asset value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasAsset() => $_has(1);
  @$pb.TagNumber(2)
  void clearAsset() => $_clearField(2);
  @$pb.TagNumber(2)
  Asset ensureAsset() => $_ensure(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextChunk => $_getI64(2);
  @$pb.TagNumber(3)
  set nextChunk($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextChunk() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextChunk() => $_clearField(3);
}

class BotUploadRequest extends $pb.GeneratedMessage {
  factory BotUploadRequest({
    $fixnum.Int64? botUserId,
    BeginUploadRequest? begin,
    UploadChunkRequest? chunk,
    CompleteUploadRequest? complete,
  }) {
    final result = BotUploadRequest._();
    if (botUserId != null) result.botUserId = botUserId;
    if (begin != null) result.begin = begin;
    if (chunk != null) result.chunk = chunk;
    if (complete != null) result.complete = complete;
    return result;
  }

  BotUploadRequest._();

  factory BotUploadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotUploadRequest()..mergeFromBuffer(data, registry);
  factory BotUploadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BotUploadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BotUploadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: BotUploadRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'botUserId')
    ..aOM<BeginUploadRequest>(2, _omitFieldNames ? '' : 'begin',
        subBuilder: BeginUploadRequest.$_createMessage)
    ..aOM<UploadChunkRequest>(3, _omitFieldNames ? '' : 'chunk',
        subBuilder: UploadChunkRequest.$_createMessage)
    ..aOM<CompleteUploadRequest>(4, _omitFieldNames ? '' : 'complete',
        subBuilder: CompleteUploadRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotUploadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BotUploadRequest copyWith(void Function(BotUploadRequest) updates) =>
      super.copyWith((message) => updates(message as BotUploadRequest))
          as BotUploadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BotUploadRequest() / BotUploadRequest.new instead')
  static BotUploadRequest create() => BotUploadRequest._();
  static $pb.GeneratedMessage $_createMessage() => BotUploadRequest._();
  @$core.override
  BotUploadRequest createEmptyInstance() => BotUploadRequest._();
  @$core.pragma('dart2js:noInline')
  static BotUploadRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BotUploadRequest>(
          BotUploadRequest.$_createMessage);
  static BotUploadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get botUserId => $_getI64(0);
  @$pb.TagNumber(1)
  set botUserId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBotUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearBotUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  BeginUploadRequest get begin => $_getN(1);
  @$pb.TagNumber(2)
  set begin(BeginUploadRequest value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasBegin() => $_has(1);
  @$pb.TagNumber(2)
  void clearBegin() => $_clearField(2);
  @$pb.TagNumber(2)
  BeginUploadRequest ensureBegin() => $_ensure(1);

  @$pb.TagNumber(3)
  UploadChunkRequest get chunk => $_getN(2);
  @$pb.TagNumber(3)
  set chunk(UploadChunkRequest value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasChunk() => $_has(2);
  @$pb.TagNumber(3)
  void clearChunk() => $_clearField(3);
  @$pb.TagNumber(3)
  UploadChunkRequest ensureChunk() => $_ensure(2);

  @$pb.TagNumber(4)
  CompleteUploadRequest get complete => $_getN(3);
  @$pb.TagNumber(4)
  set complete(CompleteUploadRequest value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasComplete() => $_has(3);
  @$pb.TagNumber(4)
  void clearComplete() => $_clearField(4);
  @$pb.TagNumber(4)
  CompleteUploadRequest ensureComplete() => $_ensure(3);
}

class DownloadRequest extends $pb.GeneratedMessage {
  factory DownloadRequest({
    $core.String? sessionToken,
    $core.String? resourceId,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? msgId,
    $core.String? postId,
  }) {
    final result = DownloadRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (resourceId != null) result.resourceId = resourceId;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (msgId != null) result.msgId = msgId;
    if (postId != null) result.postId = postId;
    return result;
  }

  DownloadRequest._();

  factory DownloadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadRequest()..mergeFromBuffer(data, registry);
  factory DownloadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: DownloadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'resourceId')
    ..aInt64(3, _omitFieldNames ? '' : 'peerId')
    ..aOS(4, _omitFieldNames ? '' : 'groupId')
    ..aInt64(5, _omitFieldNames ? '' : 'msgId')
    ..aOS(6, _omitFieldNames ? '' : 'postId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadRequest copyWith(void Function(DownloadRequest) updates) =>
      super.copyWith((message) => updates(message as DownloadRequest))
          as DownloadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DownloadRequest() / DownloadRequest.new instead')
  static DownloadRequest create() => DownloadRequest._();
  static $pb.GeneratedMessage $_createMessage() => DownloadRequest._();
  @$core.override
  DownloadRequest createEmptyInstance() => DownloadRequest._();
  @$core.pragma('dart2js:noInline')
  static DownloadRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DownloadRequest>(
          DownloadRequest.$_createMessage);
  static DownloadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get resourceId => $_getSZ(1);
  @$pb.TagNumber(2)
  set resourceId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasResourceId() => $_has(1);
  @$pb.TagNumber(2)
  void clearResourceId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get peerId => $_getI64(2);
  @$pb.TagNumber(3)
  set peerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeerId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get groupId => $_getSZ(3);
  @$pb.TagNumber(4)
  set groupId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGroupId() => $_has(3);
  @$pb.TagNumber(4)
  void clearGroupId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get msgId => $_getI64(4);
  @$pb.TagNumber(5)
  set msgId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMsgId() => $_has(4);
  @$pb.TagNumber(5)
  void clearMsgId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get postId => $_getSZ(5);
  @$pb.TagNumber(6)
  set postId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPostId() => $_has(5);
  @$pb.TagNumber(6)
  void clearPostId() => $_clearField(6);
}

class DownloadChunkRequest extends $pb.GeneratedMessage {
  factory DownloadChunkRequest({
    DownloadRequest? resource,
    $fixnum.Int64? index,
    $core.String? sessionToken,
  }) {
    final result = DownloadChunkRequest._();
    if (resource != null) result.resource = resource;
    if (index != null) result.index = index;
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  DownloadChunkRequest._();

  factory DownloadChunkRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadChunkRequest()..mergeFromBuffer(data, registry);
  factory DownloadChunkRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadChunkRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadChunkRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: DownloadChunkRequest.$_createMessage)
    ..aOM<DownloadRequest>(1, _omitFieldNames ? '' : 'resource',
        subBuilder: DownloadRequest.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'index')
    ..aOS(3, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadChunkRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadChunkRequest copyWith(void Function(DownloadChunkRequest) updates) =>
      super.copyWith((message) => updates(message as DownloadChunkRequest))
          as DownloadChunkRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DownloadChunkRequest() / DownloadChunkRequest.new instead')
  static DownloadChunkRequest create() => DownloadChunkRequest._();
  static $pb.GeneratedMessage $_createMessage() => DownloadChunkRequest._();
  @$core.override
  DownloadChunkRequest createEmptyInstance() => DownloadChunkRequest._();
  @$core.pragma('dart2js:noInline')
  static DownloadChunkRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DownloadChunkRequest>(
          DownloadChunkRequest.$_createMessage);
  static DownloadChunkRequest? _defaultInstance;

  @$pb.TagNumber(1)
  DownloadRequest get resource => $_getN(0);
  @$pb.TagNumber(1)
  set resource(DownloadRequest value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasResource() => $_has(0);
  @$pb.TagNumber(1)
  void clearResource() => $_clearField(1);
  @$pb.TagNumber(1)
  DownloadRequest ensureResource() => $_ensure(0);

  @$pb.TagNumber(2)
  $fixnum.Int64 get index => $_getI64(1);
  @$pb.TagNumber(2)
  set index($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIndex() => $_has(1);
  @$pb.TagNumber(2)
  void clearIndex() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get sessionToken => $_getSZ(2);
  @$pb.TagNumber(3)
  set sessionToken($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSessionToken() => $_has(2);
  @$pb.TagNumber(3)
  void clearSessionToken() => $_clearField(3);
}

class AssetResponse extends $pb.GeneratedMessage {
  factory AssetResponse({
    $0.Status? status,
    Asset? asset,
  }) {
    final result = AssetResponse._();
    if (status != null) result.status = status;
    if (asset != null) result.asset = asset;
    return result;
  }

  AssetResponse._();

  factory AssetResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetResponse()..mergeFromBuffer(data, registry);
  factory AssetResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssetResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: AssetResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Asset>(2, _omitFieldNames ? '' : 'asset',
        subBuilder: Asset.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetResponse copyWith(void Function(AssetResponse) updates) =>
      super.copyWith((message) => updates(message as AssetResponse))
          as AssetResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssetResponse() / AssetResponse.new instead')
  static AssetResponse create() => AssetResponse._();
  static $pb.GeneratedMessage $_createMessage() => AssetResponse._();
  @$core.override
  AssetResponse createEmptyInstance() => AssetResponse._();
  @$core.pragma('dart2js:noInline')
  static AssetResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssetResponse>(
          AssetResponse.$_createMessage);
  static AssetResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  Asset get asset => $_getN(1);
  @$pb.TagNumber(2)
  set asset(Asset value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasAsset() => $_has(1);
  @$pb.TagNumber(2)
  void clearAsset() => $_clearField(2);
  @$pb.TagNumber(2)
  Asset ensureAsset() => $_ensure(1);
}

class ChunkResponse extends $pb.GeneratedMessage {
  factory ChunkResponse({
    $0.Status? status,
    $core.List<$core.int>? data,
  }) {
    final result = ChunkResponse._();
    if (status != null) result.status = status;
    if (data != null) result.data = data;
    return result;
  }

  ChunkResponse._();

  factory ChunkResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChunkResponse()..mergeFromBuffer(data, registry);
  factory ChunkResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChunkResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChunkResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: ChunkResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChunkResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChunkResponse copyWith(void Function(ChunkResponse) updates) =>
      super.copyWith((message) => updates(message as ChunkResponse))
          as ChunkResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChunkResponse() / ChunkResponse.new instead')
  static ChunkResponse create() => ChunkResponse._();
  static $pb.GeneratedMessage $_createMessage() => ChunkResponse._();
  @$core.override
  ChunkResponse createEmptyInstance() => ChunkResponse._();
  @$core.pragma('dart2js:noInline')
  static ChunkResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChunkResponse>(
          ChunkResponse.$_createMessage);
  static ChunkResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.List<$core.int> get data => $_getN(1);
  @$pb.TagNumber(2)
  set data($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasData() => $_has(1);
  @$pb.TagNumber(2)
  void clearData() => $_clearField(2);
}

class CheckAttachmentRequest extends $pb.GeneratedMessage {
  factory CheckAttachmentRequest({
    $core.String? resourceId,
    $fixnum.Int64? userId,
  }) {
    final result = CheckAttachmentRequest._();
    if (resourceId != null) result.resourceId = resourceId;
    if (userId != null) result.userId = userId;
    return result;
  }

  CheckAttachmentRequest._();

  factory CheckAttachmentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckAttachmentRequest()..mergeFromBuffer(data, registry);
  factory CheckAttachmentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CheckAttachmentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CheckAttachmentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.media'),
      createEmptyInstance: CheckAttachmentRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'resourceId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckAttachmentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CheckAttachmentRequest copyWith(
          void Function(CheckAttachmentRequest) updates) =>
      super.copyWith((message) => updates(message as CheckAttachmentRequest))
          as CheckAttachmentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CheckAttachmentRequest() / CheckAttachmentRequest.new instead')
  static CheckAttachmentRequest create() => CheckAttachmentRequest._();
  static $pb.GeneratedMessage $_createMessage() => CheckAttachmentRequest._();
  @$core.override
  CheckAttachmentRequest createEmptyInstance() => CheckAttachmentRequest._();
  @$core.pragma('dart2js:noInline')
  static CheckAttachmentRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CheckAttachmentRequest>(
          CheckAttachmentRequest.$_createMessage);
  static CheckAttachmentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get resourceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set resourceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasResourceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearResourceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);
}

class mediaApi {
  final $pb.RpcClient _client;

  mediaApi(this._client);

  $async.Future<UploadResponse> uploadAsBot(
          $pb.ClientContext? ctx, BotUploadRequest request) =>
      _client.invoke<UploadResponse>(
          ctx, 'media', 'UploadAsBot', request, UploadResponse());
  $async.Future<UploadResponse> beginUpload(
          $pb.ClientContext? ctx, BeginUploadRequest request) =>
      _client.invoke<UploadResponse>(
          ctx, 'media', 'BeginUpload', request, UploadResponse());
  $async.Future<UploadResponse> uploadChunk(
          $pb.ClientContext? ctx, UploadChunkRequest request) =>
      _client.invoke<UploadResponse>(
          ctx, 'media', 'UploadChunk', request, UploadResponse());
  $async.Future<UploadResponse> completeUpload(
          $pb.ClientContext? ctx, CompleteUploadRequest request) =>
      _client.invoke<UploadResponse>(
          ctx, 'media', 'CompleteUpload', request, UploadResponse());
  $async.Future<AssetResponse> get(
          $pb.ClientContext? ctx, DownloadRequest request) =>
      _client.invoke<AssetResponse>(
          ctx, 'media', 'Get', request, AssetResponse());
  $async.Future<ChunkResponse> downloadChunk(
          $pb.ClientContext? ctx, DownloadChunkRequest request) =>
      _client.invoke<ChunkResponse>(
          ctx, 'media', 'DownloadChunk', request, ChunkResponse());
  $async.Future<AssetResponse> checkAttachment(
          $pb.ClientContext? ctx, CheckAttachmentRequest request) =>
      _client.invoke<AssetResponse>(
          ctx, 'media', 'CheckAttachment', request, AssetResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
