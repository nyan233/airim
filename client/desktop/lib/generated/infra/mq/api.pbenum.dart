// This is a generated file - do not edit.
//
// Generated from infra/mq/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode MQ_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'MQ_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode MQ_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'MQ_INVALID_ARGUMENT');
  static const ErrorCode MQ_NOT_FOUND =
      ErrorCode._(10001, _omitEnumNames ? '' : 'MQ_NOT_FOUND');
  static const ErrorCode MQ_VERSION_CONFLICT =
      ErrorCode._(10002, _omitEnumNames ? '' : 'MQ_VERSION_CONFLICT');
  static const ErrorCode MQ_BUSY =
      ErrorCode._(10003, _omitEnumNames ? '' : 'MQ_BUSY');
  static const ErrorCode MQ_PAUSED =
      ErrorCode._(10004, _omitEnumNames ? '' : 'MQ_PAUSED');
  static const ErrorCode MQ_CAPACITY_EXCEEDED =
      ErrorCode._(10005, _omitEnumNames ? '' : 'MQ_CAPACITY_EXCEEDED');
  static const ErrorCode MQ_ORDER_CONFLICT =
      ErrorCode._(10006, _omitEnumNames ? '' : 'MQ_ORDER_CONFLICT');
  static const ErrorCode MQ_HISTORY_LOST =
      ErrorCode._(10007, _omitEnumNames ? '' : 'MQ_HISTORY_LOST');
  static const ErrorCode MQ_PERMISSION_DENIED =
      ErrorCode._(10008, _omitEnumNames ? '' : 'MQ_PERMISSION_DENIED');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    MQ_ERROR_CODE_UNSPECIFIED,
    MQ_INVALID_ARGUMENT,
    MQ_NOT_FOUND,
    MQ_VERSION_CONFLICT,
    MQ_BUSY,
    MQ_PAUSED,
    MQ_CAPACITY_EXCEEDED,
    MQ_ORDER_CONFLICT,
    MQ_HISTORY_LOST,
    MQ_PERMISSION_DENIED,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
