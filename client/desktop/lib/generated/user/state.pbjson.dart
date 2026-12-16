// This is a generated file - do not edit.
//
// Generated from user/state.proto.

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

@$core.Deprecated('Use modelSessionDeviceDescriptor instead')
const ModelSessionDevice$json = {
  '1': 'ModelSessionDevice',
  '2': [
    {'1': 'token_hash', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'tokenHash'},
    {'1': 'device_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'deviceId'},
    {'1': 'expires_at', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'expiresAt'},
  ],
  '7': {},
};

/// Descriptor for `ModelSessionDevice`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelSessionDeviceDescriptor = $convert.base64Decode(
    'ChJNb2RlbFNlc3Npb25EZXZpY2USMQoKdG9rZW5faGFzaBgBIAEoCUIS2vMYDgoKdG9rZW5faG'
    'FzaBgBUgl0b2tlbkhhc2gSLAoJZGV2aWNlX2lkGAIgASgJQg/a8xgLCglkZXZpY2VfaWRSCGRl'
    'dmljZUlkEi8KCmV4cGlyZXNfYXQYAyABKANCENrzGAwKCmV4cGlyZXNfYXRSCWV4cGlyZXNBdD'
    'p70vMYdwoUdXNlcl9zZXNzaW9uX2RldmljZXMSKQobdXNlcl9zZXNzaW9uX2RldmljZXNfZXhw'
    'aXJ5EgpleHBpcmVzX2F0EjQKG3VzZXJfc2Vzc2lvbl9kZXZpY2VzX2FjdGl2ZRIJZGV2aWNlX2'
    'lkEgpleHBpcmVzX2F0');

@$core.Deprecated('Use modelDeviceRouteDescriptor instead')
const ModelDeviceRoute$json = {
  '1': 'ModelDeviceRoute',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'deviceId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'node_id', '3': 3, '4': 1, '5': 9, '10': 'nodeId'},
    {'1': 'connection_id', '3': 4, '4': 1, '5': 9, '10': 'connectionId'},
    {'1': 'presence_version', '3': 5, '4': 1, '5': 3, '10': 'presenceVersion'},
    {'1': 'online', '3': 6, '4': 1, '5': 8, '10': 'online'},
  ],
  '7': {},
};

/// Descriptor for `ModelDeviceRoute`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelDeviceRouteDescriptor = $convert.base64Decode(
    'ChBNb2RlbERldmljZVJvdXRlEiMKCWRldmljZV9pZBgBIAEoCUIG2vMYAhgBUghkZXZpY2VJZB'
    'IXCgd1c2VyX2lkGAIgASgDUgZ1c2VySWQSFwoHbm9kZV9pZBgDIAEoCVIGbm9kZUlkEiMKDWNv'
    'bm5lY3Rpb25faWQYBCABKAlSDGNvbm5lY3Rpb25JZBIpChBwcmVzZW5jZV92ZXJzaW9uGAUgAS'
    'gDUg9wcmVzZW5jZVZlcnNpb24SFgoGb25saW5lGAYgASgIUgZvbmxpbmU6StLzGEYKEnVzZXJf'
    'ZGV2aWNlX3JvdXRlcxIwChp1c2VyX2RldmljZV9yb3V0ZXNfYWNjb3VudBIHdXNlcl9pZBIJZG'
    'V2aWNlX2lk');

@$core.Deprecated('Use modelPresenceCursorDescriptor instead')
const ModelPresenceCursor$json = {
  '1': 'ModelPresenceCursor',
  '2': [
    {'1': 'shard_id', '3': 1, '4': 1, '5': 3, '8': {}, '10': 'shardId'},
    {'1': 'shard_seq', '3': 2, '4': 1, '5': 3, '10': 'shardSeq'},
    {'1': 'event_id', '3': 3, '4': 1, '5': 9, '10': 'eventId'},
  ],
  '7': {},
};

/// Descriptor for `ModelPresenceCursor`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPresenceCursorDescriptor = $convert.base64Decode(
    'ChNNb2RlbFByZXNlbmNlQ3Vyc29yEiEKCHNoYXJkX2lkGAEgASgDQgba8xgCGAFSB3NoYXJkSW'
    'QSGwoJc2hhcmRfc2VxGAIgASgDUghzaGFyZFNlcRIZCghldmVudF9pZBgDIAEoCVIHZXZlbnRJ'
    'ZDob0vMYFwoVdXNlcl9wcmVzZW5jZV9jdXJzb3Jz');

@$core.Deprecated('Use modelPreferenceDescriptor instead')
const ModelPreference$json = {
  '1': 'ModelPreference',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'peer_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'peerId'},
    {'1': 'pinned', '3': 4, '4': 1, '5': 8, '8': {}, '10': 'pinned'},
    {'1': 'muted', '3': 5, '4': 1, '5': 8, '8': {}, '10': 'muted'},
    {'1': 'hidden', '3': 6, '4': 1, '5': 8, '8': {}, '10': 'hidden'},
    {'1': 'blocked', '3': 7, '4': 1, '5': 8, '8': {}, '10': 'blocked'},
    {
      '1': 'block_version',
      '3': 9,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'blockVersion'
    },
    {
      '1': 'share_read_receipts',
      '3': 8,
      '4': 1,
      '5': 8,
      '8': {},
      '10': 'shareReadReceipts'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelPreference`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPreferenceDescriptor = $convert.base64Decode(
    'Cg9Nb2RlbFByZWZlcmVuY2USJAoDa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2V5GAFSA2tleR'
    'ImCgd1c2VyX2lkGAIgASgDQg3a8xgJCgd1c2VyX2lkUgZ1c2VySWQSJgoHcGVlcl9pZBgDIAEo'
    'A0IN2vMYCQoHcGVlcl9pZFIGcGVlcklkEiQKBnBpbm5lZBgEIAEoCEIM2vMYCAoGcGlubmVkUg'
    'ZwaW5uZWQSIQoFbXV0ZWQYBSABKAhCC9rzGAcKBW11dGVkUgVtdXRlZBIkCgZoaWRkZW4YBiAB'
    'KAhCDNrzGAgKBmhpZGRlblIGaGlkZGVuEicKB2Jsb2NrZWQYByABKAhCDdrzGAkKB2Jsb2NrZW'
    'RSB2Jsb2NrZWQSOAoNYmxvY2tfdmVyc2lvbhgJIAEoA0IT2vMYDwoNYmxvY2tfdmVyc2lvblIM'
    'YmxvY2tWZXJzaW9uEkkKE3NoYXJlX3JlYWRfcmVjZWlwdHMYCCABKAhCGdrzGBUKE3NoYXJlX3'
    'JlYWRfcmVjZWlwdHNSEXNoYXJlUmVhZFJlY2VpcHRzOiPS8xgfCh11c2VyX2NvbnZlcnNhdGlv'
    'bl9wcmVmZXJlbmNlcw==');

@$core.Deprecated('Use modelPolicyOutboxDescriptor instead')
const ModelPolicyOutbox$json = {
  '1': 'ModelPolicyOutbox',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'eventId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'due_at_ms', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'dueAtMs'},
  ],
  '7': {},
};

/// Descriptor for `ModelPolicyOutbox`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPolicyOutboxDescriptor = $convert.base64Decode(
    'ChFNb2RlbFBvbGljeU91dGJveBIrCghldmVudF9pZBgBIAEoCUIQ2vMYDAoIZXZlbnRfaWQYAV'
    'IHZXZlbnRJZBImCgd1c2VyX2lkGAIgASgDQg3a8xgJCgd1c2VyX2lkUgZ1c2VySWQSKwoJZHVl'
    'X2F0X21zGAMgASgDQg/a8xgLCglkdWVfYXRfbXNSB2R1ZUF0TXM6GNLzGBQKEnVzZXJfcG9saW'
    'N5X291dGJveA==');
