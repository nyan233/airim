// This is a generated file - do not edit.
//
// Generated from options/method.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ServiceKind extends $pb.ProtobufEnum {
  static const ServiceKind SERVICE_KIND_UNSPECIFIED =
      ServiceKind._(0, _omitEnumNames ? '' : 'SERVICE_KIND_UNSPECIFIED');
  static const ServiceKind SERVICE_KIND_INFRA =
      ServiceKind._(1, _omitEnumNames ? '' : 'SERVICE_KIND_INFRA');
  static const ServiceKind SERVICE_KIND_BIZ =
      ServiceKind._(2, _omitEnumNames ? '' : 'SERVICE_KIND_BIZ');

  static const $core.List<ServiceKind> values = <ServiceKind>[
    SERVICE_KIND_UNSPECIFIED,
    SERVICE_KIND_INFRA,
    SERVICE_KIND_BIZ,
  ];

  static final $core.List<ServiceKind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static ServiceKind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ServiceKind._(super.value, super.name);
}

class MethodVisibility extends $pb.ProtobufEnum {
  static const MethodVisibility METHOD_VISIBILITY_UNSPECIFIED =
      MethodVisibility._(
          0, _omitEnumNames ? '' : 'METHOD_VISIBILITY_UNSPECIFIED');
  static const MethodVisibility METHOD_VISIBILITY_INTERNAL =
      MethodVisibility._(1, _omitEnumNames ? '' : 'METHOD_VISIBILITY_INTERNAL');
  static const MethodVisibility METHOD_VISIBILITY_EXTERNAL =
      MethodVisibility._(2, _omitEnumNames ? '' : 'METHOD_VISIBILITY_EXTERNAL');

  static const $core.List<MethodVisibility> values = <MethodVisibility>[
    METHOD_VISIBILITY_UNSPECIFIED,
    METHOD_VISIBILITY_INTERNAL,
    METHOD_VISIBILITY_EXTERNAL,
  ];

  static final $core.List<MethodVisibility?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static MethodVisibility? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MethodVisibility._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
