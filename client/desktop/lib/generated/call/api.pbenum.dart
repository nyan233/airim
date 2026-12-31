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

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode CALL_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'CALL_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode CALL_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'CALL_INVALID_ARGUMENT');
  static const ErrorCode CALL_FORBIDDEN =
      ErrorCode._(10001, _omitEnumNames ? '' : 'CALL_FORBIDDEN');
  static const ErrorCode CALL_BUSY =
      ErrorCode._(10002, _omitEnumNames ? '' : 'CALL_BUSY');
  static const ErrorCode CALL_NOT_FOUND =
      ErrorCode._(10003, _omitEnumNames ? '' : 'CALL_NOT_FOUND');
  static const ErrorCode CALL_CONFLICT =
      ErrorCode._(10004, _omitEnumNames ? '' : 'CALL_CONFLICT');
  static const ErrorCode CALL_SIGNAL_ORDER =
      ErrorCode._(10005, _omitEnumNames ? '' : 'CALL_SIGNAL_ORDER');
  static const ErrorCode CALL_ROOM_FULL =
      ErrorCode._(10006, _omitEnumNames ? '' : 'CALL_ROOM_FULL');
  static const ErrorCode CALL_VOICE_DISABLED =
      ErrorCode._(10007, _omitEnumNames ? '' : 'CALL_VOICE_DISABLED');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    CALL_ERROR_CODE_UNSPECIFIED,
    CALL_INVALID_ARGUMENT,
    CALL_FORBIDDEN,
    CALL_BUSY,
    CALL_NOT_FOUND,
    CALL_CONFLICT,
    CALL_SIGNAL_ORDER,
    CALL_ROOM_FULL,
    CALL_VOICE_DISABLED,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class Phase extends $pb.ProtobufEnum {
  static const Phase PHASE_UNSPECIFIED =
      Phase._(0, _omitEnumNames ? '' : 'PHASE_UNSPECIFIED');
  static const Phase RINGING = Phase._(1, _omitEnumNames ? '' : 'RINGING');
  static const Phase CONNECTING =
      Phase._(2, _omitEnumNames ? '' : 'CONNECTING');
  static const Phase CONNECTED = Phase._(3, _omitEnumNames ? '' : 'CONNECTED');
  static const Phase ENDED = Phase._(4, _omitEnumNames ? '' : 'ENDED');

  static const $core.List<Phase> values = <Phase>[
    PHASE_UNSPECIFIED,
    RINGING,
    CONNECTING,
    CONNECTED,
    ENDED,
  ];

  static final $core.List<Phase?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static Phase? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Phase._(super.value, super.name);
}

class Reason extends $pb.ProtobufEnum {
  static const Reason REASON_UNSPECIFIED =
      Reason._(0, _omitEnumNames ? '' : 'REASON_UNSPECIFIED');
  static const Reason CANCELLED =
      Reason._(1, _omitEnumNames ? '' : 'CANCELLED');
  static const Reason DECLINED = Reason._(2, _omitEnumNames ? '' : 'DECLINED');
  static const Reason MISSED = Reason._(3, _omitEnumNames ? '' : 'MISSED');
  static const Reason FAILED = Reason._(4, _omitEnumNames ? '' : 'FAILED');
  static const Reason COMPLETED =
      Reason._(5, _omitEnumNames ? '' : 'COMPLETED');
  static const Reason BUSY = Reason._(6, _omitEnumNames ? '' : 'BUSY');

  static const $core.List<Reason> values = <Reason>[
    REASON_UNSPECIFIED,
    CANCELLED,
    DECLINED,
    MISSED,
    FAILED,
    COMPLETED,
    BUSY,
  ];

  static final $core.List<Reason?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static Reason? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Reason._(super.value, super.name);
}

class SignalKind extends $pb.ProtobufEnum {
  static const SignalKind SIGNAL_UNSPECIFIED =
      SignalKind._(0, _omitEnumNames ? '' : 'SIGNAL_UNSPECIFIED');
  static const SignalKind OFFER =
      SignalKind._(1, _omitEnumNames ? '' : 'OFFER');
  static const SignalKind ANSWER =
      SignalKind._(2, _omitEnumNames ? '' : 'ANSWER');
  static const SignalKind ICE = SignalKind._(3, _omitEnumNames ? '' : 'ICE');

  static const $core.List<SignalKind> values = <SignalKind>[
    SIGNAL_UNSPECIFIED,
    OFFER,
    ANSWER,
    ICE,
  ];

  static final $core.List<SignalKind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static SignalKind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SignalKind._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
