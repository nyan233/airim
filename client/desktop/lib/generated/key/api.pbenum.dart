// This is a generated file - do not edit.
//
// Generated from key/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode KEY_SUCCESS =
      ErrorCode._(0, _omitEnumNames ? '' : 'KEY_SUCCESS');
  static const ErrorCode KEY_SYSTEM =
      ErrorCode._(-1, _omitEnumNames ? '' : 'KEY_SYSTEM');
  static const ErrorCode KEY_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'KEY_INVALID_ARGUMENT');
  static const ErrorCode KEY_FORBIDDEN =
      ErrorCode._(10001, _omitEnumNames ? '' : 'KEY_FORBIDDEN');
  static const ErrorCode KEY_NOT_FOUND =
      ErrorCode._(10002, _omitEnumNames ? '' : 'KEY_NOT_FOUND');
  static const ErrorCode KEY_VERSION_CONFLICT =
      ErrorCode._(10003, _omitEnumNames ? '' : 'KEY_VERSION_CONFLICT');
  static const ErrorCode KEY_RECIPIENT_OFFLINE =
      ErrorCode._(10004, _omitEnumNames ? '' : 'KEY_RECIPIENT_OFFLINE');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    KEY_SUCCESS,
    KEY_SYSTEM,
    KEY_INVALID_ARGUMENT,
    KEY_FORBIDDEN,
    KEY_NOT_FOUND,
    KEY_VERSION_CONFLICT,
    KEY_RECIPIENT_OFFLINE,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
