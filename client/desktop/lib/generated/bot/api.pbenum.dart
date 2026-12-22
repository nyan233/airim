// This is a generated file - do not edit.
//
// Generated from bot/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode BOT_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'BOT_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode BOT_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'BOT_INVALID_ARGUMENT');
  static const ErrorCode BOT_UNAUTHENTICATED =
      ErrorCode._(10001, _omitEnumNames ? '' : 'BOT_UNAUTHENTICATED');
  static const ErrorCode BOT_FORBIDDEN =
      ErrorCode._(10002, _omitEnumNames ? '' : 'BOT_FORBIDDEN');
  static const ErrorCode BOT_NOT_FOUND =
      ErrorCode._(10003, _omitEnumNames ? '' : 'BOT_NOT_FOUND');
  static const ErrorCode BOT_CONFLICT =
      ErrorCode._(10004, _omitEnumNames ? '' : 'BOT_CONFLICT');
  static const ErrorCode BOT_INVITATION_UNAVAILABLE =
      ErrorCode._(10005, _omitEnumNames ? '' : 'BOT_INVITATION_UNAVAILABLE');
  static const ErrorCode BOT_UNAVAILABLE =
      ErrorCode._(10006, _omitEnumNames ? '' : 'BOT_UNAVAILABLE');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    BOT_ERROR_CODE_UNSPECIFIED,
    BOT_INVALID_ARGUMENT,
    BOT_UNAUTHENTICATED,
    BOT_FORBIDDEN,
    BOT_NOT_FOUND,
    BOT_CONFLICT,
    BOT_INVITATION_UNAVAILABLE,
    BOT_UNAVAILABLE,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class ReceiveMode extends $pb.ProtobufEnum {
  static const ReceiveMode DEFAULT =
      ReceiveMode._(0, _omitEnumNames ? '' : 'DEFAULT');
  static const ReceiveMode NONE =
      ReceiveMode._(1, _omitEnumNames ? '' : 'NONE');
  static const ReceiveMode MENTION =
      ReceiveMode._(2, _omitEnumNames ? '' : 'MENTION');
  static const ReceiveMode ALL = ReceiveMode._(3, _omitEnumNames ? '' : 'ALL');

  static const $core.List<ReceiveMode> values = <ReceiveMode>[
    DEFAULT,
    NONE,
    MENTION,
    ALL,
  ];

  static final $core.List<ReceiveMode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static ReceiveMode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ReceiveMode._(super.value, super.name);
}

class PublishMessageRequest_Kind extends $pb.ProtobufEnum {
  static const PublishMessageRequest_Kind UNSPECIFIED =
      PublishMessageRequest_Kind._(0, _omitEnumNames ? '' : 'UNSPECIFIED');
  static const PublishMessageRequest_Kind NEW =
      PublishMessageRequest_Kind._(1, _omitEnumNames ? '' : 'NEW');
  static const PublishMessageRequest_Kind REVOKED =
      PublishMessageRequest_Kind._(2, _omitEnumNames ? '' : 'REVOKED');
  static const PublishMessageRequest_Kind STREAM_CANCELLED =
      PublishMessageRequest_Kind._(3, _omitEnumNames ? '' : 'STREAM_CANCELLED');

  static const $core.List<PublishMessageRequest_Kind> values =
      <PublishMessageRequest_Kind>[
    UNSPECIFIED,
    NEW,
    REVOKED,
    STREAM_CANCELLED,
  ];

  static final $core.List<PublishMessageRequest_Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static PublishMessageRequest_Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PublishMessageRequest_Kind._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
