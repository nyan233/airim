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

import '../contact/api.pb.dart' as $1;
import '../infra/mqtt/api.pb.dart' as $4;
import '../message/api.pb.dart' as $3;
import '../timeline/api.pb.dart' as $2;
import '../user/api.pb.dart' as $0;
import 'protocol.pb.dart' as $5;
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
    $core.Iterable<$1.Contact>? contacts,
    $core.Iterable<$1.Contact>? applications,
    $core.Iterable<Greeting>? greetings,
    $core.Iterable<GreetingDismissal>? dismissedGreetings,
    $core.Iterable<$core.String>? contactEventIds,
    $core.Iterable<PendingApplication>? pendingApplications,
    TimelineState? timeline,
  }) {
    final result = RuntimeState._();
    if (deviceInstanceId != null) result.deviceInstanceId = deviceInstanceId;
    if (session != null) result.session = session;
    if (conversations != null) result.conversations.addAll(conversations);
    if (pendingSends != null) result.pendingSends.addAll(pendingSends);
    if (ownerId != null) result.ownerId = ownerId;
    if (gatewayEndpoint != null) result.gatewayEndpoint = gatewayEndpoint;
    if (contacts != null) result.contacts.addAll(contacts);
    if (applications != null) result.applications.addAll(applications);
    if (greetings != null) result.greetings.addAll(greetings);
    if (dismissedGreetings != null)
      result.dismissedGreetings.addAll(dismissedGreetings);
    if (contactEventIds != null) result.contactEventIds.addAll(contactEventIds);
    if (pendingApplications != null)
      result.pendingApplications.addAll(pendingApplications);
    if (timeline != null) result.timeline = timeline;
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
    ..pPM<$1.Contact>(7, _omitFieldNames ? '' : 'contacts',
        subBuilder: $1.Contact.$_createMessage)
    ..pPM<$1.Contact>(8, _omitFieldNames ? '' : 'applications',
        subBuilder: $1.Contact.$_createMessage)
    ..pPM<Greeting>(9, _omitFieldNames ? '' : 'greetings',
        subBuilder: Greeting.$_createMessage)
    ..pPM<GreetingDismissal>(10, _omitFieldNames ? '' : 'dismissedGreetings',
        subBuilder: GreetingDismissal.$_createMessage)
    ..pPS(11, _omitFieldNames ? '' : 'contactEventIds')
    ..pPM<PendingApplication>(12, _omitFieldNames ? '' : 'pendingApplications',
        subBuilder: PendingApplication.$_createMessage)
    ..aOM<TimelineState>(13, _omitFieldNames ? '' : 'timeline',
        subBuilder: TimelineState.$_createMessage)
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

  @$pb.TagNumber(7)
  $pb.PbList<$1.Contact> get contacts => $_getList(6);

  @$pb.TagNumber(8)
  $pb.PbList<$1.Contact> get applications => $_getList(7);

  @$pb.TagNumber(9)
  $pb.PbList<Greeting> get greetings => $_getList(8);

  /// Keep dismissals per account across logout and account changes.
  @$pb.TagNumber(10)
  $pb.PbList<GreetingDismissal> get dismissedGreetings => $_getList(9);

  @$pb.TagNumber(11)
  $pb.PbList<$core.String> get contactEventIds => $_getList(10);

  @$pb.TagNumber(12)
  $pb.PbList<PendingApplication> get pendingApplications => $_getList(11);

  @$pb.TagNumber(13)
  TimelineState get timeline => $_getN(12);
  @$pb.TagNumber(13)
  set timeline(TimelineState value) => $_setField(13, value);
  @$pb.TagNumber(13)
  $core.bool hasTimeline() => $_has(12);
  @$pb.TagNumber(13)
  void clearTimeline() => $_clearField(13);
  @$pb.TagNumber(13)
  TimelineState ensureTimeline() => $_ensure(12);
}

class TimelineState extends $pb.GeneratedMessage {
  factory TimelineState({
    $fixnum.Int64? syncedSeq,
    $fixnum.Int64? readThrough,
    $fixnum.Int64? unreadCount,
    $core.Iterable<$2.Notification>? notifications,
    $2.SettingsResponse? settings,
    $core.Iterable<$core.String>? eventIds,
    $2.FeedResponse? feed,
    $fixnum.Int64? checkedAtMs,
  }) {
    final result = TimelineState._();
    if (syncedSeq != null) result.syncedSeq = syncedSeq;
    if (readThrough != null) result.readThrough = readThrough;
    if (unreadCount != null) result.unreadCount = unreadCount;
    if (notifications != null) result.notifications.addAll(notifications);
    if (settings != null) result.settings = settings;
    if (eventIds != null) result.eventIds.addAll(eventIds);
    if (feed != null) result.feed = feed;
    if (checkedAtMs != null) result.checkedAtMs = checkedAtMs;
    return result;
  }

  TimelineState._();

  factory TimelineState.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimelineState()..mergeFromBuffer(data, registry);
  factory TimelineState.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimelineState()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimelineState',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: TimelineState.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'syncedSeq')
    ..aInt64(2, _omitFieldNames ? '' : 'readThrough')
    ..aInt64(3, _omitFieldNames ? '' : 'unreadCount')
    ..pPM<$2.Notification>(4, _omitFieldNames ? '' : 'notifications',
        subBuilder: $2.Notification.$_createMessage)
    ..aOM<$2.SettingsResponse>(5, _omitFieldNames ? '' : 'settings',
        subBuilder: $2.SettingsResponse.$_createMessage)
    ..pPS(6, _omitFieldNames ? '' : 'eventIds')
    ..aOM<$2.FeedResponse>(7, _omitFieldNames ? '' : 'feed',
        subBuilder: $2.FeedResponse.$_createMessage)
    ..aInt64(8, _omitFieldNames ? '' : 'checkedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimelineState clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimelineState copyWith(void Function(TimelineState) updates) =>
      super.copyWith((message) => updates(message as TimelineState))
          as TimelineState;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TimelineState() / TimelineState.new instead')
  static TimelineState create() => TimelineState._();
  static $pb.GeneratedMessage $_createMessage() => TimelineState._();
  @$core.override
  TimelineState createEmptyInstance() => TimelineState._();
  @$core.pragma('dart2js:noInline')
  static TimelineState getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TimelineState>(
          TimelineState.$_createMessage);
  static TimelineState? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get syncedSeq => $_getI64(0);
  @$pb.TagNumber(1)
  set syncedSeq($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSyncedSeq() => $_has(0);
  @$pb.TagNumber(1)
  void clearSyncedSeq() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get readThrough => $_getI64(1);
  @$pb.TagNumber(2)
  set readThrough($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReadThrough() => $_has(1);
  @$pb.TagNumber(2)
  void clearReadThrough() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get unreadCount => $_getI64(2);
  @$pb.TagNumber(3)
  set unreadCount($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUnreadCount() => $_has(2);
  @$pb.TagNumber(3)
  void clearUnreadCount() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$2.Notification> get notifications => $_getList(3);

  @$pb.TagNumber(5)
  $2.SettingsResponse get settings => $_getN(4);
  @$pb.TagNumber(5)
  set settings($2.SettingsResponse value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasSettings() => $_has(4);
  @$pb.TagNumber(5)
  void clearSettings() => $_clearField(5);
  @$pb.TagNumber(5)
  $2.SettingsResponse ensureSettings() => $_ensure(4);

  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get eventIds => $_getList(5);

  /// Only an in-memory, revalidated first page. Never persist a friend's content.
  @$pb.TagNumber(7)
  $2.FeedResponse get feed => $_getN(6);
  @$pb.TagNumber(7)
  set feed($2.FeedResponse value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasFeed() => $_has(6);
  @$pb.TagNumber(7)
  void clearFeed() => $_clearField(7);
  @$pb.TagNumber(7)
  $2.FeedResponse ensureFeed() => $_ensure(6);

  @$pb.TagNumber(8)
  $fixnum.Int64 get checkedAtMs => $_getI64(7);
  @$pb.TagNumber(8)
  set checkedAtMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasCheckedAtMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearCheckedAtMs() => $_clearField(8);
}

class PendingApplication extends $pb.GeneratedMessage {
  factory PendingApplication({
    $fixnum.Int64? contactId,
    $core.String? requestId,
  }) {
    final result = PendingApplication._();
    if (contactId != null) result.contactId = contactId;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  PendingApplication._();

  factory PendingApplication.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PendingApplication()..mergeFromBuffer(data, registry);
  factory PendingApplication.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PendingApplication()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PendingApplication',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: PendingApplication.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'contactId')
    ..aOS(2, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PendingApplication clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PendingApplication copyWith(void Function(PendingApplication) updates) =>
      super.copyWith((message) => updates(message as PendingApplication))
          as PendingApplication;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PendingApplication() / PendingApplication.new instead')
  static PendingApplication create() => PendingApplication._();
  static $pb.GeneratedMessage $_createMessage() => PendingApplication._();
  @$core.override
  PendingApplication createEmptyInstance() => PendingApplication._();
  @$core.pragma('dart2js:noInline')
  static PendingApplication getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PendingApplication>(
          PendingApplication.$_createMessage);
  static PendingApplication? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get contactId => $_getI64(0);
  @$pb.TagNumber(1)
  set contactId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContactId() => $_has(0);
  @$pb.TagNumber(1)
  void clearContactId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get requestId => $_getSZ(1);
  @$pb.TagNumber(2)
  set requestId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRequestId() => $_has(1);
  @$pb.TagNumber(2)
  void clearRequestId() => $_clearField(2);
}

class Greeting extends $pb.GeneratedMessage {
  factory Greeting({
    $fixnum.Int64? peerId,
    $fixnum.Int64? applicationVersion,
    $fixnum.Int64? acceptedAtMs,
    $core.String? name,
    $core.String? avatarUrl,
    $core.bool? pinned,
  }) {
    final result = Greeting._();
    if (peerId != null) result.peerId = peerId;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    if (acceptedAtMs != null) result.acceptedAtMs = acceptedAtMs;
    if (name != null) result.name = name;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (pinned != null) result.pinned = pinned;
    return result;
  }

  Greeting._();

  factory Greeting.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Greeting()..mergeFromBuffer(data, registry);
  factory Greeting.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Greeting()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Greeting',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: Greeting.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aInt64(2, _omitFieldNames ? '' : 'applicationVersion')
    ..aInt64(3, _omitFieldNames ? '' : 'acceptedAtMs')
    ..aOS(4, _omitFieldNames ? '' : 'name')
    ..aOS(5, _omitFieldNames ? '' : 'avatarUrl')
    ..aOB(6, _omitFieldNames ? '' : 'pinned')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Greeting clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Greeting copyWith(void Function(Greeting) updates) =>
      super.copyWith((message) => updates(message as Greeting)) as Greeting;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Greeting() / Greeting.new instead')
  static Greeting create() => Greeting._();
  static $pb.GeneratedMessage $_createMessage() => Greeting._();
  @$core.override
  Greeting createEmptyInstance() => Greeting._();
  @$core.pragma('dart2js:noInline')
  static Greeting getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Greeting>(Greeting.$_createMessage);
  static Greeting? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get applicationVersion => $_getI64(1);
  @$pb.TagNumber(2)
  set applicationVersion($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasApplicationVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearApplicationVersion() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get acceptedAtMs => $_getI64(2);
  @$pb.TagNumber(3)
  set acceptedAtMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAcceptedAtMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearAcceptedAtMs() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get name => $_getSZ(3);
  @$pb.TagNumber(4)
  set name($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasName() => $_has(3);
  @$pb.TagNumber(4)
  void clearName() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get avatarUrl => $_getSZ(4);
  @$pb.TagNumber(5)
  set avatarUrl($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAvatarUrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearAvatarUrl() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get pinned => $_getBF(5);
  @$pb.TagNumber(6)
  set pinned($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPinned() => $_has(5);
  @$pb.TagNumber(6)
  void clearPinned() => $_clearField(6);
}

class GreetingDismissal extends $pb.GeneratedMessage {
  factory GreetingDismissal({
    $fixnum.Int64? ownerId,
    $fixnum.Int64? peerId,
    $fixnum.Int64? applicationVersion,
  }) {
    final result = GreetingDismissal._();
    if (ownerId != null) result.ownerId = ownerId;
    if (peerId != null) result.peerId = peerId;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    return result;
  }

  GreetingDismissal._();

  factory GreetingDismissal.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GreetingDismissal()..mergeFromBuffer(data, registry);
  factory GreetingDismissal.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GreetingDismissal()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GreetingDismissal',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: GreetingDismissal.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'ownerId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'applicationVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GreetingDismissal clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GreetingDismissal copyWith(void Function(GreetingDismissal) updates) =>
      super.copyWith((message) => updates(message as GreetingDismissal))
          as GreetingDismissal;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GreetingDismissal() / GreetingDismissal.new instead')
  static GreetingDismissal create() => GreetingDismissal._();
  static $pb.GeneratedMessage $_createMessage() => GreetingDismissal._();
  @$core.override
  GreetingDismissal createEmptyInstance() => GreetingDismissal._();
  @$core.pragma('dart2js:noInline')
  static GreetingDismissal getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GreetingDismissal>(
          GreetingDismissal.$_createMessage);
  static GreetingDismissal? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get ownerId => $_getI64(0);
  @$pb.TagNumber(1)
  set ownerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOwnerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearOwnerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get applicationVersion => $_getI64(2);
  @$pb.TagNumber(3)
  set applicationVersion($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasApplicationVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearApplicationVersion() => $_clearField(3);
}

class ConversationState extends $pb.GeneratedMessage {
  factory ConversationState({
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? cursor,
    $fixnum.Int64? confirmedCursor,
    $core.Iterable<$3.Entry>? messages,
    $3.ReadState? ownRead,
    $3.ReadState? peerRead,
    $core.Iterable<$3.Block>? blocks,
    $fixnum.Int64? revocationSeq,
    $core.Iterable<$fixnum.Int64>? pendingStreamIds,
    $fixnum.Int64? revocationCheckNextId,
    $fixnum.Int64? joinedRevision,
    $fixnum.Int64? joinedAfterMsgId,
    $fixnum.Int64? firstVisibleMsgId,
  }) {
    final result = ConversationState._();
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (cursor != null) result.cursor = cursor;
    if (confirmedCursor != null) result.confirmedCursor = confirmedCursor;
    if (messages != null) result.messages.addAll(messages);
    if (ownRead != null) result.ownRead = ownRead;
    if (peerRead != null) result.peerRead = peerRead;
    if (blocks != null) result.blocks.addAll(blocks);
    if (revocationSeq != null) result.revocationSeq = revocationSeq;
    if (pendingStreamIds != null)
      result.pendingStreamIds.addAll(pendingStreamIds);
    if (revocationCheckNextId != null)
      result.revocationCheckNextId = revocationCheckNextId;
    if (joinedRevision != null) result.joinedRevision = joinedRevision;
    if (joinedAfterMsgId != null) result.joinedAfterMsgId = joinedAfterMsgId;
    if (firstVisibleMsgId != null) result.firstVisibleMsgId = firstVisibleMsgId;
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
    ..pPM<$3.Entry>(5, _omitFieldNames ? '' : 'messages',
        subBuilder: $3.Entry.$_createMessage)
    ..aOM<$3.ReadState>(6, _omitFieldNames ? '' : 'ownRead',
        subBuilder: $3.ReadState.$_createMessage)
    ..aOM<$3.ReadState>(7, _omitFieldNames ? '' : 'peerRead',
        subBuilder: $3.ReadState.$_createMessage)
    ..pPM<$3.Block>(8, _omitFieldNames ? '' : 'blocks',
        subBuilder: $3.Block.$_createMessage)
    ..aInt64(9, _omitFieldNames ? '' : 'revocationSeq')
    ..p<$fixnum.Int64>(
        10, _omitFieldNames ? '' : 'pendingStreamIds', $pb.PbFieldType.K6)
    ..aInt64(11, _omitFieldNames ? '' : 'revocationCheckNextId')
    ..aInt64(12, _omitFieldNames ? '' : 'joinedRevision')
    ..aInt64(13, _omitFieldNames ? '' : 'joinedAfterMsgId')
    ..aInt64(14, _omitFieldNames ? '' : 'firstVisibleMsgId')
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
  $pb.PbList<$3.Entry> get messages => $_getList(4);

  @$pb.TagNumber(6)
  $3.ReadState get ownRead => $_getN(5);
  @$pb.TagNumber(6)
  set ownRead($3.ReadState value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasOwnRead() => $_has(5);
  @$pb.TagNumber(6)
  void clearOwnRead() => $_clearField(6);
  @$pb.TagNumber(6)
  $3.ReadState ensureOwnRead() => $_ensure(5);

  @$pb.TagNumber(7)
  $3.ReadState get peerRead => $_getN(6);
  @$pb.TagNumber(7)
  set peerRead($3.ReadState value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasPeerRead() => $_has(6);
  @$pb.TagNumber(7)
  void clearPeerRead() => $_clearField(7);
  @$pb.TagNumber(7)
  $3.ReadState ensurePeerRead() => $_ensure(6);

  @$pb.TagNumber(8)
  $pb.PbList<$3.Block> get blocks => $_getList(7);

  /// Absent on snapshots that predate incremental revocation sync.
  @$pb.TagNumber(9)
  $fixnum.Int64 get revocationSeq => $_getI64(8);
  @$pb.TagNumber(9)
  set revocationSeq($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRevocationSeq() => $_has(8);
  @$pb.TagNumber(9)
  void clearRevocationSeq() => $_clearField(9);

  /// Only unfinished multi-block messages need periodic catch-up.
  @$pb.TagNumber(10)
  $pb.PbList<$fixnum.Int64> get pendingStreamIds => $_getList(9);

  /// Resume a pre-upgrade cache check at this ID. Keep revocation_seq at the
  /// head observed before the first batch so concurrent revocations replay.
  @$pb.TagNumber(11)
  $fixnum.Int64 get revocationCheckNextId => $_getI64(10);
  @$pb.TagNumber(11)
  set revocationCheckNextId($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasRevocationCheckNextId() => $_has(10);
  @$pb.TagNumber(11)
  void clearRevocationCheckNextId() => $_clearField(11);

  @$pb.TagNumber(12)
  $fixnum.Int64 get joinedRevision => $_getI64(11);
  @$pb.TagNumber(12)
  set joinedRevision($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasJoinedRevision() => $_has(11);
  @$pb.TagNumber(12)
  void clearJoinedRevision() => $_clearField(12);

  @$pb.TagNumber(13)
  $fixnum.Int64 get joinedAfterMsgId => $_getI64(12);
  @$pb.TagNumber(13)
  set joinedAfterMsgId($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasJoinedAfterMsgId() => $_has(12);
  @$pb.TagNumber(13)
  void clearJoinedAfterMsgId() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get firstVisibleMsgId => $_getI64(13);
  @$pb.TagNumber(14)
  set firstVisibleMsgId($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasFirstVisibleMsgId() => $_has(13);
  @$pb.TagNumber(14)
  void clearFirstVisibleMsgId() => $_clearField(14);
}

class PendingSend extends $pb.GeneratedMessage {
  factory PendingSend({
    $core.String? clientMsgId,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $3.Kind? kind,
    $3.MessageContent? content,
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
    ..aE<$3.Kind>(5, _omitFieldNames ? '' : 'kind', enumValues: $3.Kind.values)
    ..aOM<$3.MessageContent>(6, _omitFieldNames ? '' : 'content',
        subBuilder: $3.MessageContent.$_createMessage)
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
  $3.Kind get kind => $_getN(3);
  @$pb.TagNumber(5)
  set kind($3.Kind value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(5)
  void clearKind() => $_clearField(5);

  @$pb.TagNumber(6)
  $3.MessageContent get content => $_getN(4);
  @$pb.TagNumber(6)
  set content($3.MessageContent value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(6)
  void clearContent() => $_clearField(6);
  @$pb.TagNumber(6)
  $3.MessageContent ensureContent() => $_ensure(4);
}

/// A host may accept these transitions synchronously before protocol
/// acknowledgements. A snapshot is never sent over the network.
class StateChange extends $pb.GeneratedMessage {
  factory StateChange({
    RuntimeState? state,
    RuntimeEvent? event,
  }) {
    final result = StateChange._();
    if (state != null) result.state = state;
    if (event != null) result.event = event;
    return result;
  }

  StateChange._();

  factory StateChange.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StateChange()..mergeFromBuffer(data, registry);
  factory StateChange.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StateChange()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StateChange',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: StateChange.$_createMessage)
    ..aOM<RuntimeState>(1, _omitFieldNames ? '' : 'state',
        subBuilder: RuntimeState.$_createMessage)
    ..aOM<RuntimeEvent>(2, _omitFieldNames ? '' : 'event',
        subBuilder: RuntimeEvent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StateChange clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StateChange copyWith(void Function(StateChange) updates) =>
      super.copyWith((message) => updates(message as StateChange))
          as StateChange;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StateChange() / StateChange.new instead')
  static StateChange create() => StateChange._();
  static $pb.GeneratedMessage $_createMessage() => StateChange._();
  @$core.override
  StateChange createEmptyInstance() => StateChange._();
  @$core.pragma('dart2js:noInline')
  static StateChange getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StateChange>(
          StateChange.$_createMessage);
  static StateChange? _defaultInstance;

  @$pb.TagNumber(1)
  RuntimeState get state => $_getN(0);
  @$pb.TagNumber(1)
  set state(RuntimeState value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasState() => $_has(0);
  @$pb.TagNumber(1)
  void clearState() => $_clearField(1);
  @$pb.TagNumber(1)
  RuntimeState ensureState() => $_ensure(0);

  @$pb.TagNumber(2)
  RuntimeEvent get event => $_getN(1);
  @$pb.TagNumber(2)
  set event(RuntimeEvent value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasEvent() => $_has(1);
  @$pb.TagNumber(2)
  void clearEvent() => $_clearField(2);
  @$pb.TagNumber(2)
  RuntimeEvent ensureEvent() => $_ensure(1);
}

class RuntimeEvent extends $pb.GeneratedMessage {
  factory RuntimeEvent({
    EventKind? kind,
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? messageId,
    $core.String? detail,
    $core.String? eventId,
    $4.Notification? notification,
    $5.ServiceError? error,
    $3.Entry? message,
    $core.Iterable<$3.Block>? blocks,
    PendingSend? send,
    $core.String? failedRoute,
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
    if (blocks != null) result.blocks.addAll(blocks);
    if (send != null) result.send = send;
    if (failedRoute != null) result.failedRoute = failedRoute;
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
    ..aOM<$4.Notification>(7, _omitFieldNames ? '' : 'notification',
        subBuilder: $4.Notification.$_createMessage)
    ..aOM<$5.ServiceError>(8, _omitFieldNames ? '' : 'error',
        subBuilder: $5.ServiceError.$_createMessage)
    ..aOM<$3.Entry>(9, _omitFieldNames ? '' : 'message',
        subBuilder: $3.Entry.$_createMessage)
    ..pPM<$3.Block>(10, _omitFieldNames ? '' : 'blocks',
        subBuilder: $3.Block.$_createMessage)
    ..aOM<PendingSend>(11, _omitFieldNames ? '' : 'send',
        subBuilder: PendingSend.$_createMessage)
    ..aOS(12, _omitFieldNames ? '' : 'failedRoute')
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
  $4.Notification get notification => $_getN(6);
  @$pb.TagNumber(7)
  set notification($4.Notification value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasNotification() => $_has(6);
  @$pb.TagNumber(7)
  void clearNotification() => $_clearField(7);
  @$pb.TagNumber(7)
  $4.Notification ensureNotification() => $_ensure(6);

  @$pb.TagNumber(8)
  $5.ServiceError get error => $_getN(7);
  @$pb.TagNumber(8)
  set error($5.ServiceError value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasError() => $_has(7);
  @$pb.TagNumber(8)
  void clearError() => $_clearField(8);
  @$pb.TagNumber(8)
  $5.ServiceError ensureError() => $_ensure(7);

  @$pb.TagNumber(9)
  $3.Entry get message => $_getN(8);
  @$pb.TagNumber(9)
  set message($3.Entry value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasMessage() => $_has(8);
  @$pb.TagNumber(9)
  void clearMessage() => $_clearField(9);
  @$pb.TagNumber(9)
  $3.Entry ensureMessage() => $_ensure(8);

  @$pb.TagNumber(10)
  $pb.PbList<$3.Block> get blocks => $_getList(9);

  /// SEND_FAILED carries the exact request without a session credential.
  @$pb.TagNumber(11)
  PendingSend get send => $_getN(10);
  @$pb.TagNumber(11)
  set send(PendingSend value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasSend() => $_has(10);
  @$pb.TagNumber(11)
  void clearSend() => $_clearField(11);
  @$pb.TagNumber(11)
  PendingSend ensureSend() => $_ensure(10);

  /// ERROR may identify the local operation that failed in the background.
  /// A successful retry of that operation supersedes the error.
  @$pb.TagNumber(12)
  $core.String get failedRoute => $_getSZ(11);
  @$pb.TagNumber(12)
  set failedRoute($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasFailedRoute() => $_has(11);
  @$pb.TagNumber(12)
  void clearFailedRoute() => $_clearField(12);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
