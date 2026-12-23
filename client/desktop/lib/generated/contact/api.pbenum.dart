// This is a generated file - do not edit.
//
// Generated from contact/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode CONTACT_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'CONTACT_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode CONTACT_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'CONTACT_INVALID_ARGUMENT');
  static const ErrorCode CONTACT_NOT_FOUND =
      ErrorCode._(10001, _omitEnumNames ? '' : 'CONTACT_NOT_FOUND');
  static const ErrorCode CONTACT_CONFLICT =
      ErrorCode._(10002, _omitEnumNames ? '' : 'CONTACT_CONFLICT');
  static const ErrorCode CONTACT_FORBIDDEN =
      ErrorCode._(10003, _omitEnumNames ? '' : 'CONTACT_FORBIDDEN');
  static const ErrorCode CONTACT_PUSH_RETRY =
      ErrorCode._(10004, _omitEnumNames ? '' : 'CONTACT_PUSH_RETRY');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    CONTACT_ERROR_CODE_UNSPECIFIED,
    CONTACT_INVALID_ARGUMENT,
    CONTACT_NOT_FOUND,
    CONTACT_CONFLICT,
    CONTACT_FORBIDDEN,
    CONTACT_PUSH_RETRY,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class State extends $pb.ProtobufEnum {
  static const State STATE_UNSPECIFIED =
      State._(0, _omitEnumNames ? '' : 'STATE_UNSPECIFIED');
  static const State STATE_PENDING =
      State._(1, _omitEnumNames ? '' : 'STATE_PENDING');
  static const State STATE_ACCEPTED =
      State._(2, _omitEnumNames ? '' : 'STATE_ACCEPTED');
  static const State STATE_DECLINED =
      State._(3, _omitEnumNames ? '' : 'STATE_DECLINED');
  static const State STATE_REMOVED =
      State._(4, _omitEnumNames ? '' : 'STATE_REMOVED');

  static const $core.List<State> values = <State>[
    STATE_UNSPECIFIED,
    STATE_PENDING,
    STATE_ACCEPTED,
    STATE_DECLINED,
    STATE_REMOVED,
  ];

  static final $core.List<State?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static State? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const State._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
