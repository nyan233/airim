// This is a generated file - do not edit.
//
// Generated from client/desktop_ipc.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'desktop_ipc.pbenum.dart';
import 'protocol.pb.dart' as $2;
import 'runtime.pb.dart' as $1;
import 'storage.pb.dart' as $0;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'desktop_ipc.pbenum.dart';

/// Only on a local stream socket. Prefix each frame by its uint32 big endian size.
class DesktopFrame extends $pb.GeneratedMessage {
  factory DesktopFrame({
    $core.int? major,
    DesktopFrame_Kind? kind,
    $fixnum.Int64? requestId,
    $fixnum.Int64? hostEpoch,
    $fixnum.Int64? sessionEpoch,
    $fixnum.Int64? peerEpoch,
    DesktopMethod? methodId,
    $core.int? timeoutMs,
    $core.List<$core.int>? payload,
    $core.bool? more,
  }) {
    final result = DesktopFrame._();
    if (major != null) result.major = major;
    if (kind != null) result.kind = kind;
    if (requestId != null) result.requestId = requestId;
    if (hostEpoch != null) result.hostEpoch = hostEpoch;
    if (sessionEpoch != null) result.sessionEpoch = sessionEpoch;
    if (peerEpoch != null) result.peerEpoch = peerEpoch;
    if (methodId != null) result.methodId = methodId;
    if (timeoutMs != null) result.timeoutMs = timeoutMs;
    if (payload != null) result.payload = payload;
    if (more != null) result.more = more;
    return result;
  }

  DesktopFrame._();

  factory DesktopFrame.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopFrame()..mergeFromBuffer(data, registry);
  factory DesktopFrame.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopFrame()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopFrame',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopFrame.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'major', fieldType: $pb.PbFieldType.OU3)
    ..aE<DesktopFrame_Kind>(2, _omitFieldNames ? '' : 'kind',
        enumValues: DesktopFrame_Kind.values)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'requestId', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'hostEpoch', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'sessionEpoch', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'peerEpoch', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aE<DesktopMethod>(7, _omitFieldNames ? '' : 'methodId',
        enumValues: DesktopMethod.values)
    ..aI(8, _omitFieldNames ? '' : 'timeoutMs', fieldType: $pb.PbFieldType.OU3)
    ..a<$core.List<$core.int>>(
        9, _omitFieldNames ? '' : 'payload', $pb.PbFieldType.OY)
    ..aOB(10, _omitFieldNames ? '' : 'more')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopFrame clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopFrame copyWith(void Function(DesktopFrame) updates) =>
      super.copyWith((message) => updates(message as DesktopFrame))
          as DesktopFrame;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopFrame() / DesktopFrame.new instead')
  static DesktopFrame create() => DesktopFrame._();
  static $pb.GeneratedMessage $_createMessage() => DesktopFrame._();
  @$core.override
  DesktopFrame createEmptyInstance() => DesktopFrame._();
  @$core.pragma('dart2js:noInline')
  static DesktopFrame getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopFrame>(
          DesktopFrame.$_createMessage);
  static DesktopFrame? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get major => $_getIZ(0);
  @$pb.TagNumber(1)
  set major($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMajor() => $_has(0);
  @$pb.TagNumber(1)
  void clearMajor() => $_clearField(1);

  @$pb.TagNumber(2)
  DesktopFrame_Kind get kind => $_getN(1);
  @$pb.TagNumber(2)
  set kind(DesktopFrame_Kind value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get requestId => $_getI64(2);
  @$pb.TagNumber(3)
  set requestId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRequestId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRequestId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get hostEpoch => $_getI64(3);
  @$pb.TagNumber(4)
  set hostEpoch($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHostEpoch() => $_has(3);
  @$pb.TagNumber(4)
  void clearHostEpoch() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get sessionEpoch => $_getI64(4);
  @$pb.TagNumber(5)
  set sessionEpoch($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSessionEpoch() => $_has(4);
  @$pb.TagNumber(5)
  void clearSessionEpoch() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get peerEpoch => $_getI64(5);
  @$pb.TagNumber(6)
  set peerEpoch($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPeerEpoch() => $_has(5);
  @$pb.TagNumber(6)
  void clearPeerEpoch() => $_clearField(6);

  @$pb.TagNumber(7)
  DesktopMethod get methodId => $_getN(6);
  @$pb.TagNumber(7)
  set methodId(DesktopMethod value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasMethodId() => $_has(6);
  @$pb.TagNumber(7)
  void clearMethodId() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.int get timeoutMs => $_getIZ(7);
  @$pb.TagNumber(8)
  set timeoutMs($core.int value) => $_setUnsignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasTimeoutMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearTimeoutMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.List<$core.int> get payload => $_getN(8);
  @$pb.TagNumber(9)
  set payload($core.List<$core.int> value) => $_setBytes(8, value);
  @$pb.TagNumber(9)
  $core.bool hasPayload() => $_has(8);
  @$pb.TagNumber(9)
  void clearPayload() => $_clearField(9);

  /// Multiple frames with one request_id, up to the existing binding limit.
  @$pb.TagNumber(10)
  $core.bool get more => $_getBF(9);
  @$pb.TagNumber(10)
  set more($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasMore() => $_has(9);
  @$pb.TagNumber(10)
  void clearMore() => $_clearField(10);
}

/// Same local tables as the pre-paging desktop host. A request never supplies
/// a database name, SQL, a device secret or a decrypted attachment key.
class DesktopPrivate extends $pb.GeneratedMessage {
  factory DesktopPrivate({
    DesktopPrivate_Operation? operation,
    $core.String? scope,
    $fixnum.Int64? peer,
    $core.Iterable<DesktopPrivateRow>? rows,
    $core.String? name,
    $core.List<$core.int>? value,
    $core.String? inputHash,
    $core.bool? updated,
  }) {
    final result = DesktopPrivate._();
    if (operation != null) result.operation = operation;
    if (scope != null) result.scope = scope;
    if (peer != null) result.peer = peer;
    if (rows != null) result.rows.addAll(rows);
    if (name != null) result.name = name;
    if (value != null) result.value = value;
    if (inputHash != null) result.inputHash = inputHash;
    if (updated != null) result.updated = updated;
    return result;
  }

  DesktopPrivate._();

  factory DesktopPrivate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopPrivate()..mergeFromBuffer(data, registry);
  factory DesktopPrivate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopPrivate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopPrivate',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopPrivate.$_createMessage)
    ..aE<DesktopPrivate_Operation>(1, _omitFieldNames ? '' : 'operation',
        enumValues: DesktopPrivate_Operation.values)
    ..aOS(2, _omitFieldNames ? '' : 'scope')
    ..aInt64(3, _omitFieldNames ? '' : 'peer')
    ..pPM<DesktopPrivateRow>(4, _omitFieldNames ? '' : 'rows',
        subBuilder: DesktopPrivateRow.$_createMessage)
    ..aOS(5, _omitFieldNames ? '' : 'name')
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'value', $pb.PbFieldType.OY)
    ..aOS(7, _omitFieldNames ? '' : 'inputHash')
    ..aOB(8, _omitFieldNames ? '' : 'updated')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopPrivate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopPrivate copyWith(void Function(DesktopPrivate) updates) =>
      super.copyWith((message) => updates(message as DesktopPrivate))
          as DesktopPrivate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopPrivate() / DesktopPrivate.new instead')
  static DesktopPrivate create() => DesktopPrivate._();
  static $pb.GeneratedMessage $_createMessage() => DesktopPrivate._();
  @$core.override
  DesktopPrivate createEmptyInstance() => DesktopPrivate._();
  @$core.pragma('dart2js:noInline')
  static DesktopPrivate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopPrivate>(
          DesktopPrivate.$_createMessage);
  static DesktopPrivate? _defaultInstance;

  @$pb.TagNumber(1)
  DesktopPrivate_Operation get operation => $_getN(0);
  @$pb.TagNumber(1)
  set operation(DesktopPrivate_Operation value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasOperation() => $_has(0);
  @$pb.TagNumber(1)
  void clearOperation() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get scope => $_getSZ(1);
  @$pb.TagNumber(2)
  set scope($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasScope() => $_has(1);
  @$pb.TagNumber(2)
  void clearScope() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get peer => $_getI64(2);
  @$pb.TagNumber(3)
  set peer($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPeer() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeer() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<DesktopPrivateRow> get rows => $_getList(3);

  @$pb.TagNumber(5)
  $core.String get name => $_getSZ(4);
  @$pb.TagNumber(5)
  set name($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasName() => $_has(4);
  @$pb.TagNumber(5)
  void clearName() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get value => $_getN(5);
  @$pb.TagNumber(6)
  set value($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasValue() => $_has(5);
  @$pb.TagNumber(6)
  void clearValue() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get inputHash => $_getSZ(6);
  @$pb.TagNumber(7)
  set inputHash($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasInputHash() => $_has(6);
  @$pb.TagNumber(7)
  void clearInputHash() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get updated => $_getBF(7);
  @$pb.TagNumber(8)
  set updated($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasUpdated() => $_has(7);
  @$pb.TagNumber(8)
  void clearUpdated() => $_clearField(8);
}

class DesktopPrivateRow extends $pb.GeneratedMessage {
  factory DesktopPrivateRow({
    $fixnum.Int64? id,
    $fixnum.Int64? sender,
    $fixnum.Int64? revoked,
    $core.List<$core.int>? envelope,
    $core.String? plaintext,
    $core.List<$core.int>? protectedMediaKey,
  }) {
    final result = DesktopPrivateRow._();
    if (id != null) result.id = id;
    if (sender != null) result.sender = sender;
    if (revoked != null) result.revoked = revoked;
    if (envelope != null) result.envelope = envelope;
    if (plaintext != null) result.plaintext = plaintext;
    if (protectedMediaKey != null) result.protectedMediaKey = protectedMediaKey;
    return result;
  }

  DesktopPrivateRow._();

  factory DesktopPrivateRow.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopPrivateRow()..mergeFromBuffer(data, registry);
  factory DesktopPrivateRow.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopPrivateRow()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopPrivateRow',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopPrivateRow.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'sender')
    ..aInt64(3, _omitFieldNames ? '' : 'revoked')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'envelope', $pb.PbFieldType.OY)
    ..aOS(5, _omitFieldNames ? '' : 'plaintext')
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'protectedMediaKey', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopPrivateRow clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopPrivateRow copyWith(void Function(DesktopPrivateRow) updates) =>
      super.copyWith((message) => updates(message as DesktopPrivateRow))
          as DesktopPrivateRow;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopPrivateRow() / DesktopPrivateRow.new instead')
  static DesktopPrivateRow create() => DesktopPrivateRow._();
  static $pb.GeneratedMessage $_createMessage() => DesktopPrivateRow._();
  @$core.override
  DesktopPrivateRow createEmptyInstance() => DesktopPrivateRow._();
  @$core.pragma('dart2js:noInline')
  static DesktopPrivateRow getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopPrivateRow>(
          DesktopPrivateRow.$_createMessage);
  static DesktopPrivateRow? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get sender => $_getI64(1);
  @$pb.TagNumber(2)
  set sender($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSender() => $_has(1);
  @$pb.TagNumber(2)
  void clearSender() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get revoked => $_getI64(2);
  @$pb.TagNumber(3)
  set revoked($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRevoked() => $_has(2);
  @$pb.TagNumber(3)
  void clearRevoked() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get envelope => $_getN(3);
  @$pb.TagNumber(4)
  set envelope($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEnvelope() => $_has(3);
  @$pb.TagNumber(4)
  void clearEnvelope() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get plaintext => $_getSZ(4);
  @$pb.TagNumber(5)
  set plaintext($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPlaintext() => $_has(4);
  @$pb.TagNumber(5)
  void clearPlaintext() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get protectedMediaKey => $_getN(5);
  @$pb.TagNumber(6)
  set protectedMediaKey($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasProtectedMediaKey() => $_has(5);
  @$pb.TagNumber(6)
  void clearProtectedMediaKey() => $_clearField(6);
}

class DesktopHello extends $pb.GeneratedMessage {
  factory DesktopHello({
    DesktopHello_Role? role,
    $core.List<$core.int>? proof,
    $core.String? endpoint,
    $core.bool? tray,
  }) {
    final result = DesktopHello._();
    if (role != null) result.role = role;
    if (proof != null) result.proof = proof;
    if (endpoint != null) result.endpoint = endpoint;
    if (tray != null) result.tray = tray;
    return result;
  }

  DesktopHello._();

  factory DesktopHello.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopHello()..mergeFromBuffer(data, registry);
  factory DesktopHello.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopHello()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopHello',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopHello.$_createMessage)
    ..aE<DesktopHello_Role>(1, _omitFieldNames ? '' : 'role',
        enumValues: DesktopHello_Role.values)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'proof', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'endpoint')
    ..aOB(4, _omitFieldNames ? '' : 'tray')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopHello clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopHello copyWith(void Function(DesktopHello) updates) =>
      super.copyWith((message) => updates(message as DesktopHello))
          as DesktopHello;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopHello() / DesktopHello.new instead')
  static DesktopHello create() => DesktopHello._();
  static $pb.GeneratedMessage $_createMessage() => DesktopHello._();
  @$core.override
  DesktopHello createEmptyInstance() => DesktopHello._();
  @$core.pragma('dart2js:noInline')
  static DesktopHello getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopHello>(
          DesktopHello.$_createMessage);
  static DesktopHello? _defaultInstance;

  @$pb.TagNumber(1)
  DesktopHello_Role get role => $_getN(0);
  @$pb.TagNumber(1)
  set role(DesktopHello_Role value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasRole() => $_has(0);
  @$pb.TagNumber(1)
  void clearRole() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get proof => $_getN(1);
  @$pb.TagNumber(2)
  set proof($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProof() => $_has(1);
  @$pb.TagNumber(2)
  void clearProof() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get endpoint => $_getSZ(2);
  @$pb.TagNumber(3)
  set endpoint($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEndpoint() => $_has(2);
  @$pb.TagNumber(3)
  void clearEndpoint() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get tray => $_getBF(3);
  @$pb.TagNumber(4)
  set tray($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTray() => $_has(3);
  @$pb.TagNumber(4)
  void clearTray() => $_clearField(4);
}

class DesktopAttach extends $pb.GeneratedMessage {
  factory DesktopAttach({
    $core.String? gateway,
    $core.String? support,
    $core.String? slot,
    $core.String? proxy,
    $core.String? doh,
    $core.String? httpdns,
    $core.bool? migrate,
    $core.String? imageOrigin,
    $core.String? mediaRoot,
  }) {
    final result = DesktopAttach._();
    if (gateway != null) result.gateway = gateway;
    if (support != null) result.support = support;
    if (slot != null) result.slot = slot;
    if (proxy != null) result.proxy = proxy;
    if (doh != null) result.doh = doh;
    if (httpdns != null) result.httpdns = httpdns;
    if (migrate != null) result.migrate = migrate;
    if (imageOrigin != null) result.imageOrigin = imageOrigin;
    if (mediaRoot != null) result.mediaRoot = mediaRoot;
    return result;
  }

  DesktopAttach._();

  factory DesktopAttach.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopAttach()..mergeFromBuffer(data, registry);
  factory DesktopAttach.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopAttach()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopAttach',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopAttach.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'gateway')
    ..aOS(2, _omitFieldNames ? '' : 'support')
    ..aOS(3, _omitFieldNames ? '' : 'slot')
    ..aOS(4, _omitFieldNames ? '' : 'proxy')
    ..aOS(5, _omitFieldNames ? '' : 'doh')
    ..aOS(6, _omitFieldNames ? '' : 'httpdns')
    ..aOB(7, _omitFieldNames ? '' : 'migrate')
    ..aOS(8, _omitFieldNames ? '' : 'imageOrigin')
    ..aOS(9, _omitFieldNames ? '' : 'mediaRoot')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopAttach clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopAttach copyWith(void Function(DesktopAttach) updates) =>
      super.copyWith((message) => updates(message as DesktopAttach))
          as DesktopAttach;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopAttach() / DesktopAttach.new instead')
  static DesktopAttach create() => DesktopAttach._();
  static $pb.GeneratedMessage $_createMessage() => DesktopAttach._();
  @$core.override
  DesktopAttach createEmptyInstance() => DesktopAttach._();
  @$core.pragma('dart2js:noInline')
  static DesktopAttach getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopAttach>(
          DesktopAttach.$_createMessage);
  static DesktopAttach? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get gateway => $_getSZ(0);
  @$pb.TagNumber(1)
  set gateway($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGateway() => $_has(0);
  @$pb.TagNumber(1)
  void clearGateway() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get support => $_getSZ(1);
  @$pb.TagNumber(2)
  set support($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSupport() => $_has(1);
  @$pb.TagNumber(2)
  void clearSupport() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get slot => $_getSZ(2);
  @$pb.TagNumber(3)
  set slot($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSlot() => $_has(2);
  @$pb.TagNumber(3)
  void clearSlot() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get proxy => $_getSZ(3);
  @$pb.TagNumber(4)
  set proxy($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasProxy() => $_has(3);
  @$pb.TagNumber(4)
  void clearProxy() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get doh => $_getSZ(4);
  @$pb.TagNumber(5)
  set doh($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDoh() => $_has(4);
  @$pb.TagNumber(5)
  void clearDoh() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get httpdns => $_getSZ(5);
  @$pb.TagNumber(6)
  set httpdns($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHttpdns() => $_has(5);
  @$pb.TagNumber(6)
  void clearHttpdns() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get migrate => $_getBF(6);
  @$pb.TagNumber(7)
  set migrate($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMigrate() => $_has(6);
  @$pb.TagNumber(7)
  void clearMigrate() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get imageOrigin => $_getSZ(7);
  @$pb.TagNumber(8)
  set imageOrigin($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasImageOrigin() => $_has(7);
  @$pb.TagNumber(8)
  void clearImageOrigin() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get mediaRoot => $_getSZ(8);
  @$pb.TagNumber(9)
  set mediaRoot($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasMediaRoot() => $_has(8);
  @$pb.TagNumber(9)
  void clearMediaRoot() => $_clearField(9);
}

class DesktopQuery extends $pb.GeneratedMessage {
  factory DesktopQuery({
    DesktopQuery_Kind? kind,
    $fixnum.Int64? owner,
    $fixnum.Int64? after,
    $fixnum.Int64? through,
    $core.Iterable<$0.StoreChat>? chats,
    $core.int? direction,
    $core.int? count,
    $core.int? budget,
    $0.StoreRequest? read,
    $core.bool? blocked,
  }) {
    final result = DesktopQuery._();
    if (kind != null) result.kind = kind;
    if (owner != null) result.owner = owner;
    if (after != null) result.after = after;
    if (through != null) result.through = through;
    if (chats != null) result.chats.addAll(chats);
    if (direction != null) result.direction = direction;
    if (count != null) result.count = count;
    if (budget != null) result.budget = budget;
    if (read != null) result.read = read;
    if (blocked != null) result.blocked = blocked;
    return result;
  }

  DesktopQuery._();

  factory DesktopQuery.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopQuery()..mergeFromBuffer(data, registry);
  factory DesktopQuery.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopQuery()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopQuery',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopQuery.$_createMessage)
    ..aE<DesktopQuery_Kind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: DesktopQuery_Kind.values)
    ..aInt64(2, _omitFieldNames ? '' : 'owner')
    ..aInt64(3, _omitFieldNames ? '' : 'after')
    ..aInt64(4, _omitFieldNames ? '' : 'through')
    ..pPM<$0.StoreChat>(5, _omitFieldNames ? '' : 'chats',
        subBuilder: $0.StoreChat.$_createMessage)
    ..aI(6, _omitFieldNames ? '' : 'direction')
    ..aI(7, _omitFieldNames ? '' : 'count')
    ..aI(8, _omitFieldNames ? '' : 'budget')
    ..aOM<$0.StoreRequest>(9, _omitFieldNames ? '' : 'read',
        subBuilder: $0.StoreRequest.$_createMessage)
    ..aOB(10, _omitFieldNames ? '' : 'blocked')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopQuery clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopQuery copyWith(void Function(DesktopQuery) updates) =>
      super.copyWith((message) => updates(message as DesktopQuery))
          as DesktopQuery;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopQuery() / DesktopQuery.new instead')
  static DesktopQuery create() => DesktopQuery._();
  static $pb.GeneratedMessage $_createMessage() => DesktopQuery._();
  @$core.override
  DesktopQuery createEmptyInstance() => DesktopQuery._();
  @$core.pragma('dart2js:noInline')
  static DesktopQuery getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopQuery>(
          DesktopQuery.$_createMessage);
  static DesktopQuery? _defaultInstance;

  @$pb.TagNumber(1)
  DesktopQuery_Kind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(DesktopQuery_Kind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get owner => $_getI64(1);
  @$pb.TagNumber(2)
  set owner($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOwner() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwner() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get after => $_getI64(2);
  @$pb.TagNumber(3)
  set after($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAfter() => $_has(2);
  @$pb.TagNumber(3)
  void clearAfter() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get through => $_getI64(3);
  @$pb.TagNumber(4)
  set through($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasThrough() => $_has(3);
  @$pb.TagNumber(4)
  void clearThrough() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$0.StoreChat> get chats => $_getList(4);

  @$pb.TagNumber(6)
  $core.int get direction => $_getIZ(5);
  @$pb.TagNumber(6)
  set direction($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDirection() => $_has(5);
  @$pb.TagNumber(6)
  void clearDirection() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get count => $_getIZ(6);
  @$pb.TagNumber(7)
  set count($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCount() => $_has(6);
  @$pb.TagNumber(7)
  void clearCount() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.int get budget => $_getIZ(7);
  @$pb.TagNumber(8)
  set budget($core.int value) => $_setSignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasBudget() => $_has(7);
  @$pb.TagNumber(8)
  void clearBudget() => $_clearField(8);

  @$pb.TagNumber(9)
  $0.StoreRequest get read => $_getN(8);
  @$pb.TagNumber(9)
  set read($0.StoreRequest value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasRead() => $_has(8);
  @$pb.TagNumber(9)
  void clearRead() => $_clearField(9);
  @$pb.TagNumber(9)
  $0.StoreRequest ensureRead() => $_ensure(8);

  @$pb.TagNumber(10)
  $core.bool get blocked => $_getBF(9);
  @$pb.TagNumber(10)
  set blocked($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasBlocked() => $_has(9);
  @$pb.TagNumber(10)
  void clearBlocked() => $_clearField(10);
}

class DesktopRow extends $pb.GeneratedMessage {
  factory DesktopRow({
    $0.StoreChat? chat,
    $core.List<$core.int>? progress,
    $fixnum.Int64? unread,
    $fixnum.Int64? mentions,
    $fixnum.Int64? version,
    $fixnum.Int64? latest,
    $fixnum.Int64? activity,
    $fixnum.Int64? firstMention,
    $1.PendingSend? failed,
    $2.ServiceError? error,
    $core.int? blocked,
  }) {
    final result = DesktopRow._();
    if (chat != null) result.chat = chat;
    if (progress != null) result.progress = progress;
    if (unread != null) result.unread = unread;
    if (mentions != null) result.mentions = mentions;
    if (version != null) result.version = version;
    if (latest != null) result.latest = latest;
    if (activity != null) result.activity = activity;
    if (firstMention != null) result.firstMention = firstMention;
    if (failed != null) result.failed = failed;
    if (error != null) result.error = error;
    if (blocked != null) result.blocked = blocked;
    return result;
  }

  DesktopRow._();

  factory DesktopRow.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopRow()..mergeFromBuffer(data, registry);
  factory DesktopRow.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopRow()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopRow',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopRow.$_createMessage)
    ..aOM<$0.StoreChat>(1, _omitFieldNames ? '' : 'chat',
        subBuilder: $0.StoreChat.$_createMessage)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'progress', $pb.PbFieldType.OY)
    ..aInt64(3, _omitFieldNames ? '' : 'unread')
    ..aInt64(4, _omitFieldNames ? '' : 'mentions')
    ..aInt64(5, _omitFieldNames ? '' : 'version')
    ..aInt64(6, _omitFieldNames ? '' : 'latest')
    ..aInt64(7, _omitFieldNames ? '' : 'activity')
    ..aInt64(8, _omitFieldNames ? '' : 'firstMention')
    ..aOM<$1.PendingSend>(9, _omitFieldNames ? '' : 'failed',
        subBuilder: $1.PendingSend.$_createMessage)
    ..aOM<$2.ServiceError>(10, _omitFieldNames ? '' : 'error',
        subBuilder: $2.ServiceError.$_createMessage)
    ..aI(11, _omitFieldNames ? '' : 'blocked')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopRow clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopRow copyWith(void Function(DesktopRow) updates) =>
      super.copyWith((message) => updates(message as DesktopRow)) as DesktopRow;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopRow() / DesktopRow.new instead')
  static DesktopRow create() => DesktopRow._();
  static $pb.GeneratedMessage $_createMessage() => DesktopRow._();
  @$core.override
  DesktopRow createEmptyInstance() => DesktopRow._();
  @$core.pragma('dart2js:noInline')
  static DesktopRow getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DesktopRow>(DesktopRow.$_createMessage);
  static DesktopRow? _defaultInstance;

  @$pb.TagNumber(1)
  $0.StoreChat get chat => $_getN(0);
  @$pb.TagNumber(1)
  set chat($0.StoreChat value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasChat() => $_has(0);
  @$pb.TagNumber(1)
  void clearChat() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.StoreChat ensureChat() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.List<$core.int> get progress => $_getN(1);
  @$pb.TagNumber(2)
  set progress($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProgress() => $_has(1);
  @$pb.TagNumber(2)
  void clearProgress() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get unread => $_getI64(2);
  @$pb.TagNumber(3)
  set unread($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUnread() => $_has(2);
  @$pb.TagNumber(3)
  void clearUnread() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get mentions => $_getI64(3);
  @$pb.TagNumber(4)
  set mentions($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMentions() => $_has(3);
  @$pb.TagNumber(4)
  void clearMentions() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get version => $_getI64(4);
  @$pb.TagNumber(5)
  set version($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get latest => $_getI64(5);
  @$pb.TagNumber(6)
  set latest($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLatest() => $_has(5);
  @$pb.TagNumber(6)
  void clearLatest() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get activity => $_getI64(6);
  @$pb.TagNumber(7)
  set activity($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasActivity() => $_has(6);
  @$pb.TagNumber(7)
  void clearActivity() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get firstMention => $_getI64(7);
  @$pb.TagNumber(8)
  set firstMention($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasFirstMention() => $_has(7);
  @$pb.TagNumber(8)
  void clearFirstMention() => $_clearField(8);

  @$pb.TagNumber(9)
  $1.PendingSend get failed => $_getN(8);
  @$pb.TagNumber(9)
  set failed($1.PendingSend value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasFailed() => $_has(8);
  @$pb.TagNumber(9)
  void clearFailed() => $_clearField(9);
  @$pb.TagNumber(9)
  $1.PendingSend ensureFailed() => $_ensure(8);

  @$pb.TagNumber(10)
  $2.ServiceError get error => $_getN(9);
  @$pb.TagNumber(10)
  set error($2.ServiceError value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasError() => $_has(9);
  @$pb.TagNumber(10)
  void clearError() => $_clearField(10);
  @$pb.TagNumber(10)
  $2.ServiceError ensureError() => $_ensure(9);

  @$pb.TagNumber(11)
  $core.int get blocked => $_getIZ(10);
  @$pb.TagNumber(11)
  set blocked($core.int value) => $_setSignedInt32(10, value);
  @$pb.TagNumber(11)
  $core.bool hasBlocked() => $_has(10);
  @$pb.TagNumber(11)
  void clearBlocked() => $_clearField(11);
}

class DesktopPage extends $pb.GeneratedMessage {
  factory DesktopPage({
    $fixnum.Int64? revision,
    $core.bool? reset,
    $core.bool? earlier,
    $core.bool? later,
    $core.Iterable<DesktopRow>? rows,
    $1.ConversationState? window,
    $0.StoreReply? result,
    $core.Iterable<$core.List<$core.int>>? previews,
    $core.Iterable<$fixnum.Int64>? candidates,
  }) {
    final result$ = DesktopPage._();
    if (revision != null) result$.revision = revision;
    if (reset != null) result$.reset = reset;
    if (earlier != null) result$.earlier = earlier;
    if (later != null) result$.later = later;
    if (rows != null) result$.rows.addAll(rows);
    if (window != null) result$.window = window;
    if (result != null) result$.result = result;
    if (previews != null) result$.previews.addAll(previews);
    if (candidates != null) result$.candidates.addAll(candidates);
    return result$;
  }

  DesktopPage._();

  factory DesktopPage.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopPage()..mergeFromBuffer(data, registry);
  factory DesktopPage.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopPage()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopPage',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopPage.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'revision')
    ..aOB(2, _omitFieldNames ? '' : 'reset')
    ..aOB(3, _omitFieldNames ? '' : 'earlier')
    ..aOB(4, _omitFieldNames ? '' : 'later')
    ..pPM<DesktopRow>(5, _omitFieldNames ? '' : 'rows',
        subBuilder: DesktopRow.$_createMessage)
    ..aOM<$1.ConversationState>(6, _omitFieldNames ? '' : 'window',
        subBuilder: $1.ConversationState.$_createMessage)
    ..aOM<$0.StoreReply>(7, _omitFieldNames ? '' : 'result',
        subBuilder: $0.StoreReply.$_createMessage)
    ..p<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'previews', $pb.PbFieldType.PY)
    ..p<$fixnum.Int64>(
        9, _omitFieldNames ? '' : 'candidates', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopPage clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopPage copyWith(void Function(DesktopPage) updates) =>
      super.copyWith((message) => updates(message as DesktopPage))
          as DesktopPage;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopPage() / DesktopPage.new instead')
  static DesktopPage create() => DesktopPage._();
  static $pb.GeneratedMessage $_createMessage() => DesktopPage._();
  @$core.override
  DesktopPage createEmptyInstance() => DesktopPage._();
  @$core.pragma('dart2js:noInline')
  static DesktopPage getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopPage>(
          DesktopPage.$_createMessage);
  static DesktopPage? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get revision => $_getI64(0);
  @$pb.TagNumber(1)
  set revision($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRevision() => $_has(0);
  @$pb.TagNumber(1)
  void clearRevision() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get reset => $_getBF(1);
  @$pb.TagNumber(2)
  set reset($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReset() => $_has(1);
  @$pb.TagNumber(2)
  void clearReset() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get earlier => $_getBF(2);
  @$pb.TagNumber(3)
  set earlier($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEarlier() => $_has(2);
  @$pb.TagNumber(3)
  void clearEarlier() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get later => $_getBF(3);
  @$pb.TagNumber(4)
  set later($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLater() => $_has(3);
  @$pb.TagNumber(4)
  void clearLater() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<DesktopRow> get rows => $_getList(4);

  @$pb.TagNumber(6)
  $1.ConversationState get window => $_getN(5);
  @$pb.TagNumber(6)
  set window($1.ConversationState value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasWindow() => $_has(5);
  @$pb.TagNumber(6)
  void clearWindow() => $_clearField(6);
  @$pb.TagNumber(6)
  $1.ConversationState ensureWindow() => $_ensure(5);

  @$pb.TagNumber(7)
  $0.StoreReply get result => $_getN(6);
  @$pb.TagNumber(7)
  set result($0.StoreReply value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasResult() => $_has(6);
  @$pb.TagNumber(7)
  void clearResult() => $_clearField(7);
  @$pb.TagNumber(7)
  $0.StoreReply ensureResult() => $_ensure(6);

  @$pb.TagNumber(8)
  $pb.PbList<$core.List<$core.int>> get previews => $_getList(7);

  @$pb.TagNumber(9)
  $pb.PbList<$fixnum.Int64> get candidates => $_getList(8);
}

class DesktopWindow extends $pb.GeneratedMessage {
  factory DesktopWindow({
    DesktopWindow_Action? action,
    $core.String? reference,
    $0.StoreChat? chat,
    $fixnum.Int64? messageId,
    $core.bool? active,
  }) {
    final result = DesktopWindow._();
    if (action != null) result.action = action;
    if (reference != null) result.reference = reference;
    if (chat != null) result.chat = chat;
    if (messageId != null) result.messageId = messageId;
    if (active != null) result.active = active;
    return result;
  }

  DesktopWindow._();

  factory DesktopWindow.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopWindow()..mergeFromBuffer(data, registry);
  factory DesktopWindow.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopWindow()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopWindow',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopWindow.$_createMessage)
    ..aE<DesktopWindow_Action>(1, _omitFieldNames ? '' : 'action',
        enumValues: DesktopWindow_Action.values)
    ..aOS(2, _omitFieldNames ? '' : 'reference')
    ..aOM<$0.StoreChat>(3, _omitFieldNames ? '' : 'chat',
        subBuilder: $0.StoreChat.$_createMessage)
    ..aInt64(4, _omitFieldNames ? '' : 'messageId')
    ..aOB(5, _omitFieldNames ? '' : 'active')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopWindow clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopWindow copyWith(void Function(DesktopWindow) updates) =>
      super.copyWith((message) => updates(message as DesktopWindow))
          as DesktopWindow;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopWindow() / DesktopWindow.new instead')
  static DesktopWindow create() => DesktopWindow._();
  static $pb.GeneratedMessage $_createMessage() => DesktopWindow._();
  @$core.override
  DesktopWindow createEmptyInstance() => DesktopWindow._();
  @$core.pragma('dart2js:noInline')
  static DesktopWindow getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopWindow>(
          DesktopWindow.$_createMessage);
  static DesktopWindow? _defaultInstance;

  @$pb.TagNumber(1)
  DesktopWindow_Action get action => $_getN(0);
  @$pb.TagNumber(1)
  set action(DesktopWindow_Action value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasAction() => $_has(0);
  @$pb.TagNumber(1)
  void clearAction() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get reference => $_getSZ(1);
  @$pb.TagNumber(2)
  set reference($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReference() => $_has(1);
  @$pb.TagNumber(2)
  void clearReference() => $_clearField(2);

  @$pb.TagNumber(3)
  $0.StoreChat get chat => $_getN(2);
  @$pb.TagNumber(3)
  set chat($0.StoreChat value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasChat() => $_has(2);
  @$pb.TagNumber(3)
  void clearChat() => $_clearField(3);
  @$pb.TagNumber(3)
  $0.StoreChat ensureChat() => $_ensure(2);

  @$pb.TagNumber(4)
  $fixnum.Int64 get messageId => $_getI64(3);
  @$pb.TagNumber(4)
  set messageId($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMessageId() => $_has(3);
  @$pb.TagNumber(4)
  void clearMessageId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get active => $_getBF(4);
  @$pb.TagNumber(5)
  set active($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasActive() => $_has(4);
  @$pb.TagNumber(5)
  void clearActive() => $_clearField(5);
}

class DesktopCall extends $pb.GeneratedMessage {
  factory DesktopCall({
    DesktopCall_Action? action,
    $fixnum.Int64? owner,
    $fixnum.Int64? peer,
    $core.bool? video,
    $core.String? callId,
    $core.String? name,
    $core.String? state,
    $core.List<$core.int>? settings,
    $core.List<$core.int>? snapshot,
    $core.String? groupId,
  }) {
    final result = DesktopCall._();
    if (action != null) result.action = action;
    if (owner != null) result.owner = owner;
    if (peer != null) result.peer = peer;
    if (video != null) result.video = video;
    if (callId != null) result.callId = callId;
    if (name != null) result.name = name;
    if (state != null) result.state = state;
    if (settings != null) result.settings = settings;
    if (snapshot != null) result.snapshot = snapshot;
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  DesktopCall._();

  factory DesktopCall.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopCall()..mergeFromBuffer(data, registry);
  factory DesktopCall.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopCall()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopCall',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopCall.$_createMessage)
    ..aE<DesktopCall_Action>(1, _omitFieldNames ? '' : 'action',
        enumValues: DesktopCall_Action.values)
    ..aInt64(2, _omitFieldNames ? '' : 'owner')
    ..aInt64(3, _omitFieldNames ? '' : 'peer')
    ..aOB(4, _omitFieldNames ? '' : 'video')
    ..aOS(5, _omitFieldNames ? '' : 'callId')
    ..aOS(6, _omitFieldNames ? '' : 'name')
    ..aOS(7, _omitFieldNames ? '' : 'state')
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'settings', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        9, _omitFieldNames ? '' : 'snapshot', $pb.PbFieldType.OY)
    ..aOS(10, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopCall clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopCall copyWith(void Function(DesktopCall) updates) =>
      super.copyWith((message) => updates(message as DesktopCall))
          as DesktopCall;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopCall() / DesktopCall.new instead')
  static DesktopCall create() => DesktopCall._();
  static $pb.GeneratedMessage $_createMessage() => DesktopCall._();
  @$core.override
  DesktopCall createEmptyInstance() => DesktopCall._();
  @$core.pragma('dart2js:noInline')
  static DesktopCall getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopCall>(
          DesktopCall.$_createMessage);
  static DesktopCall? _defaultInstance;

  @$pb.TagNumber(1)
  DesktopCall_Action get action => $_getN(0);
  @$pb.TagNumber(1)
  set action(DesktopCall_Action value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasAction() => $_has(0);
  @$pb.TagNumber(1)
  void clearAction() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get owner => $_getI64(1);
  @$pb.TagNumber(2)
  set owner($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOwner() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwner() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get peer => $_getI64(2);
  @$pb.TagNumber(3)
  set peer($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPeer() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeer() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get video => $_getBF(3);
  @$pb.TagNumber(4)
  set video($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasVideo() => $_has(3);
  @$pb.TagNumber(4)
  void clearVideo() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get callId => $_getSZ(4);
  @$pb.TagNumber(5)
  set callId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCallId() => $_has(4);
  @$pb.TagNumber(5)
  void clearCallId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get name => $_getSZ(5);
  @$pb.TagNumber(6)
  set name($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasName() => $_has(5);
  @$pb.TagNumber(6)
  void clearName() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get state => $_getSZ(6);
  @$pb.TagNumber(7)
  set state($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasState() => $_has(6);
  @$pb.TagNumber(7)
  void clearState() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get settings => $_getN(7);
  @$pb.TagNumber(8)
  set settings($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(8)
  $core.bool hasSettings() => $_has(7);
  @$pb.TagNumber(8)
  void clearSettings() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.List<$core.int> get snapshot => $_getN(8);
  @$pb.TagNumber(9)
  set snapshot($core.List<$core.int> value) => $_setBytes(8, value);
  @$pb.TagNumber(9)
  $core.bool hasSnapshot() => $_has(8);
  @$pb.TagNumber(9)
  void clearSnapshot() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get groupId => $_getSZ(9);
  @$pb.TagNumber(10)
  set groupId($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasGroupId() => $_has(9);
  @$pb.TagNumber(10)
  void clearGroupId() => $_clearField(10);
}

class DesktopMedia extends $pb.GeneratedMessage {
  factory DesktopMedia({
    DesktopMedia_Action? action,
    $core.String? scope,
    $core.Iterable<MediaFile>? files,
    $core.List<$core.int>? data,
    $fixnum.Int64? diskBytes,
    $fixnum.Int64? offset,
    $0.StoreChat? chat,
    $fixnum.Int64? messageId,
  }) {
    final result = DesktopMedia._();
    if (action != null) result.action = action;
    if (scope != null) result.scope = scope;
    if (files != null) result.files.addAll(files);
    if (data != null) result.data = data;
    if (diskBytes != null) result.diskBytes = diskBytes;
    if (offset != null) result.offset = offset;
    if (chat != null) result.chat = chat;
    if (messageId != null) result.messageId = messageId;
    return result;
  }

  DesktopMedia._();

  factory DesktopMedia.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopMedia()..mergeFromBuffer(data, registry);
  factory DesktopMedia.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DesktopMedia()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DesktopMedia',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: DesktopMedia.$_createMessage)
    ..aE<DesktopMedia_Action>(1, _omitFieldNames ? '' : 'action',
        enumValues: DesktopMedia_Action.values)
    ..aOS(2, _omitFieldNames ? '' : 'scope')
    ..pPM<MediaFile>(3, _omitFieldNames ? '' : 'files',
        subBuilder: MediaFile.$_createMessage)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..aInt64(5, _omitFieldNames ? '' : 'diskBytes')
    ..aInt64(6, _omitFieldNames ? '' : 'offset')
    ..aOM<$0.StoreChat>(7, _omitFieldNames ? '' : 'chat',
        subBuilder: $0.StoreChat.$_createMessage)
    ..aInt64(8, _omitFieldNames ? '' : 'messageId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopMedia clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DesktopMedia copyWith(void Function(DesktopMedia) updates) =>
      super.copyWith((message) => updates(message as DesktopMedia))
          as DesktopMedia;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DesktopMedia() / DesktopMedia.new instead')
  static DesktopMedia create() => DesktopMedia._();
  static $pb.GeneratedMessage $_createMessage() => DesktopMedia._();
  @$core.override
  DesktopMedia createEmptyInstance() => DesktopMedia._();
  @$core.pragma('dart2js:noInline')
  static DesktopMedia getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DesktopMedia>(
          DesktopMedia.$_createMessage);
  static DesktopMedia? _defaultInstance;

  @$pb.TagNumber(1)
  DesktopMedia_Action get action => $_getN(0);
  @$pb.TagNumber(1)
  set action(DesktopMedia_Action value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasAction() => $_has(0);
  @$pb.TagNumber(1)
  void clearAction() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get scope => $_getSZ(1);
  @$pb.TagNumber(2)
  set scope($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasScope() => $_has(1);
  @$pb.TagNumber(2)
  void clearScope() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<MediaFile> get files => $_getList(2);

  @$pb.TagNumber(4)
  $core.List<$core.int> get data => $_getN(3);
  @$pb.TagNumber(4)
  set data($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasData() => $_has(3);
  @$pb.TagNumber(4)
  void clearData() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get diskBytes => $_getI64(4);
  @$pb.TagNumber(5)
  set diskBytes($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDiskBytes() => $_has(4);
  @$pb.TagNumber(5)
  void clearDiskBytes() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get offset => $_getI64(5);
  @$pb.TagNumber(6)
  set offset($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasOffset() => $_has(5);
  @$pb.TagNumber(6)
  void clearOffset() => $_clearField(6);

  @$pb.TagNumber(7)
  $0.StoreChat get chat => $_getN(6);
  @$pb.TagNumber(7)
  set chat($0.StoreChat value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasChat() => $_has(6);
  @$pb.TagNumber(7)
  void clearChat() => $_clearField(7);
  @$pb.TagNumber(7)
  $0.StoreChat ensureChat() => $_ensure(6);

  @$pb.TagNumber(8)
  $fixnum.Int64 get messageId => $_getI64(7);
  @$pb.TagNumber(8)
  set messageId($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasMessageId() => $_has(7);
  @$pb.TagNumber(8)
  void clearMessageId() => $_clearField(8);
}

class MediaFile extends $pb.GeneratedMessage {
  factory MediaFile({
    $fixnum.Int64? userId,
    $core.String? key,
    $core.String? fileId,
    $fixnum.Int64? updated,
    $fixnum.Int64? confirmed,
    $fixnum.Int64? lastUsed,
    $core.String? relativePath,
    $fixnum.Int64? size,
    $core.String? digest,
    $core.String? kind,
    $fixnum.Int64? count,
    $core.String? lease,
    $fixnum.Int64? expires,
    $fixnum.Int64? version,
  }) {
    final result = MediaFile._();
    if (userId != null) result.userId = userId;
    if (key != null) result.key = key;
    if (fileId != null) result.fileId = fileId;
    if (updated != null) result.updated = updated;
    if (confirmed != null) result.confirmed = confirmed;
    if (lastUsed != null) result.lastUsed = lastUsed;
    if (relativePath != null) result.relativePath = relativePath;
    if (size != null) result.size = size;
    if (digest != null) result.digest = digest;
    if (kind != null) result.kind = kind;
    if (count != null) result.count = count;
    if (lease != null) result.lease = lease;
    if (expires != null) result.expires = expires;
    if (version != null) result.version = version;
    return result;
  }

  MediaFile._();

  factory MediaFile.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaFile()..mergeFromBuffer(data, registry);
  factory MediaFile.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MediaFile()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MediaFile',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: MediaFile.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aOS(2, _omitFieldNames ? '' : 'key')
    ..aOS(3, _omitFieldNames ? '' : 'fileId')
    ..aInt64(4, _omitFieldNames ? '' : 'updated')
    ..aInt64(5, _omitFieldNames ? '' : 'confirmed')
    ..aInt64(6, _omitFieldNames ? '' : 'lastUsed')
    ..aOS(7, _omitFieldNames ? '' : 'relativePath')
    ..aInt64(8, _omitFieldNames ? '' : 'size')
    ..aOS(9, _omitFieldNames ? '' : 'digest')
    ..aOS(10, _omitFieldNames ? '' : 'kind')
    ..aInt64(11, _omitFieldNames ? '' : 'count')
    ..aOS(12, _omitFieldNames ? '' : 'lease')
    ..aInt64(13, _omitFieldNames ? '' : 'expires')
    ..aInt64(14, _omitFieldNames ? '' : 'version')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaFile clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MediaFile copyWith(void Function(MediaFile) updates) =>
      super.copyWith((message) => updates(message as MediaFile)) as MediaFile;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MediaFile() / MediaFile.new instead')
  static MediaFile create() => MediaFile._();
  static $pb.GeneratedMessage $_createMessage() => MediaFile._();
  @$core.override
  MediaFile createEmptyInstance() => MediaFile._();
  @$core.pragma('dart2js:noInline')
  static MediaFile getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MediaFile>(MediaFile.$_createMessage);
  static MediaFile? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get key => $_getSZ(1);
  @$pb.TagNumber(2)
  set key($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKey() => $_has(1);
  @$pb.TagNumber(2)
  void clearKey() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get fileId => $_getSZ(2);
  @$pb.TagNumber(3)
  set fileId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasFileId() => $_has(2);
  @$pb.TagNumber(3)
  void clearFileId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get updated => $_getI64(3);
  @$pb.TagNumber(4)
  set updated($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUpdated() => $_has(3);
  @$pb.TagNumber(4)
  void clearUpdated() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get confirmed => $_getI64(4);
  @$pb.TagNumber(5)
  set confirmed($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasConfirmed() => $_has(4);
  @$pb.TagNumber(5)
  void clearConfirmed() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get lastUsed => $_getI64(5);
  @$pb.TagNumber(6)
  set lastUsed($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLastUsed() => $_has(5);
  @$pb.TagNumber(6)
  void clearLastUsed() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get relativePath => $_getSZ(6);
  @$pb.TagNumber(7)
  set relativePath($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRelativePath() => $_has(6);
  @$pb.TagNumber(7)
  void clearRelativePath() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get size => $_getI64(7);
  @$pb.TagNumber(8)
  set size($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasSize() => $_has(7);
  @$pb.TagNumber(8)
  void clearSize() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get digest => $_getSZ(8);
  @$pb.TagNumber(9)
  set digest($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasDigest() => $_has(8);
  @$pb.TagNumber(9)
  void clearDigest() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get kind => $_getSZ(9);
  @$pb.TagNumber(10)
  set kind($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasKind() => $_has(9);
  @$pb.TagNumber(10)
  void clearKind() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get count => $_getI64(10);
  @$pb.TagNumber(11)
  set count($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasCount() => $_has(10);
  @$pb.TagNumber(11)
  void clearCount() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get lease => $_getSZ(11);
  @$pb.TagNumber(12)
  set lease($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasLease() => $_has(11);
  @$pb.TagNumber(12)
  void clearLease() => $_clearField(12);

  @$pb.TagNumber(13)
  $fixnum.Int64 get expires => $_getI64(12);
  @$pb.TagNumber(13)
  set expires($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasExpires() => $_has(12);
  @$pb.TagNumber(13)
  void clearExpires() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get version => $_getI64(13);
  @$pb.TagNumber(14)
  set version($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasVersion() => $_has(13);
  @$pb.TagNumber(14)
  void clearVersion() => $_clearField(14);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
