// This is a generated file - do not edit.
//
// Generated from group/model.proto.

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

@$core.Deprecated('Use modelGroupDescriptor instead')
const ModelGroup$json = {
  '1': 'ModelGroup',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'name'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '8': {}, '10': 'description'},
    {'1': 'owner_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'ownerId'},
    {'1': 'member_count', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'memberCount'},
    {'1': 'muted', '3': 6, '4': 1, '5': 8, '8': {}, '10': 'muted'},
    {'1': 'request_id', '3': 7, '4': 1, '5': 9, '8': {}, '10': 'requestId'},
    {'1': 'fingerprint', '3': 8, '4': 1, '5': 9, '8': {}, '10': 'fingerprint'},
  ],
  '7': {},
};

/// Descriptor for `ModelGroup`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelGroupDescriptor = $convert.base64Decode(
    'CgpNb2RlbEdyb3VwEhoKAmlkGAEgASgJQgra8xgGCgJpZBgBUgJpZBIeCgRuYW1lGAIgASgJQg'
    'ra8xgGCgRuYW1lUgRuYW1lEjMKC2Rlc2NyaXB0aW9uGAMgASgJQhHa8xgNCgtkZXNjcmlwdGlv'
    'blILZGVzY3JpcHRpb24SKQoIb3duZXJfaWQYBCABKANCDtrzGAoKCG93bmVyX2lkUgdvd25lck'
    'lkEjUKDG1lbWJlcl9jb3VudBgFIAEoA0IS2vMYDgoMbWVtYmVyX2NvdW50UgttZW1iZXJDb3Vu'
    'dBIhCgVtdXRlZBgGIAEoCEIL2vMYBwoFbXV0ZWRSBW11dGVkEi8KCnJlcXVlc3RfaWQYByABKA'
    'lCENrzGAwKCnJlcXVlc3RfaWRSCXJlcXVlc3RJZBIzCgtmaW5nZXJwcmludBgIIAEoCUIR2vMY'
    'DQoLZmluZ2VycHJpbnRSC2ZpbmdlcnByaW50OjrS8xg2Cgtncm91cHNfaW5mbxInCg1ncm91cH'
    'NfY3JlYXRlEghvd25lcl9pZBIKcmVxdWVzdF9pZBgB');

@$core.Deprecated('Use modelMemberDescriptor instead')
const ModelMember$json = {
  '1': 'ModelMember',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'groupId'},
    {'1': 'user_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'role', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'role'},
    {'1': 'muted', '3': 5, '4': 1, '5': 8, '8': {}, '10': 'muted'},
  ],
  '7': {},
};

/// Descriptor for `ModelMember`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelMemberDescriptor = $convert.base64Decode(
    'CgtNb2RlbE1lbWJlchIkCgNrZXkYASABKAlCEtrzGA4KCnJlY29yZF9rZXkYAVIDa2V5EikKCG'
    'dyb3VwX2lkGAIgASgJQg7a8xgKCghncm91cF9pZFIHZ3JvdXBJZBImCgd1c2VyX2lkGAMgASgD'
    'Qg3a8xgJCgd1c2VyX2lkUgZ1c2VySWQSHgoEcm9sZRgEIAEoA0IK2vMYBgoEcm9sZVIEcm9sZR'
    'IhCgVtdXRlZBgFIAEoCEIL2vMYBwoFbXV0ZWRSBW11dGVkOlnS8xhVCg1ncm91cF9tZW1iZXJz'
    'EiMKDGdyb3VwX3Jvc3RlchIIZ3JvdXBfaWQSB3VzZXJfaWQYARIfCgpncm91cF91c2VyEgd1c2'
    'VyX2lkEghncm91cF9pZA==');
