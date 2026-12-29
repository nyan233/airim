// This is a generated file - do not edit.
//
// Generated from client/runtime.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class EventKind extends $pb.ProtobufEnum {
  static const EventKind EVENT_UNSPECIFIED =
      EventKind._(0, _omitEnumNames ? '' : 'EVENT_UNSPECIFIED');
  static const EventKind STATE = EventKind._(1, _omitEnumNames ? '' : 'STATE');
  static const EventKind CONNECTED =
      EventKind._(2, _omitEnumNames ? '' : 'CONNECTED');
  static const EventKind DISCONNECTED =
      EventKind._(3, _omitEnumNames ? '' : 'DISCONNECTED');
  static const EventKind MESSAGE_NEW =
      EventKind._(4, _omitEnumNames ? '' : 'MESSAGE_NEW');
  static const EventKind MESSAGE_REVOKED =
      EventKind._(5, _omitEnumNames ? '' : 'MESSAGE_REVOKED');
  static const EventKind MESSAGE_READ =
      EventKind._(6, _omitEnumNames ? '' : 'MESSAGE_READ');
  static const EventKind ERROR = EventKind._(7, _omitEnumNames ? '' : 'ERROR');
  static const EventKind MESSAGE_PEER_READ =
      EventKind._(8, _omitEnumNames ? '' : 'MESSAGE_PEER_READ');
  static const EventKind NOTIFICATION =
      EventKind._(9, _omitEnumNames ? '' : 'NOTIFICATION');
  static const EventKind TIMELINE_CHANGED =
      EventKind._(10, _omitEnumNames ? '' : 'TIMELINE_CHANGED');
  static const EventKind MESSAGE_BLOCK_WRITTEN =
      EventKind._(11, _omitEnumNames ? '' : 'MESSAGE_BLOCK_WRITTEN');
  static const EventKind SEND_FAILED =
      EventKind._(12, _omitEnumNames ? '' : 'SEND_FAILED');

  /// One candidate per conversation, only after durable MQTT processing.
  static const EventKind REALTIME_NOTICE =
      EventKind._(13, _omitEnumNames ? '' : 'REALTIME_NOTICE');

  static const $core.List<EventKind> values = <EventKind>[
    EVENT_UNSPECIFIED,
    STATE,
    CONNECTED,
    DISCONNECTED,
    MESSAGE_NEW,
    MESSAGE_REVOKED,
    MESSAGE_READ,
    ERROR,
    MESSAGE_PEER_READ,
    NOTIFICATION,
    TIMELINE_CHANGED,
    MESSAGE_BLOCK_WRITTEN,
    SEND_FAILED,
    REALTIME_NOTICE,
  ];

  static final $core.List<EventKind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 13);
  static EventKind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const EventKind._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
