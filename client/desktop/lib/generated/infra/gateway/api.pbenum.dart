// This is a generated file - do not edit.
//
// Generated from infra/gateway/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode GATEWAY_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'GATEWAY_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode GATEWAY_INVALID_ARGUMENT =
      ErrorCode._(10001, _omitEnumNames ? '' : 'GATEWAY_INVALID_ARGUMENT');
  static const ErrorCode GATEWAY_NOT_FOUND =
      ErrorCode._(10002, _omitEnumNames ? '' : 'GATEWAY_NOT_FOUND');
  static const ErrorCode GATEWAY_CONFLICT =
      ErrorCode._(10003, _omitEnumNames ? '' : 'GATEWAY_CONFLICT');
  static const ErrorCode GATEWAY_RATE_LIMITED =
      ErrorCode._(10004, _omitEnumNames ? '' : 'GATEWAY_RATE_LIMITED');
  static const ErrorCode GATEWAY_LIMITER_UNAVAILABLE =
      ErrorCode._(10005, _omitEnumNames ? '' : 'GATEWAY_LIMITER_UNAVAILABLE');
  static const ErrorCode GATEWAY_PERMISSION_DENIED =
      ErrorCode._(10006, _omitEnumNames ? '' : 'GATEWAY_PERMISSION_DENIED');
  static const ErrorCode GATEWAY_UNAUTHENTICATED =
      ErrorCode._(10007, _omitEnumNames ? '' : 'GATEWAY_UNAUTHENTICATED');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    GATEWAY_ERROR_CODE_UNSPECIFIED,
    GATEWAY_INVALID_ARGUMENT,
    GATEWAY_NOT_FOUND,
    GATEWAY_CONFLICT,
    GATEWAY_RATE_LIMITED,
    GATEWAY_LIMITER_UNAVAILABLE,
    GATEWAY_PERMISSION_DENIED,
    GATEWAY_UNAUTHENTICATED,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
