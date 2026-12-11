// This is a generated file - do not edit.
//
// Generated from infra/mqtt/events.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class PresenceType extends $pb.ProtobufEnum {
  static const PresenceType PRESENCE_UNSPECIFIED =
      PresenceType._(0, _omitEnumNames ? '' : 'PRESENCE_UNSPECIFIED');
  static const PresenceType DEVICE_ONLINE =
      PresenceType._(1, _omitEnumNames ? '' : 'DEVICE_ONLINE');
  static const PresenceType DEVICE_OFFLINE =
      PresenceType._(2, _omitEnumNames ? '' : 'DEVICE_OFFLINE');

  static const $core.List<PresenceType> values = <PresenceType>[
    PRESENCE_UNSPECIFIED,
    DEVICE_ONLINE,
    DEVICE_OFFLINE,
  ];

  static final $core.List<PresenceType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static PresenceType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PresenceType._(super.value, super.name);
}

class PresenceReason extends $pb.ProtobufEnum {
  static const PresenceReason REASON_UNSPECIFIED =
      PresenceReason._(0, _omitEnumNames ? '' : 'REASON_UNSPECIFIED');
  static const PresenceReason CONNECTED =
      PresenceReason._(1, _omitEnumNames ? '' : 'CONNECTED');
  static const PresenceReason DISCONNECTED =
      PresenceReason._(2, _omitEnumNames ? '' : 'DISCONNECTED');
  static const PresenceReason KEEPALIVE_TIMEOUT =
      PresenceReason._(3, _omitEnumNames ? '' : 'KEEPALIVE_TIMEOUT');
  static const PresenceReason REPLACED =
      PresenceReason._(4, _omitEnumNames ? '' : 'REPLACED');
  static const PresenceReason UNREGISTERED =
      PresenceReason._(5, _omitEnumNames ? '' : 'UNREGISTERED');
  static const PresenceReason REVOKED =
      PresenceReason._(6, _omitEnumNames ? '' : 'REVOKED');
  static const PresenceReason NODE_RESTART =
      PresenceReason._(7, _omitEnumNames ? '' : 'NODE_RESTART');
  static const PresenceReason SERVER_SHUTDOWN =
      PresenceReason._(8, _omitEnumNames ? '' : 'SERVER_SHUTDOWN');
  static const PresenceReason ADMIN_DISCONNECT =
      PresenceReason._(9, _omitEnumNames ? '' : 'ADMIN_DISCONNECT');

  static const $core.List<PresenceReason> values = <PresenceReason>[
    REASON_UNSPECIFIED,
    CONNECTED,
    DISCONNECTED,
    KEEPALIVE_TIMEOUT,
    REPLACED,
    UNREGISTERED,
    REVOKED,
    NODE_RESTART,
    SERVER_SHUTDOWN,
    ADMIN_DISCONNECT,
  ];

  static final $core.List<PresenceReason?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static PresenceReason? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PresenceReason._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
