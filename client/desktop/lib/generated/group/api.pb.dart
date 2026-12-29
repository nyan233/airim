// This is a generated file - do not edit.
//
// Generated from group/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../common/error.pb.dart' as $0;
import 'api.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class BindSubscriptionsRequest extends $pb.GeneratedMessage {
  factory BindSubscriptionsRequest({
    $core.String? sessionToken,
  }) {
    final result = BindSubscriptionsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    return result;
  }

  BindSubscriptionsRequest._();

  factory BindSubscriptionsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BindSubscriptionsRequest()..mergeFromBuffer(data, registry);
  factory BindSubscriptionsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BindSubscriptionsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BindSubscriptionsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: BindSubscriptionsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BindSubscriptionsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BindSubscriptionsRequest copyWith(
          void Function(BindSubscriptionsRequest) updates) =>
      super.copyWith((message) => updates(message as BindSubscriptionsRequest))
          as BindSubscriptionsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use BindSubscriptionsRequest() / BindSubscriptionsRequest.new instead')
  static BindSubscriptionsRequest create() => BindSubscriptionsRequest._();
  static $pb.GeneratedMessage $_createMessage() => BindSubscriptionsRequest._();
  @$core.override
  BindSubscriptionsRequest createEmptyInstance() =>
      BindSubscriptionsRequest._();
  @$core.pragma('dart2js:noInline')
  static BindSubscriptionsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BindSubscriptionsRequest>(
          BindSubscriptionsRequest.$_createMessage);
  static BindSubscriptionsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);
}

class BindSubscriptionsResponse extends $pb.GeneratedMessage {
  factory BindSubscriptionsResponse({
    $0.Status? status,
    $fixnum.Int64? version,
  }) {
    final result = BindSubscriptionsResponse._();
    if (status != null) result.status = status;
    if (version != null) result.version = version;
    return result;
  }

  BindSubscriptionsResponse._();

  factory BindSubscriptionsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BindSubscriptionsResponse()..mergeFromBuffer(data, registry);
  factory BindSubscriptionsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BindSubscriptionsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BindSubscriptionsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: BindSubscriptionsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BindSubscriptionsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BindSubscriptionsResponse copyWith(
          void Function(BindSubscriptionsResponse) updates) =>
      super.copyWith((message) => updates(message as BindSubscriptionsResponse))
          as BindSubscriptionsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use BindSubscriptionsResponse() / BindSubscriptionsResponse.new instead')
  static BindSubscriptionsResponse create() => BindSubscriptionsResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      BindSubscriptionsResponse._();
  @$core.override
  BindSubscriptionsResponse createEmptyInstance() =>
      BindSubscriptionsResponse._();
  @$core.pragma('dart2js:noInline')
  static BindSubscriptionsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BindSubscriptionsResponse>(
          BindSubscriptionsResponse.$_createMessage);
  static BindSubscriptionsResponse? _defaultInstance;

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
  $fixnum.Int64 get version => $_getI64(1);
  @$pb.TagNumber(2)
  set version($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearVersion() => $_clearField(2);
}

class Group extends $pb.GeneratedMessage {
  factory Group({
    $core.String? groupId,
    $core.String? name,
    $core.String? description,
    $fixnum.Int64? ownerId,
    $fixnum.Int64? memberCount,
    $core.bool? muted,
    Member? self,
    $fixnum.Int64? revision,
    $fixnum.Int64? profileVersion,
    $core.String? avatarFileId,
    $core.int? newMemberHistoryLimit,
    $core.bool? canSend,
  }) {
    final result = Group._();
    if (groupId != null) result.groupId = groupId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (ownerId != null) result.ownerId = ownerId;
    if (memberCount != null) result.memberCount = memberCount;
    if (muted != null) result.muted = muted;
    if (self != null) result.self = self;
    if (revision != null) result.revision = revision;
    if (profileVersion != null) result.profileVersion = profileVersion;
    if (avatarFileId != null) result.avatarFileId = avatarFileId;
    if (newMemberHistoryLimit != null)
      result.newMemberHistoryLimit = newMemberHistoryLimit;
    if (canSend != null) result.canSend = canSend;
    return result;
  }

  Group._();

  factory Group.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Group()..mergeFromBuffer(data, registry);
  factory Group.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Group()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Group',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: Group.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'groupId')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..aInt64(4, _omitFieldNames ? '' : 'ownerId')
    ..aInt64(5, _omitFieldNames ? '' : 'memberCount')
    ..aOB(6, _omitFieldNames ? '' : 'muted')
    ..aOM<Member>(7, _omitFieldNames ? '' : 'self',
        subBuilder: Member.$_createMessage)
    ..aInt64(8, _omitFieldNames ? '' : 'revision')
    ..aInt64(9, _omitFieldNames ? '' : 'profileVersion')
    ..aOS(10, _omitFieldNames ? '' : 'avatarFileId')
    ..aI(11, _omitFieldNames ? '' : 'newMemberHistoryLimit',
        fieldType: $pb.PbFieldType.OU3)
    ..aOB(12, _omitFieldNames ? '' : 'canSend')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Group clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Group copyWith(void Function(Group) updates) =>
      super.copyWith((message) => updates(message as Group)) as Group;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Group() / Group.new instead')
  static Group create() => Group._();
  static $pb.GeneratedMessage $_createMessage() => Group._();
  @$core.override
  Group createEmptyInstance() => Group._();
  @$core.pragma('dart2js:noInline')
  static Group getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Group>(Group.$_createMessage);
  static Group? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get groupId => $_getSZ(0);
  @$pb.TagNumber(1)
  set groupId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGroupId() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get ownerId => $_getI64(3);
  @$pb.TagNumber(4)
  set ownerId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOwnerId() => $_has(3);
  @$pb.TagNumber(4)
  void clearOwnerId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get memberCount => $_getI64(4);
  @$pb.TagNumber(5)
  set memberCount($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMemberCount() => $_has(4);
  @$pb.TagNumber(5)
  void clearMemberCount() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get muted => $_getBF(5);
  @$pb.TagNumber(6)
  set muted($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMuted() => $_has(5);
  @$pb.TagNumber(6)
  void clearMuted() => $_clearField(6);

  @$pb.TagNumber(7)
  Member get self => $_getN(6);
  @$pb.TagNumber(7)
  set self(Member value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasSelf() => $_has(6);
  @$pb.TagNumber(7)
  void clearSelf() => $_clearField(7);
  @$pb.TagNumber(7)
  Member ensureSelf() => $_ensure(6);

  @$pb.TagNumber(8)
  $fixnum.Int64 get revision => $_getI64(7);
  @$pb.TagNumber(8)
  set revision($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRevision() => $_has(7);
  @$pb.TagNumber(8)
  void clearRevision() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get profileVersion => $_getI64(8);
  @$pb.TagNumber(9)
  set profileVersion($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasProfileVersion() => $_has(8);
  @$pb.TagNumber(9)
  void clearProfileVersion() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get avatarFileId => $_getSZ(9);
  @$pb.TagNumber(10)
  set avatarFileId($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasAvatarFileId() => $_has(9);
  @$pb.TagNumber(10)
  void clearAvatarFileId() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.int get newMemberHistoryLimit => $_getIZ(10);
  @$pb.TagNumber(11)
  set newMemberHistoryLimit($core.int value) => $_setUnsignedInt32(10, value);
  @$pb.TagNumber(11)
  $core.bool hasNewMemberHistoryLimit() => $_has(10);
  @$pb.TagNumber(11)
  void clearNewMemberHistoryLimit() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.bool get canSend => $_getBF(11);
  @$pb.TagNumber(12)
  set canSend($core.bool value) => $_setBool(11, value);
  @$pb.TagNumber(12)
  $core.bool hasCanSend() => $_has(11);
  @$pb.TagNumber(12)
  void clearCanSend() => $_clearField(12);
}

class Member extends $pb.GeneratedMessage {
  factory Member({
    $fixnum.Int64? userId,
    Role? role,
    $core.bool? muted,
    $core.String? card,
    $core.String? name,
    $core.String? avatarUrl,
    $core.bool? isBot,
    $fixnum.Int64? version,
    $fixnum.Int64? joinedRevision,
    $fixnum.Int64? joinedAfterMsgId,
    $fixnum.Int64? firstVisibleMsgId,
  }) {
    final result = Member._();
    if (userId != null) result.userId = userId;
    if (role != null) result.role = role;
    if (muted != null) result.muted = muted;
    if (card != null) result.card = card;
    if (name != null) result.name = name;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (isBot != null) result.isBot = isBot;
    if (version != null) result.version = version;
    if (joinedRevision != null) result.joinedRevision = joinedRevision;
    if (joinedAfterMsgId != null) result.joinedAfterMsgId = joinedAfterMsgId;
    if (firstVisibleMsgId != null) result.firstVisibleMsgId = firstVisibleMsgId;
    return result;
  }

  Member._();

  factory Member.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Member()..mergeFromBuffer(data, registry);
  factory Member.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Member()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Member',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: Member.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aE<Role>(2, _omitFieldNames ? '' : 'role', enumValues: Role.values)
    ..aOB(3, _omitFieldNames ? '' : 'muted')
    ..aOS(4, _omitFieldNames ? '' : 'card')
    ..aOS(5, _omitFieldNames ? '' : 'name')
    ..aOS(6, _omitFieldNames ? '' : 'avatarUrl')
    ..aOB(7, _omitFieldNames ? '' : 'isBot')
    ..aInt64(8, _omitFieldNames ? '' : 'version')
    ..aInt64(9, _omitFieldNames ? '' : 'joinedRevision')
    ..aInt64(10, _omitFieldNames ? '' : 'joinedAfterMsgId')
    ..aInt64(11, _omitFieldNames ? '' : 'firstVisibleMsgId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Member clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Member copyWith(void Function(Member) updates) =>
      super.copyWith((message) => updates(message as Member)) as Member;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Member() / Member.new instead')
  static Member create() => Member._();
  static $pb.GeneratedMessage $_createMessage() => Member._();
  @$core.override
  Member createEmptyInstance() => Member._();
  @$core.pragma('dart2js:noInline')
  static Member getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Member>(Member.$_createMessage);
  static Member? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  Role get role => $_getN(1);
  @$pb.TagNumber(2)
  set role(Role value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasRole() => $_has(1);
  @$pb.TagNumber(2)
  void clearRole() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get muted => $_getBF(2);
  @$pb.TagNumber(3)
  set muted($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMuted() => $_has(2);
  @$pb.TagNumber(3)
  void clearMuted() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get card => $_getSZ(3);
  @$pb.TagNumber(4)
  set card($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCard() => $_has(3);
  @$pb.TagNumber(4)
  void clearCard() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get name => $_getSZ(4);
  @$pb.TagNumber(5)
  set name($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasName() => $_has(4);
  @$pb.TagNumber(5)
  void clearName() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get avatarUrl => $_getSZ(5);
  @$pb.TagNumber(6)
  set avatarUrl($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAvatarUrl() => $_has(5);
  @$pb.TagNumber(6)
  void clearAvatarUrl() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get isBot => $_getBF(6);
  @$pb.TagNumber(7)
  set isBot($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasIsBot() => $_has(6);
  @$pb.TagNumber(7)
  void clearIsBot() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get version => $_getI64(7);
  @$pb.TagNumber(8)
  set version($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasVersion() => $_has(7);
  @$pb.TagNumber(8)
  void clearVersion() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get joinedRevision => $_getI64(8);
  @$pb.TagNumber(9)
  set joinedRevision($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasJoinedRevision() => $_has(8);
  @$pb.TagNumber(9)
  void clearJoinedRevision() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get joinedAfterMsgId => $_getI64(9);
  @$pb.TagNumber(10)
  set joinedAfterMsgId($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasJoinedAfterMsgId() => $_has(9);
  @$pb.TagNumber(10)
  void clearJoinedAfterMsgId() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get firstVisibleMsgId => $_getI64(10);
  @$pb.TagNumber(11)
  set firstVisibleMsgId($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasFirstVisibleMsgId() => $_has(10);
  @$pb.TagNumber(11)
  void clearFirstVisibleMsgId() => $_clearField(11);
}

class CreateRequest extends $pb.GeneratedMessage {
  factory CreateRequest({
    $core.String? sessionToken,
    $core.String? name,
    $core.String? description,
    $core.String? requestId,
    $core.int? newMemberHistoryLimit,
  }) {
    final result = CreateRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (requestId != null) result.requestId = requestId;
    if (newMemberHistoryLimit != null)
      result.newMemberHistoryLimit = newMemberHistoryLimit;
    return result;
  }

  CreateRequest._();

  factory CreateRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateRequest()..mergeFromBuffer(data, registry);
  factory CreateRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: CreateRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..aI(5, _omitFieldNames ? '' : 'newMemberHistoryLimit',
        fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateRequest copyWith(void Function(CreateRequest) updates) =>
      super.copyWith((message) => updates(message as CreateRequest))
          as CreateRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CreateRequest() / CreateRequest.new instead')
  static CreateRequest create() => CreateRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateRequest._();
  @$core.override
  CreateRequest createEmptyInstance() => CreateRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CreateRequest>(
          CreateRequest.$_createMessage);
  static CreateRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get newMemberHistoryLimit => $_getIZ(4);
  @$pb.TagNumber(5)
  set newMemberHistoryLimit($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasNewMemberHistoryLimit() => $_has(4);
  @$pb.TagNumber(5)
  void clearNewMemberHistoryLimit() => $_clearField(5);
}

class GroupRequest extends $pb.GeneratedMessage {
  factory GroupRequest({
    $core.String? sessionToken,
    $core.String? groupId,
  }) {
    final result = GroupRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  GroupRequest._();

  factory GroupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupRequest()..mergeFromBuffer(data, registry);
  factory GroupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: GroupRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupRequest copyWith(void Function(GroupRequest) updates) =>
      super.copyWith((message) => updates(message as GroupRequest))
          as GroupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupRequest() / GroupRequest.new instead')
  static GroupRequest create() => GroupRequest._();
  static $pb.GeneratedMessage $_createMessage() => GroupRequest._();
  @$core.override
  GroupRequest createEmptyInstance() => GroupRequest._();
  @$core.pragma('dart2js:noInline')
  static GroupRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GroupRequest>(
          GroupRequest.$_createMessage);
  static GroupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);
}

class UpdateRequest extends $pb.GeneratedMessage {
  factory UpdateRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $core.String? name,
    $core.String? description,
    $core.bool? muted,
    $core.String? requestId,
    $fixnum.Int64? expectedVersion,
    $core.String? avatarFileId,
    $core.int? newMemberHistoryLimit,
  }) {
    final result = UpdateRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (muted != null) result.muted = muted;
    if (requestId != null) result.requestId = requestId;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (avatarFileId != null) result.avatarFileId = avatarFileId;
    if (newMemberHistoryLimit != null)
      result.newMemberHistoryLimit = newMemberHistoryLimit;
    return result;
  }

  UpdateRequest._();

  factory UpdateRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateRequest()..mergeFromBuffer(data, registry);
  factory UpdateRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: UpdateRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'description')
    ..aOB(5, _omitFieldNames ? '' : 'muted')
    ..aOS(6, _omitFieldNames ? '' : 'requestId')
    ..aInt64(7, _omitFieldNames ? '' : 'expectedVersion')
    ..aOS(8, _omitFieldNames ? '' : 'avatarFileId')
    ..aI(9, _omitFieldNames ? '' : 'newMemberHistoryLimit',
        fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateRequest copyWith(void Function(UpdateRequest) updates) =>
      super.copyWith((message) => updates(message as UpdateRequest))
          as UpdateRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UpdateRequest() / UpdateRequest.new instead')
  static UpdateRequest create() => UpdateRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpdateRequest._();
  @$core.override
  UpdateRequest createEmptyInstance() => UpdateRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UpdateRequest>(
          UpdateRequest.$_createMessage);
  static UpdateRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get description => $_getSZ(3);
  @$pb.TagNumber(4)
  set description($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDescription() => $_has(3);
  @$pb.TagNumber(4)
  void clearDescription() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get muted => $_getBF(4);
  @$pb.TagNumber(5)
  set muted($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMuted() => $_has(4);
  @$pb.TagNumber(5)
  void clearMuted() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get requestId => $_getSZ(5);
  @$pb.TagNumber(6)
  set requestId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRequestId() => $_has(5);
  @$pb.TagNumber(6)
  void clearRequestId() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get expectedVersion => $_getI64(6);
  @$pb.TagNumber(7)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasExpectedVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearExpectedVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get avatarFileId => $_getSZ(7);
  @$pb.TagNumber(8)
  set avatarFileId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasAvatarFileId() => $_has(7);
  @$pb.TagNumber(8)
  void clearAvatarFileId() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.int get newMemberHistoryLimit => $_getIZ(8);
  @$pb.TagNumber(9)
  set newMemberHistoryLimit($core.int value) => $_setUnsignedInt32(8, value);
  @$pb.TagNumber(9)
  $core.bool hasNewMemberHistoryLimit() => $_has(8);
  @$pb.TagNumber(9)
  void clearNewMemberHistoryLimit() => $_clearField(9);
}

class GroupResponse extends $pb.GeneratedMessage {
  factory GroupResponse({
    $0.Status? status,
    Group? group,
  }) {
    final result = GroupResponse._();
    if (status != null) result.status = status;
    if (group != null) result.group = group;
    return result;
  }

  GroupResponse._();

  factory GroupResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupResponse()..mergeFromBuffer(data, registry);
  factory GroupResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: GroupResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Group>(2, _omitFieldNames ? '' : 'group',
        subBuilder: Group.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupResponse copyWith(void Function(GroupResponse) updates) =>
      super.copyWith((message) => updates(message as GroupResponse))
          as GroupResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupResponse() / GroupResponse.new instead')
  static GroupResponse create() => GroupResponse._();
  static $pb.GeneratedMessage $_createMessage() => GroupResponse._();
  @$core.override
  GroupResponse createEmptyInstance() => GroupResponse._();
  @$core.pragma('dart2js:noInline')
  static GroupResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GroupResponse>(
          GroupResponse.$_createMessage);
  static GroupResponse? _defaultInstance;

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
  Group get group => $_getN(1);
  @$pb.TagNumber(2)
  set group(Group value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasGroup() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroup() => $_clearField(2);
  @$pb.TagNumber(2)
  Group ensureGroup() => $_ensure(1);
}

class MemberRequest extends $pb.GeneratedMessage {
  factory MemberRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $fixnum.Int64? userId,
    $core.String? requestId,
    $fixnum.Int64? expectedVersion,
    $core.int? expectedHistoryLimit,
  }) {
    final result = MemberRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (userId != null) result.userId = userId;
    if (requestId != null) result.requestId = requestId;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (expectedHistoryLimit != null)
      result.expectedHistoryLimit = expectedHistoryLimit;
    return result;
  }

  MemberRequest._();

  factory MemberRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemberRequest()..mergeFromBuffer(data, registry);
  factory MemberRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemberRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MemberRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: MemberRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'userId')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..aInt64(5, _omitFieldNames ? '' : 'expectedVersion')
    ..aI(6, _omitFieldNames ? '' : 'expectedHistoryLimit',
        fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemberRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemberRequest copyWith(void Function(MemberRequest) updates) =>
      super.copyWith((message) => updates(message as MemberRequest))
          as MemberRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MemberRequest() / MemberRequest.new instead')
  static MemberRequest create() => MemberRequest._();
  static $pb.GeneratedMessage $_createMessage() => MemberRequest._();
  @$core.override
  MemberRequest createEmptyInstance() => MemberRequest._();
  @$core.pragma('dart2js:noInline')
  static MemberRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MemberRequest>(
          MemberRequest.$_createMessage);
  static MemberRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get userId => $_getI64(2);
  @$pb.TagNumber(3)
  set userId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get expectedVersion => $_getI64(4);
  @$pb.TagNumber(5)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExpectedVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpectedVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get expectedHistoryLimit => $_getIZ(5);
  @$pb.TagNumber(6)
  set expectedHistoryLimit($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExpectedHistoryLimit() => $_has(5);
  @$pb.TagNumber(6)
  void clearExpectedHistoryLimit() => $_clearField(6);
}

class SetMemberRequest extends $pb.GeneratedMessage {
  factory SetMemberRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $fixnum.Int64? userId,
    Role? role,
    $core.bool? muted,
    $core.String? requestId,
    $fixnum.Int64? expectedVersion,
  }) {
    final result = SetMemberRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (userId != null) result.userId = userId;
    if (role != null) result.role = role;
    if (muted != null) result.muted = muted;
    if (requestId != null) result.requestId = requestId;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    return result;
  }

  SetMemberRequest._();

  factory SetMemberRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetMemberRequest()..mergeFromBuffer(data, registry);
  factory SetMemberRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetMemberRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetMemberRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: SetMemberRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'userId')
    ..aE<Role>(4, _omitFieldNames ? '' : 'role', enumValues: Role.values)
    ..aOB(5, _omitFieldNames ? '' : 'muted')
    ..aOS(6, _omitFieldNames ? '' : 'requestId')
    ..aInt64(7, _omitFieldNames ? '' : 'expectedVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetMemberRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetMemberRequest copyWith(void Function(SetMemberRequest) updates) =>
      super.copyWith((message) => updates(message as SetMemberRequest))
          as SetMemberRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetMemberRequest() / SetMemberRequest.new instead')
  static SetMemberRequest create() => SetMemberRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetMemberRequest._();
  @$core.override
  SetMemberRequest createEmptyInstance() => SetMemberRequest._();
  @$core.pragma('dart2js:noInline')
  static SetMemberRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetMemberRequest>(
          SetMemberRequest.$_createMessage);
  static SetMemberRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get userId => $_getI64(2);
  @$pb.TagNumber(3)
  set userId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  Role get role => $_getN(3);
  @$pb.TagNumber(4)
  set role(Role value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasRole() => $_has(3);
  @$pb.TagNumber(4)
  void clearRole() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get muted => $_getBF(4);
  @$pb.TagNumber(5)
  set muted($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMuted() => $_has(4);
  @$pb.TagNumber(5)
  void clearMuted() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get requestId => $_getSZ(5);
  @$pb.TagNumber(6)
  set requestId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRequestId() => $_has(5);
  @$pb.TagNumber(6)
  void clearRequestId() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get expectedVersion => $_getI64(6);
  @$pb.TagNumber(7)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasExpectedVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearExpectedVersion() => $_clearField(7);
}

class MemberResponse extends $pb.GeneratedMessage {
  factory MemberResponse({
    $0.Status? status,
    Member? member,
  }) {
    final result = MemberResponse._();
    if (status != null) result.status = status;
    if (member != null) result.member = member;
    return result;
  }

  MemberResponse._();

  factory MemberResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemberResponse()..mergeFromBuffer(data, registry);
  factory MemberResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemberResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MemberResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: MemberResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Member>(2, _omitFieldNames ? '' : 'member',
        subBuilder: Member.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemberResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemberResponse copyWith(void Function(MemberResponse) updates) =>
      super.copyWith((message) => updates(message as MemberResponse))
          as MemberResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MemberResponse() / MemberResponse.new instead')
  static MemberResponse create() => MemberResponse._();
  static $pb.GeneratedMessage $_createMessage() => MemberResponse._();
  @$core.override
  MemberResponse createEmptyInstance() => MemberResponse._();
  @$core.pragma('dart2js:noInline')
  static MemberResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MemberResponse>(
          MemberResponse.$_createMessage);
  static MemberResponse? _defaultInstance;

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
  Member get member => $_getN(1);
  @$pb.TagNumber(2)
  set member(Member value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMember() => $_has(1);
  @$pb.TagNumber(2)
  void clearMember() => $_clearField(2);
  @$pb.TagNumber(2)
  Member ensureMember() => $_ensure(1);
}

class ListMembersRequest extends $pb.GeneratedMessage {
  factory ListMembersRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $fixnum.Int64? afterUserId,
    $core.int? limit,
  }) {
    final result = ListMembersRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (afterUserId != null) result.afterUserId = afterUserId;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListMembersRequest._();

  factory ListMembersRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListMembersRequest()..mergeFromBuffer(data, registry);
  factory ListMembersRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListMembersRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListMembersRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: ListMembersRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'afterUserId')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListMembersRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListMembersRequest copyWith(void Function(ListMembersRequest) updates) =>
      super.copyWith((message) => updates(message as ListMembersRequest))
          as ListMembersRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListMembersRequest() / ListMembersRequest.new instead')
  static ListMembersRequest create() => ListMembersRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListMembersRequest._();
  @$core.override
  ListMembersRequest createEmptyInstance() => ListMembersRequest._();
  @$core.pragma('dart2js:noInline')
  static ListMembersRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListMembersRequest>(
          ListMembersRequest.$_createMessage);
  static ListMembersRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get afterUserId => $_getI64(2);
  @$pb.TagNumber(3)
  set afterUserId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAfterUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearAfterUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);
}

class MembersResponse extends $pb.GeneratedMessage {
  factory MembersResponse({
    $0.Status? status,
    $core.Iterable<Member>? members,
    $fixnum.Int64? nextUserId,
    $fixnum.Int64? revision,
  }) {
    final result = MembersResponse._();
    if (status != null) result.status = status;
    if (members != null) result.members.addAll(members);
    if (nextUserId != null) result.nextUserId = nextUserId;
    if (revision != null) result.revision = revision;
    return result;
  }

  MembersResponse._();

  factory MembersResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembersResponse()..mergeFromBuffer(data, registry);
  factory MembersResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembersResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembersResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: MembersResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Member>(2, _omitFieldNames ? '' : 'members',
        subBuilder: Member.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextUserId')
    ..aInt64(4, _omitFieldNames ? '' : 'revision')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembersResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembersResponse copyWith(void Function(MembersResponse) updates) =>
      super.copyWith((message) => updates(message as MembersResponse))
          as MembersResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembersResponse() / MembersResponse.new instead')
  static MembersResponse create() => MembersResponse._();
  static $pb.GeneratedMessage $_createMessage() => MembersResponse._();
  @$core.override
  MembersResponse createEmptyInstance() => MembersResponse._();
  @$core.pragma('dart2js:noInline')
  static MembersResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembersResponse>(
          MembersResponse.$_createMessage);
  static MembersResponse? _defaultInstance;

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
  $pb.PbList<Member> get members => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextUserId => $_getI64(2);
  @$pb.TagNumber(3)
  set nextUserId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextUserId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get revision => $_getI64(3);
  @$pb.TagNumber(4)
  set revision($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRevision() => $_has(3);
  @$pb.TagNumber(4)
  void clearRevision() => $_clearField(4);
}

class ListMyGroupsRequest extends $pb.GeneratedMessage {
  factory ListMyGroupsRequest({
    $core.String? sessionToken,
    $core.String? afterGroupId,
    $core.int? limit,
  }) {
    final result = ListMyGroupsRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (afterGroupId != null) result.afterGroupId = afterGroupId;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListMyGroupsRequest._();

  factory ListMyGroupsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListMyGroupsRequest()..mergeFromBuffer(data, registry);
  factory ListMyGroupsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListMyGroupsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListMyGroupsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: ListMyGroupsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'afterGroupId')
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListMyGroupsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListMyGroupsRequest copyWith(void Function(ListMyGroupsRequest) updates) =>
      super.copyWith((message) => updates(message as ListMyGroupsRequest))
          as ListMyGroupsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ListMyGroupsRequest() / ListMyGroupsRequest.new instead')
  static ListMyGroupsRequest create() => ListMyGroupsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListMyGroupsRequest._();
  @$core.override
  ListMyGroupsRequest createEmptyInstance() => ListMyGroupsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListMyGroupsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListMyGroupsRequest>(
          ListMyGroupsRequest.$_createMessage);
  static ListMyGroupsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get afterGroupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set afterGroupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);
}

class GroupsResponse extends $pb.GeneratedMessage {
  factory GroupsResponse({
    $0.Status? status,
    $core.Iterable<Group>? groups,
    $core.String? nextGroupId,
  }) {
    final result = GroupsResponse._();
    if (status != null) result.status = status;
    if (groups != null) result.groups.addAll(groups);
    if (nextGroupId != null) result.nextGroupId = nextGroupId;
    return result;
  }

  GroupsResponse._();

  factory GroupsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupsResponse()..mergeFromBuffer(data, registry);
  factory GroupsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: GroupsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<Group>(2, _omitFieldNames ? '' : 'groups',
        subBuilder: Group.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextGroupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupsResponse copyWith(void Function(GroupsResponse) updates) =>
      super.copyWith((message) => updates(message as GroupsResponse))
          as GroupsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupsResponse() / GroupsResponse.new instead')
  static GroupsResponse create() => GroupsResponse._();
  static $pb.GeneratedMessage $_createMessage() => GroupsResponse._();
  @$core.override
  GroupsResponse createEmptyInstance() => GroupsResponse._();
  @$core.pragma('dart2js:noInline')
  static GroupsResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GroupsResponse>(
          GroupsResponse.$_createMessage);
  static GroupsResponse? _defaultInstance;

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
  $pb.PbList<Group> get groups => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextGroupId => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextGroupId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextGroupId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextGroupId() => $_clearField(3);
}

class SearchMembersRequest extends $pb.GeneratedMessage {
  factory SearchMembersRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $core.String? query,
    $fixnum.Int64? afterUserId,
    $core.int? limit,
    Role? role,
    $core.bool? muted,
  }) {
    final result = SearchMembersRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (query != null) result.query = query;
    if (afterUserId != null) result.afterUserId = afterUserId;
    if (limit != null) result.limit = limit;
    if (role != null) result.role = role;
    if (muted != null) result.muted = muted;
    return result;
  }

  SearchMembersRequest._();

  factory SearchMembersRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchMembersRequest()..mergeFromBuffer(data, registry);
  factory SearchMembersRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchMembersRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SearchMembersRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: SearchMembersRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aOS(3, _omitFieldNames ? '' : 'query')
    ..aInt64(4, _omitFieldNames ? '' : 'afterUserId')
    ..aI(5, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aE<Role>(6, _omitFieldNames ? '' : 'role', enumValues: Role.values)
    ..aOB(7, _omitFieldNames ? '' : 'muted')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchMembersRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchMembersRequest copyWith(void Function(SearchMembersRequest) updates) =>
      super.copyWith((message) => updates(message as SearchMembersRequest))
          as SearchMembersRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SearchMembersRequest() / SearchMembersRequest.new instead')
  static SearchMembersRequest create() => SearchMembersRequest._();
  static $pb.GeneratedMessage $_createMessage() => SearchMembersRequest._();
  @$core.override
  SearchMembersRequest createEmptyInstance() => SearchMembersRequest._();
  @$core.pragma('dart2js:noInline')
  static SearchMembersRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SearchMembersRequest>(
          SearchMembersRequest.$_createMessage);
  static SearchMembersRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get query => $_getSZ(2);
  @$pb.TagNumber(3)
  set query($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQuery() => $_has(2);
  @$pb.TagNumber(3)
  void clearQuery() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get afterUserId => $_getI64(3);
  @$pb.TagNumber(4)
  set afterUserId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAfterUserId() => $_has(3);
  @$pb.TagNumber(4)
  void clearAfterUserId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get limit => $_getIZ(4);
  @$pb.TagNumber(5)
  set limit($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLimit() => $_has(4);
  @$pb.TagNumber(5)
  void clearLimit() => $_clearField(5);

  @$pb.TagNumber(6)
  Role get role => $_getN(5);
  @$pb.TagNumber(6)
  set role(Role value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasRole() => $_has(5);
  @$pb.TagNumber(6)
  void clearRole() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get muted => $_getBF(6);
  @$pb.TagNumber(7)
  set muted($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMuted() => $_has(6);
  @$pb.TagNumber(7)
  void clearMuted() => $_clearField(7);
}

class LookupRequest extends $pb.GeneratedMessage {
  factory LookupRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $core.Iterable<$fixnum.Int64>? userIds,
  }) {
    final result = LookupRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (userIds != null) result.userIds.addAll(userIds);
    return result;
  }

  LookupRequest._();

  factory LookupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LookupRequest()..mergeFromBuffer(data, registry);
  factory LookupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LookupRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LookupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: LookupRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..p<$fixnum.Int64>(3, _omitFieldNames ? '' : 'userIds', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LookupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LookupRequest copyWith(void Function(LookupRequest) updates) =>
      super.copyWith((message) => updates(message as LookupRequest))
          as LookupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LookupRequest() / LookupRequest.new instead')
  static LookupRequest create() => LookupRequest._();
  static $pb.GeneratedMessage $_createMessage() => LookupRequest._();
  @$core.override
  LookupRequest createEmptyInstance() => LookupRequest._();
  @$core.pragma('dart2js:noInline')
  static LookupRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LookupRequest>(
          LookupRequest.$_createMessage);
  static LookupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$fixnum.Int64> get userIds => $_getList(2);
}

class CardRequest extends $pb.GeneratedMessage {
  factory CardRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $core.String? card,
    $core.String? requestId,
    $fixnum.Int64? expectedVersion,
  }) {
    final result = CardRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (card != null) result.card = card;
    if (requestId != null) result.requestId = requestId;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    return result;
  }

  CardRequest._();

  factory CardRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CardRequest()..mergeFromBuffer(data, registry);
  factory CardRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CardRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CardRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: CardRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aOS(3, _omitFieldNames ? '' : 'card')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..aInt64(5, _omitFieldNames ? '' : 'expectedVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CardRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CardRequest copyWith(void Function(CardRequest) updates) =>
      super.copyWith((message) => updates(message as CardRequest))
          as CardRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CardRequest() / CardRequest.new instead')
  static CardRequest create() => CardRequest._();
  static $pb.GeneratedMessage $_createMessage() => CardRequest._();
  @$core.override
  CardRequest createEmptyInstance() => CardRequest._();
  @$core.pragma('dart2js:noInline')
  static CardRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CardRequest>(
          CardRequest.$_createMessage);
  static CardRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get card => $_getSZ(2);
  @$pb.TagNumber(3)
  set card($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCard() => $_has(2);
  @$pb.TagNumber(3)
  void clearCard() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get expectedVersion => $_getI64(4);
  @$pb.TagNumber(5)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExpectedVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpectedVersion() => $_clearField(5);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
