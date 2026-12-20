// This is a generated file - do not edit.
//
// Generated from user/model.proto.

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

@$core.Deprecated('Use modelUserDescriptor instead')
const ModelUser$json = {
  '1': 'ModelUser',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 3, '8': {}, '10': 'id'},
    {'1': 'account', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'account'},
    {
      '1': 'password_hash',
      '3': 3,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'passwordHash'
    },
    {'1': 'name', '3': 4, '4': 1, '5': 9, '8': {}, '10': 'name'},
    {
      '1': 'avatar_file_id',
      '3': 40,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'avatarFileId'
    },
    {'1': 'avatar_url', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'avatarUrl'},
    {'1': 'gender', '3': 6, '4': 1, '5': 9, '8': {}, '10': 'gender'},
    {'1': 'signature', '3': 7, '4': 1, '5': 9, '8': {}, '10': 'signature'},
    {'1': 'mood', '3': 8, '4': 1, '5': 9, '8': {}, '10': 'mood'},
    {'1': 'created_at', '3': 9, '4': 1, '5': 3, '8': {}, '10': 'createdAt'},
    {'1': 'updated_at', '3': 10, '4': 1, '5': 3, '8': {}, '10': 'updatedAt'},
  ],
  '7': {},
};

/// Descriptor for `ModelUser`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelUserDescriptor = $convert.base64Decode(
    'CglNb2RlbFVzZXISGAoCaWQYASABKANCCNrzGAQYASABUgJpZBInCgdhY2NvdW50GAIgASgJQg'
    '3a8xgJCgdhY2NvdW50UgdhY2NvdW50EjgKDXBhc3N3b3JkX2hhc2gYAyABKAlCE9rzGA8KDXBh'
    'c3N3b3JkX2hhc2hSDHBhc3N3b3JkSGFzaBIeCgRuYW1lGAQgASgJQgra8xgGCgRuYW1lUgRuYW'
    '1lEjoKDmF2YXRhcl9maWxlX2lkGCggASgJQhTa8xgQCg5hdmF0YXJfZmlsZV9pZFIMYXZhdGFy'
    'RmlsZUlkEi8KCmF2YXRhcl91cmwYBSABKAlCENrzGAwKCmF2YXRhcl91cmxSCWF2YXRhclVybB'
    'IkCgZnZW5kZXIYBiABKAlCDNrzGAgKBmdlbmRlclIGZ2VuZGVyEi0KCXNpZ25hdHVyZRgHIAEo'
    'CUIP2vMYCwoJc2lnbmF0dXJlUglzaWduYXR1cmUSHgoEbW9vZBgIIAEoCUIK2vMYBgoEbW9vZF'
    'IEbW9vZBIvCgpjcmVhdGVkX2F0GAkgASgDQhDa8xgMCgpjcmVhdGVkX2F0UgljcmVhdGVkQXQS'
    'LwoKdXBkYXRlZF9hdBgKIAEoA0IQ2vMYDAoKdXBkYXRlZF9hdFIJdXBkYXRlZEF0Oj/S8xg7Cg'
    'V1c2VycxIWCgp1c2Vyc19uYW1lEgRuYW1lEgJpZBIaCg11c2Vyc19hY2NvdW50EgdhY2NvdW50'
    'GAE=');

@$core.Deprecated('Use modelSessionDescriptor instead')
const ModelSession$json = {
  '1': 'ModelSession',
  '2': [
    {'1': 'token_hash', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'tokenHash'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'created_at', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'createdAt'},
    {'1': 'expires_at', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'expiresAt'},
  ],
  '7': {},
};

/// Descriptor for `ModelSession`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelSessionDescriptor = $convert.base64Decode(
    'CgxNb2RlbFNlc3Npb24SJQoKdG9rZW5faGFzaBgBIAEoCUIG2vMYAhgBUgl0b2tlbkhhc2gSJg'
    'oHdXNlcl9pZBgCIAEoA0IN2vMYCQoHdXNlcl9pZFIGdXNlcklkEi8KCmNyZWF0ZWRfYXQYAyAB'
    'KANCENrzGAwKCmNyZWF0ZWRfYXRSCWNyZWF0ZWRBdBIvCgpleHBpcmVzX2F0GAQgASgDQhDa8x'
    'gMCgpleHBpcmVzX2F0UglleHBpcmVzQXQ6V9LzGFMKDXVzZXJfc2Vzc2lvbnMSHQoSdXNlcl9z'
    'ZXNzaW9uc191c2VyEgd1c2VyX2lkEiMKFXVzZXJfc2Vzc2lvbnNfZXhwaXJlcxIKZXhwaXJlc1'
    '9hdA==');

@$core.Deprecated('Use modelInvitationCodeDescriptor instead')
const ModelInvitationCode$json = {
  '1': 'ModelInvitationCode',
  '2': [
    {'1': 'code', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'code'},
    {'1': 'created_at', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'createdAt'},
    {
      '1': 'created_by_admin_id',
      '3': 3,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'createdByAdminId'
    },
    {'1': 'disabled', '3': 4, '4': 1, '5': 8, '8': {}, '10': 'disabled'},
    {
      '1': 'used_by_user_id',
      '3': 5,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'usedByUserId'
    },
    {'1': 'used_at', '3': 6, '4': 1, '5': 3, '8': {}, '10': 'usedAt'},
    {'1': 'disabled_at', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'disabledAt'},
  ],
  '7': {},
};

/// Descriptor for `ModelInvitationCode`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelInvitationCodeDescriptor = $convert.base64Decode(
    'ChNNb2RlbEludml0YXRpb25Db2RlEhoKBGNvZGUYASABKAlCBtrzGAIYAVIEY29kZRIvCgpjcm'
    'VhdGVkX2F0GAIgASgDQhDa8xgMCgpjcmVhdGVkX2F0UgljcmVhdGVkQXQSSAoTY3JlYXRlZF9i'
    'eV9hZG1pbl9pZBgDIAEoA0IZ2vMYFQoTY3JlYXRlZF9ieV9hZG1pbl9pZFIQY3JlYXRlZEJ5QW'
    'RtaW5JZBIqCghkaXNhYmxlZBgEIAEoCEIO2vMYCgoIZGlzYWJsZWRSCGRpc2FibGVkEjwKD3Vz'
    'ZWRfYnlfdXNlcl9pZBgFIAEoA0IV2vMYEQoPdXNlZF9ieV91c2VyX2lkUgx1c2VkQnlVc2VySW'
    'QSJgoHdXNlZF9hdBgGIAEoA0IN2vMYCQoHdXNlZF9hdFIGdXNlZEF0EjIKC2Rpc2FibGVkX2F0'
    'GAcgASgDQhHa8xgNCgtkaXNhYmxlZF9hdFIKZGlzYWJsZWRBdDob0vMYFwoVdXNlcl9pbnZpdG'
    'F0aW9uX2NvZGVz');

@$core.Deprecated('Use modelContactCodeDescriptor instead')
const ModelContactCode$json = {
  '1': 'ModelContactCode',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'generated_at', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'generatedAt'},
    {'1': 'expires_at', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'expiresAt'},
    {'1': 'nonce', '3': 4, '4': 1, '5': 12, '8': {}, '10': 'nonce'},
    {'1': 'proof_hash', '3': 5, '4': 1, '5': 12, '8': {}, '10': 'proofHash'},
  ],
  '7': {},
};

/// Descriptor for `ModelContactCode`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelContactCodeDescriptor = $convert.base64Decode(
    'ChBNb2RlbENvbnRhY3RDb2RlEigKB3VzZXJfaWQYASABKANCD9rzGAsKB3VzZXJfaWQYAVIGdX'
    'NlcklkEjUKDGdlbmVyYXRlZF9hdBgCIAEoA0IS2vMYDgoMZ2VuZXJhdGVkX2F0UgtnZW5lcmF0'
    'ZWRBdBIvCgpleHBpcmVzX2F0GAMgASgDQhDa8xgMCgpleHBpcmVzX2F0UglleHBpcmVzQXQSIQ'
    'oFbm9uY2UYBCABKAxCC9rzGAcKBW5vbmNlUgVub25jZRIvCgpwcm9vZl9oYXNoGAUgASgMQhDa'
    '8xgMCgpwcm9vZl9oYXNoUglwcm9vZkhhc2g6GNLzGBQKEnVzZXJfY29udGFjdF9jb2Rlcw==');

@$core.Deprecated('Use modelDiscoveryKeyDescriptor instead')
const ModelDiscoveryKey$json = {
  '1': 'ModelDiscoveryKey',
  '2': [
    {'1': 'purpose', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'purpose'},
    {'1': 'secret', '3': 2, '4': 1, '5': 12, '8': {}, '10': 'secret'},
  ],
  '7': {},
};

/// Descriptor for `ModelDiscoveryKey`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelDiscoveryKeyDescriptor = $convert.base64Decode(
    'ChFNb2RlbERpc2NvdmVyeUtleRIpCgdwdXJwb3NlGAEgASgJQg/a8xgLCgdwdXJwb3NlGAFSB3'
    'B1cnBvc2USJAoGc2VjcmV0GAIgASgMQgza8xgICgZzZWNyZXRSBnNlY3JldDoZ0vMYFQoTdXNl'
    'cl9kaXNjb3Zlcnlfa2V5cw==');
