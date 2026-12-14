// This is a generated file - do not edit.
//
// Generated from timeline/model.proto.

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

class ModelClock extends $pb.GeneratedMessage {
  factory ModelClock({
    $core.String? recordKey,
    $core.List<$core.int>? secret,
    $fixnum.Int64? latestSeq,
  }) {
    final result = ModelClock._();
    if (recordKey != null) result.recordKey = recordKey;
    if (secret != null) result.secret = secret;
    if (latestSeq != null) result.latestSeq = latestSeq;
    return result;
  }

  ModelClock._();

  factory ModelClock.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelClock()..mergeFromBuffer(data, registry);
  factory ModelClock.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelClock()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelClock',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelClock.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'secret', $pb.PbFieldType.OY)
    ..aInt64(3, _omitFieldNames ? '' : 'latestSeq')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelClock clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelClock copyWith(void Function(ModelClock) updates) =>
      super.copyWith((message) => updates(message as ModelClock)) as ModelClock;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelClock() / ModelClock.new instead')
  static ModelClock create() => ModelClock._();
  static $pb.GeneratedMessage $_createMessage() => ModelClock._();
  @$core.override
  ModelClock createEmptyInstance() => ModelClock._();
  @$core.pragma('dart2js:noInline')
  static ModelClock getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelClock>(ModelClock.$_createMessage);
  static ModelClock? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get secret => $_getN(1);
  @$pb.TagNumber(2)
  set secret($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSecret() => $_has(1);
  @$pb.TagNumber(2)
  void clearSecret() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get latestSeq => $_getI64(2);
  @$pb.TagNumber(3)
  set latestSeq($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLatestSeq() => $_has(2);
  @$pb.TagNumber(3)
  void clearLatestSeq() => $_clearField(3);
}

class ModelAccount extends $pb.GeneratedMessage {
  factory ModelAccount({
    $fixnum.Int64? ownerId,
    $fixnum.Int64? visibilityWindow,
    $fixnum.Int64? version,
    $fixnum.Int64? updatedAtMs,
    $fixnum.Int64? latestSeq,
    $fixnum.Int64? readThrough,
    $fixnum.Int64? revision,
  }) {
    final result = ModelAccount._();
    if (ownerId != null) result.ownerId = ownerId;
    if (visibilityWindow != null) result.visibilityWindow = visibilityWindow;
    if (version != null) result.version = version;
    if (updatedAtMs != null) result.updatedAtMs = updatedAtMs;
    if (latestSeq != null) result.latestSeq = latestSeq;
    if (readThrough != null) result.readThrough = readThrough;
    if (revision != null) result.revision = revision;
    return result;
  }

  ModelAccount._();

  factory ModelAccount.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelAccount()..mergeFromBuffer(data, registry);
  factory ModelAccount.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelAccount()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelAccount',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelAccount.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'ownerId')
    ..aInt64(2, _omitFieldNames ? '' : 'visibilityWindow')
    ..aInt64(3, _omitFieldNames ? '' : 'version')
    ..aInt64(4, _omitFieldNames ? '' : 'updatedAtMs')
    ..aInt64(5, _omitFieldNames ? '' : 'latestSeq')
    ..aInt64(6, _omitFieldNames ? '' : 'readThrough')
    ..aInt64(7, _omitFieldNames ? '' : 'revision')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelAccount clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelAccount copyWith(void Function(ModelAccount) updates) =>
      super.copyWith((message) => updates(message as ModelAccount))
          as ModelAccount;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelAccount() / ModelAccount.new instead')
  static ModelAccount create() => ModelAccount._();
  static $pb.GeneratedMessage $_createMessage() => ModelAccount._();
  @$core.override
  ModelAccount createEmptyInstance() => ModelAccount._();
  @$core.pragma('dart2js:noInline')
  static ModelAccount getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelAccount>(
          ModelAccount.$_createMessage);
  static ModelAccount? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get ownerId => $_getI64(0);
  @$pb.TagNumber(1)
  set ownerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOwnerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearOwnerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get visibilityWindow => $_getI64(1);
  @$pb.TagNumber(2)
  set visibilityWindow($fixnum.Int64 value) => $_setInt64(1, value);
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

  @$pb.TagNumber(4)
  $fixnum.Int64 get updatedAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set updatedAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUpdatedAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearUpdatedAtMs() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get latestSeq => $_getI64(4);
  @$pb.TagNumber(5)
  set latestSeq($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLatestSeq() => $_has(4);
  @$pb.TagNumber(5)
  void clearLatestSeq() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get readThrough => $_getI64(5);
  @$pb.TagNumber(6)
  set readThrough($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasReadThrough() => $_has(5);
  @$pb.TagNumber(6)
  void clearReadThrough() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get revision => $_getI64(6);
  @$pb.TagNumber(7)
  set revision($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRevision() => $_has(6);
  @$pb.TagNumber(7)
  void clearRevision() => $_clearField(7);
}

class ModelPermission extends $pb.GeneratedMessage {
  factory ModelPermission({
    $core.String? recordKey,
    $fixnum.Int64? ownerId,
    $fixnum.Int64? peerId,
    $core.bool? allowView,
    $fixnum.Int64? version,
    $fixnum.Int64? updatedAtMs,
  }) {
    final result = ModelPermission._();
    if (recordKey != null) result.recordKey = recordKey;
    if (ownerId != null) result.ownerId = ownerId;
    if (peerId != null) result.peerId = peerId;
    if (allowView != null) result.allowView = allowView;
    if (version != null) result.version = version;
    if (updatedAtMs != null) result.updatedAtMs = updatedAtMs;
    return result;
  }

  ModelPermission._();

  factory ModelPermission.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPermission()..mergeFromBuffer(data, registry);
  factory ModelPermission.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPermission()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPermission',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelPermission.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aInt64(2, _omitFieldNames ? '' : 'ownerId')
    ..aInt64(3, _omitFieldNames ? '' : 'peerId')
    ..aOB(4, _omitFieldNames ? '' : 'allowView')
    ..aInt64(5, _omitFieldNames ? '' : 'version')
    ..aInt64(6, _omitFieldNames ? '' : 'updatedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPermission clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPermission copyWith(void Function(ModelPermission) updates) =>
      super.copyWith((message) => updates(message as ModelPermission))
          as ModelPermission;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelPermission() / ModelPermission.new instead')
  static ModelPermission create() => ModelPermission._();
  static $pb.GeneratedMessage $_createMessage() => ModelPermission._();
  @$core.override
  ModelPermission createEmptyInstance() => ModelPermission._();
  @$core.pragma('dart2js:noInline')
  static ModelPermission getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelPermission>(
          ModelPermission.$_createMessage);
  static ModelPermission? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get ownerId => $_getI64(1);
  @$pb.TagNumber(2)
  set ownerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOwnerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwnerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get peerId => $_getI64(2);
  @$pb.TagNumber(3)
  set peerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeerId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get allowView => $_getBF(3);
  @$pb.TagNumber(4)
  set allowView($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAllowView() => $_has(3);
  @$pb.TagNumber(4)
  void clearAllowView() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get version => $_getI64(4);
  @$pb.TagNumber(5)
  set version($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get updatedAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set updatedAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasUpdatedAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearUpdatedAtMs() => $_clearField(6);
}

class ModelPost extends $pb.GeneratedMessage {
  factory ModelPost({
    $core.String? postId,
    $fixnum.Int64? authorId,
    $fixnum.Int64? publishedAtMs,
    $core.String? sortKey,
    $fixnum.Int64? publishedSeq,
    $fixnum.Int64? revokedAtMs,
    $fixnum.Int64? version,
    $core.List<$core.int>? content,
    $fixnum.Int64? interactionSeq,
  }) {
    final result = ModelPost._();
    if (postId != null) result.postId = postId;
    if (authorId != null) result.authorId = authorId;
    if (publishedAtMs != null) result.publishedAtMs = publishedAtMs;
    if (sortKey != null) result.sortKey = sortKey;
    if (publishedSeq != null) result.publishedSeq = publishedSeq;
    if (revokedAtMs != null) result.revokedAtMs = revokedAtMs;
    if (version != null) result.version = version;
    if (content != null) result.content = content;
    if (interactionSeq != null) result.interactionSeq = interactionSeq;
    return result;
  }

  ModelPost._();

  factory ModelPost.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPost()..mergeFromBuffer(data, registry);
  factory ModelPost.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelPost()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelPost',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelPost.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'postId')
    ..aInt64(2, _omitFieldNames ? '' : 'authorId')
    ..aInt64(3, _omitFieldNames ? '' : 'publishedAtMs')
    ..aOS(4, _omitFieldNames ? '' : 'sortKey')
    ..aInt64(5, _omitFieldNames ? '' : 'publishedSeq')
    ..aInt64(6, _omitFieldNames ? '' : 'revokedAtMs')
    ..aInt64(7, _omitFieldNames ? '' : 'version')
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aInt64(9, _omitFieldNames ? '' : 'interactionSeq')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPost clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelPost copyWith(void Function(ModelPost) updates) =>
      super.copyWith((message) => updates(message as ModelPost)) as ModelPost;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelPost() / ModelPost.new instead')
  static ModelPost create() => ModelPost._();
  static $pb.GeneratedMessage $_createMessage() => ModelPost._();
  @$core.override
  ModelPost createEmptyInstance() => ModelPost._();
  @$core.pragma('dart2js:noInline')
  static ModelPost getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelPost>(ModelPost.$_createMessage);
  static ModelPost? _defaultInstance;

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
  $core.String get sortKey => $_getSZ(3);
  @$pb.TagNumber(4)
  set sortKey($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSortKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearSortKey() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get publishedSeq => $_getI64(4);
  @$pb.TagNumber(5)
  set publishedSeq($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPublishedSeq() => $_has(4);
  @$pb.TagNumber(5)
  void clearPublishedSeq() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get revokedAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set revokedAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRevokedAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearRevokedAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get version => $_getI64(6);
  @$pb.TagNumber(7)
  set version($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get content => $_getN(7);
  @$pb.TagNumber(8)
  set content($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(8)
  $core.bool hasContent() => $_has(7);
  @$pb.TagNumber(8)
  void clearContent() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get interactionSeq => $_getI64(8);
  @$pb.TagNumber(9)
  set interactionSeq($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasInteractionSeq() => $_has(8);
  @$pb.TagNumber(9)
  void clearInteractionSeq() => $_clearField(9);
}

class ModelReference extends $pb.GeneratedMessage {
  factory ModelReference({
    $core.String? recordKey,
    $core.String? postId,
    $core.String? resourceId,
    $core.String? purpose,
    $fixnum.Int64? position,
  }) {
    final result = ModelReference._();
    if (recordKey != null) result.recordKey = recordKey;
    if (postId != null) result.postId = postId;
    if (resourceId != null) result.resourceId = resourceId;
    if (purpose != null) result.purpose = purpose;
    if (position != null) result.position = position;
    return result;
  }

  ModelReference._();

  factory ModelReference.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelReference()..mergeFromBuffer(data, registry);
  factory ModelReference.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelReference()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelReference',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelReference.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..aOS(3, _omitFieldNames ? '' : 'resourceId')
    ..aOS(4, _omitFieldNames ? '' : 'purpose')
    ..aInt64(5, _omitFieldNames ? '' : 'position')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelReference clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelReference copyWith(void Function(ModelReference) updates) =>
      super.copyWith((message) => updates(message as ModelReference))
          as ModelReference;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelReference() / ModelReference.new instead')
  static ModelReference create() => ModelReference._();
  static $pb.GeneratedMessage $_createMessage() => ModelReference._();
  @$core.override
  ModelReference createEmptyInstance() => ModelReference._();
  @$core.pragma('dart2js:noInline')
  static ModelReference getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelReference>(
          ModelReference.$_createMessage);
  static ModelReference? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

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

  @$pb.TagNumber(4)
  $core.String get purpose => $_getSZ(3);
  @$pb.TagNumber(4)
  set purpose($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPurpose() => $_has(3);
  @$pb.TagNumber(4)
  void clearPurpose() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get position => $_getI64(4);
  @$pb.TagNumber(5)
  set position($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPosition() => $_has(4);
  @$pb.TagNumber(5)
  void clearPosition() => $_clearField(5);
}

class ModelInteraction extends $pb.GeneratedMessage {
  factory ModelInteraction({
    $core.String? recordKey,
    $core.String? postId,
    $fixnum.Int64? actorId,
    $core.String? kind,
    $fixnum.Int64? seq,
    $fixnum.Int64? createdAtMs,
    $core.String? contentText,
    $core.bool? active,
    $core.String? notificationId,
  }) {
    final result = ModelInteraction._();
    if (recordKey != null) result.recordKey = recordKey;
    if (postId != null) result.postId = postId;
    if (actorId != null) result.actorId = actorId;
    if (kind != null) result.kind = kind;
    if (seq != null) result.seq = seq;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (contentText != null) result.contentText = contentText;
    if (active != null) result.active = active;
    if (notificationId != null) result.notificationId = notificationId;
    return result;
  }

  ModelInteraction._();

  factory ModelInteraction.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInteraction()..mergeFromBuffer(data, registry);
  factory ModelInteraction.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelInteraction()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelInteraction',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelInteraction.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aOS(2, _omitFieldNames ? '' : 'postId')
    ..aInt64(3, _omitFieldNames ? '' : 'actorId')
    ..aOS(4, _omitFieldNames ? '' : 'kind')
    ..aInt64(5, _omitFieldNames ? '' : 'seq')
    ..aInt64(6, _omitFieldNames ? '' : 'createdAtMs')
    ..aOS(7, _omitFieldNames ? '' : 'contentText')
    ..aOB(8, _omitFieldNames ? '' : 'active')
    ..aOS(9, _omitFieldNames ? '' : 'notificationId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInteraction clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelInteraction copyWith(void Function(ModelInteraction) updates) =>
      super.copyWith((message) => updates(message as ModelInteraction))
          as ModelInteraction;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelInteraction() / ModelInteraction.new instead')
  static ModelInteraction create() => ModelInteraction._();
  static $pb.GeneratedMessage $_createMessage() => ModelInteraction._();
  @$core.override
  ModelInteraction createEmptyInstance() => ModelInteraction._();
  @$core.pragma('dart2js:noInline')
  static ModelInteraction getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelInteraction>(
          ModelInteraction.$_createMessage);
  static ModelInteraction? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get postId => $_getSZ(1);
  @$pb.TagNumber(2)
  set postId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPostId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPostId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get actorId => $_getI64(2);
  @$pb.TagNumber(3)
  set actorId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasActorId() => $_has(2);
  @$pb.TagNumber(3)
  void clearActorId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get kind => $_getSZ(3);
  @$pb.TagNumber(4)
  set kind($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get seq => $_getI64(4);
  @$pb.TagNumber(5)
  set seq($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSeq() => $_has(4);
  @$pb.TagNumber(5)
  void clearSeq() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get createdAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCreatedAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearCreatedAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get contentText => $_getSZ(6);
  @$pb.TagNumber(7)
  set contentText($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasContentText() => $_has(6);
  @$pb.TagNumber(7)
  void clearContentText() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get active => $_getBF(7);
  @$pb.TagNumber(8)
  set active($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasActive() => $_has(7);
  @$pb.TagNumber(8)
  void clearActive() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get notificationId => $_getSZ(8);
  @$pb.TagNumber(9)
  set notificationId($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasNotificationId() => $_has(8);
  @$pb.TagNumber(9)
  void clearNotificationId() => $_clearField(9);
}

class ModelNotification extends $pb.GeneratedMessage {
  factory ModelNotification({
    $core.String? notificationId,
    $fixnum.Int64? recipientId,
    $fixnum.Int64? seq,
    $core.String? postId,
    $fixnum.Int64? actorId,
    $core.String? kind,
    $core.String? interactionKey,
    $fixnum.Int64? createdAtMs,
    $core.bool? active,
    $fixnum.Int64? friendshipVersion,
    $fixnum.Int64? blockVersion,
    $fixnum.Int64? permissionVersion,
  }) {
    final result = ModelNotification._();
    if (notificationId != null) result.notificationId = notificationId;
    if (recipientId != null) result.recipientId = recipientId;
    if (seq != null) result.seq = seq;
    if (postId != null) result.postId = postId;
    if (actorId != null) result.actorId = actorId;
    if (kind != null) result.kind = kind;
    if (interactionKey != null) result.interactionKey = interactionKey;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (active != null) result.active = active;
    if (friendshipVersion != null) result.friendshipVersion = friendshipVersion;
    if (blockVersion != null) result.blockVersion = blockVersion;
    if (permissionVersion != null) result.permissionVersion = permissionVersion;
    return result;
  }

  ModelNotification._();

  factory ModelNotification.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelNotification()..mergeFromBuffer(data, registry);
  factory ModelNotification.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelNotification()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelNotification',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelNotification.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'notificationId')
    ..aInt64(2, _omitFieldNames ? '' : 'recipientId')
    ..aInt64(3, _omitFieldNames ? '' : 'seq')
    ..aOS(4, _omitFieldNames ? '' : 'postId')
    ..aInt64(5, _omitFieldNames ? '' : 'actorId')
    ..aOS(6, _omitFieldNames ? '' : 'kind')
    ..aOS(7, _omitFieldNames ? '' : 'interactionKey')
    ..aInt64(8, _omitFieldNames ? '' : 'createdAtMs')
    ..aOB(9, _omitFieldNames ? '' : 'active')
    ..aInt64(10, _omitFieldNames ? '' : 'friendshipVersion')
    ..aInt64(11, _omitFieldNames ? '' : 'blockVersion')
    ..aInt64(12, _omitFieldNames ? '' : 'permissionVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelNotification clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelNotification copyWith(void Function(ModelNotification) updates) =>
      super.copyWith((message) => updates(message as ModelNotification))
          as ModelNotification;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelNotification() / ModelNotification.new instead')
  static ModelNotification create() => ModelNotification._();
  static $pb.GeneratedMessage $_createMessage() => ModelNotification._();
  @$core.override
  ModelNotification createEmptyInstance() => ModelNotification._();
  @$core.pragma('dart2js:noInline')
  static ModelNotification getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelNotification>(
          ModelNotification.$_createMessage);
  static ModelNotification? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get notificationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set notificationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNotificationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNotificationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get recipientId => $_getI64(1);
  @$pb.TagNumber(2)
  set recipientId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRecipientId() => $_has(1);
  @$pb.TagNumber(2)
  void clearRecipientId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get seq => $_getI64(2);
  @$pb.TagNumber(3)
  set seq($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSeq() => $_has(2);
  @$pb.TagNumber(3)
  void clearSeq() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get postId => $_getSZ(3);
  @$pb.TagNumber(4)
  set postId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPostId() => $_has(3);
  @$pb.TagNumber(4)
  void clearPostId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get actorId => $_getI64(4);
  @$pb.TagNumber(5)
  set actorId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasActorId() => $_has(4);
  @$pb.TagNumber(5)
  void clearActorId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get kind => $_getSZ(5);
  @$pb.TagNumber(6)
  set kind($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasKind() => $_has(5);
  @$pb.TagNumber(6)
  void clearKind() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get interactionKey => $_getSZ(6);
  @$pb.TagNumber(7)
  set interactionKey($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasInteractionKey() => $_has(6);
  @$pb.TagNumber(7)
  void clearInteractionKey() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get createdAtMs => $_getI64(7);
  @$pb.TagNumber(8)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasCreatedAtMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearCreatedAtMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get active => $_getBF(8);
  @$pb.TagNumber(9)
  set active($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasActive() => $_has(8);
  @$pb.TagNumber(9)
  void clearActive() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get friendshipVersion => $_getI64(9);
  @$pb.TagNumber(10)
  set friendshipVersion($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasFriendshipVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearFriendshipVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get blockVersion => $_getI64(10);
  @$pb.TagNumber(11)
  set blockVersion($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasBlockVersion() => $_has(10);
  @$pb.TagNumber(11)
  void clearBlockVersion() => $_clearField(11);

  @$pb.TagNumber(12)
  $fixnum.Int64 get permissionVersion => $_getI64(11);
  @$pb.TagNumber(12)
  set permissionVersion($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasPermissionVersion() => $_has(11);
  @$pb.TagNumber(12)
  void clearPermissionVersion() => $_clearField(12);
}

class ModelOperation extends $pb.GeneratedMessage {
  factory ModelOperation({
    $core.String? recordKey,
    $core.String? fingerprint,
    $core.List<$core.int>? result,
  }) {
    final result$ = ModelOperation._();
    if (recordKey != null) result$.recordKey = recordKey;
    if (fingerprint != null) result$.fingerprint = fingerprint;
    if (result != null) result$.result = result;
    return result$;
  }

  ModelOperation._();

  factory ModelOperation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelOperation()..mergeFromBuffer(data, registry);
  factory ModelOperation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelOperation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelOperation',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelOperation.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'recordKey')
    ..aOS(2, _omitFieldNames ? '' : 'fingerprint')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'result', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelOperation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelOperation copyWith(void Function(ModelOperation) updates) =>
      super.copyWith((message) => updates(message as ModelOperation))
          as ModelOperation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelOperation() / ModelOperation.new instead')
  static ModelOperation create() => ModelOperation._();
  static $pb.GeneratedMessage $_createMessage() => ModelOperation._();
  @$core.override
  ModelOperation createEmptyInstance() => ModelOperation._();
  @$core.pragma('dart2js:noInline')
  static ModelOperation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelOperation>(
          ModelOperation.$_createMessage);
  static ModelOperation? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get recordKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set recordKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRecordKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearRecordKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get fingerprint => $_getSZ(1);
  @$pb.TagNumber(2)
  set fingerprint($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasFingerprint() => $_has(1);
  @$pb.TagNumber(2)
  void clearFingerprint() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get result => $_getN(2);
  @$pb.TagNumber(3)
  set result($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasResult() => $_has(2);
  @$pb.TagNumber(3)
  void clearResult() => $_clearField(3);
}

class ModelOutbox extends $pb.GeneratedMessage {
  factory ModelOutbox({
    $core.String? eventId,
    $core.String? eventType,
    $fixnum.Int64? recipientId,
    $fixnum.Int64? authorId,
    $core.String? postId,
    $core.String? notificationId,
    $fixnum.Int64? dueAtMs,
  }) {
    final result = ModelOutbox._();
    if (eventId != null) result.eventId = eventId;
    if (eventType != null) result.eventType = eventType;
    if (recipientId != null) result.recipientId = recipientId;
    if (authorId != null) result.authorId = authorId;
    if (postId != null) result.postId = postId;
    if (notificationId != null) result.notificationId = notificationId;
    if (dueAtMs != null) result.dueAtMs = dueAtMs;
    return result;
  }

  ModelOutbox._();

  factory ModelOutbox.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelOutbox()..mergeFromBuffer(data, registry);
  factory ModelOutbox.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelOutbox()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelOutbox',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.timeline'),
      createEmptyInstance: ModelOutbox.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'eventId')
    ..aOS(2, _omitFieldNames ? '' : 'eventType')
    ..aInt64(3, _omitFieldNames ? '' : 'recipientId')
    ..aInt64(4, _omitFieldNames ? '' : 'authorId')
    ..aOS(5, _omitFieldNames ? '' : 'postId')
    ..aOS(6, _omitFieldNames ? '' : 'notificationId')
    ..aInt64(7, _omitFieldNames ? '' : 'dueAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelOutbox clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelOutbox copyWith(void Function(ModelOutbox) updates) =>
      super.copyWith((message) => updates(message as ModelOutbox))
          as ModelOutbox;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelOutbox() / ModelOutbox.new instead')
  static ModelOutbox create() => ModelOutbox._();
  static $pb.GeneratedMessage $_createMessage() => ModelOutbox._();
  @$core.override
  ModelOutbox createEmptyInstance() => ModelOutbox._();
  @$core.pragma('dart2js:noInline')
  static ModelOutbox getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelOutbox>(
          ModelOutbox.$_createMessage);
  static ModelOutbox? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get eventId => $_getSZ(0);
  @$pb.TagNumber(1)
  set eventId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEventId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEventId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get eventType => $_getSZ(1);
  @$pb.TagNumber(2)
  set eventType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEventType() => $_has(1);
  @$pb.TagNumber(2)
  void clearEventType() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get recipientId => $_getI64(2);
  @$pb.TagNumber(3)
  set recipientId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRecipientId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRecipientId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get authorId => $_getI64(3);
  @$pb.TagNumber(4)
  set authorId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAuthorId() => $_has(3);
  @$pb.TagNumber(4)
  void clearAuthorId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get postId => $_getSZ(4);
  @$pb.TagNumber(5)
  set postId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPostId() => $_has(4);
  @$pb.TagNumber(5)
  void clearPostId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get notificationId => $_getSZ(5);
  @$pb.TagNumber(6)
  set notificationId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNotificationId() => $_has(5);
  @$pb.TagNumber(6)
  void clearNotificationId() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get dueAtMs => $_getI64(6);
  @$pb.TagNumber(7)
  set dueAtMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDueAtMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearDueAtMs() => $_clearField(7);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
