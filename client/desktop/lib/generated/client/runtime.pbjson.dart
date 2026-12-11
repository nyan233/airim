// This is a generated file - do not edit.
//
// Generated from client/runtime.proto.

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

@$core.Deprecated('Use eventKindDescriptor instead')
const EventKind$json = {
  '1': 'EventKind',
  '2': [
    {'1': 'EVENT_UNSPECIFIED', '2': 0},
    {'1': 'STATE', '2': 1},
    {'1': 'CONNECTED', '2': 2},
    {'1': 'DISCONNECTED', '2': 3},
    {'1': 'MESSAGE_NEW', '2': 4},
    {'1': 'MESSAGE_REVOKED', '2': 5},
    {'1': 'MESSAGE_READ', '2': 6},
    {'1': 'ERROR', '2': 7},
    {'1': 'MESSAGE_PEER_READ', '2': 8},
    {'1': 'NOTIFICATION', '2': 9},
  ],
};

/// Descriptor for `EventKind`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List eventKindDescriptor = $convert.base64Decode(
    'CglFdmVudEtpbmQSFQoRRVZFTlRfVU5TUEVDSUZJRUQQABIJCgVTVEFURRABEg0KCUNPTk5FQ1'
    'RFRBACEhAKDERJU0NPTk5FQ1RFRBADEg8KC01FU1NBR0VfTkVXEAQSEwoPTUVTU0FHRV9SRVZP'
    'S0VEEAUSEAoMTUVTU0FHRV9SRUFEEAYSCQoFRVJST1IQBxIVChFNRVNTQUdFX1BFRVJfUkVBRB'
    'AIEhAKDE5PVElGSUNBVElPThAJ');

@$core.Deprecated('Use runtimeStateDescriptor instead')
const RuntimeState$json = {
  '1': 'RuntimeState',
  '2': [
    {
      '1': 'device_instance_id',
      '3': 1,
      '4': 1,
      '5': 9,
      '10': 'deviceInstanceId'
    },
    {
      '1': 'session',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.AuthResponse',
      '10': 'session'
    },
    {
      '1': 'conversations',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.client.ConversationState',
      '10': 'conversations'
    },
    {
      '1': 'pending_sends',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.airim.client.PendingSend',
      '10': 'pendingSends'
    },
    {'1': 'owner_id', '3': 5, '4': 1, '5': 3, '10': 'ownerId'},
    {'1': 'gateway_endpoint', '3': 6, '4': 1, '5': 9, '10': 'gatewayEndpoint'},
  ],
};

/// Descriptor for `RuntimeState`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeStateDescriptor = $convert.base64Decode(
    'CgxSdW50aW1lU3RhdGUSLAoSZGV2aWNlX2luc3RhbmNlX2lkGAEgASgJUhBkZXZpY2VJbnN0YW'
    '5jZUlkEjIKB3Nlc3Npb24YAiABKAsyGC5haXJpbS51c2VyLkF1dGhSZXNwb25zZVIHc2Vzc2lv'
    'bhJFCg1jb252ZXJzYXRpb25zGAMgAygLMh8uYWlyaW0uY2xpZW50LkNvbnZlcnNhdGlvblN0YX'
    'RlUg1jb252ZXJzYXRpb25zEj4KDXBlbmRpbmdfc2VuZHMYBCADKAsyGS5haXJpbS5jbGllbnQu'
    'UGVuZGluZ1NlbmRSDHBlbmRpbmdTZW5kcxIZCghvd25lcl9pZBgFIAEoA1IHb3duZXJJZBIpCh'
    'BnYXRld2F5X2VuZHBvaW50GAYgASgJUg9nYXRld2F5RW5kcG9pbnQ=');

@$core.Deprecated('Use conversationStateDescriptor instead')
const ConversationState$json = {
  '1': 'ConversationState',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'cursor', '3': 3, '4': 1, '5': 3, '10': 'cursor'},
    {'1': 'confirmed_cursor', '3': 4, '4': 1, '5': 3, '10': 'confirmedCursor'},
    {
      '1': 'messages',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.airim.message.Entry',
      '10': 'messages'
    },
    {
      '1': 'own_read',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.airim.message.ReadState',
      '10': 'ownRead'
    },
    {
      '1': 'peer_read',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.airim.message.ReadState',
      '10': 'peerRead'
    },
  ],
};

/// Descriptor for `ConversationState`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationStateDescriptor = $convert.base64Decode(
    'ChFDb252ZXJzYXRpb25TdGF0ZRIXCgdwZWVyX2lkGAEgASgDUgZwZWVySWQSGQoIZ3JvdXBfaW'
    'QYAiABKAlSB2dyb3VwSWQSFgoGY3Vyc29yGAMgASgDUgZjdXJzb3ISKQoQY29uZmlybWVkX2N1'
    'cnNvchgEIAEoA1IPY29uZmlybWVkQ3Vyc29yEjAKCG1lc3NhZ2VzGAUgAygLMhQuYWlyaW0ubW'
    'Vzc2FnZS5FbnRyeVIIbWVzc2FnZXMSMwoIb3duX3JlYWQYBiABKAsyGC5haXJpbS5tZXNzYWdl'
    'LlJlYWRTdGF0ZVIHb3duUmVhZBI1CglwZWVyX3JlYWQYByABKAsyGC5haXJpbS5tZXNzYWdlLl'
    'JlYWRTdGF0ZVIIcGVlclJlYWQ=');

@$core.Deprecated('Use pendingSendDescriptor instead')
const PendingSend$json = {
  '1': 'PendingSend',
  '2': [
    {'1': 'client_msg_id', '3': 1, '4': 1, '5': 9, '10': 'clientMsgId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {
      '1': 'kind',
      '3': 5,
      '4': 1,
      '5': 14,
      '6': '.airim.message.Kind',
      '10': 'kind'
    },
    {
      '1': 'content',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.airim.message.MessageContent',
      '10': 'content'
    },
  ],
  '9': [
    {'1': 4, '2': 5},
  ],
};

/// Descriptor for `PendingSend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pendingSendDescriptor = $convert.base64Decode(
    'CgtQZW5kaW5nU2VuZBIiCg1jbGllbnRfbXNnX2lkGAEgASgJUgtjbGllbnRNc2dJZBIXCgdwZW'
    'VyX2lkGAIgASgDUgZwZWVySWQSGQoIZ3JvdXBfaWQYAyABKAlSB2dyb3VwSWQSJwoEa2luZBgF'
    'IAEoDjITLmFpcmltLm1lc3NhZ2UuS2luZFIEa2luZBI3Cgdjb250ZW50GAYgASgLMh0uYWlyaW'
    '0ubWVzc2FnZS5NZXNzYWdlQ29udGVudFIHY29udGVudEoECAQQBQ==');

@$core.Deprecated('Use runtimeEventDescriptor instead')
const RuntimeEvent$json = {
  '1': 'RuntimeEvent',
  '2': [
    {
      '1': 'kind',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.airim.client.EventKind',
      '10': 'kind'
    },
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'message_id', '3': 4, '4': 1, '5': 3, '10': 'messageId'},
    {'1': 'detail', '3': 5, '4': 1, '5': 9, '10': 'detail'},
    {'1': 'event_id', '3': 6, '4': 1, '5': 9, '10': 'eventId'},
    {
      '1': 'notification',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.mqtt.Notification',
      '10': 'notification'
    },
    {
      '1': 'error',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.airim.client.ServiceError',
      '10': 'error'
    },
    {
      '1': 'message',
      '3': 9,
      '4': 1,
      '5': 11,
      '6': '.airim.message.Entry',
      '10': 'message'
    },
  ],
};

/// Descriptor for `RuntimeEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeEventDescriptor = $convert.base64Decode(
    'CgxSdW50aW1lRXZlbnQSKwoEa2luZBgBIAEoDjIXLmFpcmltLmNsaWVudC5FdmVudEtpbmRSBG'
    'tpbmQSFwoHcGVlcl9pZBgCIAEoA1IGcGVlcklkEhkKCGdyb3VwX2lkGAMgASgJUgdncm91cElk'
    'Eh0KCm1lc3NhZ2VfaWQYBCABKANSCW1lc3NhZ2VJZBIWCgZkZXRhaWwYBSABKAlSBmRldGFpbB'
    'IZCghldmVudF9pZBgGIAEoCVIHZXZlbnRJZBJCCgxub3RpZmljYXRpb24YByABKAsyHi5haXJp'
    'bS5pbmZyYS5tcXR0Lk5vdGlmaWNhdGlvblIMbm90aWZpY2F0aW9uEjAKBWVycm9yGAggASgLMh'
    'ouYWlyaW0uY2xpZW50LlNlcnZpY2VFcnJvclIFZXJyb3ISLgoHbWVzc2FnZRgJIAEoCzIULmFp'
    'cmltLm1lc3NhZ2UuRW50cnlSB21lc3NhZ2U=');
