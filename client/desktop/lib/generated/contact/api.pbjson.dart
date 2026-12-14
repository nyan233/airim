// This is a generated file - do not edit.
//
// Generated from contact/api.proto.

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
    {'1': 'CONTACT_SUCCESS', '2': 0},
    {'1': 'CONTACT_SYSTEM', '2': -1},
    {'1': 'CONTACT_INVALID_ARGUMENT', '2': 10000},
    {'1': 'CONTACT_NOT_FOUND', '2': 10001},
    {'1': 'CONTACT_CONFLICT', '2': 10002},
    {'1': 'CONTACT_FORBIDDEN', '2': 10003},
  ],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSEwoPQ09OVEFDVF9TVUNDRVNTEAASGwoOQ09OVEFDVF9TWVNURU0Q//////'
    '//////ARIdChhDT05UQUNUX0lOVkFMSURfQVJHVU1FTlQQkE4SFgoRQ09OVEFDVF9OT1RfRk9V'
    'TkQQkU4SFQoQQ09OVEFDVF9DT05GTElDVBCSThIWChFDT05UQUNUX0ZPUkJJRERFThCTTg==');

@$core.Deprecated('Use stateDescriptor instead')
const State$json = {
  '1': 'State',
  '2': [
    {'1': 'STATE_UNSPECIFIED', '2': 0},
    {'1': 'STATE_PENDING', '2': 1},
    {'1': 'STATE_ACCEPTED', '2': 2},
    {'1': 'STATE_DECLINED', '2': 3},
    {'1': 'STATE_REMOVED', '2': 4},
  ],
};

/// Descriptor for `State`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List stateDescriptor = $convert.base64Decode(
    'CgVTdGF0ZRIVChFTVEFURV9VTlNQRUNJRklFRBAAEhEKDVNUQVRFX1BFTkRJTkcQARISCg5TVE'
    'FURV9BQ0NFUFRFRBACEhIKDlNUQVRFX0RFQ0xJTkVEEAMSEQoNU1RBVEVfUkVNT1ZFRBAE');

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
      '6': '.airim.contact.ErrorCode',
      '10': 'code'
    },
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `Status`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statusDescriptor = $convert.base64Decode(
    'CgZTdGF0dXMSFgoGc291cmNlGAEgASgJUgZzb3VyY2USLAoEY29kZRgCIAEoDjIYLmFpcmltLm'
    'NvbnRhY3QuRXJyb3JDb2RlUgRjb2RlEhgKB21lc3NhZ2UYAyABKAlSB21lc3NhZ2U=');

@$core.Deprecated('Use contactDescriptor instead')
const Contact$json = {
  '1': 'Contact',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'requested_by', '3': 2, '4': 1, '5': 3, '10': 'requestedBy'},
    {
      '1': 'application_version',
      '3': 3,
      '4': 1,
      '5': 3,
      '10': 'applicationVersion'
    },
    {
      '1': 'state',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.airim.contact.State',
      '10': 'state'
    },
    {'1': 'remark', '3': 5, '4': 1, '5': 9, '10': 'remark'},
    {'1': 'label', '3': 6, '4': 1, '5': 9, '10': 'label'},
    {'1': 'applied_at_ms', '3': 7, '4': 1, '5': 3, '10': 'appliedAtMs'},
    {'1': 'expires_at_ms', '3': 8, '4': 1, '5': 3, '10': 'expiresAtMs'},
    {'1': 'accepted_at_ms', '3': 9, '4': 1, '5': 3, '10': 'acceptedAtMs'},
    {'1': 'can_greet', '3': 10, '4': 1, '5': 8, '10': 'canGreet'},
  ],
};

/// Descriptor for `Contact`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List contactDescriptor = $convert.base64Decode(
    'CgdDb250YWN0EhcKB3BlZXJfaWQYASABKANSBnBlZXJJZBIhCgxyZXF1ZXN0ZWRfYnkYAiABKA'
    'NSC3JlcXVlc3RlZEJ5Ei8KE2FwcGxpY2F0aW9uX3ZlcnNpb24YAyABKANSEmFwcGxpY2F0aW9u'
    'VmVyc2lvbhIqCgVzdGF0ZRgEIAEoDjIULmFpcmltLmNvbnRhY3QuU3RhdGVSBXN0YXRlEhYKBn'
    'JlbWFyaxgFIAEoCVIGcmVtYXJrEhQKBWxhYmVsGAYgASgJUgVsYWJlbBIiCg1hcHBsaWVkX2F0'
    'X21zGAcgASgDUgthcHBsaWVkQXRNcxIiCg1leHBpcmVzX2F0X21zGAggASgDUgtleHBpcmVzQX'
    'RNcxIkCg5hY2NlcHRlZF9hdF9tcxgJIAEoA1IMYWNjZXB0ZWRBdE1zEhsKCWNhbl9ncmVldBgK'
    'IAEoCFIIY2FuR3JlZXQ=');

@$core.Deprecated('Use applyRequestDescriptor instead')
const ApplyRequest$json = {
  '1': 'ApplyRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'contact_id', '3': 2, '4': 1, '5': 3, '10': 'contactId'},
    {'1': 'request_id', '3': 3, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `ApplyRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List applyRequestDescriptor = $convert.base64Decode(
    'CgxBcHBseVJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2VuEh0KCm'
    'NvbnRhY3RfaWQYAiABKANSCWNvbnRhY3RJZBIdCgpyZXF1ZXN0X2lkGAMgASgJUglyZXF1ZXN0'
    'SWQ=');

@$core.Deprecated('Use contactAcceptedHintDescriptor instead')
const ContactAcceptedHint$json = {
  '1': 'ContactAcceptedHint',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'application_version',
      '3': 2,
      '4': 1,
      '5': 3,
      '10': 'applicationVersion'
    },
    {'1': 'accepted_at_ms', '3': 3, '4': 1, '5': 3, '10': 'acceptedAtMs'},
  ],
};

/// Descriptor for `ContactAcceptedHint`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List contactAcceptedHintDescriptor = $convert.base64Decode(
    'ChNDb250YWN0QWNjZXB0ZWRIaW50EhcKB3BlZXJfaWQYASABKANSBnBlZXJJZBIvChNhcHBsaW'
    'NhdGlvbl92ZXJzaW9uGAIgASgDUhJhcHBsaWNhdGlvblZlcnNpb24SJAoOYWNjZXB0ZWRfYXRf'
    'bXMYAyABKANSDGFjY2VwdGVkQXRNcw==');

@$core.Deprecated('Use peerRequestDescriptor instead')
const PeerRequest$json = {
  '1': 'PeerRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
  ],
};

/// Descriptor for `PeerRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List peerRequestDescriptor = $convert.base64Decode(
    'CgtQZWVyUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFwoHcG'
    'Vlcl9pZBgCIAEoA1IGcGVlcklk');

@$core.Deprecated('Use respondRequestDescriptor instead')
const RespondRequest$json = {
  '1': 'RespondRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'application_version',
      '3': 3,
      '4': 1,
      '5': 3,
      '10': 'applicationVersion'
    },
    {'1': 'accept', '3': 4, '4': 1, '5': 8, '10': 'accept'},
  ],
};

/// Descriptor for `RespondRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List respondRequestDescriptor = $convert.base64Decode(
    'Cg5SZXNwb25kUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFw'
    'oHcGVlcl9pZBgCIAEoA1IGcGVlcklkEi8KE2FwcGxpY2F0aW9uX3ZlcnNpb24YAyABKANSEmFw'
    'cGxpY2F0aW9uVmVyc2lvbhIWCgZhY2NlcHQYBCABKAhSBmFjY2VwdA==');

@$core.Deprecated('Use updateRequestDescriptor instead')
const UpdateRequest$json = {
  '1': 'UpdateRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'remark', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'remark', '17': true},
    {'1': 'label', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'label', '17': true},
  ],
  '8': [
    {'1': '_remark'},
    {'1': '_label'},
  ],
};

/// Descriptor for `UpdateRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateRequestDescriptor = $convert.base64Decode(
    'Cg1VcGRhdGVSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIXCg'
    'dwZWVyX2lkGAIgASgDUgZwZWVySWQSGwoGcmVtYXJrGAMgASgJSABSBnJlbWFya4gBARIZCgVs'
    'YWJlbBgEIAEoCUgBUgVsYWJlbIgBAUIJCgdfcmVtYXJrQggKBl9sYWJlbA==');

@$core.Deprecated('Use contactResponseDescriptor instead')
const ContactResponse$json = {
  '1': 'ContactResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.contact.Status',
      '10': 'status'
    },
    {
      '1': 'contact',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.contact.Contact',
      '10': 'contact'
    },
  ],
};

/// Descriptor for `ContactResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List contactResponseDescriptor = $convert.base64Decode(
    'Cg9Db250YWN0UmVzcG9uc2USLQoGc3RhdHVzGAEgASgLMhUuYWlyaW0uY29udGFjdC5TdGF0dX'
    'NSBnN0YXR1cxIwCgdjb250YWN0GAIgASgLMhYuYWlyaW0uY29udGFjdC5Db250YWN0Ugdjb250'
    'YWN0');

@$core.Deprecated('Use listRequestDescriptor instead')
const ListRequest$json = {
  '1': 'ListRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {
      '1': 'state',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.contact.State',
      '10': 'state'
    },
    {'1': 'after_peer_id', '3': 3, '4': 1, '5': 3, '10': 'afterPeerId'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listRequestDescriptor = $convert.base64Decode(
    'CgtMaXN0UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SKgoFc3'
    'RhdGUYAiABKA4yFC5haXJpbS5jb250YWN0LlN0YXRlUgVzdGF0ZRIiCg1hZnRlcl9wZWVyX2lk'
    'GAMgASgDUgthZnRlclBlZXJJZBIUCgVsaW1pdBgEIAEoDVIFbGltaXQ=');

@$core.Deprecated('Use listResponseDescriptor instead')
const ListResponse$json = {
  '1': 'ListResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.contact.Status',
      '10': 'status'
    },
    {
      '1': 'contacts',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.contact.Contact',
      '10': 'contacts'
    },
    {'1': 'next_peer_id', '3': 3, '4': 1, '5': 3, '10': 'nextPeerId'},
  ],
};

/// Descriptor for `ListResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listResponseDescriptor = $convert.base64Decode(
    'CgxMaXN0UmVzcG9uc2USLQoGc3RhdHVzGAEgASgLMhUuYWlyaW0uY29udGFjdC5TdGF0dXNSBn'
    'N0YXR1cxIyCghjb250YWN0cxgCIAMoCzIWLmFpcmltLmNvbnRhY3QuQ29udGFjdFIIY29udGFj'
    'dHMSIAoMbmV4dF9wZWVyX2lkGAMgASgDUgpuZXh0UGVlcklk');

@$core.Deprecated('Use relationshipRequestDescriptor instead')
const RelationshipRequest$json = {
  '1': 'RelationshipRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
  ],
};

/// Descriptor for `RelationshipRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List relationshipRequestDescriptor = $convert.base64Decode(
    'ChNSZWxhdGlvbnNoaXBSZXF1ZXN0EhcKB3VzZXJfaWQYASABKANSBnVzZXJJZBIXCgdwZWVyX2'
    'lkGAIgASgDUgZwZWVySWQ=');

@$core.Deprecated('Use relationshipResponseDescriptor instead')
const RelationshipResponse$json = {
  '1': 'RelationshipResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.contact.Status',
      '10': 'status'
    },
    {'1': 'accepted', '3': 2, '4': 1, '5': 8, '10': 'accepted'},
    {
      '1': 'application_version',
      '3': 3,
      '4': 1,
      '5': 3,
      '10': 'applicationVersion'
    },
  ],
};

/// Descriptor for `RelationshipResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List relationshipResponseDescriptor = $convert.base64Decode(
    'ChRSZWxhdGlvbnNoaXBSZXNwb25zZRItCgZzdGF0dXMYASABKAsyFS5haXJpbS5jb250YWN0Ll'
    'N0YXR1c1IGc3RhdHVzEhoKCGFjY2VwdGVkGAIgASgIUghhY2NlcHRlZBIvChNhcHBsaWNhdGlv'
    'bl92ZXJzaW9uGAMgASgDUhJhcHBsaWNhdGlvblZlcnNpb24=');

@$core.Deprecated('Use notificationHintDescriptor instead')
const NotificationHint$json = {
  '1': 'NotificationHint',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
  ],
};

/// Descriptor for `NotificationHint`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List notificationHintDescriptor = $convert.base64Decode(
    'ChBOb3RpZmljYXRpb25IaW50EhcKB3BlZXJfaWQYASABKANSBnBlZXJJZA==');

@$core.Deprecated('Use friendsRequestDescriptor instead')
const FriendsRequest$json = {
  '1': 'FriendsRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'after_peer_id', '3': 2, '4': 1, '5': 3, '10': 'afterPeerId'},
  ],
};

/// Descriptor for `FriendsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List friendsRequestDescriptor = $convert.base64Decode(
    'Cg5GcmllbmRzUmVxdWVzdBIXCgd1c2VyX2lkGAEgASgDUgZ1c2VySWQSIgoNYWZ0ZXJfcGVlcl'
    '9pZBgCIAEoA1ILYWZ0ZXJQZWVySWQ=');

@$core.Deprecated('Use friendDescriptor instead')
const Friend$json = {
  '1': 'Friend',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'application_version',
      '3': 2,
      '4': 1,
      '5': 3,
      '10': 'applicationVersion'
    },
  ],
};

/// Descriptor for `Friend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List friendDescriptor = $convert.base64Decode(
    'CgZGcmllbmQSFwoHcGVlcl9pZBgBIAEoA1IGcGVlcklkEi8KE2FwcGxpY2F0aW9uX3ZlcnNpb2'
    '4YAiABKANSEmFwcGxpY2F0aW9uVmVyc2lvbg==');

@$core.Deprecated('Use friendsResponseDescriptor instead')
const FriendsResponse$json = {
  '1': 'FriendsResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.contact.Status',
      '10': 'status'
    },
    {
      '1': 'friends',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.contact.Friend',
      '10': 'friends'
    },
    {'1': 'next_peer_id', '3': 3, '4': 1, '5': 3, '10': 'nextPeerId'},
  ],
};

/// Descriptor for `FriendsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List friendsResponseDescriptor = $convert.base64Decode(
    'Cg9GcmllbmRzUmVzcG9uc2USLQoGc3RhdHVzGAEgASgLMhUuYWlyaW0uY29udGFjdC5TdGF0dX'
    'NSBnN0YXR1cxIvCgdmcmllbmRzGAIgAygLMhUuYWlyaW0uY29udGFjdC5GcmllbmRSB2ZyaWVu'
    'ZHMSIAoMbmV4dF9wZWVyX2lkGAMgASgDUgpuZXh0UGVlcklk');

const $core.Map<$core.String, $core.dynamic> contactServiceBase$json = {
  '1': 'contact',
  '2': [
    {
      '1': 'Get',
      '2': '.airim.contact.PeerRequest',
      '3': '.airim.contact.ContactResponse',
      '4': {}
    },
    {
      '1': 'Apply',
      '2': '.airim.contact.ApplyRequest',
      '3': '.airim.contact.ContactResponse',
      '4': {}
    },
    {
      '1': 'Respond',
      '2': '.airim.contact.RespondRequest',
      '3': '.airim.contact.ContactResponse',
      '4': {}
    },
    {
      '1': 'Remove',
      '2': '.airim.contact.PeerRequest',
      '3': '.airim.contact.ContactResponse',
      '4': {}
    },
    {
      '1': 'Update',
      '2': '.airim.contact.UpdateRequest',
      '3': '.airim.contact.ContactResponse',
      '4': {}
    },
    {
      '1': 'List',
      '2': '.airim.contact.ListRequest',
      '3': '.airim.contact.ListResponse',
      '4': {}
    },
    {
      '1': 'ListFriends',
      '2': '.airim.contact.FriendsRequest',
      '3': '.airim.contact.FriendsResponse',
      '4': {}
    },
    {
      '1': 'CheckRelationship',
      '2': '.airim.contact.RelationshipRequest',
      '3': '.airim.contact.RelationshipResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use contactServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    contactServiceBase$messageJson = {
  '.airim.contact.PeerRequest': PeerRequest$json,
  '.airim.contact.ContactResponse': ContactResponse$json,
  '.airim.contact.Status': Status$json,
  '.airim.contact.Contact': Contact$json,
  '.airim.contact.ApplyRequest': ApplyRequest$json,
  '.airim.contact.RespondRequest': RespondRequest$json,
  '.airim.contact.UpdateRequest': UpdateRequest$json,
  '.airim.contact.ListRequest': ListRequest$json,
  '.airim.contact.ListResponse': ListResponse$json,
  '.airim.contact.FriendsRequest': FriendsRequest$json,
  '.airim.contact.FriendsResponse': FriendsResponse$json,
  '.airim.contact.Friend': Friend$json,
  '.airim.contact.RelationshipRequest': RelationshipRequest$json,
  '.airim.contact.RelationshipResponse': RelationshipResponse$json,
};

/// Descriptor for `contact`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List contactServiceDescriptor = $convert.base64Decode(
    'Cgdjb250YWN0ElYKA0dldBIaLmFpcmltLmNvbnRhY3QuUGVlclJlcXVlc3QaHi5haXJpbS5jb2'
    '50YWN0LkNvbnRhY3RSZXNwb25zZSITyvMYC2NvbnRhY3RzLmdv0PMYAhJKCgVBcHBseRIbLmFp'
    'cmltLmNvbnRhY3QuQXBwbHlSZXF1ZXN0Gh4uYWlyaW0uY29udGFjdC5Db250YWN0UmVzcG9uc2'
    'UiBNDzGAISTgoHUmVzcG9uZBIdLmFpcmltLmNvbnRhY3QuUmVzcG9uZFJlcXVlc3QaHi5haXJp'
    'bS5jb250YWN0LkNvbnRhY3RSZXNwb25zZSIE0PMYAhJKCgZSZW1vdmUSGi5haXJpbS5jb250YW'
    'N0LlBlZXJSZXF1ZXN0Gh4uYWlyaW0uY29udGFjdC5Db250YWN0UmVzcG9uc2UiBNDzGAISTAoG'
    'VXBkYXRlEhwuYWlyaW0uY29udGFjdC5VcGRhdGVSZXF1ZXN0Gh4uYWlyaW0uY29udGFjdC5Db2'
    '50YWN0UmVzcG9uc2UiBNDzGAISRQoETGlzdBIaLmFpcmltLmNvbnRhY3QuTGlzdFJlcXVlc3Qa'
    'Gy5haXJpbS5jb250YWN0Lkxpc3RSZXNwb25zZSIE0PMYAhJgCgtMaXN0RnJpZW5kcxIdLmFpcm'
    'ltLmNvbnRhY3QuRnJpZW5kc1JlcXVlc3QaHi5haXJpbS5jb250YWN0LkZyaWVuZHNSZXNwb25z'
    'ZSISyvMYCmZyaWVuZHMuZ2/Q8xgBEmIKEUNoZWNrUmVsYXRpb25zaGlwEiIuYWlyaW0uY29udG'
    'FjdC5SZWxhdGlvbnNoaXBSZXF1ZXN0GiMuYWlyaW0uY29udGFjdC5SZWxhdGlvbnNoaXBSZXNw'
    'b25zZSIE0PMYARoI4PMYAejzGAI=');
