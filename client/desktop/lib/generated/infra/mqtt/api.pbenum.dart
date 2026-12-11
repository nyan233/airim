// This is a generated file - do not edit.
//
// Generated from infra/mqtt/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class ErrorCode extends $pb.ProtobufEnum {
  static const ErrorCode MQTT_SUCCESS =
      ErrorCode._(0, _omitEnumNames ? '' : 'MQTT_SUCCESS');
  static const ErrorCode MQTT_SYSTEM_ERROR =
      ErrorCode._(-1, _omitEnumNames ? '' : 'MQTT_SYSTEM_ERROR');
  static const ErrorCode MQTT_INVALID_ARGUMENT =
      ErrorCode._(10001, _omitEnumNames ? '' : 'MQTT_INVALID_ARGUMENT');
  static const ErrorCode MQTT_NOT_FOUND =
      ErrorCode._(10002, _omitEnumNames ? '' : 'MQTT_NOT_FOUND');
  static const ErrorCode MQTT_FORBIDDEN =
      ErrorCode._(10003, _omitEnumNames ? '' : 'MQTT_FORBIDDEN');
  static const ErrorCode MQTT_DEVICE_INACTIVE =
      ErrorCode._(10004, _omitEnumNames ? '' : 'MQTT_DEVICE_INACTIVE');
  static const ErrorCode MQTT_AUTH_FAILED =
      ErrorCode._(10005, _omitEnumNames ? '' : 'MQTT_AUTH_FAILED');
  static const ErrorCode MQTT_REPLAY =
      ErrorCode._(10006, _omitEnumNames ? '' : 'MQTT_REPLAY');
  static const ErrorCode MQTT_OFFLINE =
      ErrorCode._(10007, _omitEnumNames ? '' : 'MQTT_OFFLINE');
  static const ErrorCode MQTT_BUSY =
      ErrorCode._(10008, _omitEnumNames ? '' : 'MQTT_BUSY');
  static const ErrorCode MQTT_VERSION_CONFLICT =
      ErrorCode._(10009, _omitEnumNames ? '' : 'MQTT_VERSION_CONFLICT');

  static const $core.List<ErrorCode> values = <ErrorCode>[
    MQTT_SUCCESS,
    MQTT_SYSTEM_ERROR,
    MQTT_INVALID_ARGUMENT,
    MQTT_NOT_FOUND,
    MQTT_FORBIDDEN,
    MQTT_DEVICE_INACTIVE,
    MQTT_AUTH_FAILED,
    MQTT_REPLAY,
    MQTT_OFFLINE,
    MQTT_BUSY,
    MQTT_VERSION_CONFLICT,
  ];

  static final $core.Map<$core.int, ErrorCode> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static ErrorCode? valueOf($core.int value) => _byValue[value];

  const ErrorCode._(super.value, super.name);
}

class DeviceStatus extends $pb.ProtobufEnum {
  static const DeviceStatus DEVICE_UNSPECIFIED =
      DeviceStatus._(0, _omitEnumNames ? '' : 'DEVICE_UNSPECIFIED');
  static const DeviceStatus DEVICE_ACTIVE =
      DeviceStatus._(1, _omitEnumNames ? '' : 'DEVICE_ACTIVE');
  static const DeviceStatus DEVICE_REVOKED =
      DeviceStatus._(2, _omitEnumNames ? '' : 'DEVICE_REVOKED');
  static const DeviceStatus DEVICE_UNREGISTERED =
      DeviceStatus._(3, _omitEnumNames ? '' : 'DEVICE_UNREGISTERED');

  static const $core.List<DeviceStatus> values = <DeviceStatus>[
    DEVICE_UNSPECIFIED,
    DEVICE_ACTIVE,
    DEVICE_REVOKED,
    DEVICE_UNREGISTERED,
  ];

  static final $core.List<DeviceStatus?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static DeviceStatus? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeviceStatus._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
