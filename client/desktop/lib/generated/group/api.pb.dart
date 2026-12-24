// This is a generated file - do not edit.
//
// Generated from group/api.proto.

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
  }) {
    final result = Group._();
    if (groupId != null) result.groupId = groupId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (ownerId != null) result.ownerId = ownerId;
    if (memberCount != null) result.memberCount = memberCount;
    if (muted != null) result.muted = muted;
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
}

class Member extends $pb.GeneratedMessage {
  factory Member({
    $fixnum.Int64? userId,
    Role? role,
    $core.bool? muted,
  }) {
    final result = Member._();
    if (userId != null) result.userId = userId;
    if (role != null) result.role = role;
    if (muted != null) result.muted = muted;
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
}

class CreateRequest extends $pb.GeneratedMessage {
  factory CreateRequest({
    $core.String? sessionToken,
    $core.String? name,
    $core.String? description,
    $core.String? requestId,
  }) {
    final result = CreateRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (requestId != null) result.requestId = requestId;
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
  }) {
    final result = UpdateRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (muted != null) result.muted = muted;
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
  }) {
    final result = MemberRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (userId != null) result.userId = userId;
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
}

class SetMemberRequest extends $pb.GeneratedMessage {
  factory SetMemberRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $fixnum.Int64? userId,
    Role? role,
    $core.bool? muted,
  }) {
    final result = SetMemberRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (userId != null) result.userId = userId;
    if (role != null) result.role = role;
    if (muted != null) result.muted = muted;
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
  }) {
    final result = MembersResponse._();
    if (status != null) result.status = status;
    if (members != null) result.members.addAll(members);
    if (nextUserId != null) result.nextUserId = nextUserId;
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

class AccessRequest extends $pb.GeneratedMessage {
  factory AccessRequest({
    $core.String? groupId,
    $fixnum.Int64? userId,
  }) {
    final result = AccessRequest._();
    if (groupId != null) result.groupId = groupId;
    if (userId != null) result.userId = userId;
    return result;
  }

  AccessRequest._();

  factory AccessRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AccessRequest()..mergeFromBuffer(data, registry);
  factory AccessRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AccessRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AccessRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: AccessRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'groupId')
    ..aInt64(2, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AccessRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AccessRequest copyWith(void Function(AccessRequest) updates) =>
      super.copyWith((message) => updates(message as AccessRequest))
          as AccessRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AccessRequest() / AccessRequest.new instead')
  static AccessRequest create() => AccessRequest._();
  static $pb.GeneratedMessage $_createMessage() => AccessRequest._();
  @$core.override
  AccessRequest createEmptyInstance() => AccessRequest._();
  @$core.pragma('dart2js:noInline')
  static AccessRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AccessRequest>(
          AccessRequest.$_createMessage);
  static AccessRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get groupId => $_getSZ(0);
  @$pb.TagNumber(1)
  set groupId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGroupId() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get userId => $_getI64(1);
  @$pb.TagNumber(2)
  set userId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);
}

class AccessResponse extends $pb.GeneratedMessage {
  factory AccessResponse({
    $0.Status? status,
    $core.bool? canRead,
    $core.bool? canSend,
    Role? role,
  }) {
    final result = AccessResponse._();
    if (status != null) result.status = status;
    if (canRead != null) result.canRead = canRead;
    if (canSend != null) result.canSend = canSend;
    if (role != null) result.role = role;
    return result;
  }

  AccessResponse._();

  factory AccessResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AccessResponse()..mergeFromBuffer(data, registry);
  factory AccessResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AccessResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AccessResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: AccessResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'canRead')
    ..aOB(3, _omitFieldNames ? '' : 'canSend')
    ..aE<Role>(4, _omitFieldNames ? '' : 'role', enumValues: Role.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AccessResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AccessResponse copyWith(void Function(AccessResponse) updates) =>
      super.copyWith((message) => updates(message as AccessResponse))
          as AccessResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AccessResponse() / AccessResponse.new instead')
  static AccessResponse create() => AccessResponse._();
  static $pb.GeneratedMessage $_createMessage() => AccessResponse._();
  @$core.override
  AccessResponse createEmptyInstance() => AccessResponse._();
  @$core.pragma('dart2js:noInline')
  static AccessResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AccessResponse>(
          AccessResponse.$_createMessage);
  static AccessResponse? _defaultInstance;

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
  $core.bool get canRead => $_getBF(1);
  @$pb.TagNumber(2)
  set canRead($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCanRead() => $_has(1);
  @$pb.TagNumber(2)
  void clearCanRead() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get canSend => $_getBF(2);
  @$pb.TagNumber(3)
  set canSend($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCanSend() => $_has(2);
  @$pb.TagNumber(3)
  void clearCanSend() => $_clearField(3);

  @$pb.TagNumber(4)
  Role get role => $_getN(3);
  @$pb.TagNumber(4)
  set role(Role value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasRole() => $_has(3);
  @$pb.TagNumber(4)
  void clearRole() => $_clearField(4);
}

class PushTargetsRequest extends $pb.GeneratedMessage {
  factory PushTargetsRequest({
    $core.Iterable<$core.String>? groupIds,
  }) {
    final result = PushTargetsRequest._();
    if (groupIds != null) result.groupIds.addAll(groupIds);
    return result;
  }

  PushTargetsRequest._();

  factory PushTargetsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTargetsRequest()..mergeFromBuffer(data, registry);
  factory PushTargetsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTargetsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushTargetsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: PushTargetsRequest.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'groupIds')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTargetsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTargetsRequest copyWith(void Function(PushTargetsRequest) updates) =>
      super.copyWith((message) => updates(message as PushTargetsRequest))
          as PushTargetsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PushTargetsRequest() / PushTargetsRequest.new instead')
  static PushTargetsRequest create() => PushTargetsRequest._();
  static $pb.GeneratedMessage $_createMessage() => PushTargetsRequest._();
  @$core.override
  PushTargetsRequest createEmptyInstance() => PushTargetsRequest._();
  @$core.pragma('dart2js:noInline')
  static PushTargetsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PushTargetsRequest>(
          PushTargetsRequest.$_createMessage);
  static PushTargetsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get groupIds => $_getList(0);
}

class PushTarget extends $pb.GeneratedMessage {
  factory PushTarget({
    $core.bool? subscription,
    $core.Iterable<$fixnum.Int64>? userIds,
    $core.bool? paginated,
  }) {
    final result = PushTarget._();
    if (subscription != null) result.subscription = subscription;
    if (userIds != null) result.userIds.addAll(userIds);
    if (paginated != null) result.paginated = paginated;
    return result;
  }

  PushTarget._();

  factory PushTarget.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTarget()..mergeFromBuffer(data, registry);
  factory PushTarget.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTarget()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushTarget',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: PushTarget.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'subscription')
    ..p<$fixnum.Int64>(2, _omitFieldNames ? '' : 'userIds', $pb.PbFieldType.K6)
    ..aOB(3, _omitFieldNames ? '' : 'paginated')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTarget clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTarget copyWith(void Function(PushTarget) updates) =>
      super.copyWith((message) => updates(message as PushTarget)) as PushTarget;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PushTarget() / PushTarget.new instead')
  static PushTarget create() => PushTarget._();
  static $pb.GeneratedMessage $_createMessage() => PushTarget._();
  @$core.override
  PushTarget createEmptyInstance() => PushTarget._();
  @$core.pragma('dart2js:noInline')
  static PushTarget getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PushTarget>(PushTarget.$_createMessage);
  static PushTarget? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get subscription => $_getBF(0);
  @$pb.TagNumber(1)
  set subscription($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSubscription() => $_has(0);
  @$pb.TagNumber(1)
  void clearSubscription() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$fixnum.Int64> get userIds => $_getList(1);

  /// During promotion the roster may exceed one batch. Read it via ListDeliveryMembers.
  @$pb.TagNumber(3)
  $core.bool get paginated => $_getBF(2);
  @$pb.TagNumber(3)
  set paginated($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPaginated() => $_has(2);
  @$pb.TagNumber(3)
  void clearPaginated() => $_clearField(3);
}

class PushTargetsResponse extends $pb.GeneratedMessage {
  factory PushTargetsResponse({
    $0.Status? status,
    $core.Iterable<$core.MapEntry<$core.String, PushTarget>>? groups,
  }) {
    final result = PushTargetsResponse._();
    if (status != null) result.status = status;
    if (groups != null) result.groups.addEntries(groups);
    return result;
  }

  PushTargetsResponse._();

  factory PushTargetsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTargetsResponse()..mergeFromBuffer(data, registry);
  factory PushTargetsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTargetsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushTargetsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: PushTargetsResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..m<$core.String, PushTarget>(2, _omitFieldNames ? '' : 'groups',
        entryClassName: 'PushTargetsResponse.GroupsEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OM,
        valueCreator: PushTarget.$_createMessage,
        valueDefaultOrMaker: PushTarget.getDefault,
        packageName: const $pb.PackageName('airim.group'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTargetsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTargetsResponse copyWith(void Function(PushTargetsResponse) updates) =>
      super.copyWith((message) => updates(message as PushTargetsResponse))
          as PushTargetsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use PushTargetsResponse() / PushTargetsResponse.new instead')
  static PushTargetsResponse create() => PushTargetsResponse._();
  static $pb.GeneratedMessage $_createMessage() => PushTargetsResponse._();
  @$core.override
  PushTargetsResponse createEmptyInstance() => PushTargetsResponse._();
  @$core.pragma('dart2js:noInline')
  static PushTargetsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PushTargetsResponse>(
          PushTargetsResponse.$_createMessage);
  static PushTargetsResponse? _defaultInstance;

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
  $pb.PbMap<$core.String, PushTarget> get groups => $_getMap(1);
}

class DeliveryRequest extends $pb.GeneratedMessage {
  factory DeliveryRequest({
    $core.String? groupId,
    $fixnum.Int64? afterUserId,
    $core.int? limit,
  }) {
    final result = DeliveryRequest._();
    if (groupId != null) result.groupId = groupId;
    if (afterUserId != null) result.afterUserId = afterUserId;
    if (limit != null) result.limit = limit;
    return result;
  }

  DeliveryRequest._();

  factory DeliveryRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryRequest()..mergeFromBuffer(data, registry);
  factory DeliveryRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveryRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: DeliveryRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'groupId')
    ..aInt64(2, _omitFieldNames ? '' : 'afterUserId')
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryRequest copyWith(void Function(DeliveryRequest) updates) =>
      super.copyWith((message) => updates(message as DeliveryRequest))
          as DeliveryRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeliveryRequest() / DeliveryRequest.new instead')
  static DeliveryRequest create() => DeliveryRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeliveryRequest._();
  @$core.override
  DeliveryRequest createEmptyInstance() => DeliveryRequest._();
  @$core.pragma('dart2js:noInline')
  static DeliveryRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeliveryRequest>(
          DeliveryRequest.$_createMessage);
  static DeliveryRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get groupId => $_getSZ(0);
  @$pb.TagNumber(1)
  set groupId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGroupId() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get afterUserId => $_getI64(1);
  @$pb.TagNumber(2)
  set afterUserId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterUserId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);
}

class DeliveryResponse extends $pb.GeneratedMessage {
  factory DeliveryResponse({
    $0.Status? status,
    $core.Iterable<$fixnum.Int64>? userIds,
    $fixnum.Int64? nextUserId,
  }) {
    final result = DeliveryResponse._();
    if (status != null) result.status = status;
    if (userIds != null) result.userIds.addAll(userIds);
    if (nextUserId != null) result.nextUserId = nextUserId;
    return result;
  }

  DeliveryResponse._();

  factory DeliveryResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryResponse()..mergeFromBuffer(data, registry);
  factory DeliveryResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveryResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveryResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.group'),
      createEmptyInstance: DeliveryResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..p<$fixnum.Int64>(2, _omitFieldNames ? '' : 'userIds', $pb.PbFieldType.K6)
    ..aInt64(3, _omitFieldNames ? '' : 'nextUserId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveryResponse copyWith(void Function(DeliveryResponse) updates) =>
      super.copyWith((message) => updates(message as DeliveryResponse))
          as DeliveryResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeliveryResponse() / DeliveryResponse.new instead')
  static DeliveryResponse create() => DeliveryResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeliveryResponse._();
  @$core.override
  DeliveryResponse createEmptyInstance() => DeliveryResponse._();
  @$core.pragma('dart2js:noInline')
  static DeliveryResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeliveryResponse>(
          DeliveryResponse.$_createMessage);
  static DeliveryResponse? _defaultInstance;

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
  $pb.PbList<$fixnum.Int64> get userIds => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextUserId => $_getI64(2);
  @$pb.TagNumber(3)
  set nextUserId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextUserId() => $_clearField(3);
}

class groupApi {
  final $pb.RpcClient _client;

  groupApi(this._client);

  $async.Future<BindSubscriptionsResponse> bindSubscriptions(
          $pb.ClientContext? ctx, BindSubscriptionsRequest request) =>
      _client.invoke<BindSubscriptionsResponse>(ctx, 'group',
          'BindSubscriptions', request, BindSubscriptionsResponse());
  $async.Future<GroupResponse> create_(
          $pb.ClientContext? ctx, CreateRequest request) =>
      _client.invoke<GroupResponse>(
          ctx, 'group', 'Create', request, GroupResponse());
  $async.Future<GroupResponse> get(
          $pb.ClientContext? ctx, GroupRequest request) =>
      _client.invoke<GroupResponse>(
          ctx, 'group', 'Get', request, GroupResponse());
  $async.Future<GroupResponse> update(
          $pb.ClientContext? ctx, UpdateRequest request) =>
      _client.invoke<GroupResponse>(
          ctx, 'group', 'Update', request, GroupResponse());
  $async.Future<MemberResponse> addMember(
          $pb.ClientContext? ctx, MemberRequest request) =>
      _client.invoke<MemberResponse>(
          ctx, 'group', 'AddMember', request, MemberResponse());
  $async.Future<MemberResponse> removeMember(
          $pb.ClientContext? ctx, MemberRequest request) =>
      _client.invoke<MemberResponse>(
          ctx, 'group', 'RemoveMember', request, MemberResponse());
  $async.Future<MemberResponse> setMember(
          $pb.ClientContext? ctx, SetMemberRequest request) =>
      _client.invoke<MemberResponse>(
          ctx, 'group', 'SetMember', request, MemberResponse());
  $async.Future<MembersResponse> listMembers(
          $pb.ClientContext? ctx, ListMembersRequest request) =>
      _client.invoke<MembersResponse>(
          ctx, 'group', 'ListMembers', request, MembersResponse());
  $async.Future<GroupsResponse> listMyGroups(
          $pb.ClientContext? ctx, ListMyGroupsRequest request) =>
      _client.invoke<GroupsResponse>(
          ctx, 'group', 'ListMyGroups', request, GroupsResponse());
  $async.Future<AccessResponse> checkAccess(
          $pb.ClientContext? ctx, AccessRequest request) =>
      _client.invoke<AccessResponse>(
          ctx, 'group', 'CheckAccess', request, AccessResponse());

  /// Resolve once per MQ batch. Large groups expose no member list.
  $async.Future<PushTargetsResponse> resolvePushTargets(
          $pb.ClientContext? ctx, PushTargetsRequest request) =>
      _client.invoke<PushTargetsResponse>(
          ctx, 'group', 'ResolvePushTargets', request, PushTargetsResponse());
  $async.Future<DeliveryResponse> listDeliveryMembers(
          $pb.ClientContext? ctx, DeliveryRequest request) =>
      _client.invoke<DeliveryResponse>(
          ctx, 'group', 'ListDeliveryMembers', request, DeliveryResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
