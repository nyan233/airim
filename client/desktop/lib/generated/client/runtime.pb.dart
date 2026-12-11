// This is a generated file - do not edit.
//
// Generated from client/runtime.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../infra/mqtt/api.pb.dart' as $2;
import '../message/api.pb.dart' as $1;
import '../user/api.pb.dart' as $0;
import 'protocol.pb.dart' as $3;
import 'runtime.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'runtime.pbenum.dart';

class RuntimeState extends $pb.GeneratedMessage {
  factory RuntimeState({
    $core.String? deviceInstanceId,
    $0.AuthResponse? session,
    $core.Iterable<ConversationState>? conversations,
    $core.Iterable<PendingSend>? pendingSends,
    $fixnum.Int64? ownerId,
    $core.String? gatewayEndpoint,
  }) {
    final result = RuntimeState._();
    if (deviceInstanceId != null) result.deviceInstanceId = deviceInstanceId;
    if (session != null) result.session = session;
    if (conversations != null) result.conversations.addAll(conversations);
    if (pendingSends != null) result.pendingSends.addAll(pendingSends);
    if (ownerId != null) result.ownerId = ownerId;
    if (gatewayEndpoint != null) result.gatewayEndpoint = gatewayEndpoint;
    return result;
  }

  RuntimeState._();

  factory RuntimeState.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeState()..mergeFromBuffer(data, registry);
  factory RuntimeState.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeState()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeState',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeState.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'deviceInstanceId')
    ..aOM<$0.AuthResponse>(2, _omitFieldNames ? '' : 'session',
        subBuilder: $0.AuthResponse.$_createMessage)
    ..pPM<ConversationState>(3, _omitFieldNames ? '' : 'conversations',
        subBuilder: ConversationState.$_createMessage)
    ..pPM<PendingSend>(4, _omitFieldNames ? '' : 'pendingSends',
        subBuilder: PendingSend.$_createMessage)
    ..aInt64(5, _omitFieldNames ? '' : 'ownerId')
    ..aOS(6, _omitFieldNames ? '' : 'gatewayEndpoint')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeState clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeState copyWith(void Function(RuntimeState) updates) =>
      super.copyWith((message) => updates(message as RuntimeState))
          as RuntimeState;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuntimeState() / RuntimeState.new instead')
  static RuntimeState create() => RuntimeState._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeState._();
  @$core.override
  RuntimeState createEmptyInstance() => RuntimeState._();
  @$core.pragma('dart2js:noInline')
  static RuntimeState getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RuntimeState>(
          RuntimeState.$_createMessage);
  static RuntimeState? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get deviceInstanceId => $_getSZ(0);
  @$pb.TagNumber(1)
  set deviceInstanceId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceInstanceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceInstanceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $0.AuthResponse get session => $_getN(1);
  @$pb.TagNumber(2)
  set session($0.AuthResponse value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasSession() => $_has(1);
  @$pb.TagNumber(2)
  void clearSession() => $_clearField(2);
  @$pb.TagNumber(2)
  $0.AuthResponse ensureSession() => $_ensure(1);

  @$pb.TagNumber(3)
  $pb.PbList<ConversationState> get conversations => $_getList(2);

  @$pb.TagNumber(4)
  $pb.PbList<PendingSend> get pendingSends => $_getList(3);

  @$pb.TagNumber(5)
  $fixnum.Int64 get ownerId => $_getI64(4);
  @$pb.TagNumber(5)
  set ownerId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOwnerId() => $_has(4);
  @$pb.TagNumber(5)
  void clearOwnerId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get gatewayEndpoint => $_getSZ(5);
  @$pb.TagNumber(6)
  set gatewayEndpoint($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasGatewayEndpoint() => $_has(5);
  @$pb.TagNumber(6)
  void clearGatewayEndpoint() => $_clearField(6);
}

class ConversationState extends $pb.GeneratedMessage {
  factory ConversationState({
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? cursor,
    $fixnum.Int64? confirmedCursor,
    $core.Iterable<$1.Entry>? messages,
    $1.ReadState? ownRead,
    $1.ReadState? peerRead,
  }) {
    final result = ConversationState._();
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (cursor != null) result.cursor = cursor;
    if (confirmedCursor != null) result.confirmedCursor = confirmedCursor;
    if (messages != null) result.messages.addAll(messages);
    if (ownRead != null) result.ownRead = ownRead;
    if (peerRead != null) result.peerRead = peerRead;
    return result;
  }

  ConversationState._();

  factory ConversationState.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationState()..mergeFromBuffer(data, registry);
  factory ConversationState.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationState()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConversationState',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: ConversationState.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'cursor')
    ..aInt64(4, _omitFieldNames ? '' : 'confirmedCursor')
    ..pPM<$1.Entry>(5, _omitFieldNames ? '' : 'messages',
        subBuilder: $1.Entry.$_createMessage)
    ..aOM<$1.ReadState>(6, _omitFieldNames ? '' : 'ownRead',
        subBuilder: $1.ReadState.$_createMessage)
    ..aOM<$1.ReadState>(7, _omitFieldNames ? '' : 'peerRead',
        subBuilder: $1.ReadState.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationState clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationState copyWith(void Function(ConversationState) updates) =>
      super.copyWith((message) => updates(message as ConversationState))
          as ConversationState;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConversationState() / ConversationState.new instead')
  static ConversationState create() => ConversationState._();
  static $pb.GeneratedMessage $_createMessage() => ConversationState._();
  @$core.override
  ConversationState createEmptyInstance() => ConversationState._();
  @$core.pragma('dart2js:noInline')
  static ConversationState getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConversationState>(
          ConversationState.$_createMessage);
  static ConversationState? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get cursor => $_getI64(2);
  @$pb.TagNumber(3)
  set cursor($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCursor() => $_has(2);
  @$pb.TagNumber(3)
  void clearCursor() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get confirmedCursor => $_getI64(3);
  @$pb.TagNumber(4)
  set confirmedCursor($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasConfirmedCursor() => $_has(3);
  @$pb.TagNumber(4)
  void clearConfirmedCursor() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$1.Entry> get messages => $_getList(4);

  @$pb.TagNumber(6)
  $1.ReadState get ownRead => $_getN(5);
  @$pb.TagNumber(6)
  set ownRead($1.ReadState value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasOwnRead() => $_has(5);
  @$pb.TagNumber(6)
  void clearOwnRead() => $_clearField(6);
  @$pb.TagNumber(6)
  $1.ReadState ensureOwnRead() => $_ensure(5);

  @$pb.TagNumber(7)
  $1.ReadState get peerRead => $_getN(6);
  @$pb.TagNumber(7)
  set peerRead($1.ReadState value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasPeerRead() => $_has(6);
  @$pb.TagNumber(7)
  void clearPeerRead() => $_clearField(7);
  @$pb.TagNumber(7)
  $1.ReadState ensurePeerRead() => $_ensure(6);
}

class PendingSend extends $pb.GeneratedMessage {
  factory PendingSend({
    $core.String? clientMsgId,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $1.Kind? kind,
    $1.MessageContent? content,
  }) {
    final result = PendingSend._();
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (kind != null) result.kind = kind;
    if (content != null) result.content = content;
    return result;
  }

  PendingSend._();

  factory PendingSend.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PendingSend()..mergeFromBuffer(data, registry);
  factory PendingSend.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PendingSend()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PendingSend',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: PendingSend.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'clientMsgId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aE<$1.Kind>(5, _omitFieldNames ? '' : 'kind', enumValues: $1.Kind.values)
    ..aOM<$1.MessageContent>(6, _omitFieldNames ? '' : 'content',
        subBuilder: $1.MessageContent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PendingSend clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PendingSend copyWith(void Function(PendingSend) updates) =>
      super.copyWith((message) => updates(message as PendingSend))
          as PendingSend;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PendingSend() / PendingSend.new instead')
  static PendingSend create() => PendingSend._();
  static $pb.GeneratedMessage $_createMessage() => PendingSend._();
  @$core.override
  PendingSend createEmptyInstance() => PendingSend._();
  @$core.pragma('dart2js:noInline')
  static PendingSend getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PendingSend>(
          PendingSend.$_createMessage);
  static PendingSend? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get clientMsgId => $_getSZ(0);
  @$pb.TagNumber(1)
  set clientMsgId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasClientMsgId() => $_has(0);
  @$pb.TagNumber(1)
  void clearClientMsgId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get groupId => $_getSZ(2);
  @$pb.TagNumber(3)
  set groupId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGroupId() => $_has(2);
  @$pb.TagNumber(3)
  void clearGroupId() => $_clearField(3);

  @$pb.TagNumber(5)
  $1.Kind get kind => $_getN(3);
  @$pb.TagNumber(5)
  set kind($1.Kind value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(5)
  void clearKind() => $_clearField(5);

  @$pb.TagNumber(6)
  $1.MessageContent get content => $_getN(4);
  @$pb.TagNumber(6)
  set content($1.MessageContent value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(6)
  void clearContent() => $_clearField(6);
  @$pb.TagNumber(6)
  $1.MessageContent ensureContent() => $_ensure(4);
}

class RuntimeEvent extends $pb.GeneratedMessage {
  factory RuntimeEvent({
    EventKind? kind,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? messageId,
    $core.String? detail,
    $core.String? eventId,
    $2.Notification? notification,
    $3.ServiceError? error,
    $1.Entry? message,
  }) {
    final result = RuntimeEvent._();
    if (kind != null) result.kind = kind;
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (messageId != null) result.messageId = messageId;
    if (detail != null) result.detail = detail;
    if (eventId != null) result.eventId = eventId;
    if (notification != null) result.notification = notification;
    if (error != null) result.error = error;
    if (message != null) result.message = message;
    return result;
  }

  RuntimeEvent._();

  factory RuntimeEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeEvent()..mergeFromBuffer(data, registry);
  factory RuntimeEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuntimeEvent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuntimeEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: RuntimeEvent.$_createMessage)
    ..aE<EventKind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: EventKind.values)
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'groupId')
    ..aInt64(4, _omitFieldNames ? '' : 'messageId')
    ..aOS(5, _omitFieldNames ? '' : 'detail')
    ..aOS(6, _omitFieldNames ? '' : 'eventId')
    ..aOM<$2.Notification>(7, _omitFieldNames ? '' : 'notification',
        subBuilder: $2.Notification.$_createMessage)
    ..aOM<$3.ServiceError>(8, _omitFieldNames ? '' : 'error',
        subBuilder: $3.ServiceError.$_createMessage)
    ..aOM<$1.Entry>(9, _omitFieldNames ? '' : 'message',
        subBuilder: $1.Entry.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuntimeEvent copyWith(void Function(RuntimeEvent) updates) =>
      super.copyWith((message) => updates(message as RuntimeEvent))
          as RuntimeEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuntimeEvent() / RuntimeEvent.new instead')
  static RuntimeEvent create() => RuntimeEvent._();
  static $pb.GeneratedMessage $_createMessage() => RuntimeEvent._();
  @$core.override
  RuntimeEvent createEmptyInstance() => RuntimeEvent._();
  @$core.pragma('dart2js:noInline')
  static RuntimeEvent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RuntimeEvent>(
          RuntimeEvent.$_createMessage);
  static RuntimeEvent? _defaultInstance;

  @$pb.TagNumber(1)
  EventKind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(EventKind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get groupId => $_getSZ(2);
  @$pb.TagNumber(3)
  set groupId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGroupId() => $_has(2);
  @$pb.TagNumber(3)
  void clearGroupId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get messageId => $_getI64(3);
  @$pb.TagNumber(4)
  set messageId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMessageId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMessageId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get detail => $_getSZ(4);
  @$pb.TagNumber(5)
  set detail($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDetail() => $_has(4);
  @$pb.TagNumber(5)
  void clearDetail() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get eventId => $_getSZ(5);
  @$pb.TagNumber(6)
  set eventId($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasEventId() => $_has(5);
  @$pb.TagNumber(6)
  void clearEventId() => $_clearField(6);

  @$pb.TagNumber(7)
  $2.Notification get notification => $_getN(6);
  @$pb.TagNumber(7)
  set notification($2.Notification value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasNotification() => $_has(6);
  @$pb.TagNumber(7)
  void clearNotification() => $_clearField(7);
  @$pb.TagNumber(7)
  $2.Notification ensureNotification() => $_ensure(6);

  @$pb.TagNumber(8)
  $3.ServiceError get error => $_getN(7);
  @$pb.TagNumber(8)
  set error($3.ServiceError value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasError() => $_has(7);
  @$pb.TagNumber(8)
  void clearError() => $_clearField(8);
  @$pb.TagNumber(8)
  $3.ServiceError ensureError() => $_ensure(7);

  @$pb.TagNumber(9)
  $1.Entry get message => $_getN(8);
  @$pb.TagNumber(9)
  set message($1.Entry value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasMessage() => $_has(8);
  @$pb.TagNumber(9)
  void clearMessage() => $_clearField(9);
  @$pb.TagNumber(9)
  $1.Entry ensureMessage() => $_ensure(8);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
