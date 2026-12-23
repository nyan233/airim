// This is a generated file - do not edit.
//
// Generated from timeline/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode TIMELINE_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'TIMELINE_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode TIMELINE_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'TIMELINE_INVALID_ARGUMENT');
  static const ErrorCode TIMELINE_POST_UNAVAILABLE =
      ErrorCode._(10001, _omitEnumNames ? '' : 'TIMELINE_POST_UNAVAILABLE');
  static const ErrorCode TIMELINE_FORBIDDEN =
      ErrorCode._(10002, _omitEnumNames ? '' : 'TIMELINE_FORBIDDEN');
  static const ErrorCode TIMELINE_IDEMPOTENCY_CONFLICT =
      ErrorCode._(10003, _omitEnumNames ? '' : 'TIMELINE_IDEMPOTENCY_CONFLICT');
  static const ErrorCode TIMELINE_VERSION_CONFLICT =
      ErrorCode._(10004, _omitEnumNames ? '' : 'TIMELINE_VERSION_CONFLICT');
  static const ErrorCode TIMELINE_PUSH_RETRY =
      ErrorCode._(10005, _omitEnumNames ? '' : 'TIMELINE_PUSH_RETRY');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    TIMELINE_ERROR_CODE_UNSPECIFIED,
    TIMELINE_INVALID_ARGUMENT,
    TIMELINE_POST_UNAVAILABLE,
    TIMELINE_FORBIDDEN,
    TIMELINE_IDEMPOTENCY_CONFLICT,
    TIMELINE_VERSION_CONFLICT,
    TIMELINE_PUSH_RETRY,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class VisibilityWindow extends $pb.ProtobufEnum {
  static const VisibilityWindow WINDOW_UNSPECIFIED =
      VisibilityWindow._(0, _omitEnumNames ? '' : 'WINDOW_UNSPECIFIED');
  static const VisibilityWindow WINDOW_3_DAYS =
      VisibilityWindow._(1, _omitEnumNames ? '' : 'WINDOW_3_DAYS');
  static const VisibilityWindow WINDOW_7_DAYS =
      VisibilityWindow._(2, _omitEnumNames ? '' : 'WINDOW_7_DAYS');
  static const VisibilityWindow WINDOW_1_MONTH =
      VisibilityWindow._(3, _omitEnumNames ? '' : 'WINDOW_1_MONTH');
  static const VisibilityWindow WINDOW_6_MONTHS =
      VisibilityWindow._(4, _omitEnumNames ? '' : 'WINDOW_6_MONTHS');
  static const VisibilityWindow WINDOW_ALL =
      VisibilityWindow._(5, _omitEnumNames ? '' : 'WINDOW_ALL');

  static const $core.List<VisibilityWindow> values = <VisibilityWindow>[
    WINDOW_UNSPECIFIED,
    WINDOW_3_DAYS,
    WINDOW_7_DAYS,
    WINDOW_1_MONTH,
    WINDOW_6_MONTHS,
    WINDOW_ALL,
  ];

  static final $core.List<VisibilityWindow?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static VisibilityWindow? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VisibilityWindow._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
