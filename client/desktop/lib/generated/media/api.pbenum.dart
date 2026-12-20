// This is a generated file - do not edit.
//
// Generated from media/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode MEDIA_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'MEDIA_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode MEDIA_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'MEDIA_INVALID_ARGUMENT');
  static const ErrorCode MEDIA_FORBIDDEN =
      ErrorCode._(10001, _omitEnumNames ? '' : 'MEDIA_FORBIDDEN');
  static const ErrorCode MEDIA_NOT_FOUND =
      ErrorCode._(10002, _omitEnumNames ? '' : 'MEDIA_NOT_FOUND');
  static const ErrorCode MEDIA_CONFLICT =
      ErrorCode._(10003, _omitEnumNames ? '' : 'MEDIA_CONFLICT');
  static const ErrorCode MEDIA_UNAVAILABLE =
      ErrorCode._(10004, _omitEnumNames ? '' : 'MEDIA_UNAVAILABLE');
  static const ErrorCode MEDIA_EXPIRED =
      ErrorCode._(10005, _omitEnumNames ? '' : 'MEDIA_EXPIRED');
  static const ErrorCode MEDIA_REJECTED =
      ErrorCode._(10006, _omitEnumNames ? '' : 'MEDIA_REJECTED');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    MEDIA_ERROR_CODE_UNSPECIFIED,
    MEDIA_INVALID_ARGUMENT,
    MEDIA_FORBIDDEN,
    MEDIA_NOT_FOUND,
    MEDIA_CONFLICT,
    MEDIA_UNAVAILABLE,
    MEDIA_EXPIRED,
    MEDIA_REJECTED,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class Mode extends $pb.ProtobufEnum {
  static const Mode MODE_UNSPECIFIED =
      Mode._(0, _omitEnumNames ? '' : 'MODE_UNSPECIFIED');
  static const Mode MODE_SERVER_ENCRYPTED =
      Mode._(1, _omitEnumNames ? '' : 'MODE_SERVER_ENCRYPTED');
  static const Mode MODE_CLIENT_ENCRYPTED =
      Mode._(2, _omitEnumNames ? '' : 'MODE_CLIENT_ENCRYPTED');

  static const $core.List<Mode> values = <Mode>[
    MODE_UNSPECIFIED,
    MODE_SERVER_ENCRYPTED,
    MODE_CLIENT_ENCRYPTED,
  ];

  static final $core.List<Mode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static Mode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Mode._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
