// This is a generated file - do not edit.
//
// Generated from group/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode GROUP_ERROR_CODE_UNSPECIFIED =
      ErrorCode._(0, _omitEnumNames ? '' : 'GROUP_ERROR_CODE_UNSPECIFIED');
  static const ErrorCode GROUP_INVALID_ARGUMENT =
      ErrorCode._(10000, _omitEnumNames ? '' : 'GROUP_INVALID_ARGUMENT');
  static const ErrorCode GROUP_FORBIDDEN =
      ErrorCode._(10001, _omitEnumNames ? '' : 'GROUP_FORBIDDEN');
  static const ErrorCode GROUP_NOT_FOUND =
      ErrorCode._(10002, _omitEnumNames ? '' : 'GROUP_NOT_FOUND');
  static const ErrorCode GROUP_FULL =
      ErrorCode._(10003, _omitEnumNames ? '' : 'GROUP_FULL');
  static const ErrorCode GROUP_VERSION_CONFLICT =
      ErrorCode._(10004, _omitEnumNames ? '' : 'GROUP_VERSION_CONFLICT');
  static const ErrorCode GROUP_MENTION_TARGET_INVALID =
      ErrorCode._(10005, _omitEnumNames ? '' : 'GROUP_MENTION_TARGET_INVALID');
  static const ErrorCode GROUP_REQUEST_CONFLICT =
      ErrorCode._(10006, _omitEnumNames ? '' : 'GROUP_REQUEST_CONFLICT');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    GROUP_ERROR_CODE_UNSPECIFIED,
    GROUP_INVALID_ARGUMENT,
    GROUP_FORBIDDEN,
    GROUP_NOT_FOUND,
    GROUP_FULL,
    GROUP_VERSION_CONFLICT,
    GROUP_MENTION_TARGET_INVALID,
    GROUP_REQUEST_CONFLICT,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class Role extends $pb.ProtobufEnum {
  static const Role ROLE_UNSPECIFIED =
      Role._(0, _omitEnumNames ? '' : 'ROLE_UNSPECIFIED');
  static const Role ROLE_MEMBER =
      Role._(1, _omitEnumNames ? '' : 'ROLE_MEMBER');
  static const Role ROLE_ADMIN = Role._(2, _omitEnumNames ? '' : 'ROLE_ADMIN');
  static const Role ROLE_OWNER = Role._(3, _omitEnumNames ? '' : 'ROLE_OWNER');

  static const $core.List<Role> values = <Role>[
    ROLE_UNSPECIFIED,
    ROLE_MEMBER,
    ROLE_ADMIN,
    ROLE_OWNER,
  ];

  static final $core.List<Role?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static Role? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Role._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
