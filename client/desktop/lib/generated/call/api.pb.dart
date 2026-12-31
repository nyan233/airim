// This is a generated file - do not edit.
//
// Generated from call/api.proto.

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

class Call extends $pb.GeneratedMessage {
  factory Call({
    $core.String? callId,
    $fixnum.Int64? callerId,
    $fixnum.Int64? calleeId,
    $core.bool? video,
    Phase? phase,
    Reason? reason,
    $fixnum.Int64? version,
    $fixnum.Int64? createdAtMs,
    $fixnum.Int64? connectedAtMs,
    $fixnum.Int64? endedAtMs,
    $fixnum.Int64? expiresAtMs,
    $core.int? generation,
    $core.bool? recoverySupported,
    $core.String? recoveryId,
    $core.bool? recoveryReady,
    $core.bool? rebuilt,
  }) {
    final result = Call._();
    if (callId != null) result.callId = callId;
    if (callerId != null) result.callerId = callerId;
    if (calleeId != null) result.calleeId = calleeId;
    if (video != null) result.video = video;
    if (phase != null) result.phase = phase;
    if (reason != null) result.reason = reason;
    if (version != null) result.version = version;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (connectedAtMs != null) result.connectedAtMs = connectedAtMs;
    if (endedAtMs != null) result.endedAtMs = endedAtMs;
    if (expiresAtMs != null) result.expiresAtMs = expiresAtMs;
    if (generation != null) result.generation = generation;
    if (recoverySupported != null) result.recoverySupported = recoverySupported;
    if (recoveryId != null) result.recoveryId = recoveryId;
    if (recoveryReady != null) result.recoveryReady = recoveryReady;
    if (rebuilt != null) result.rebuilt = rebuilt;
    return result;
  }

  Call._();

  factory Call.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Call()..mergeFromBuffer(data, registry);
  factory Call.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Call()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Call',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: Call.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'callId')
    ..aInt64(2, _omitFieldNames ? '' : 'callerId')
    ..aInt64(3, _omitFieldNames ? '' : 'calleeId')
    ..aOB(4, _omitFieldNames ? '' : 'video')
    ..aE<Phase>(5, _omitFieldNames ? '' : 'phase', enumValues: Phase.values)
    ..aE<Reason>(6, _omitFieldNames ? '' : 'reason', enumValues: Reason.values)
    ..aInt64(7, _omitFieldNames ? '' : 'version')
    ..aInt64(8, _omitFieldNames ? '' : 'createdAtMs')
    ..aInt64(9, _omitFieldNames ? '' : 'connectedAtMs')
    ..aInt64(10, _omitFieldNames ? '' : 'endedAtMs')
    ..aInt64(11, _omitFieldNames ? '' : 'expiresAtMs')
    ..aI(12, _omitFieldNames ? '' : 'generation',
        fieldType: $pb.PbFieldType.OU3)
    ..aOB(13, _omitFieldNames ? '' : 'recoverySupported')
    ..aOS(14, _omitFieldNames ? '' : 'recoveryId')
    ..aOB(15, _omitFieldNames ? '' : 'recoveryReady')
    ..aOB(16, _omitFieldNames ? '' : 'rebuilt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Call clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Call copyWith(void Function(Call) updates) =>
      super.copyWith((message) => updates(message as Call)) as Call;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Call() / Call.new instead')
  static Call create() => Call._();
  static $pb.GeneratedMessage $_createMessage() => Call._();
  @$core.override
  Call createEmptyInstance() => Call._();
  @$core.pragma('dart2js:noInline')
  static Call getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Call>(Call.$_createMessage);
  static Call? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get callId => $_getSZ(0);
  @$pb.TagNumber(1)
  set callId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCallId() => $_has(0);
  @$pb.TagNumber(1)
  void clearCallId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get callerId => $_getI64(1);
  @$pb.TagNumber(2)
  set callerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCallerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCallerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get calleeId => $_getI64(2);
  @$pb.TagNumber(3)
  set calleeId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCalleeId() => $_has(2);
  @$pb.TagNumber(3)
  void clearCalleeId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get video => $_getBF(3);
  @$pb.TagNumber(4)
  set video($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasVideo() => $_has(3);
  @$pb.TagNumber(4)
  void clearVideo() => $_clearField(4);

  @$pb.TagNumber(5)
  Phase get phase => $_getN(4);
  @$pb.TagNumber(5)
  set phase(Phase value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasPhase() => $_has(4);
  @$pb.TagNumber(5)
  void clearPhase() => $_clearField(5);

  @$pb.TagNumber(6)
  Reason get reason => $_getN(5);
  @$pb.TagNumber(6)
  set reason(Reason value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasReason() => $_has(5);
  @$pb.TagNumber(6)
  void clearReason() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get version => $_getI64(6);
  @$pb.TagNumber(7)
  set version($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get createdAtMs => $_getI64(7);
  @$pb.TagNumber(8)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasCreatedAtMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearCreatedAtMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get connectedAtMs => $_getI64(8);
  @$pb.TagNumber(9)
  set connectedAtMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasConnectedAtMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearConnectedAtMs() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get endedAtMs => $_getI64(9);
  @$pb.TagNumber(10)
  set endedAtMs($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasEndedAtMs() => $_has(9);
  @$pb.TagNumber(10)
  void clearEndedAtMs() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get expiresAtMs => $_getI64(10);
  @$pb.TagNumber(11)
  set expiresAtMs($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasExpiresAtMs() => $_has(10);
  @$pb.TagNumber(11)
  void clearExpiresAtMs() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.int get generation => $_getIZ(11);
  @$pb.TagNumber(12)
  set generation($core.int value) => $_setUnsignedInt32(11, value);
  @$pb.TagNumber(12)
  $core.bool hasGeneration() => $_has(11);
  @$pb.TagNumber(12)
  void clearGeneration() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.bool get recoverySupported => $_getBF(12);
  @$pb.TagNumber(13)
  set recoverySupported($core.bool value) => $_setBool(12, value);
  @$pb.TagNumber(13)
  $core.bool hasRecoverySupported() => $_has(12);
  @$pb.TagNumber(13)
  void clearRecoverySupported() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.String get recoveryId => $_getSZ(13);
  @$pb.TagNumber(14)
  set recoveryId($core.String value) => $_setString(13, value);
  @$pb.TagNumber(14)
  $core.bool hasRecoveryId() => $_has(13);
  @$pb.TagNumber(14)
  void clearRecoveryId() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.bool get recoveryReady => $_getBF(14);
  @$pb.TagNumber(15)
  set recoveryReady($core.bool value) => $_setBool(14, value);
  @$pb.TagNumber(15)
  $core.bool hasRecoveryReady() => $_has(14);
  @$pb.TagNumber(15)
  void clearRecoveryReady() => $_clearField(15);

  @$pb.TagNumber(16)
  $core.bool get rebuilt => $_getBF(15);
  @$pb.TagNumber(16)
  set rebuilt($core.bool value) => $_setBool(15, value);
  @$pb.TagNumber(16)
  $core.bool hasRebuilt() => $_has(15);
  @$pb.TagNumber(16)
  void clearRebuilt() => $_clearField(16);
}

class InviteRequest extends $pb.GeneratedMessage {
  factory InviteRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.bool? video,
    $core.String? requestId,
    $core.bool? recoverySupported,
  }) {
    final result = InviteRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (video != null) result.video = video;
    if (requestId != null) result.requestId = requestId;
    if (recoverySupported != null) result.recoverySupported = recoverySupported;
    return result;
  }

  InviteRequest._();

  factory InviteRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InviteRequest()..mergeFromBuffer(data, registry);
  factory InviteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InviteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InviteRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: InviteRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOB(3, _omitFieldNames ? '' : 'video')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..aOB(5, _omitFieldNames ? '' : 'recoverySupported')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InviteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InviteRequest copyWith(void Function(InviteRequest) updates) =>
      super.copyWith((message) => updates(message as InviteRequest))
          as InviteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InviteRequest() / InviteRequest.new instead')
  static InviteRequest create() => InviteRequest._();
  static $pb.GeneratedMessage $_createMessage() => InviteRequest._();
  @$core.override
  InviteRequest createEmptyInstance() => InviteRequest._();
  @$core.pragma('dart2js:noInline')
  static InviteRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InviteRequest>(
          InviteRequest.$_createMessage);
  static InviteRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get video => $_getBF(2);
  @$pb.TagNumber(3)
  set video($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVideo() => $_has(2);
  @$pb.TagNumber(3)
  void clearVideo() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get recoverySupported => $_getBF(4);
  @$pb.TagNumber(5)
  set recoverySupported($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRecoverySupported() => $_has(4);
  @$pb.TagNumber(5)
  void clearRecoverySupported() => $_clearField(5);
}

class ActionRequest extends $pb.GeneratedMessage {
  factory ActionRequest({
    $core.String? sessionToken,
    $core.String? callId,
    $core.bool? recoverySupported,
  }) {
    final result = ActionRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (callId != null) result.callId = callId;
    if (recoverySupported != null) result.recoverySupported = recoverySupported;
    return result;
  }

  ActionRequest._();

  factory ActionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ActionRequest()..mergeFromBuffer(data, registry);
  factory ActionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ActionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ActionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: ActionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'callId')
    ..aOB(3, _omitFieldNames ? '' : 'recoverySupported')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ActionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ActionRequest copyWith(void Function(ActionRequest) updates) =>
      super.copyWith((message) => updates(message as ActionRequest))
          as ActionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ActionRequest() / ActionRequest.new instead')
  static ActionRequest create() => ActionRequest._();
  static $pb.GeneratedMessage $_createMessage() => ActionRequest._();
  @$core.override
  ActionRequest createEmptyInstance() => ActionRequest._();
  @$core.pragma('dart2js:noInline')
  static ActionRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ActionRequest>(
          ActionRequest.$_createMessage);
  static ActionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get callId => $_getSZ(1);
  @$pb.TagNumber(2)
  set callId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCallId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCallId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get recoverySupported => $_getBF(2);
  @$pb.TagNumber(3)
  set recoverySupported($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRecoverySupported() => $_has(2);
  @$pb.TagNumber(3)
  void clearRecoverySupported() => $_clearField(3);
}

class Candidate extends $pb.GeneratedMessage {
  factory Candidate({
    $core.String? candidate,
    $core.String? mid,
    $core.int? index,
  }) {
    final result = Candidate._();
    if (candidate != null) result.candidate = candidate;
    if (mid != null) result.mid = mid;
    if (index != null) result.index = index;
    return result;
  }

  Candidate._();

  factory Candidate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Candidate()..mergeFromBuffer(data, registry);
  factory Candidate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Candidate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Candidate',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: Candidate.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'candidate')
    ..aOS(2, _omitFieldNames ? '' : 'mid')
    ..aI(3, _omitFieldNames ? '' : 'index')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Candidate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Candidate copyWith(void Function(Candidate) updates) =>
      super.copyWith((message) => updates(message as Candidate)) as Candidate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Candidate() / Candidate.new instead')
  static Candidate create() => Candidate._();
  static $pb.GeneratedMessage $_createMessage() => Candidate._();
  @$core.override
  Candidate createEmptyInstance() => Candidate._();
  @$core.pragma('dart2js:noInline')
  static Candidate getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Candidate>(Candidate.$_createMessage);
  static Candidate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get candidate => $_getSZ(0);
  @$pb.TagNumber(1)
  set candidate($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCandidate() => $_has(0);
  @$pb.TagNumber(1)
  void clearCandidate() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get mid => $_getSZ(1);
  @$pb.TagNumber(2)
  set mid($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMid() => $_has(1);
  @$pb.TagNumber(2)
  void clearMid() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get index => $_getIZ(2);
  @$pb.TagNumber(3)
  set index($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIndex() => $_has(2);
  @$pb.TagNumber(3)
  void clearIndex() => $_clearField(3);
}

class Signal extends $pb.GeneratedMessage {
  factory Signal({
    SignalKind? kind,
    $core.int? generation,
    $core.int? seq,
    $core.String? sdp,
    $core.Iterable<Candidate>? candidates,
    $core.bool? complete,
    $core.bool? rebuild,
  }) {
    final result = Signal._();
    if (kind != null) result.kind = kind;
    if (generation != null) result.generation = generation;
    if (seq != null) result.seq = seq;
    if (sdp != null) result.sdp = sdp;
    if (candidates != null) result.candidates.addAll(candidates);
    if (complete != null) result.complete = complete;
    if (rebuild != null) result.rebuild = rebuild;
    return result;
  }

  Signal._();

  factory Signal.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Signal()..mergeFromBuffer(data, registry);
  factory Signal.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Signal()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Signal',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: Signal.$_createMessage)
    ..aE<SignalKind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: SignalKind.values)
    ..aI(2, _omitFieldNames ? '' : 'generation', fieldType: $pb.PbFieldType.OU3)
    ..aI(3, _omitFieldNames ? '' : 'seq', fieldType: $pb.PbFieldType.OU3)
    ..aOS(4, _omitFieldNames ? '' : 'sdp')
    ..pPM<Candidate>(5, _omitFieldNames ? '' : 'candidates',
        subBuilder: Candidate.$_createMessage)
    ..aOB(6, _omitFieldNames ? '' : 'complete')
    ..aOB(7, _omitFieldNames ? '' : 'rebuild')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Signal clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Signal copyWith(void Function(Signal) updates) =>
      super.copyWith((message) => updates(message as Signal)) as Signal;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Signal() / Signal.new instead')
  static Signal create() => Signal._();
  static $pb.GeneratedMessage $_createMessage() => Signal._();
  @$core.override
  Signal createEmptyInstance() => Signal._();
  @$core.pragma('dart2js:noInline')
  static Signal getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Signal>(Signal.$_createMessage);
  static Signal? _defaultInstance;

  @$pb.TagNumber(1)
  SignalKind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(SignalKind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get generation => $_getIZ(1);
  @$pb.TagNumber(2)
  set generation($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGeneration() => $_has(1);
  @$pb.TagNumber(2)
  void clearGeneration() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get seq => $_getIZ(2);
  @$pb.TagNumber(3)
  set seq($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSeq() => $_has(2);
  @$pb.TagNumber(3)
  void clearSeq() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get sdp => $_getSZ(3);
  @$pb.TagNumber(4)
  set sdp($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSdp() => $_has(3);
  @$pb.TagNumber(4)
  void clearSdp() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<Candidate> get candidates => $_getList(4);

  @$pb.TagNumber(6)
  $core.bool get complete => $_getBF(5);
  @$pb.TagNumber(6)
  set complete($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasComplete() => $_has(5);
  @$pb.TagNumber(6)
  void clearComplete() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get rebuild => $_getBF(6);
  @$pb.TagNumber(7)
  set rebuild($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRebuild() => $_has(6);
  @$pb.TagNumber(7)
  void clearRebuild() => $_clearField(7);
}

class SignalRequest extends $pb.GeneratedMessage {
  factory SignalRequest({
    $core.String? sessionToken,
    $core.String? callId,
    Signal? signal,
  }) {
    final result = SignalRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (callId != null) result.callId = callId;
    if (signal != null) result.signal = signal;
    return result;
  }

  SignalRequest._();

  factory SignalRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SignalRequest()..mergeFromBuffer(data, registry);
  factory SignalRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SignalRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SignalRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: SignalRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'callId')
    ..aOM<Signal>(3, _omitFieldNames ? '' : 'signal',
        subBuilder: Signal.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SignalRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SignalRequest copyWith(void Function(SignalRequest) updates) =>
      super.copyWith((message) => updates(message as SignalRequest))
          as SignalRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SignalRequest() / SignalRequest.new instead')
  static SignalRequest create() => SignalRequest._();
  static $pb.GeneratedMessage $_createMessage() => SignalRequest._();
  @$core.override
  SignalRequest createEmptyInstance() => SignalRequest._();
  @$core.pragma('dart2js:noInline')
  static SignalRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SignalRequest>(
          SignalRequest.$_createMessage);
  static SignalRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get callId => $_getSZ(1);
  @$pb.TagNumber(2)
  set callId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCallId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCallId() => $_clearField(2);

  @$pb.TagNumber(3)
  Signal get signal => $_getN(2);
  @$pb.TagNumber(3)
  set signal(Signal value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasSignal() => $_has(2);
  @$pb.TagNumber(3)
  void clearSignal() => $_clearField(3);
  @$pb.TagNumber(3)
  Signal ensureSignal() => $_ensure(2);
}

class SyncRequest extends $pb.GeneratedMessage {
  factory SyncRequest({
    $core.String? sessionToken,
    $core.String? callId,
    $core.int? generation,
    $core.int? afterSeq,
    $core.bool? ringing,
    $core.bool? connected,
    $core.String? requestRecovery,
    $core.String? readyFor,
    $core.String? cancelRecovery,
    TrackState? tracks,
  }) {
    final result = SyncRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (callId != null) result.callId = callId;
    if (generation != null) result.generation = generation;
    if (afterSeq != null) result.afterSeq = afterSeq;
    if (ringing != null) result.ringing = ringing;
    if (connected != null) result.connected = connected;
    if (requestRecovery != null) result.requestRecovery = requestRecovery;
    if (readyFor != null) result.readyFor = readyFor;
    if (cancelRecovery != null) result.cancelRecovery = cancelRecovery;
    if (tracks != null) result.tracks = tracks;
    return result;
  }

  SyncRequest._();

  factory SyncRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SyncRequest()..mergeFromBuffer(data, registry);
  factory SyncRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SyncRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SyncRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: SyncRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'callId')
    ..aI(3, _omitFieldNames ? '' : 'generation', fieldType: $pb.PbFieldType.OU3)
    ..aI(4, _omitFieldNames ? '' : 'afterSeq', fieldType: $pb.PbFieldType.OU3)
    ..aOB(5, _omitFieldNames ? '' : 'ringing')
    ..aOB(6, _omitFieldNames ? '' : 'connected')
    ..aOS(7, _omitFieldNames ? '' : 'requestRecovery')
    ..aOS(8, _omitFieldNames ? '' : 'readyFor')
    ..aOS(9, _omitFieldNames ? '' : 'cancelRecovery')
    ..aOM<TrackState>(10, _omitFieldNames ? '' : 'tracks',
        subBuilder: TrackState.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SyncRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SyncRequest copyWith(void Function(SyncRequest) updates) =>
      super.copyWith((message) => updates(message as SyncRequest))
          as SyncRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SyncRequest() / SyncRequest.new instead')
  static SyncRequest create() => SyncRequest._();
  static $pb.GeneratedMessage $_createMessage() => SyncRequest._();
  @$core.override
  SyncRequest createEmptyInstance() => SyncRequest._();
  @$core.pragma('dart2js:noInline')
  static SyncRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SyncRequest>(
          SyncRequest.$_createMessage);
  static SyncRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  /// Empty on first subscription. Only the current device's active call is returned.
  @$pb.TagNumber(2)
  $core.String get callId => $_getSZ(1);
  @$pb.TagNumber(2)
  set callId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCallId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCallId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get generation => $_getIZ(2);
  @$pb.TagNumber(3)
  set generation($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGeneration() => $_has(2);
  @$pb.TagNumber(3)
  void clearGeneration() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get afterSeq => $_getIZ(3);
  @$pb.TagNumber(4)
  set afterSeq($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAfterSeq() => $_has(3);
  @$pb.TagNumber(4)
  void clearAfterSeq() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get ringing => $_getBF(4);
  @$pb.TagNumber(5)
  set ringing($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRinging() => $_has(4);
  @$pb.TagNumber(5)
  void clearRinging() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get connected => $_getBF(5);
  @$pb.TagNumber(6)
  set connected($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasConnected() => $_has(5);
  @$pb.TagNumber(6)
  void clearConnected() => $_clearField(6);

  /// Only on an active, current-generation call. The first request wins.
  @$pb.TagNumber(7)
  $core.String get requestRecovery => $_getSZ(6);
  @$pb.TagNumber(7)
  set requestRecovery($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRequestRecovery() => $_has(6);
  @$pb.TagNumber(7)
  void clearRequestRecovery() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get readyFor => $_getSZ(7);
  @$pb.TagNumber(8)
  set readyFor($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasReadyFor() => $_has(7);
  @$pb.TagNumber(8)
  void clearReadyFor() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get cancelRecovery => $_getSZ(8);
  @$pb.TagNumber(9)
  set cancelRecovery($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasCancelRecovery() => $_has(8);
  @$pb.TagNumber(9)
  void clearCancelRecovery() => $_clearField(9);

  @$pb.TagNumber(10)
  TrackState get tracks => $_getN(9);
  @$pb.TagNumber(10)
  set tracks(TrackState value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasTracks() => $_has(9);
  @$pb.TagNumber(10)
  void clearTracks() => $_clearField(10);
  @$pb.TagNumber(10)
  TrackState ensureTracks() => $_ensure(9);
}

class TrackState extends $pb.GeneratedMessage {
  factory TrackState({
    $core.bool? muted,
    $core.bool? cameraOff,
    $core.bool? sendingAudio,
    $core.bool? sendingVideo,
    $core.bool? relayed,
    $core.bool? videoStalled,
  }) {
    final result = TrackState._();
    if (muted != null) result.muted = muted;
    if (cameraOff != null) result.cameraOff = cameraOff;
    if (sendingAudio != null) result.sendingAudio = sendingAudio;
    if (sendingVideo != null) result.sendingVideo = sendingVideo;
    if (relayed != null) result.relayed = relayed;
    if (videoStalled != null) result.videoStalled = videoStalled;
    return result;
  }

  TrackState._();

  factory TrackState.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TrackState()..mergeFromBuffer(data, registry);
  factory TrackState.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TrackState()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TrackState',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: TrackState.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'muted')
    ..aOB(2, _omitFieldNames ? '' : 'cameraOff')
    ..aOB(3, _omitFieldNames ? '' : 'sendingAudio')
    ..aOB(4, _omitFieldNames ? '' : 'sendingVideo')
    ..aOB(5, _omitFieldNames ? '' : 'relayed')
    ..aOB(6, _omitFieldNames ? '' : 'videoStalled')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TrackState clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TrackState copyWith(void Function(TrackState) updates) =>
      super.copyWith((message) => updates(message as TrackState)) as TrackState;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TrackState() / TrackState.new instead')
  static TrackState create() => TrackState._();
  static $pb.GeneratedMessage $_createMessage() => TrackState._();
  @$core.override
  TrackState createEmptyInstance() => TrackState._();
  @$core.pragma('dart2js:noInline')
  static TrackState getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TrackState>(TrackState.$_createMessage);
  static TrackState? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get muted => $_getBF(0);
  @$pb.TagNumber(1)
  set muted($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMuted() => $_has(0);
  @$pb.TagNumber(1)
  void clearMuted() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get cameraOff => $_getBF(1);
  @$pb.TagNumber(2)
  set cameraOff($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCameraOff() => $_has(1);
  @$pb.TagNumber(2)
  void clearCameraOff() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get sendingAudio => $_getBF(2);
  @$pb.TagNumber(3)
  set sendingAudio($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSendingAudio() => $_has(2);
  @$pb.TagNumber(3)
  void clearSendingAudio() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get sendingVideo => $_getBF(3);
  @$pb.TagNumber(4)
  set sendingVideo($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSendingVideo() => $_has(3);
  @$pb.TagNumber(4)
  void clearSendingVideo() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get relayed => $_getBF(4);
  @$pb.TagNumber(5)
  set relayed($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRelayed() => $_has(4);
  @$pb.TagNumber(5)
  void clearRelayed() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get videoStalled => $_getBF(5);
  @$pb.TagNumber(6)
  set videoStalled($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasVideoStalled() => $_has(5);
  @$pb.TagNumber(6)
  void clearVideoStalled() => $_clearField(6);
}

/// MQTT payload. No TURN credentials or session tokens on the notification channel.
class Update extends $pb.GeneratedMessage {
  factory Update({
    Call? call,
    $core.bool? answeredElsewhere,
    $core.Iterable<Signal>? signals,
    TrackState? peerTracks,
  }) {
    final result = Update._();
    if (call != null) result.call = call;
    if (answeredElsewhere != null) result.answeredElsewhere = answeredElsewhere;
    if (signals != null) result.signals.addAll(signals);
    if (peerTracks != null) result.peerTracks = peerTracks;
    return result;
  }

  Update._();

  factory Update.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Update()..mergeFromBuffer(data, registry);
  factory Update.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Update()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Update',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: Update.$_createMessage)
    ..aOM<Call>(1, _omitFieldNames ? '' : 'call',
        subBuilder: Call.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'answeredElsewhere')
    ..pPM<Signal>(3, _omitFieldNames ? '' : 'signals',
        subBuilder: Signal.$_createMessage)
    ..aOM<TrackState>(4, _omitFieldNames ? '' : 'peerTracks',
        subBuilder: TrackState.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Update clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Update copyWith(void Function(Update) updates) =>
      super.copyWith((message) => updates(message as Update)) as Update;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Update() / Update.new instead')
  static Update create() => Update._();
  static $pb.GeneratedMessage $_createMessage() => Update._();
  @$core.override
  Update createEmptyInstance() => Update._();
  @$core.pragma('dart2js:noInline')
  static Update getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Update>(Update.$_createMessage);
  static Update? _defaultInstance;

  @$pb.TagNumber(1)
  Call get call => $_getN(0);
  @$pb.TagNumber(1)
  set call(Call value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasCall() => $_has(0);
  @$pb.TagNumber(1)
  void clearCall() => $_clearField(1);
  @$pb.TagNumber(1)
  Call ensureCall() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.bool get answeredElsewhere => $_getBF(1);
  @$pb.TagNumber(2)
  set answeredElsewhere($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAnsweredElsewhere() => $_has(1);
  @$pb.TagNumber(2)
  void clearAnsweredElsewhere() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<Signal> get signals => $_getList(2);

  @$pb.TagNumber(4)
  TrackState get peerTracks => $_getN(3);
  @$pb.TagNumber(4)
  set peerTracks(TrackState value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasPeerTracks() => $_has(3);
  @$pb.TagNumber(4)
  void clearPeerTracks() => $_clearField(4);
  @$pb.TagNumber(4)
  TrackState ensurePeerTracks() => $_ensure(3);
}

class IceServer extends $pb.GeneratedMessage {
  factory IceServer({
    $core.Iterable<$core.String>? urls,
    $core.String? username,
    $core.String? credential,
    $fixnum.Int64? expiresAtMs,
  }) {
    final result = IceServer._();
    if (urls != null) result.urls.addAll(urls);
    if (username != null) result.username = username;
    if (credential != null) result.credential = credential;
    if (expiresAtMs != null) result.expiresAtMs = expiresAtMs;
    return result;
  }

  IceServer._();

  factory IceServer.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IceServer()..mergeFromBuffer(data, registry);
  factory IceServer.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IceServer()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IceServer',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: IceServer.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'urls')
    ..aOS(2, _omitFieldNames ? '' : 'username')
    ..aOS(3, _omitFieldNames ? '' : 'credential')
    ..aInt64(4, _omitFieldNames ? '' : 'expiresAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IceServer clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IceServer copyWith(void Function(IceServer) updates) =>
      super.copyWith((message) => updates(message as IceServer)) as IceServer;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IceServer() / IceServer.new instead')
  static IceServer create() => IceServer._();
  static $pb.GeneratedMessage $_createMessage() => IceServer._();
  @$core.override
  IceServer createEmptyInstance() => IceServer._();
  @$core.pragma('dart2js:noInline')
  static IceServer getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<IceServer>(IceServer.$_createMessage);
  static IceServer? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get urls => $_getList(0);

  @$pb.TagNumber(2)
  $core.String get username => $_getSZ(1);
  @$pb.TagNumber(2)
  set username($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUsername() => $_has(1);
  @$pb.TagNumber(2)
  void clearUsername() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get credential => $_getSZ(2);
  @$pb.TagNumber(3)
  set credential($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCredential() => $_has(2);
  @$pb.TagNumber(3)
  void clearCredential() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get expiresAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set expiresAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasExpiresAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearExpiresAtMs() => $_clearField(4);
}

class CallResponse extends $pb.GeneratedMessage {
  factory CallResponse({
    $0.Status? status,
    Update? update,
    $core.Iterable<IceServer>? iceServers,
  }) {
    final result = CallResponse._();
    if (status != null) result.status = status;
    if (update != null) result.update = update;
    if (iceServers != null) result.iceServers.addAll(iceServers);
    return result;
  }

  CallResponse._();

  factory CallResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CallResponse()..mergeFromBuffer(data, registry);
  factory CallResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CallResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CallResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: CallResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<Update>(2, _omitFieldNames ? '' : 'update',
        subBuilder: Update.$_createMessage)
    ..pPM<IceServer>(3, _omitFieldNames ? '' : 'iceServers',
        subBuilder: IceServer.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CallResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CallResponse copyWith(void Function(CallResponse) updates) =>
      super.copyWith((message) => updates(message as CallResponse))
          as CallResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CallResponse() / CallResponse.new instead')
  static CallResponse create() => CallResponse._();
  static $pb.GeneratedMessage $_createMessage() => CallResponse._();
  @$core.override
  CallResponse createEmptyInstance() => CallResponse._();
  @$core.pragma('dart2js:noInline')
  static CallResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CallResponse>(
          CallResponse.$_createMessage);
  static CallResponse? _defaultInstance;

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
  Update get update => $_getN(1);
  @$pb.TagNumber(2)
  set update(Update value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasUpdate() => $_has(1);
  @$pb.TagNumber(2)
  void clearUpdate() => $_clearField(2);
  @$pb.TagNumber(2)
  Update ensureUpdate() => $_ensure(1);

  @$pb.TagNumber(3)
  $pb.PbList<IceServer> get iceServers => $_getList(2);
}

class GroupVoiceRequest extends $pb.GeneratedMessage {
  factory GroupVoiceRequest({
    $core.String? sessionToken,
    $core.String? groupId,
    $core.String? callId,
    $core.String? requestId,
    $core.bool? mic,
    $fixnum.Int64? targetId,
  }) {
    final result = GroupVoiceRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (groupId != null) result.groupId = groupId;
    if (callId != null) result.callId = callId;
    if (requestId != null) result.requestId = requestId;
    if (mic != null) result.mic = mic;
    if (targetId != null) result.targetId = targetId;
    return result;
  }

  GroupVoiceRequest._();

  factory GroupVoiceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupVoiceRequest()..mergeFromBuffer(data, registry);
  factory GroupVoiceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupVoiceRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupVoiceRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: GroupVoiceRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aOS(3, _omitFieldNames ? '' : 'callId')
    ..aOS(4, _omitFieldNames ? '' : 'requestId')
    ..aOB(5, _omitFieldNames ? '' : 'mic')
    ..aInt64(6, _omitFieldNames ? '' : 'targetId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupVoiceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupVoiceRequest copyWith(void Function(GroupVoiceRequest) updates) =>
      super.copyWith((message) => updates(message as GroupVoiceRequest))
          as GroupVoiceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupVoiceRequest() / GroupVoiceRequest.new instead')
  static GroupVoiceRequest create() => GroupVoiceRequest._();
  static $pb.GeneratedMessage $_createMessage() => GroupVoiceRequest._();
  @$core.override
  GroupVoiceRequest createEmptyInstance() => GroupVoiceRequest._();
  @$core.pragma('dart2js:noInline')
  static GroupVoiceRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GroupVoiceRequest>(
          GroupVoiceRequest.$_createMessage);
  static GroupVoiceRequest? _defaultInstance;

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
  $core.String get callId => $_getSZ(2);
  @$pb.TagNumber(3)
  set callId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCallId() => $_has(2);
  @$pb.TagNumber(3)
  void clearCallId() => $_clearField(3);

  /// Unique for one join attempt, reused for retries and subsequent seat actions.
  @$pb.TagNumber(4)
  $core.String get requestId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRequestId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get mic => $_getBF(4);
  @$pb.TagNumber(5)
  set mic($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMic() => $_has(4);
  @$pb.TagNumber(5)
  void clearMic() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get targetId => $_getI64(5);
  @$pb.TagNumber(6)
  set targetId($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTargetId() => $_has(5);
  @$pb.TagNumber(6)
  void clearTargetId() => $_clearField(6);
}

class VoiceMember extends $pb.GeneratedMessage {
  factory VoiceMember({
    $fixnum.Int64? userId,
    $core.String? identity,
    $core.String? name,
    $core.bool? connected,
    $core.bool? mic,
  }) {
    final result = VoiceMember._();
    if (userId != null) result.userId = userId;
    if (identity != null) result.identity = identity;
    if (name != null) result.name = name;
    if (connected != null) result.connected = connected;
    if (mic != null) result.mic = mic;
    return result;
  }

  VoiceMember._();

  factory VoiceMember.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VoiceMember()..mergeFromBuffer(data, registry);
  factory VoiceMember.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VoiceMember()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VoiceMember',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: VoiceMember.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOS(2, _omitFieldNames ? '' : 'identity')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOB(4, _omitFieldNames ? '' : 'connected')
    ..aOB(5, _omitFieldNames ? '' : 'mic')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VoiceMember clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VoiceMember copyWith(void Function(VoiceMember) updates) =>
      super.copyWith((message) => updates(message as VoiceMember))
          as VoiceMember;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use VoiceMember() / VoiceMember.new instead')
  static VoiceMember create() => VoiceMember._();
  static $pb.GeneratedMessage $_createMessage() => VoiceMember._();
  @$core.override
  VoiceMember createEmptyInstance() => VoiceMember._();
  @$core.pragma('dart2js:noInline')
  static VoiceMember getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<VoiceMember>(
          VoiceMember.$_createMessage);
  static VoiceMember? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get identity => $_getSZ(1);
  @$pb.TagNumber(2)
  set identity($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIdentity() => $_has(1);
  @$pb.TagNumber(2)
  void clearIdentity() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get connected => $_getBF(3);
  @$pb.TagNumber(4)
  set connected($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasConnected() => $_has(3);
  @$pb.TagNumber(4)
  void clearConnected() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get mic => $_getBF(4);
  @$pb.TagNumber(5)
  set mic($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMic() => $_has(4);
  @$pb.TagNumber(5)
  void clearMic() => $_clearField(5);
}

class GroupVoice extends $pb.GeneratedMessage {
  factory GroupVoice({
    $core.String? groupId,
    $core.String? callId,
    $fixnum.Int64? initiatorId,
    $fixnum.Int64? startedAtMs,
    $fixnum.Int64? connectedAtMs,
    $core.Iterable<VoiceMember>? members,
    $fixnum.Int64? version,
    $core.String? groupName,
    $fixnum.Int64? endedAtMs,
  }) {
    final result = GroupVoice._();
    if (groupId != null) result.groupId = groupId;
    if (callId != null) result.callId = callId;
    if (initiatorId != null) result.initiatorId = initiatorId;
    if (startedAtMs != null) result.startedAtMs = startedAtMs;
    if (connectedAtMs != null) result.connectedAtMs = connectedAtMs;
    if (members != null) result.members.addAll(members);
    if (version != null) result.version = version;
    if (groupName != null) result.groupName = groupName;
    if (endedAtMs != null) result.endedAtMs = endedAtMs;
    return result;
  }

  GroupVoice._();

  factory GroupVoice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupVoice()..mergeFromBuffer(data, registry);
  factory GroupVoice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupVoice()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupVoice',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: GroupVoice.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'groupId')
    ..aOS(2, _omitFieldNames ? '' : 'callId')
    ..aInt64(3, _omitFieldNames ? '' : 'initiatorId')
    ..aInt64(4, _omitFieldNames ? '' : 'startedAtMs')
    ..aInt64(5, _omitFieldNames ? '' : 'connectedAtMs')
    ..pPM<VoiceMember>(6, _omitFieldNames ? '' : 'members',
        subBuilder: VoiceMember.$_createMessage)
    ..aInt64(7, _omitFieldNames ? '' : 'version')
    ..aOS(8, _omitFieldNames ? '' : 'groupName')
    ..aInt64(9, _omitFieldNames ? '' : 'endedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupVoice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupVoice copyWith(void Function(GroupVoice) updates) =>
      super.copyWith((message) => updates(message as GroupVoice)) as GroupVoice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupVoice() / GroupVoice.new instead')
  static GroupVoice create() => GroupVoice._();
  static $pb.GeneratedMessage $_createMessage() => GroupVoice._();
  @$core.override
  GroupVoice createEmptyInstance() => GroupVoice._();
  @$core.pragma('dart2js:noInline')
  static GroupVoice getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GroupVoice>(GroupVoice.$_createMessage);
  static GroupVoice? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get groupId => $_getSZ(0);
  @$pb.TagNumber(1)
  set groupId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGroupId() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get callId => $_getSZ(1);
  @$pb.TagNumber(2)
  set callId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCallId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCallId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get initiatorId => $_getI64(2);
  @$pb.TagNumber(3)
  set initiatorId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInitiatorId() => $_has(2);
  @$pb.TagNumber(3)
  void clearInitiatorId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get startedAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set startedAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasStartedAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearStartedAtMs() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get connectedAtMs => $_getI64(4);
  @$pb.TagNumber(5)
  set connectedAtMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasConnectedAtMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearConnectedAtMs() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<VoiceMember> get members => $_getList(5);

  @$pb.TagNumber(7)
  $fixnum.Int64 get version => $_getI64(6);
  @$pb.TagNumber(7)
  set version($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get groupName => $_getSZ(7);
  @$pb.TagNumber(8)
  set groupName($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasGroupName() => $_has(7);
  @$pb.TagNumber(8)
  void clearGroupName() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get endedAtMs => $_getI64(8);
  @$pb.TagNumber(9)
  set endedAtMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasEndedAtMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearEndedAtMs() => $_clearField(9);
}

class GroupVoiceResponse extends $pb.GeneratedMessage {
  factory GroupVoiceResponse({
    $0.Status? status,
    GroupVoice? room,
    $core.bool? canSpeak,
    $core.bool? canEnd,
    $core.bool? joinedElsewhere,
    $core.String? url,
    $core.String? accessToken,
    $fixnum.Int64? reminderUntilMs,
    $core.bool? canRemind,
    $core.int? capacity,
    GroupVoice? lastCall,
  }) {
    final result = GroupVoiceResponse._();
    if (status != null) result.status = status;
    if (room != null) result.room = room;
    if (canSpeak != null) result.canSpeak = canSpeak;
    if (canEnd != null) result.canEnd = canEnd;
    if (joinedElsewhere != null) result.joinedElsewhere = joinedElsewhere;
    if (url != null) result.url = url;
    if (accessToken != null) result.accessToken = accessToken;
    if (reminderUntilMs != null) result.reminderUntilMs = reminderUntilMs;
    if (canRemind != null) result.canRemind = canRemind;
    if (capacity != null) result.capacity = capacity;
    if (lastCall != null) result.lastCall = lastCall;
    return result;
  }

  GroupVoiceResponse._();

  factory GroupVoiceResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupVoiceResponse()..mergeFromBuffer(data, registry);
  factory GroupVoiceResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupVoiceResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupVoiceResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.call'),
      createEmptyInstance: GroupVoiceResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOM<GroupVoice>(2, _omitFieldNames ? '' : 'room',
        subBuilder: GroupVoice.$_createMessage)
    ..aOB(3, _omitFieldNames ? '' : 'canSpeak')
    ..aOB(4, _omitFieldNames ? '' : 'canEnd')
    ..aOB(5, _omitFieldNames ? '' : 'joinedElsewhere')
    ..aOS(6, _omitFieldNames ? '' : 'url')
    ..aOS(7, _omitFieldNames ? '' : 'accessToken')
    ..aInt64(8, _omitFieldNames ? '' : 'reminderUntilMs')
    ..aOB(9, _omitFieldNames ? '' : 'canRemind')
    ..aI(10, _omitFieldNames ? '' : 'capacity', fieldType: $pb.PbFieldType.OU3)
    ..aOM<GroupVoice>(11, _omitFieldNames ? '' : 'lastCall',
        subBuilder: GroupVoice.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupVoiceResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupVoiceResponse copyWith(void Function(GroupVoiceResponse) updates) =>
      super.copyWith((message) => updates(message as GroupVoiceResponse))
          as GroupVoiceResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupVoiceResponse() / GroupVoiceResponse.new instead')
  static GroupVoiceResponse create() => GroupVoiceResponse._();
  static $pb.GeneratedMessage $_createMessage() => GroupVoiceResponse._();
  @$core.override
  GroupVoiceResponse createEmptyInstance() => GroupVoiceResponse._();
  @$core.pragma('dart2js:noInline')
  static GroupVoiceResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GroupVoiceResponse>(
          GroupVoiceResponse.$_createMessage);
  static GroupVoiceResponse? _defaultInstance;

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
  GroupVoice get room => $_getN(1);
  @$pb.TagNumber(2)
  set room(GroupVoice value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasRoom() => $_has(1);
  @$pb.TagNumber(2)
  void clearRoom() => $_clearField(2);
  @$pb.TagNumber(2)
  GroupVoice ensureRoom() => $_ensure(1);

  @$pb.TagNumber(3)
  $core.bool get canSpeak => $_getBF(2);
  @$pb.TagNumber(3)
  set canSpeak($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCanSpeak() => $_has(2);
  @$pb.TagNumber(3)
  void clearCanSpeak() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get canEnd => $_getBF(3);
  @$pb.TagNumber(4)
  set canEnd($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCanEnd() => $_has(3);
  @$pb.TagNumber(4)
  void clearCanEnd() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get joinedElsewhere => $_getBF(4);
  @$pb.TagNumber(5)
  set joinedElsewhere($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasJoinedElsewhere() => $_has(4);
  @$pb.TagNumber(5)
  void clearJoinedElsewhere() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get url => $_getSZ(5);
  @$pb.TagNumber(6)
  set url($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasUrl() => $_has(5);
  @$pb.TagNumber(6)
  void clearUrl() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get accessToken => $_getSZ(6);
  @$pb.TagNumber(7)
  set accessToken($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAccessToken() => $_has(6);
  @$pb.TagNumber(7)
  void clearAccessToken() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get reminderUntilMs => $_getI64(7);
  @$pb.TagNumber(8)
  set reminderUntilMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasReminderUntilMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearReminderUntilMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get canRemind => $_getBF(8);
  @$pb.TagNumber(9)
  set canRemind($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasCanRemind() => $_has(8);
  @$pb.TagNumber(9)
  void clearCanRemind() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.int get capacity => $_getIZ(9);
  @$pb.TagNumber(10)
  set capacity($core.int value) => $_setUnsignedInt32(9, value);
  @$pb.TagNumber(10)
  $core.bool hasCapacity() => $_has(9);
  @$pb.TagNumber(10)
  void clearCapacity() => $_clearField(10);

  @$pb.TagNumber(11)
  GroupVoice get lastCall => $_getN(10);
  @$pb.TagNumber(11)
  set lastCall(GroupVoice value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasLastCall() => $_has(10);
  @$pb.TagNumber(11)
  void clearLastCall() => $_clearField(11);
  @$pb.TagNumber(11)
  GroupVoice ensureLastCall() => $_ensure(10);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
