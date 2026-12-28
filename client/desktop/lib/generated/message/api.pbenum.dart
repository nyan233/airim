// This is a generated file - do not edit.
//
// Generated from message/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode MESSAGE_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'MESSAGE_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode MESSAGE_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'MESSAGE_INVALID_ARGUMENT');
  static const ErrorCode MESSAGE_NOT_FOUND =
      ErrorCode._(10001, _omitEnumNames ? '' : 'MESSAGE_NOT_FOUND');
  static const ErrorCode MESSAGE_FORBIDDEN =
      ErrorCode._(10002, _omitEnumNames ? '' : 'MESSAGE_FORBIDDEN');
  static const ErrorCode MESSAGE_IDEMPOTENCY_CONFLICT =
      ErrorCode._(10003, _omitEnumNames ? '' : 'MESSAGE_IDEMPOTENCY_CONFLICT');
  static const ErrorCode MESSAGE_REVOKE_EXPIRED =
      ErrorCode._(10004, _omitEnumNames ? '' : 'MESSAGE_REVOKE_EXPIRED');
  static const ErrorCode MESSAGE_DEVICE_REQUIRED =
      ErrorCode._(10005, _omitEnumNames ? '' : 'MESSAGE_DEVICE_REQUIRED');
  static const ErrorCode MESSAGE_STREAM_CLOSED =
      ErrorCode._(10006, _omitEnumNames ? '' : 'MESSAGE_STREAM_CLOSED');
  static const ErrorCode MESSAGE_BLOCK_CONFLICT =
      ErrorCode._(10007, _omitEnumNames ? '' : 'MESSAGE_BLOCK_CONFLICT');
  static const ErrorCode MESSAGE_PUSH_RETRY =
      ErrorCode._(10008, _omitEnumNames ? '' : 'MESSAGE_PUSH_RETRY');
  static const ErrorCode MESSAGE_E2EE_REQUIRED =
      ErrorCode._(10009, _omitEnumNames ? '' : 'MESSAGE_E2EE_REQUIRED');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    MESSAGE_ERROR_CODE_UNSPECIFIED,
    MESSAGE_INVALID_ARGUMENT,
    MESSAGE_NOT_FOUND,
    MESSAGE_FORBIDDEN,
    MESSAGE_IDEMPOTENCY_CONFLICT,
    MESSAGE_REVOKE_EXPIRED,
    MESSAGE_DEVICE_REQUIRED,
    MESSAGE_STREAM_CLOSED,
    MESSAGE_BLOCK_CONFLICT,
    MESSAGE_PUSH_RETRY,
    MESSAGE_E2EE_REQUIRED,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class Kind extends $pb.ProtobufEnum {
  static const Kind KIND_UNSPECIFIED =
      Kind._(0, _omitEnumNames ? '' : 'KIND_UNSPECIFIED');
  static const Kind KIND_TEXT = Kind._(1, _omitEnumNames ? '' : 'KIND_TEXT');
  static const Kind KIND_RICH_TEXT =
      Kind._(2, _omitEnumNames ? '' : 'KIND_RICH_TEXT');
  static const Kind KIND_IMAGE = Kind._(3, _omitEnumNames ? '' : 'KIND_IMAGE');
  static const Kind KIND_AUDIO = Kind._(4, _omitEnumNames ? '' : 'KIND_AUDIO');
  static const Kind KIND_VIDEO = Kind._(5, _omitEnumNames ? '' : 'KIND_VIDEO');
  static const Kind KIND_FILE = Kind._(6, _omitEnumNames ? '' : 'KIND_FILE');
  static const Kind KIND_LINK = Kind._(7, _omitEnumNames ? '' : 'KIND_LINK');
  static const Kind KIND_ENCRYPTED =
      Kind._(8, _omitEnumNames ? '' : 'KIND_ENCRYPTED');
  static const Kind KIND_CONTACT_CARD =
      Kind._(9, _omitEnumNames ? '' : 'KIND_CONTACT_CARD');
  static const Kind KIND_MULTI_BLOCK =
      Kind._(10, _omitEnumNames ? '' : 'KIND_MULTI_BLOCK');
  static const Kind KIND_CALL = Kind._(11, _omitEnumNames ? '' : 'KIND_CALL');

  static const $core.List<Kind> values = <Kind>[
    KIND_UNSPECIFIED,
    KIND_TEXT,
    KIND_RICH_TEXT,
    KIND_IMAGE,
    KIND_AUDIO,
    KIND_VIDEO,
    KIND_FILE,
    KIND_LINK,
    KIND_ENCRYPTED,
    KIND_CONTACT_CARD,
    KIND_MULTI_BLOCK,
    KIND_CALL,
  ];

  static final $core.List<Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 11);
  static Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Kind._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
