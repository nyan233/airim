// This is a generated file - do not edit.
//
// Generated from group/api.proto.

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

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'GROUP_SUCCESS', '2': 0},
    {'1': 'GROUP_SYSTEM', '2': -1},
    {'1': 'GROUP_INVALID_ARGUMENT', '2': 10000},
    {'1': 'GROUP_FORBIDDEN', '2': 10001},
    {'1': 'GROUP_NOT_FOUND', '2': 10002},
    {'1': 'GROUP_FULL', '2': 10003},
  ],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSEQoNR1JPVVBfU1VDQ0VTUxAAEhkKDEdST1VQX1NZU1RFTRD///////////'
    '8BEhsKFkdST1VQX0lOVkFMSURfQVJHVU1FTlQQkE4SFAoPR1JPVVBfRk9SQklEREVOEJFOEhQK'
    'D0dST1VQX05PVF9GT1VORBCSThIPCgpHUk9VUF9GVUxMEJNO');

@$core.Deprecated('Use roleDescriptor instead')
const Role$json = {
  '1': 'Role',
  '2': [
    {'1': 'ROLE_UNSPECIFIED', '2': 0},
    {'1': 'ROLE_MEMBER', '2': 1},
    {'1': 'ROLE_ADMIN', '2': 2},
    {'1': 'ROLE_OWNER', '2': 3},
  ],
};

/// Descriptor for `Role`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List roleDescriptor = $convert.base64Decode(
    'CgRSb2xlEhQKEFJPTEVfVU5TUEVDSUZJRUQQABIPCgtST0xFX01FTUJFUhABEg4KClJPTEVfQU'
    'RNSU4QAhIOCgpST0xFX09XTkVSEAM=');

@$core.Deprecated('Use statusDescriptor instead')
const Status$json = {
  '1': 'Status',
  '2': [
    {'1': 'source', '3': 1, '4': 1, '5': 9, '10': 'source'},
    {
      '1': 'code',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.group.ErrorCode',
      '10': 'code'
    },
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `Status`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statusDescriptor = $convert.base64Decode(
    'CgZTdGF0dXMSFgoGc291cmNlGAEgASgJUgZzb3VyY2USKgoEY29kZRgCIAEoDjIWLmFpcmltLm'
    'dyb3VwLkVycm9yQ29kZVIEY29kZRIYCgdtZXNzYWdlGAMgASgJUgdtZXNzYWdl');

@$core.Deprecated('Use groupDescriptor instead')
const Group$json = {
  '1': 'Group',
  '2': [
    {'1': 'group_id', '3': 1, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'owner_id', '3': 4, '4': 1, '5': 3, '10': 'ownerId'},
    {'1': 'member_count', '3': 5, '4': 1, '5': 3, '10': 'memberCount'},
    {'1': 'muted', '3': 6, '4': 1, '5': 8, '10': 'muted'},
  ],
};

/// Descriptor for `Group`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List groupDescriptor = $convert.base64Decode(
    'CgVHcm91cBIZCghncm91cF9pZBgBIAEoCVIHZ3JvdXBJZBISCgRuYW1lGAIgASgJUgRuYW1lEi'
    'AKC2Rlc2NyaXB0aW9uGAMgASgJUgtkZXNjcmlwdGlvbhIZCghvd25lcl9pZBgEIAEoA1IHb3du'
    'ZXJJZBIhCgxtZW1iZXJfY291bnQYBSABKANSC21lbWJlckNvdW50EhQKBW11dGVkGAYgASgIUg'
    'VtdXRlZA==');

@$core.Deprecated('Use memberDescriptor instead')
const Member$json = {
  '1': 'Member',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {
      '1': 'role',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.group.Role',
      '10': 'role'
    },
    {'1': 'muted', '3': 3, '4': 1, '5': 8, '10': 'muted'},
  ],
};

/// Descriptor for `Member`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List memberDescriptor = $convert.base64Decode(
    'CgZNZW1iZXISFwoHdXNlcl9pZBgBIAEoA1IGdXNlcklkEiUKBHJvbGUYAiABKA4yES5haXJpbS'
    '5ncm91cC5Sb2xlUgRyb2xlEhQKBW11dGVkGAMgASgIUgVtdXRlZA==');

@$core.Deprecated('Use createRequestDescriptor instead')
const CreateRequest$json = {
  '1': 'CreateRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'request_id', '3': 4, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `CreateRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createRequestDescriptor = $convert.base64Decode(
    'Cg1DcmVhdGVSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhISCg'
    'RuYW1lGAIgASgJUgRuYW1lEiAKC2Rlc2NyaXB0aW9uGAMgASgJUgtkZXNjcmlwdGlvbhIdCgpy'
    'ZXF1ZXN0X2lkGAQgASgJUglyZXF1ZXN0SWQ=');

@$core.Deprecated('Use groupRequestDescriptor instead')
const GroupRequest$json = {
  '1': 'GroupRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `GroupRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List groupRequestDescriptor = $convert.base64Decode(
    'CgxHcm91cFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2VuEhkKCG'
    'dyb3VwX2lkGAIgASgJUgdncm91cElk');

@$core.Deprecated('Use updateRequestDescriptor instead')
const UpdateRequest$json = {
  '1': 'UpdateRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'description',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'description',
      '17': true
    },
    {'1': 'muted', '3': 5, '4': 1, '5': 8, '9': 2, '10': 'muted', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_description'},
    {'1': '_muted'},
  ],
};

/// Descriptor for `UpdateRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateRequestDescriptor = $convert.base64Decode(
    'Cg1VcGRhdGVSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIZCg'
    'hncm91cF9pZBgCIAEoCVIHZ3JvdXBJZBIXCgRuYW1lGAMgASgJSABSBG5hbWWIAQESJQoLZGVz'
    'Y3JpcHRpb24YBCABKAlIAVILZGVzY3JpcHRpb26IAQESGQoFbXV0ZWQYBSABKAhIAlIFbXV0ZW'
    'SIAQFCBwoFX25hbWVCDgoMX2Rlc2NyaXB0aW9uQggKBl9tdXRlZA==');

@$core.Deprecated('Use groupResponseDescriptor instead')
const GroupResponse$json = {
  '1': 'GroupResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Status',
      '10': 'status'
    },
    {
      '1': 'group',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Group',
      '10': 'group'
    },
  ],
};

/// Descriptor for `GroupResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List groupResponseDescriptor = $convert.base64Decode(
    'Cg1Hcm91cFJlc3BvbnNlEisKBnN0YXR1cxgBIAEoCzITLmFpcmltLmdyb3VwLlN0YXR1c1IGc3'
    'RhdHVzEigKBWdyb3VwGAIgASgLMhIuYWlyaW0uZ3JvdXAuR3JvdXBSBWdyb3Vw');

@$core.Deprecated('Use memberRequestDescriptor instead')
const MemberRequest$json = {
  '1': 'MemberRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'user_id', '3': 3, '4': 1, '5': 3, '10': 'userId'},
  ],
};

/// Descriptor for `MemberRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List memberRequestDescriptor = $convert.base64Decode(
    'Cg1NZW1iZXJSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIZCg'
    'hncm91cF9pZBgCIAEoCVIHZ3JvdXBJZBIXCgd1c2VyX2lkGAMgASgDUgZ1c2VySWQ=');

@$core.Deprecated('Use setMemberRequestDescriptor instead')
const SetMemberRequest$json = {
  '1': 'SetMemberRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'user_id', '3': 3, '4': 1, '5': 3, '10': 'userId'},
    {
      '1': 'role',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.airim.group.Role',
      '9': 0,
      '10': 'role',
      '17': true
    },
    {'1': 'muted', '3': 5, '4': 1, '5': 8, '9': 1, '10': 'muted', '17': true},
  ],
  '8': [
    {'1': '_role'},
    {'1': '_muted'},
  ],
};

/// Descriptor for `SetMemberRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setMemberRequestDescriptor = $convert.base64Decode(
    'ChBTZXRNZW1iZXJSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbh'
    'IZCghncm91cF9pZBgCIAEoCVIHZ3JvdXBJZBIXCgd1c2VyX2lkGAMgASgDUgZ1c2VySWQSKgoE'
    'cm9sZRgEIAEoDjIRLmFpcmltLmdyb3VwLlJvbGVIAFIEcm9sZYgBARIZCgVtdXRlZBgFIAEoCE'
    'gBUgVtdXRlZIgBAUIHCgVfcm9sZUIICgZfbXV0ZWQ=');

@$core.Deprecated('Use memberResponseDescriptor instead')
const MemberResponse$json = {
  '1': 'MemberResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Status',
      '10': 'status'
    },
    {
      '1': 'member',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Member',
      '10': 'member'
    },
  ],
};

/// Descriptor for `MemberResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List memberResponseDescriptor = $convert.base64Decode(
    'Cg5NZW1iZXJSZXNwb25zZRIrCgZzdGF0dXMYASABKAsyEy5haXJpbS5ncm91cC5TdGF0dXNSBn'
    'N0YXR1cxIrCgZtZW1iZXIYAiABKAsyEy5haXJpbS5ncm91cC5NZW1iZXJSBm1lbWJlcg==');

@$core.Deprecated('Use listMembersRequestDescriptor instead')
const ListMembersRequest$json = {
  '1': 'ListMembersRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'after_user_id', '3': 3, '4': 1, '5': 3, '10': 'afterUserId'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListMembersRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listMembersRequestDescriptor = $convert.base64Decode(
    'ChJMaXN0TWVtYmVyc1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEhkKCGdyb3VwX2lkGAIgASgJUgdncm91cElkEiIKDWFmdGVyX3VzZXJfaWQYAyABKANSC2Fm'
    'dGVyVXNlcklkEhQKBWxpbWl0GAQgASgNUgVsaW1pdA==');

@$core.Deprecated('Use membersResponseDescriptor instead')
const MembersResponse$json = {
  '1': 'MembersResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Status',
      '10': 'status'
    },
    {
      '1': 'members',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.group.Member',
      '10': 'members'
    },
    {'1': 'next_user_id', '3': 3, '4': 1, '5': 3, '10': 'nextUserId'},
  ],
};

/// Descriptor for `MembersResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membersResponseDescriptor = $convert.base64Decode(
    'Cg9NZW1iZXJzUmVzcG9uc2USKwoGc3RhdHVzGAEgASgLMhMuYWlyaW0uZ3JvdXAuU3RhdHVzUg'
    'ZzdGF0dXMSLQoHbWVtYmVycxgCIAMoCzITLmFpcmltLmdyb3VwLk1lbWJlclIHbWVtYmVycxIg'
    'CgxuZXh0X3VzZXJfaWQYAyABKANSCm5leHRVc2VySWQ=');

@$core.Deprecated('Use listMyGroupsRequestDescriptor instead')
const ListMyGroupsRequest$json = {
  '1': 'ListMyGroupsRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'after_group_id', '3': 2, '4': 1, '5': 9, '10': 'afterGroupId'},
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListMyGroupsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listMyGroupsRequestDescriptor = $convert.base64Decode(
    'ChNMaXN0TXlHcm91cHNSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2'
    'tlbhIkCg5hZnRlcl9ncm91cF9pZBgCIAEoCVIMYWZ0ZXJHcm91cElkEhQKBWxpbWl0GAMgASgN'
    'UgVsaW1pdA==');

@$core.Deprecated('Use groupsResponseDescriptor instead')
const GroupsResponse$json = {
  '1': 'GroupsResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Status',
      '10': 'status'
    },
    {
      '1': 'groups',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.group.Group',
      '10': 'groups'
    },
    {'1': 'next_group_id', '3': 3, '4': 1, '5': 9, '10': 'nextGroupId'},
  ],
};

/// Descriptor for `GroupsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List groupsResponseDescriptor = $convert.base64Decode(
    'Cg5Hcm91cHNSZXNwb25zZRIrCgZzdGF0dXMYASABKAsyEy5haXJpbS5ncm91cC5TdGF0dXNSBn'
    'N0YXR1cxIqCgZncm91cHMYAiADKAsyEi5haXJpbS5ncm91cC5Hcm91cFIGZ3JvdXBzEiIKDW5l'
    'eHRfZ3JvdXBfaWQYAyABKAlSC25leHRHcm91cElk');

@$core.Deprecated('Use accessRequestDescriptor instead')
const AccessRequest$json = {
  '1': 'AccessRequest',
  '2': [
    {'1': 'group_id', '3': 1, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
  ],
};

/// Descriptor for `AccessRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List accessRequestDescriptor = $convert.base64Decode(
    'Cg1BY2Nlc3NSZXF1ZXN0EhkKCGdyb3VwX2lkGAEgASgJUgdncm91cElkEhcKB3VzZXJfaWQYAi'
    'ABKANSBnVzZXJJZA==');

@$core.Deprecated('Use accessResponseDescriptor instead')
const AccessResponse$json = {
  '1': 'AccessResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Status',
      '10': 'status'
    },
    {'1': 'can_read', '3': 2, '4': 1, '5': 8, '10': 'canRead'},
    {'1': 'can_send', '3': 3, '4': 1, '5': 8, '10': 'canSend'},
  ],
};

/// Descriptor for `AccessResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List accessResponseDescriptor = $convert.base64Decode(
    'Cg5BY2Nlc3NSZXNwb25zZRIrCgZzdGF0dXMYASABKAsyEy5haXJpbS5ncm91cC5TdGF0dXNSBn'
    'N0YXR1cxIZCghjYW5fcmVhZBgCIAEoCFIHY2FuUmVhZBIZCghjYW5fc2VuZBgDIAEoCFIHY2Fu'
    'U2VuZA==');

@$core.Deprecated('Use deliveryRequestDescriptor instead')
const DeliveryRequest$json = {
  '1': 'DeliveryRequest',
  '2': [
    {'1': 'group_id', '3': 1, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'after_user_id', '3': 2, '4': 1, '5': 3, '10': 'afterUserId'},
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `DeliveryRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryRequestDescriptor = $convert.base64Decode(
    'Cg9EZWxpdmVyeVJlcXVlc3QSGQoIZ3JvdXBfaWQYASABKAlSB2dyb3VwSWQSIgoNYWZ0ZXJfdX'
    'Nlcl9pZBgCIAEoA1ILYWZ0ZXJVc2VySWQSFAoFbGltaXQYAyABKA1SBWxpbWl0');

@$core.Deprecated('Use deliveryResponseDescriptor instead')
const DeliveryResponse$json = {
  '1': 'DeliveryResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.group.Status',
      '10': 'status'
    },
    {'1': 'user_ids', '3': 2, '4': 3, '5': 3, '10': 'userIds'},
    {'1': 'next_user_id', '3': 3, '4': 1, '5': 3, '10': 'nextUserId'},
  ],
};

/// Descriptor for `DeliveryResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryResponseDescriptor = $convert.base64Decode(
    'ChBEZWxpdmVyeVJlc3BvbnNlEisKBnN0YXR1cxgBIAEoCzITLmFpcmltLmdyb3VwLlN0YXR1c1'
    'IGc3RhdHVzEhkKCHVzZXJfaWRzGAIgAygDUgd1c2VySWRzEiAKDG5leHRfdXNlcl9pZBgDIAEo'
    'A1IKbmV4dFVzZXJJZA==');

const $core.Map<$core.String, $core.dynamic> groupServiceBase$json = {
  '1': 'group',
  '2': [
    {
      '1': 'Create',
      '2': '.airim.group.CreateRequest',
      '3': '.airim.group.GroupResponse',
      '4': {}
    },
    {
      '1': 'Get',
      '2': '.airim.group.GroupRequest',
      '3': '.airim.group.GroupResponse',
      '4': {}
    },
    {
      '1': 'Update',
      '2': '.airim.group.UpdateRequest',
      '3': '.airim.group.GroupResponse',
      '4': {}
    },
    {
      '1': 'AddMember',
      '2': '.airim.group.MemberRequest',
      '3': '.airim.group.MemberResponse',
      '4': {}
    },
    {
      '1': 'RemoveMember',
      '2': '.airim.group.MemberRequest',
      '3': '.airim.group.MemberResponse',
      '4': {}
    },
    {
      '1': 'SetMember',
      '2': '.airim.group.SetMemberRequest',
      '3': '.airim.group.MemberResponse',
      '4': {}
    },
    {
      '1': 'ListMembers',
      '2': '.airim.group.ListMembersRequest',
      '3': '.airim.group.MembersResponse',
      '4': {}
    },
    {
      '1': 'ListMyGroups',
      '2': '.airim.group.ListMyGroupsRequest',
      '3': '.airim.group.GroupsResponse',
      '4': {}
    },
    {
      '1': 'CheckAccess',
      '2': '.airim.group.AccessRequest',
      '3': '.airim.group.AccessResponse',
      '4': {}
    },
    {
      '1': 'ListDeliveryMembers',
      '2': '.airim.group.DeliveryRequest',
      '3': '.airim.group.DeliveryResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use groupServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    groupServiceBase$messageJson = {
  '.airim.group.CreateRequest': CreateRequest$json,
  '.airim.group.GroupResponse': GroupResponse$json,
  '.airim.group.Status': Status$json,
  '.airim.group.Group': Group$json,
  '.airim.group.GroupRequest': GroupRequest$json,
  '.airim.group.UpdateRequest': UpdateRequest$json,
  '.airim.group.MemberRequest': MemberRequest$json,
  '.airim.group.MemberResponse': MemberResponse$json,
  '.airim.group.Member': Member$json,
  '.airim.group.SetMemberRequest': SetMemberRequest$json,
  '.airim.group.ListMembersRequest': ListMembersRequest$json,
  '.airim.group.MembersResponse': MembersResponse$json,
  '.airim.group.ListMyGroupsRequest': ListMyGroupsRequest$json,
  '.airim.group.GroupsResponse': GroupsResponse$json,
  '.airim.group.AccessRequest': AccessRequest$json,
  '.airim.group.AccessResponse': AccessResponse$json,
  '.airim.group.DeliveryRequest': DeliveryRequest$json,
  '.airim.group.DeliveryResponse': DeliveryResponse$json,
};

/// Descriptor for `group`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List groupServiceDescriptor = $convert.base64Decode(
    'CgVncm91cBJGCgZDcmVhdGUSGi5haXJpbS5ncm91cC5DcmVhdGVSZXF1ZXN0GhouYWlyaW0uZ3'
    'JvdXAuR3JvdXBSZXNwb25zZSIE0PMYAhJCCgNHZXQSGS5haXJpbS5ncm91cC5Hcm91cFJlcXVl'
    'c3QaGi5haXJpbS5ncm91cC5Hcm91cFJlc3BvbnNlIgTQ8xgCEkYKBlVwZGF0ZRIaLmFpcmltLm'
    'dyb3VwLlVwZGF0ZVJlcXVlc3QaGi5haXJpbS5ncm91cC5Hcm91cFJlc3BvbnNlIgTQ8xgCEkoK'
    'CUFkZE1lbWJlchIaLmFpcmltLmdyb3VwLk1lbWJlclJlcXVlc3QaGy5haXJpbS5ncm91cC5NZW'
    '1iZXJSZXNwb25zZSIE0PMYAhJNCgxSZW1vdmVNZW1iZXISGi5haXJpbS5ncm91cC5NZW1iZXJS'
    'ZXF1ZXN0GhsuYWlyaW0uZ3JvdXAuTWVtYmVyUmVzcG9uc2UiBNDzGAISTQoJU2V0TWVtYmVyEh'
    '0uYWlyaW0uZ3JvdXAuU2V0TWVtYmVyUmVxdWVzdBobLmFpcmltLmdyb3VwLk1lbWJlclJlc3Bv'
    'bnNlIgTQ8xgCElIKC0xpc3RNZW1iZXJzEh8uYWlyaW0uZ3JvdXAuTGlzdE1lbWJlcnNSZXF1ZX'
    'N0GhwuYWlyaW0uZ3JvdXAuTWVtYmVyc1Jlc3BvbnNlIgTQ8xgCElMKDExpc3RNeUdyb3VwcxIg'
    'LmFpcmltLmdyb3VwLkxpc3RNeUdyb3Vwc1JlcXVlc3QaGy5haXJpbS5ncm91cC5Hcm91cHNSZX'
    'Nwb25zZSIE0PMYAhJMCgtDaGVja0FjY2VzcxIaLmFpcmltLmdyb3VwLkFjY2Vzc1JlcXVlc3Qa'
    'Gy5haXJpbS5ncm91cC5BY2Nlc3NSZXNwb25zZSIE0PMYARJYChNMaXN0RGVsaXZlcnlNZW1iZX'
    'JzEhwuYWlyaW0uZ3JvdXAuRGVsaXZlcnlSZXF1ZXN0Gh0uYWlyaW0uZ3JvdXAuRGVsaXZlcnlS'
    'ZXNwb25zZSIE0PMYARoI4PMYAejzGAI=');
