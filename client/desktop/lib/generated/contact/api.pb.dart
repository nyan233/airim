// This is a generated file - do not edit.
//
// Generated from contact/api.proto.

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

import 'api.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

/// code belongs to the protobuf enum of source. Forwarded errors retain its numeric value.
class Status extends $pb.GeneratedMessage {
  factory Status({
    $core.String? source,
    ErrorCode? code,
    $core.String? message,
  }) {
    final result = Status._();
    if (source != null) result.source = source;
    if (code != null) result.code = code;
    if (message != null) result.message = message;
    return result;
  }

  Status._();

  factory Status.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Status()..mergeFromBuffer(data, registry);
  factory Status.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Status()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Status',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: Status.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'source')
    ..aE<ErrorCode>(2, _omitFieldNames ? '' : 'code',
        enumValues: ErrorCode.values)
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Status clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Status copyWith(void Function(Status) updates) =>
      super.copyWith((message) => updates(message as Status)) as Status;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Status() / Status.new instead')
  static Status create() => Status._();
  static $pb.GeneratedMessage $_createMessage() => Status._();
  @$core.override
  Status createEmptyInstance() => Status._();
  @$core.pragma('dart2js:noInline')
  static Status getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Status>(Status.$_createMessage);
  static Status? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get source => $_getSZ(0);
  @$pb.TagNumber(1)
  set source($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSource() => $_has(0);
  @$pb.TagNumber(1)
  void clearSource() => $_clearField(1);

  @$pb.TagNumber(2)
  ErrorCode get code => $_getN(1);
  @$pb.TagNumber(2)
  set code(ErrorCode value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => $_clearField(3);
}

class Contact extends $pb.GeneratedMessage {
  factory Contact({
    $fixnum.Int64? peerId,
    $fixnum.Int64? requestedBy,
    $fixnum.Int64? applicationVersion,
    State? state,
    $core.String? remark,
    $core.String? label,
    $fixnum.Int64? appliedAtMs,
    $fixnum.Int64? expiresAtMs,
    $fixnum.Int64? acceptedAtMs,
    $core.bool? canGreet,
  }) {
    final result = Contact._();
    if (peerId != null) result.peerId = peerId;
    if (requestedBy != null) result.requestedBy = requestedBy;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    if (state != null) result.state = state;
    if (remark != null) result.remark = remark;
    if (label != null) result.label = label;
    if (appliedAtMs != null) result.appliedAtMs = appliedAtMs;
    if (expiresAtMs != null) result.expiresAtMs = expiresAtMs;
    if (acceptedAtMs != null) result.acceptedAtMs = acceptedAtMs;
    if (canGreet != null) result.canGreet = canGreet;
    return result;
  }

  Contact._();

  factory Contact.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Contact()..mergeFromBuffer(data, registry);
  factory Contact.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Contact()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Contact',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: Contact.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aInt64(2, _omitFieldNames ? '' : 'requestedBy')
    ..aInt64(3, _omitFieldNames ? '' : 'applicationVersion')
    ..aE<State>(4, _omitFieldNames ? '' : 'state', enumValues: State.values)
    ..aOS(5, _omitFieldNames ? '' : 'remark')
    ..aOS(6, _omitFieldNames ? '' : 'label')
    ..aInt64(7, _omitFieldNames ? '' : 'appliedAtMs')
    ..aInt64(8, _omitFieldNames ? '' : 'expiresAtMs')
    ..aInt64(9, _omitFieldNames ? '' : 'acceptedAtMs')
    ..aOB(10, _omitFieldNames ? '' : 'canGreet')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Contact clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Contact copyWith(void Function(Contact) updates) =>
      super.copyWith((message) => updates(message as Contact)) as Contact;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Contact() / Contact.new instead')
  static Contact create() => Contact._();
  static $pb.GeneratedMessage $_createMessage() => Contact._();
  @$core.override
  Contact createEmptyInstance() => Contact._();
  @$core.pragma('dart2js:noInline')
  static Contact getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Contact>(Contact.$_createMessage);
  static Contact? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get requestedBy => $_getI64(1);
  @$pb.TagNumber(2)
  set requestedBy($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRequestedBy() => $_has(1);
  @$pb.TagNumber(2)
  void clearRequestedBy() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get applicationVersion => $_getI64(2);
  @$pb.TagNumber(3)
  set applicationVersion($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasApplicationVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearApplicationVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  State get state => $_getN(3);
  @$pb.TagNumber(4)
  set state(State value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasState() => $_has(3);
  @$pb.TagNumber(4)
  void clearState() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get remark => $_getSZ(4);
  @$pb.TagNumber(5)
  set remark($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRemark() => $_has(4);
  @$pb.TagNumber(5)
  void clearRemark() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get label => $_getSZ(5);
  @$pb.TagNumber(6)
  set label($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLabel() => $_has(5);
  @$pb.TagNumber(6)
  void clearLabel() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get appliedAtMs => $_getI64(6);
  @$pb.TagNumber(7)
  set appliedAtMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAppliedAtMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearAppliedAtMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get expiresAtMs => $_getI64(7);
  @$pb.TagNumber(8)
  set expiresAtMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasExpiresAtMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearExpiresAtMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get acceptedAtMs => $_getI64(8);
  @$pb.TagNumber(9)
  set acceptedAtMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasAcceptedAtMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearAcceptedAtMs() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.bool get canGreet => $_getBF(9);
  @$pb.TagNumber(10)
  set canGreet($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasCanGreet() => $_has(9);
  @$pb.TagNumber(10)
  void clearCanGreet() => $_clearField(10);
}

class ApplyRequest extends $pb.GeneratedMessage {
  factory ApplyRequest({
    $core.String? sessionToken,
    $fixnum.Int64? contactId,
    $core.String? requestId,
  }) {
    final result = ApplyRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (contactId != null) result.contactId = contactId;
    if (requestId != null) result.requestId = requestId;
    return result;
  }

  ApplyRequest._();

  factory ApplyRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApplyRequest()..mergeFromBuffer(data, registry);
  factory ApplyRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApplyRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ApplyRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: ApplyRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'contactId')
    ..aOS(3, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApplyRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApplyRequest copyWith(void Function(ApplyRequest) updates) =>
      super.copyWith((message) => updates(message as ApplyRequest))
          as ApplyRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ApplyRequest() / ApplyRequest.new instead')
  static ApplyRequest create() => ApplyRequest._();
  static $pb.GeneratedMessage $_createMessage() => ApplyRequest._();
  @$core.override
  ApplyRequest createEmptyInstance() => ApplyRequest._();
  @$core.pragma('dart2js:noInline')
  static ApplyRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ApplyRequest>(
          ApplyRequest.$_createMessage);
  static ApplyRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get contactId => $_getI64(1);
  @$pb.TagNumber(2)
  set contactId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasContactId() => $_has(1);
  @$pb.TagNumber(2)
  void clearContactId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get requestId => $_getSZ(2);
  @$pb.TagNumber(3)
  set requestId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRequestId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRequestId() => $_clearField(3);
}

class ContactAcceptedHint extends $pb.GeneratedMessage {
  factory ContactAcceptedHint({
    $fixnum.Int64? peerId,
    $fixnum.Int64? applicationVersion,
    $fixnum.Int64? acceptedAtMs,
  }) {
    final result = ContactAcceptedHint._();
    if (peerId != null) result.peerId = peerId;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    if (acceptedAtMs != null) result.acceptedAtMs = acceptedAtMs;
    return result;
  }

  ContactAcceptedHint._();

  factory ContactAcceptedHint.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactAcceptedHint()..mergeFromBuffer(data, registry);
  factory ContactAcceptedHint.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactAcceptedHint()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ContactAcceptedHint',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: ContactAcceptedHint.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aInt64(2, _omitFieldNames ? '' : 'applicationVersion')
    ..aInt64(3, _omitFieldNames ? '' : 'acceptedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactAcceptedHint clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactAcceptedHint copyWith(void Function(ContactAcceptedHint) updates) =>
      super.copyWith((message) => updates(message as ContactAcceptedHint))
          as ContactAcceptedHint;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ContactAcceptedHint() / ContactAcceptedHint.new instead')
  static ContactAcceptedHint create() => ContactAcceptedHint._();
  static $pb.GeneratedMessage $_createMessage() => ContactAcceptedHint._();
  @$core.override
  ContactAcceptedHint createEmptyInstance() => ContactAcceptedHint._();
  @$core.pragma('dart2js:noInline')
  static ContactAcceptedHint getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ContactAcceptedHint>(
          ContactAcceptedHint.$_createMessage);
  static ContactAcceptedHint? _defaultInstance;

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
}

class PeerRequest extends $pb.GeneratedMessage {
  factory PeerRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
  }) {
    final result = PeerRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    return result;
  }

  PeerRequest._();

  factory PeerRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeerRequest()..mergeFromBuffer(data, registry);
  factory PeerRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeerRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PeerRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: PeerRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeerRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeerRequest copyWith(void Function(PeerRequest) updates) =>
      super.copyWith((message) => updates(message as PeerRequest))
          as PeerRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PeerRequest() / PeerRequest.new instead')
  static PeerRequest create() => PeerRequest._();
  static $pb.GeneratedMessage $_createMessage() => PeerRequest._();
  @$core.override
  PeerRequest createEmptyInstance() => PeerRequest._();
  @$core.pragma('dart2js:noInline')
  static PeerRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PeerRequest>(
          PeerRequest.$_createMessage);
  static PeerRequest? _defaultInstance;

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
}

class RespondRequest extends $pb.GeneratedMessage {
  factory RespondRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $fixnum.Int64? applicationVersion,
    $core.bool? accept,
  }) {
    final result = RespondRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    if (accept != null) result.accept = accept;
    return result;
  }

  RespondRequest._();

  factory RespondRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RespondRequest()..mergeFromBuffer(data, registry);
  factory RespondRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RespondRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RespondRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: RespondRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aInt64(3, _omitFieldNames ? '' : 'applicationVersion')
    ..aOB(4, _omitFieldNames ? '' : 'accept')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RespondRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RespondRequest copyWith(void Function(RespondRequest) updates) =>
      super.copyWith((message) => updates(message as RespondRequest))
          as RespondRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RespondRequest() / RespondRequest.new instead')
  static RespondRequest create() => RespondRequest._();
  static $pb.GeneratedMessage $_createMessage() => RespondRequest._();
  @$core.override
  RespondRequest createEmptyInstance() => RespondRequest._();
  @$core.pragma('dart2js:noInline')
  static RespondRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RespondRequest>(
          RespondRequest.$_createMessage);
  static RespondRequest? _defaultInstance;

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
  $fixnum.Int64 get applicationVersion => $_getI64(2);
  @$pb.TagNumber(3)
  set applicationVersion($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasApplicationVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearApplicationVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get accept => $_getBF(3);
  @$pb.TagNumber(4)
  set accept($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAccept() => $_has(3);
  @$pb.TagNumber(4)
  void clearAccept() => $_clearField(4);
}

class UpdateRequest extends $pb.GeneratedMessage {
  factory UpdateRequest({
    $core.String? sessionToken,
    $fixnum.Int64? peerId,
    $core.String? remark,
    $core.String? label,
  }) {
    final result = UpdateRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (peerId != null) result.peerId = peerId;
    if (remark != null) result.remark = remark;
    if (label != null) result.label = label;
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
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: UpdateRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..aOS(3, _omitFieldNames ? '' : 'remark')
    ..aOS(4, _omitFieldNames ? '' : 'label')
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
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get remark => $_getSZ(2);
  @$pb.TagNumber(3)
  set remark($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRemark() => $_has(2);
  @$pb.TagNumber(3)
  void clearRemark() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get label => $_getSZ(3);
  @$pb.TagNumber(4)
  set label($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLabel() => $_has(3);
  @$pb.TagNumber(4)
  void clearLabel() => $_clearField(4);
}

class ContactResponse extends $pb.GeneratedMessage {
  factory ContactResponse({
    Status? status,
    Contact? contact,
  }) {
    final result = ContactResponse._();
    if (status != null) result.status = status;
    if (contact != null) result.contact = contact;
    return result;
  }

  ContactResponse._();

  factory ContactResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactResponse()..mergeFromBuffer(data, registry);
  factory ContactResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ContactResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ContactResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: ContactResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aOM<Contact>(2, _omitFieldNames ? '' : 'contact',
        subBuilder: Contact.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ContactResponse copyWith(void Function(ContactResponse) updates) =>
      super.copyWith((message) => updates(message as ContactResponse))
          as ContactResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ContactResponse() / ContactResponse.new instead')
  static ContactResponse create() => ContactResponse._();
  static $pb.GeneratedMessage $_createMessage() => ContactResponse._();
  @$core.override
  ContactResponse createEmptyInstance() => ContactResponse._();
  @$core.pragma('dart2js:noInline')
  static ContactResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ContactResponse>(
          ContactResponse.$_createMessage);
  static ContactResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  Contact get contact => $_getN(1);
  @$pb.TagNumber(2)
  set contact(Contact value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasContact() => $_has(1);
  @$pb.TagNumber(2)
  void clearContact() => $_clearField(2);
  @$pb.TagNumber(2)
  Contact ensureContact() => $_ensure(1);
}

class ListRequest extends $pb.GeneratedMessage {
  factory ListRequest({
    $core.String? sessionToken,
    State? state,
    $fixnum.Int64? afterPeerId,
    $core.int? limit,
  }) {
    final result = ListRequest._();
    if (sessionToken != null) result.sessionToken = sessionToken;
    if (state != null) result.state = state;
    if (afterPeerId != null) result.afterPeerId = afterPeerId;
    if (limit != null) result.limit = limit;
    return result;
  }

  ListRequest._();

  factory ListRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRequest()..mergeFromBuffer(data, registry);
  factory ListRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: ListRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionToken')
    ..aE<State>(2, _omitFieldNames ? '' : 'state', enumValues: State.values)
    ..aInt64(3, _omitFieldNames ? '' : 'afterPeerId')
    ..aI(4, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRequest copyWith(void Function(ListRequest) updates) =>
      super.copyWith((message) => updates(message as ListRequest))
          as ListRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListRequest() / ListRequest.new instead')
  static ListRequest create() => ListRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListRequest._();
  @$core.override
  ListRequest createEmptyInstance() => ListRequest._();
  @$core.pragma('dart2js:noInline')
  static ListRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListRequest>(
          ListRequest.$_createMessage);
  static ListRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionToken => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionToken($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionToken() => $_clearField(1);

  @$pb.TagNumber(2)
  State get state => $_getN(1);
  @$pb.TagNumber(2)
  set state(State value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasState() => $_has(1);
  @$pb.TagNumber(2)
  void clearState() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get afterPeerId => $_getI64(2);
  @$pb.TagNumber(3)
  set afterPeerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAfterPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearAfterPeerId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get limit => $_getIZ(3);
  @$pb.TagNumber(4)
  set limit($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearLimit() => $_clearField(4);
}

class ListResponse extends $pb.GeneratedMessage {
  factory ListResponse({
    Status? status,
    $core.Iterable<Contact>? contacts,
    $fixnum.Int64? nextPeerId,
  }) {
    final result = ListResponse._();
    if (status != null) result.status = status;
    if (contacts != null) result.contacts.addAll(contacts);
    if (nextPeerId != null) result.nextPeerId = nextPeerId;
    return result;
  }

  ListResponse._();

  factory ListResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListResponse()..mergeFromBuffer(data, registry);
  factory ListResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: ListResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Contact>(2, _omitFieldNames ? '' : 'contacts',
        subBuilder: Contact.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextPeerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListResponse copyWith(void Function(ListResponse) updates) =>
      super.copyWith((message) => updates(message as ListResponse))
          as ListResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListResponse() / ListResponse.new instead')
  static ListResponse create() => ListResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListResponse._();
  @$core.override
  ListResponse createEmptyInstance() => ListResponse._();
  @$core.pragma('dart2js:noInline')
  static ListResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListResponse>(
          ListResponse.$_createMessage);
  static ListResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Contact> get contacts => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextPeerId => $_getI64(2);
  @$pb.TagNumber(3)
  set nextPeerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextPeerId() => $_clearField(3);
}

class RelationshipRequest extends $pb.GeneratedMessage {
  factory RelationshipRequest({
    $fixnum.Int64? userId,
    $fixnum.Int64? peerId,
  }) {
    final result = RelationshipRequest._();
    if (userId != null) result.userId = userId;
    if (peerId != null) result.peerId = peerId;
    return result;
  }

  RelationshipRequest._();

  factory RelationshipRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationshipRequest()..mergeFromBuffer(data, registry);
  factory RelationshipRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationshipRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RelationshipRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: RelationshipRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aInt64(2, _omitFieldNames ? '' : 'peerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationshipRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationshipRequest copyWith(void Function(RelationshipRequest) updates) =>
      super.copyWith((message) => updates(message as RelationshipRequest))
          as RelationshipRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use RelationshipRequest() / RelationshipRequest.new instead')
  static RelationshipRequest create() => RelationshipRequest._();
  static $pb.GeneratedMessage $_createMessage() => RelationshipRequest._();
  @$core.override
  RelationshipRequest createEmptyInstance() => RelationshipRequest._();
  @$core.pragma('dart2js:noInline')
  static RelationshipRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RelationshipRequest>(
          RelationshipRequest.$_createMessage);
  static RelationshipRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get peerId => $_getI64(1);
  @$pb.TagNumber(2)
  set peerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeerId() => $_clearField(2);
}

class RelationshipResponse extends $pb.GeneratedMessage {
  factory RelationshipResponse({
    Status? status,
    $core.bool? accepted,
    $fixnum.Int64? applicationVersion,
  }) {
    final result = RelationshipResponse._();
    if (status != null) result.status = status;
    if (accepted != null) result.accepted = accepted;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    return result;
  }

  RelationshipResponse._();

  factory RelationshipResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationshipResponse()..mergeFromBuffer(data, registry);
  factory RelationshipResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationshipResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RelationshipResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: RelationshipResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aOB(2, _omitFieldNames ? '' : 'accepted')
    ..aInt64(3, _omitFieldNames ? '' : 'applicationVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationshipResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationshipResponse copyWith(void Function(RelationshipResponse) updates) =>
      super.copyWith((message) => updates(message as RelationshipResponse))
          as RelationshipResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RelationshipResponse() / RelationshipResponse.new instead')
  static RelationshipResponse create() => RelationshipResponse._();
  static $pb.GeneratedMessage $_createMessage() => RelationshipResponse._();
  @$core.override
  RelationshipResponse createEmptyInstance() => RelationshipResponse._();
  @$core.pragma('dart2js:noInline')
  static RelationshipResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RelationshipResponse>(
          RelationshipResponse.$_createMessage);
  static RelationshipResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.bool get accepted => $_getBF(1);
  @$pb.TagNumber(2)
  set accepted($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAccepted() => $_has(1);
  @$pb.TagNumber(2)
  void clearAccepted() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get applicationVersion => $_getI64(2);
  @$pb.TagNumber(3)
  set applicationVersion($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasApplicationVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearApplicationVersion() => $_clearField(3);
}

/// contact.changed is an invalidation hint; clients fetch authoritative contact state.
class NotificationHint extends $pb.GeneratedMessage {
  factory NotificationHint({
    $fixnum.Int64? peerId,
  }) {
    final result = NotificationHint._();
    if (peerId != null) result.peerId = peerId;
    return result;
  }

  NotificationHint._();

  factory NotificationHint.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NotificationHint()..mergeFromBuffer(data, registry);
  factory NotificationHint.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NotificationHint()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NotificationHint',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: NotificationHint.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NotificationHint clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NotificationHint copyWith(void Function(NotificationHint) updates) =>
      super.copyWith((message) => updates(message as NotificationHint))
          as NotificationHint;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NotificationHint() / NotificationHint.new instead')
  static NotificationHint create() => NotificationHint._();
  static $pb.GeneratedMessage $_createMessage() => NotificationHint._();
  @$core.override
  NotificationHint createEmptyInstance() => NotificationHint._();
  @$core.pragma('dart2js:noInline')
  static NotificationHint getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NotificationHint>(
          NotificationHint.$_createMessage);
  static NotificationHint? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);
}

class FriendsRequest extends $pb.GeneratedMessage {
  factory FriendsRequest({
    $fixnum.Int64? userId,
    $fixnum.Int64? afterPeerId,
  }) {
    final result = FriendsRequest._();
    if (userId != null) result.userId = userId;
    if (afterPeerId != null) result.afterPeerId = afterPeerId;
    return result;
  }

  FriendsRequest._();

  factory FriendsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FriendsRequest()..mergeFromBuffer(data, registry);
  factory FriendsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FriendsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FriendsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: FriendsRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'userId')
    ..aInt64(2, _omitFieldNames ? '' : 'afterPeerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FriendsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FriendsRequest copyWith(void Function(FriendsRequest) updates) =>
      super.copyWith((message) => updates(message as FriendsRequest))
          as FriendsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FriendsRequest() / FriendsRequest.new instead')
  static FriendsRequest create() => FriendsRequest._();
  static $pb.GeneratedMessage $_createMessage() => FriendsRequest._();
  @$core.override
  FriendsRequest createEmptyInstance() => FriendsRequest._();
  @$core.pragma('dart2js:noInline')
  static FriendsRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FriendsRequest>(
          FriendsRequest.$_createMessage);
  static FriendsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get userId => $_getI64(0);
  @$pb.TagNumber(1)
  set userId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get afterPeerId => $_getI64(1);
  @$pb.TagNumber(2)
  set afterPeerId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAfterPeerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAfterPeerId() => $_clearField(2);
}

class Friend extends $pb.GeneratedMessage {
  factory Friend({
    $fixnum.Int64? peerId,
    $fixnum.Int64? applicationVersion,
  }) {
    final result = Friend._();
    if (peerId != null) result.peerId = peerId;
    if (applicationVersion != null)
      result.applicationVersion = applicationVersion;
    return result;
  }

  Friend._();

  factory Friend.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Friend()..mergeFromBuffer(data, registry);
  factory Friend.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Friend()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Friend',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: Friend.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aInt64(2, _omitFieldNames ? '' : 'applicationVersion')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Friend clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Friend copyWith(void Function(Friend) updates) =>
      super.copyWith((message) => updates(message as Friend)) as Friend;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Friend() / Friend.new instead')
  static Friend create() => Friend._();
  static $pb.GeneratedMessage $_createMessage() => Friend._();
  @$core.override
  Friend createEmptyInstance() => Friend._();
  @$core.pragma('dart2js:noInline')
  static Friend getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Friend>(Friend.$_createMessage);
  static Friend? _defaultInstance;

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
}

class FriendsResponse extends $pb.GeneratedMessage {
  factory FriendsResponse({
    Status? status,
    $core.Iterable<Friend>? friends,
    $fixnum.Int64? nextPeerId,
  }) {
    final result = FriendsResponse._();
    if (status != null) result.status = status;
    if (friends != null) result.friends.addAll(friends);
    if (nextPeerId != null) result.nextPeerId = nextPeerId;
    return result;
  }

  FriendsResponse._();

  factory FriendsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FriendsResponse()..mergeFromBuffer(data, registry);
  factory FriendsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FriendsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FriendsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.contact'),
      createEmptyInstance: FriendsResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Friend>(2, _omitFieldNames ? '' : 'friends',
        subBuilder: Friend.$_createMessage)
    ..aInt64(3, _omitFieldNames ? '' : 'nextPeerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FriendsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FriendsResponse copyWith(void Function(FriendsResponse) updates) =>
      super.copyWith((message) => updates(message as FriendsResponse))
          as FriendsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FriendsResponse() / FriendsResponse.new instead')
  static FriendsResponse create() => FriendsResponse._();
  static $pb.GeneratedMessage $_createMessage() => FriendsResponse._();
  @$core.override
  FriendsResponse createEmptyInstance() => FriendsResponse._();
  @$core.pragma('dart2js:noInline')
  static FriendsResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FriendsResponse>(
          FriendsResponse.$_createMessage);
  static FriendsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Friend> get friends => $_getList(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get nextPeerId => $_getI64(2);
  @$pb.TagNumber(3)
  set nextPeerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextPeerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextPeerId() => $_clearField(3);
}

class contactApi {
  final $pb.RpcClient _client;

  contactApi(this._client);

  $async.Future<ContactResponse> get(
          $pb.ClientContext? ctx, PeerRequest request) =>
      _client.invoke<ContactResponse>(
          ctx, 'contact', 'Get', request, ContactResponse());
  $async.Future<ContactResponse> apply(
          $pb.ClientContext? ctx, ApplyRequest request) =>
      _client.invoke<ContactResponse>(
          ctx, 'contact', 'Apply', request, ContactResponse());
  $async.Future<ContactResponse> respond(
          $pb.ClientContext? ctx, RespondRequest request) =>
      _client.invoke<ContactResponse>(
          ctx, 'contact', 'Respond', request, ContactResponse());
  $async.Future<ContactResponse> remove(
          $pb.ClientContext? ctx, PeerRequest request) =>
      _client.invoke<ContactResponse>(
          ctx, 'contact', 'Remove', request, ContactResponse());
  $async.Future<ContactResponse> update(
          $pb.ClientContext? ctx, UpdateRequest request) =>
      _client.invoke<ContactResponse>(
          ctx, 'contact', 'Update', request, ContactResponse());
  $async.Future<ListResponse> list(
          $pb.ClientContext? ctx, ListRequest request) =>
      _client.invoke<ListResponse>(
          ctx, 'contact', 'List', request, ListResponse());
  $async.Future<FriendsResponse> listFriends(
          $pb.ClientContext? ctx, FriendsRequest request) =>
      _client.invoke<FriendsResponse>(
          ctx, 'contact', 'ListFriends', request, FriendsResponse());
  $async.Future<RelationshipResponse> checkRelationship(
          $pb.ClientContext? ctx, RelationshipRequest request) =>
      _client.invoke<RelationshipResponse>(
          ctx, 'contact', 'CheckRelationship', request, RelationshipResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
