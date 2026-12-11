// This is a generated file - do not edit.
//
// Generated from infra/mqtt/events.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use presenceTypeDescriptor instead')
const PresenceType$json = {
  '1': 'PresenceType',
  '2': [
    {'1': 'PRESENCE_UNSPECIFIED', '2': 0},
    {'1': 'DEVICE_ONLINE', '2': 1},
    {'1': 'DEVICE_OFFLINE', '2': 2},
  ],
};

/// Descriptor for `PresenceType`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List presenceTypeDescriptor = $convert.base64Decode(
    'CgxQcmVzZW5jZVR5cGUSGAoUUFJFU0VOQ0VfVU5TUEVDSUZJRUQQABIRCg1ERVZJQ0VfT05MSU'
    '5FEAESEgoOREVWSUNFX09GRkxJTkUQAg==');

@$core.Deprecated('Use presenceReasonDescriptor instead')
const PresenceReason$json = {
  '1': 'PresenceReason',
  '2': [
    {'1': 'REASON_UNSPECIFIED', '2': 0},
    {'1': 'CONNECTED', '2': 1},
    {'1': 'DISCONNECTED', '2': 2},
    {'1': 'KEEPALIVE_TIMEOUT', '2': 3},
    {'1': 'REPLACED', '2': 4},
    {'1': 'UNREGISTERED', '2': 5},
    {'1': 'REVOKED', '2': 6},
    {'1': 'NODE_RESTART', '2': 7},
    {'1': 'SERVER_SHUTDOWN', '2': 8},
    {'1': 'ADMIN_DISCONNECT', '2': 9},
  ],
};

/// Descriptor for `PresenceReason`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List presenceReasonDescriptor = $convert.base64Decode(
    'Cg5QcmVzZW5jZVJlYXNvbhIWChJSRUFTT05fVU5TUEVDSUZJRUQQABINCglDT05ORUNURUQQAR'
    'IQCgxESVNDT05ORUNURUQQAhIVChFLRUVQQUxJVkVfVElNRU9VVBADEgwKCFJFUExBQ0VEEAQS'
    'EAoMVU5SRUdJU1RFUkVEEAUSCwoHUkVWT0tFRBAGEhAKDE5PREVfUkVTVEFSVBAHEhMKD1NFUl'
    'ZFUl9TSFVURE9XThAIEhQKEEFETUlOX0RJU0NPTk5FQ1QQCQ==');

@$core.Deprecated('Use devicePresenceEventDescriptor instead')
const DevicePresenceEvent$json = {
  '1': 'DevicePresenceEvent',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '10': 'eventId'},
    {
      '1': 'event_type',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.infra.mqtt.PresenceType',
      '10': 'eventType'
    },
    {'1': 'user_id', '3': 3, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_id', '3': 4, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'connection_id', '3': 5, '4': 1, '5': 9, '10': 'connectionId'},
    {'1': 'node_id', '3': 6, '4': 1, '5': 9, '10': 'nodeId'},
    {'1': 'presence_version', '3': 7, '4': 1, '5': 3, '10': 'presenceVersion'},
    {'1': 'shard_id', '3': 8, '4': 1, '5': 13, '10': 'shardId'},
    {'1': 'shard_seq', '3': 9, '4': 1, '5': 3, '10': 'shardSeq'},
    {'1': 'occurred_at_ms', '3': 10, '4': 1, '5': 3, '10': 'occurredAtMs'},
    {
      '1': 'reason',
      '3': 11,
      '4': 1,
      '5': 14,
      '6': '.airim.infra.mqtt.PresenceReason',
      '10': 'reason'
    },
  ],
};

/// Descriptor for `DevicePresenceEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List devicePresenceEventDescriptor = $convert.base64Decode(
    'ChNEZXZpY2VQcmVzZW5jZUV2ZW50EhkKCGV2ZW50X2lkGAEgASgJUgdldmVudElkEj0KCmV2ZW'
    '50X3R5cGUYAiABKA4yHi5haXJpbS5pbmZyYS5tcXR0LlByZXNlbmNlVHlwZVIJZXZlbnRUeXBl'
    'EhcKB3VzZXJfaWQYAyABKANSBnVzZXJJZBIbCglkZXZpY2VfaWQYBCABKAlSCGRldmljZUlkEi'
    'MKDWNvbm5lY3Rpb25faWQYBSABKAlSDGNvbm5lY3Rpb25JZBIXCgdub2RlX2lkGAYgASgJUgZu'
    'b2RlSWQSKQoQcHJlc2VuY2VfdmVyc2lvbhgHIAEoA1IPcHJlc2VuY2VWZXJzaW9uEhkKCHNoYX'
    'JkX2lkGAggASgNUgdzaGFyZElkEhsKCXNoYXJkX3NlcRgJIAEoA1IIc2hhcmRTZXESJAoOb2Nj'
    'dXJyZWRfYXRfbXMYCiABKANSDG9jY3VycmVkQXRNcxI4CgZyZWFzb24YCyABKA4yIC5haXJpbS'
    '5pbmZyYS5tcXR0LlByZXNlbmNlUmVhc29uUgZyZWFzb24=');
