// This is a generated file - do not edit.
//
// Generated from user/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode USER_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'USER_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode USER_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'USER_INVALID_ARGUMENT');
  static const ErrorCode USER_UNAUTHENTICATED =
      ErrorCode._(10001, _omitEnumNames ? '' : 'USER_UNAUTHENTICATED');
  static const ErrorCode USER_NOT_FOUND =
      ErrorCode._(10002, _omitEnumNames ? '' : 'USER_NOT_FOUND');
  static const ErrorCode USER_CONFLICT =
      ErrorCode._(10003, _omitEnumNames ? '' : 'USER_CONFLICT');
  static const ErrorCode USER_FORBIDDEN =
      ErrorCode._(10004, _omitEnumNames ? '' : 'USER_FORBIDDEN');
  static const ErrorCode USER_ACCOUNT_DISABLED =
      ErrorCode._(10005, _omitEnumNames ? '' : 'USER_ACCOUNT_DISABLED');
  static const ErrorCode USER_INVITATION_CODE_INVALID =
      ErrorCode._(10006, _omitEnumNames ? '' : 'USER_INVITATION_CODE_INVALID');
  static const ErrorCode USER_INVITATION_CODE_USED =
      ErrorCode._(10007, _omitEnumNames ? '' : 'USER_INVITATION_CODE_USED');
  static const ErrorCode USER_INVITATION_CODE_DISABLED =
      ErrorCode._(10008, _omitEnumNames ? '' : 'USER_INVITATION_CODE_DISABLED');
  static const ErrorCode USER_PRESENCE_BUSY =
      ErrorCode._(10009, _omitEnumNames ? '' : 'USER_PRESENCE_BUSY');
  static const ErrorCode USER_PUSH_RETRY =
      ErrorCode._(10010, _omitEnumNames ? '' : 'USER_PUSH_RETRY');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    USER_ERROR_CODE_UNSPECIFIED,
    USER_INVALID_ARGUMENT,
    USER_UNAUTHENTICATED,
    USER_NOT_FOUND,
    USER_CONFLICT,
    USER_FORBIDDEN,
    USER_ACCOUNT_DISABLED,
    USER_INVITATION_CODE_INVALID,
    USER_INVITATION_CODE_USED,
    USER_INVITATION_CODE_DISABLED,
    USER_PRESENCE_BUSY,
    USER_PUSH_RETRY,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
