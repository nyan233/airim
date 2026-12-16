// This is a generated file - do not edit.
//
// Generated from infra/mqtt/model.proto.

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

@$core.Deprecated('Use modelDeviceDescriptor instead')
const ModelDevice$json = {
  '1': 'ModelDevice',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'deviceId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_key', '3': 3, '4': 1, '5': 12, '10': 'deviceKey'},
    {'1': 'status', '3': 4, '4': 1, '5': 5, '10': 'status'},
    {'1': 'key_version', '3': 5, '4': 1, '5': 3, '10': 'keyVersion'},
    {'1': 'registration_id', '3': 6, '4': 1, '5': 9, '10': 'registrationId'},
    {'1': 'connection_id', '3': 7, '4': 1, '5': 9, '10': 'connectionId'},
    {'1': 'node_id', '3': 8, '4': 1, '5': 9, '10': 'nodeId'},
    {'1': 'online', '3': 9, '4': 1, '5': 8, '10': 'online'},
    {'1': 'presence_version', '3': 10, '4': 1, '5': 3, '10': 'presenceVersion'},
    {'1': 'created_at_ms', '3': 11, '4': 1, '5': 3, '10': 'createdAtMs'},
    {'1': 'updated_at_ms', '3': 12, '4': 1, '5': 3, '10': 'updatedAtMs'},
    {'1': 'last_seen_at_ms', '3': 13, '4': 1, '5': 3, '10': 'lastSeenAtMs'},
  ],
  '7': {},
};

/// Descriptor for `ModelDevice`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelDeviceDescriptor = $convert.base64Decode(
    'CgtNb2RlbERldmljZRIjCglkZXZpY2VfaWQYASABKAlCBtrzGAIYAVIIZGV2aWNlSWQSFwoHdX'
    'Nlcl9pZBgCIAEoA1IGdXNlcklkEh0KCmRldmljZV9rZXkYAyABKAxSCWRldmljZUtleRIWCgZz'
    'dGF0dXMYBCABKAVSBnN0YXR1cxIfCgtrZXlfdmVyc2lvbhgFIAEoA1IKa2V5VmVyc2lvbhInCg'
    '9yZWdpc3RyYXRpb25faWQYBiABKAlSDnJlZ2lzdHJhdGlvbklkEiMKDWNvbm5lY3Rpb25faWQY'
    'ByABKAlSDGNvbm5lY3Rpb25JZBIXCgdub2RlX2lkGAggASgJUgZub2RlSWQSFgoGb25saW5lGA'
    'kgASgIUgZvbmxpbmUSKQoQcHJlc2VuY2VfdmVyc2lvbhgKIAEoA1IPcHJlc2VuY2VWZXJzaW9u'
    'EiIKDWNyZWF0ZWRfYXRfbXMYCyABKANSC2NyZWF0ZWRBdE1zEiIKDXVwZGF0ZWRfYXRfbXMYDC'
    'ABKANSC3VwZGF0ZWRBdE1zEiUKD2xhc3Rfc2Vlbl9hdF9tcxgNIAEoA1IMbGFzdFNlZW5BdE1z'
    'OrYB0vMYsQEKDG1xdHRfZGV2aWNlcxI2ChhtcXR0X2RldmljZV9yZWdpc3RyYXRpb24SB3VzZX'
    'JfaWQSD3JlZ2lzdHJhdGlvbl9pZBgBEhsKEG1xdHRfZGV2aWNlX3VzZXISB3VzZXJfaWQSHAoS'
    'bXF0dF9kZXZpY2Vfb25saW5lEgZvbmxpbmUSLgoQbXF0dF9kZXZpY2Vfbm9kZRIHbm9kZV9pZB'
    'IGb25saW5lEglkZXZpY2VfaWQ=');

@$core.Deprecated('Use modelNonceDescriptor instead')
const ModelNonce$json = {
  '1': 'ModelNonce',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'expires_at', '3': 2, '4': 1, '5': 3, '10': 'expiresAt'},
  ],
  '7': {},
};

/// Descriptor for `ModelNonce`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelNonceDescriptor = $convert.base64Decode(
    'CgpNb2RlbE5vbmNlEhYKAmlkGAEgASgJQgba8xgCGAFSAmlkEh0KCmV4cGlyZXNfYXQYAiABKA'
    'NSCWV4cGlyZXNBdDoy0vMYLgoLbXF0dF9ub25jZXMSHwoRbXF0dF9ub25jZV9leHBpcnkSCmV4'
    'cGlyZXNfYXQ=');

@$core.Deprecated('Use modelRuntimeDescriptor instead')
const ModelRuntime$json = {
  '1': 'ModelRuntime',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'epoch', '3': 2, '4': 1, '5': 3, '10': 'epoch'},
    {'1': 'partitions', '3': 3, '4': 1, '5': 3, '10': 'partitions'},
  ],
  '7': {},
};

/// Descriptor for `ModelRuntime`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelRuntimeDescriptor = $convert.base64Decode(
    'CgxNb2RlbFJ1bnRpbWUSFgoCaWQYASABKAlCBtrzGAIYAVICaWQSFAoFZXBvY2gYAiABKANSBW'
    'Vwb2NoEh4KCnBhcnRpdGlvbnMYAyABKANSCnBhcnRpdGlvbnM6EtLzGA4KDG1xdHRfcnVudGlt'
    'ZQ==');

@$core.Deprecated('Use modelLeaseDescriptor instead')
const ModelLease$json = {
  '1': 'ModelLease',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'owner', '3': 2, '4': 1, '5': 9, '10': 'owner'},
    {'1': 'expires_at_ms', '3': 3, '4': 1, '5': 3, '10': 'expiresAtMs'},
  ],
  '7': {},
};

/// Descriptor for `ModelLease`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelLeaseDescriptor = $convert.base64Decode(
    'CgpNb2RlbExlYXNlEhYKAmlkGAEgASgJQgba8xgCGAFSAmlkEhQKBW93bmVyGAIgASgJUgVvd2'
    '5lchIiCg1leHBpcmVzX2F0X21zGAMgASgDUgtleHBpcmVzQXRNczoR0vMYDQoLbXF0dF9sZWFz'
    'ZXM=');

@$core.Deprecated('Use modelShardDescriptor instead')
const ModelShard$json = {
  '1': 'ModelShard',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 3, '8': {}, '10': 'id'},
    {'1': 'sequence', '3': 2, '4': 1, '5': 3, '10': 'sequence'},
  ],
  '7': {},
};

/// Descriptor for `ModelShard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelShardDescriptor = $convert.base64Decode(
    'CgpNb2RlbFNoYXJkEhYKAmlkGAEgASgDQgba8xgCGAFSAmlkEhoKCHNlcXVlbmNlGAIgASgDUg'
    'hzZXF1ZW5jZToa0vMYFgoUbXF0dF9wcmVzZW5jZV9zaGFyZHM=');

@$core.Deprecated('Use modelOutboxDescriptor instead')
const ModelOutbox$json = {
  '1': 'ModelOutbox',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'eventId'},
    {'1': 'shard_id', '3': 2, '4': 1, '5': 3, '10': 'shardId'},
    {'1': 'shard_seq', '3': 3, '4': 1, '5': 3, '10': 'shardSeq'},
    {'1': 'message', '3': 4, '4': 1, '5': 12, '10': 'message'},
    {'1': 'published', '3': 5, '4': 1, '5': 8, '10': 'published'},
  ],
  '7': {},
};

/// Descriptor for `ModelOutbox`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelOutboxDescriptor = $convert.base64Decode(
    'CgtNb2RlbE91dGJveBIhCghldmVudF9pZBgBIAEoCUIG2vMYAhgBUgdldmVudElkEhkKCHNoYX'
    'JkX2lkGAIgASgDUgdzaGFyZElkEhsKCXNoYXJkX3NlcRgDIAEoA1IIc2hhcmRTZXESGAoHbWVz'
    'c2FnZRgEIAEoDFIHbWVzc2FnZRIcCglwdWJsaXNoZWQYBSABKAhSCXB1Ymxpc2hlZDqAAdLzGH'
    'wKFG1xdHRfcHJlc2VuY2Vfb3V0Ym94Ei0KFG1xdHRfb3V0Ym94X3NlcXVlbmNlEghzaGFyZF9p'
    'ZBIJc2hhcmRfc2VxGAESNQoTbXF0dF9vdXRib3hfcGVuZGluZxIIc2hhcmRfaWQSCXB1Ymxpc2'
    'hlZBIJc2hhcmRfc2Vx');
