// This is a generated file - do not edit.
//
// Generated from message/model.proto.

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

@$core.Deprecated('Use modelConversationDescriptor instead')
const ModelConversation$json = {
  '1': 'ModelConversation',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 3, '8': {}, '10': 'id'},
    {'1': 'low_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'lowId'},
    {'1': 'high_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'highId'},
    {
      '1': 'latest_msg_id',
      '3': 4,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'latestMsgId'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelConversation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelConversationDescriptor = $convert.base64Decode(
    'ChFNb2RlbENvbnZlcnNhdGlvbhIcCgJpZBgBIAEoA0IM2vMYCAoCaWQYASABUgJpZBIjCgZsb3'
    'dfaWQYAiABKANCDNrzGAgKBmxvd19pZFIFbG93SWQSJgoHaGlnaF9pZBgDIAEoA0IN2vMYCQoH'
    'aGlnaF9pZFIGaGlnaElkEjcKDWxhdGVzdF9tc2dfaWQYBCABKANCE9rzGA8KDWxhdGVzdF9tc2'
    'dfaWRSC2xhdGVzdE1zZ0lkOnbS8xhyChVtZXNzYWdlX2NvbnZlcnNhdGlvbnMSIQoMbWVzc2Fn'
    'ZV9wYWlyEgZsb3dfaWQSB2hpZ2hfaWQYARIbCgxtZXNzYWdlX2hpZ2gSB2hpZ2hfaWQSAmlkEh'
    'kKC21lc3NhZ2VfbG93EgZsb3dfaWQSAmlk');

@$core.Deprecated('Use modelMetaDescriptor instead')
const ModelMeta$json = {
  '1': 'ModelMeta',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {
      '1': 'conversation_id',
      '3': 2,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'conversationId'
    },
    {'1': 'msg_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'msgId'},
    {'1': 'sender_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'senderId'},
    {
      '1': 'client_msg_id',
      '3': 5,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'clientMsgId'
    },
    {'1': 'kind', '3': 6, '4': 1, '5': 3, '8': {}, '10': 'kind'},
    {'1': 'fingerprint', '3': 7, '4': 1, '5': 9, '8': {}, '10': 'fingerprint'},
    {'1': 'sent_at_ms', '3': 8, '4': 1, '5': 3, '8': {}, '10': 'sentAtMs'},
    {
      '1': 'revoked_at_ms',
      '3': 9,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'revokedAtMs'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelMeta`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelMetaDescriptor = $convert.base64Decode(
    'CglNb2RlbE1ldGESJAoDa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2V5GAFSA2tleRI+Cg9jb2'
    '52ZXJzYXRpb25faWQYAiABKANCFdrzGBEKD2NvbnZlcnNhdGlvbl9pZFIOY29udmVyc2F0aW9u'
    'SWQSIwoGbXNnX2lkGAMgASgDQgza8xgICgZtc2dfaWRSBW1zZ0lkEiwKCXNlbmRlcl9pZBgEIA'
    'EoA0IP2vMYCwoJc2VuZGVyX2lkUghzZW5kZXJJZBI3Cg1jbGllbnRfbXNnX2lkGAUgASgJQhPa'
    '8xgPCg1jbGllbnRfbXNnX2lkUgtjbGllbnRNc2dJZBIeCgRraW5kGAYgASgDQgra8xgGCgRraW'
    '5kUgRraW5kEjMKC2ZpbmdlcnByaW50GAcgASgJQhHa8xgNCgtmaW5nZXJwcmludFILZmluZ2Vy'
    'cHJpbnQSLgoKc2VudF9hdF9tcxgIIAEoA0IQ2vMYDAoKc2VudF9hdF9tc1IIc2VudEF0TXMSNw'
    'oNcmV2b2tlZF9hdF9tcxgJIAEoA0IT2vMYDwoNcmV2b2tlZF9hdF9tc1ILcmV2b2tlZEF0TXM6'
    'f9LzGHsKDG1lc3NhZ2VfbWV0YRItChBtZXNzYWdlX3NlcXVlbmNlEg9jb252ZXJzYXRpb25faW'
    'QSBm1zZ19pZBgBEjwKDW1lc3NhZ2VfcmV0cnkSD2NvbnZlcnNhdGlvbl9pZBIJc2VuZGVyX2lk'
    'Eg1jbGllbnRfbXNnX2lkGAE=');

@$core.Deprecated('Use modelPayloadDescriptor instead')
const ModelPayload$json = {
  '1': 'ModelPayload',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {'1': 'data', '3': 2, '4': 1, '5': 12, '8': {}, '10': 'data'},
  ],
  '7': {},
};

/// Descriptor for `ModelPayload`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPayloadDescriptor = $convert.base64Decode(
    'CgxNb2RlbFBheWxvYWQSJAoDa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2V5GAFSA2tleRIeCg'
    'RkYXRhGAIgASgMQgra8xgGCgRkYXRhUgRkYXRhOhbS8xgSChBtZXNzYWdlX3BheWxvYWRz');

@$core.Deprecated('Use modelGroupStreamDescriptor instead')
const ModelGroupStream$json = {
  '1': 'ModelGroupStream',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 3, '8': {}, '10': 'id'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'groupId'},
    {
      '1': 'latest_msg_id',
      '3': 3,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'latestMsgId'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelGroupStream`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelGroupStreamDescriptor = $convert.base64Decode(
    'ChBNb2RlbEdyb3VwU3RyZWFtEhwKAmlkGAEgASgDQgza8xgICgJpZBgBIAFSAmlkEikKCGdyb3'
    'VwX2lkGAIgASgJQg7a8xgKCghncm91cF9pZFIHZ3JvdXBJZBI3Cg1sYXRlc3RfbXNnX2lkGAMg'
    'ASgDQhPa8xgPCg1sYXRlc3RfbXNnX2lkUgtsYXRlc3RNc2dJZDo70vMYNwoVbWVzc2FnZV9ncm'
    '91cF9zdHJlYW1zEh4KEG1lc3NhZ2VfZ3JvdXBfaWQSCGdyb3VwX2lkGAE=');

@$core.Deprecated('Use modelGroupHintDescriptor instead')
const ModelGroupHint$json = {
  '1': 'ModelGroupHint',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'groupId'},
    {'1': 'msg_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'msgId'},
    {'1': 'event_type', '3': 4, '4': 1, '5': 9, '8': {}, '10': 'eventType'},
    {'1': 'due_at_ms', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'dueAtMs'},
    {
      '1': 'after_user_id',
      '3': 6,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'afterUserId'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelGroupHint`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelGroupHintDescriptor = $convert.base64Decode(
    'Cg5Nb2RlbEdyb3VwSGludBIaCgJpZBgBIAEoCUIK2vMYBgoCaWQYAVICaWQSKQoIZ3JvdXBfaW'
    'QYAiABKAlCDtrzGAoKCGdyb3VwX2lkUgdncm91cElkEiMKBm1zZ19pZBgDIAEoA0IM2vMYCAoG'
    'bXNnX2lkUgVtc2dJZBIvCgpldmVudF90eXBlGAQgASgJQhDa8xgMCgpldmVudF90eXBlUglldm'
    'VudFR5cGUSKwoJZHVlX2F0X21zGAUgASgDQg/a8xgLCglkdWVfYXRfbXNSB2R1ZUF0TXMSNwoN'
    'YWZ0ZXJfdXNlcl9pZBgGIAEoA0IT2vMYDwoNYWZ0ZXJfdXNlcl9pZFILYWZ0ZXJVc2VySWQ6Ot'
    'LzGDYKFG1lc3NhZ2VfZ3JvdXBfb3V0Ym94Eh4KEW1lc3NhZ2VfZ3JvdXBfZHVlEglkdWVfYXRf'
    'bXM=');

@$core.Deprecated('Use modelCursorDescriptor instead')
const ModelCursor$json = {
  '1': 'ModelCursor',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {
      '1': 'synced_through',
      '3': 2,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'syncedThrough'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelCursor`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelCursorDescriptor = $convert.base64Decode(
    'CgtNb2RlbEN1cnNvchIkCgNrZXkYASABKAlCEtrzGA4KCnJlY29yZF9rZXkYAVIDa2V5EjsKDn'
    'N5bmNlZF90aHJvdWdoGAIgASgDQhTa8xgQCg5zeW5jZWRfdGhyb3VnaFINc3luY2VkVGhyb3Vn'
    'aDoc0vMYGAoWbWVzc2FnZV9kZXZpY2VfY3Vyc29ycw==');

@$core.Deprecated('Use modelReadDescriptor instead')
const ModelRead$json = {
  '1': 'ModelRead',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {'1': 'state', '3': 2, '4': 1, '5': 12, '8': {}, '10': 'state'},
  ],
  '7': {},
};

/// Descriptor for `ModelRead`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelReadDescriptor = $convert.base64Decode(
    'CglNb2RlbFJlYWQSJAoDa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2V5GAFSA2tleRIhCgVzdG'
    'F0ZRgCIAEoDEIL2vMYBwoFc3RhdGVSBXN0YXRlOhjS8xgUChJtZXNzYWdlX3JlYWRfc3RhdGU=');

@$core.Deprecated('Use modelOutboxDescriptor instead')
const ModelOutbox$json = {
  '1': 'ModelOutbox',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'peer_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'peerId'},
    {'1': 'msg_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'msgId'},
    {'1': 'event_type', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'eventType'},
    {'1': 'due_at_ms', '3': 6, '4': 1, '5': 3, '8': {}, '10': 'dueAtMs'},
  ],
  '7': {},
};

/// Descriptor for `ModelOutbox`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelOutboxDescriptor = $convert.base64Decode(
    'CgtNb2RlbE91dGJveBIaCgJpZBgBIAEoCUIK2vMYBgoCaWQYAVICaWQSJgoHdXNlcl9pZBgCIA'
    'EoA0IN2vMYCQoHdXNlcl9pZFIGdXNlcklkEiYKB3BlZXJfaWQYAyABKANCDdrzGAkKB3BlZXJf'
    'aWRSBnBlZXJJZBIjCgZtc2dfaWQYBCABKANCDNrzGAgKBm1zZ19pZFIFbXNnSWQSLwoKZXZlbn'
    'RfdHlwZRgFIAEoCUIQ2vMYDAoKZXZlbnRfdHlwZVIJZXZlbnRUeXBlEisKCWR1ZV9hdF9tcxgG'
    'IAEoA0IP2vMYCwoJZHVlX2F0X21zUgdkdWVBdE1zOjXS8xgxCg5tZXNzYWdlX291dGJveBIfCh'
    'JtZXNzYWdlX291dGJveF9kdWUSCWR1ZV9hdF9tcw==');
