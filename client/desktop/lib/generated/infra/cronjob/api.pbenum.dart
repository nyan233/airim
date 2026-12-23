// This is a generated file - do not edit.
//
// Generated from infra/cronjob/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode CRONJOB_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'CRONJOB_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode CRONJOB_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'CRONJOB_INVALID_ARGUMENT');
  static const ErrorCode CRONJOB_NOT_FOUND =
      ErrorCode._(10001, _omitEnumNames ? '' : 'CRONJOB_NOT_FOUND');
  static const ErrorCode CRONJOB_VERSION_CONFLICT =
      ErrorCode._(10002, _omitEnumNames ? '' : 'CRONJOB_VERSION_CONFLICT');
  static const ErrorCode CRONJOB_BUSY =
      ErrorCode._(10003, _omitEnumNames ? '' : 'CRONJOB_BUSY');
  static const ErrorCode CRONJOB_OPERATION_CONFLICT =
      ErrorCode._(10004, _omitEnumNames ? '' : 'CRONJOB_OPERATION_CONFLICT');
  static const ErrorCode CRONJOB_FORBIDDEN =
      ErrorCode._(10005, _omitEnumNames ? '' : 'CRONJOB_FORBIDDEN');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    CRONJOB_ERROR_CODE_UNSPECIFIED,
    CRONJOB_INVALID_ARGUMENT,
    CRONJOB_NOT_FOUND,
    CRONJOB_VERSION_CONFLICT,
    CRONJOB_BUSY,
    CRONJOB_OPERATION_CONFLICT,
    CRONJOB_FORBIDDEN,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
