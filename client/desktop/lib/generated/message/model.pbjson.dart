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
    {
      '1': 'last_block_id',
      '3': 10,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'lastBlockId'
    },
    {'1': 'is_finished', '3': 11, '4': 1, '5': 8, '8': {}, '10': 'isFinished'},
    {
      '1': 'finished_normally',
      '3': 12,
      '4': 1,
      '5': 8,
      '8': {},
      '10': 'finishedNormally'
    },
    {
      '1': 'installation_id',
      '3': 13,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'installationId'
    },
    {
      '1': 'initiator_id',
      '3': 14,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'initiatorId'
    },
    {'1': 'total_bytes', '3': 15, '4': 1, '5': 3, '8': {}, '10': 'totalBytes'},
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
    'oNcmV2b2tlZF9hdF9tcxgJIAEoA0IT2vMYDwoNcmV2b2tlZF9hdF9tc1ILcmV2b2tlZEF0TXMS'
    'NwoNbGFzdF9ibG9ja19pZBgKIAEoA0IT2vMYDwoNbGFzdF9ibG9ja19pZFILbGFzdEJsb2NrSW'
    'QSMgoLaXNfZmluaXNoZWQYCyABKAhCEdrzGA0KC2lzX2ZpbmlzaGVkUgppc0ZpbmlzaGVkEkQK'
    'EWZpbmlzaGVkX25vcm1hbGx5GAwgASgIQhfa8xgTChFmaW5pc2hlZF9ub3JtYWxseVIQZmluaX'
    'NoZWROb3JtYWxseRI+Cg9pbnN0YWxsYXRpb25faWQYDSABKAlCFdrzGBEKD2luc3RhbGxhdGlv'
    'bl9pZFIOaW5zdGFsbGF0aW9uSWQSNQoMaW5pdGlhdG9yX2lkGA4gASgDQhLa8xgOCgxpbml0aW'
    'F0b3JfaWRSC2luaXRpYXRvcklkEjIKC3RvdGFsX2J5dGVzGA8gASgDQhHa8xgNCgt0b3RhbF9i'
    'eXRlc1IKdG90YWxCeXRlczrBAdLzGLwBCgxtZXNzYWdlX21ldGESPwoSbWVzc2FnZV91bmZpbm'
    'lzaGVkEgRraW5kEgtpc19maW5pc2hlZBIKc2VudF9hdF9tcxIKcmVjb3JkX2tleRItChBtZXNz'
    'YWdlX3NlcXVlbmNlEg9jb252ZXJzYXRpb25faWQSBm1zZ19pZBgBEjwKDW1lc3NhZ2VfcmV0cn'
    'kSD2NvbnZlcnNhdGlvbl9pZBIJc2VuZGVyX2lkEg1jbGllbnRfbXNnX2lkGAE=');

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
    {'1': 'block_id', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'blockId'},
  ],
  '7': {},
};

/// Descriptor for `ModelGroupHint`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelGroupHintDescriptor = $convert.base64Decode(
    'Cg5Nb2RlbEdyb3VwSGludBIaCgJpZBgBIAEoCUIK2vMYBgoCaWQYAVICaWQSKQoIZ3JvdXBfaW'
    'QYAiABKAlCDtrzGAoKCGdyb3VwX2lkUgdncm91cElkEiMKBm1zZ19pZBgDIAEoA0IM2vMYCAoG'
    'bXNnX2lkUgVtc2dJZBIvCgpldmVudF90eXBlGAQgASgJQhDa8xgMCgpldmVudF90eXBlUglldm'
    'VudFR5cGUSKwoJZHVlX2F0X21zGAUgASgDQg/a8xgLCglkdWVfYXRfbXNSB2R1ZUF0TXMSNwoN'
    'YWZ0ZXJfdXNlcl9pZBgGIAEoA0IT2vMYDwoNYWZ0ZXJfdXNlcl9pZFILYWZ0ZXJVc2VySWQSKQ'
    'oIYmxvY2tfaWQYByABKANCDtrzGAoKCGJsb2NrX2lkUgdibG9ja0lkOjrS8xg2ChRtZXNzYWdl'
    'X2dyb3VwX291dGJveBIeChFtZXNzYWdlX2dyb3VwX2R1ZRIJZHVlX2F0X21z');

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

@$core.Deprecated('Use modelBlockDescriptor instead')
const ModelBlock$json = {
  '1': 'ModelBlock',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {
      '1': 'conversation_id',
      '3': 2,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'conversationId'
    },
    {'1': 'msg_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'msgId'},
    {'1': 'block_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'blockId'},
    {
      '1': 'client_block_id',
      '3': 5,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'clientBlockId'
    },
    {'1': 'fingerprint', '3': 6, '4': 1, '5': 9, '8': {}, '10': 'fingerprint'},
    {'1': 'kind', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'kind'},
    {'1': 'content', '3': 8, '4': 1, '5': 12, '8': {}, '10': 'content'},
    {'1': 'resource_id', '3': 9, '4': 1, '5': 9, '8': {}, '10': 'resourceId'},
    {'1': 'is_end', '3': 10, '4': 1, '5': 8, '8': {}, '10': 'isEnd'},
    {
      '1': 'created_at_ms',
      '3': 11,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'createdAtMs'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelBlock`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelBlockDescriptor = $convert.base64Decode(
    'CgpNb2RlbEJsb2NrEjEKCnJlY29yZF9rZXkYASABKAlCEtrzGA4KCnJlY29yZF9rZXkYAVIJcm'
    'Vjb3JkS2V5Ej4KD2NvbnZlcnNhdGlvbl9pZBgCIAEoA0IV2vMYEQoPY29udmVyc2F0aW9uX2lk'
    'Ug5jb252ZXJzYXRpb25JZBIjCgZtc2dfaWQYAyABKANCDNrzGAgKBm1zZ19pZFIFbXNnSWQSKQ'
    'oIYmxvY2tfaWQYBCABKANCDtrzGAoKCGJsb2NrX2lkUgdibG9ja0lkEj0KD2NsaWVudF9ibG9j'
    'a19pZBgFIAEoCUIV2vMYEQoPY2xpZW50X2Jsb2NrX2lkUg1jbGllbnRCbG9ja0lkEjMKC2Zpbm'
    'dlcnByaW50GAYgASgJQhHa8xgNCgtmaW5nZXJwcmludFILZmluZ2VycHJpbnQSHgoEa2luZBgH'
    'IAEoA0IK2vMYBgoEa2luZFIEa2luZBInCgdjb250ZW50GAggASgMQg3a8xgJCgdjb250ZW50Ug'
    'djb250ZW50EjIKC3Jlc291cmNlX2lkGAkgASgJQhHa8xgNCgtyZXNvdXJjZV9pZFIKcmVzb3Vy'
    'Y2VJZBIjCgZpc19lbmQYCiABKAhCDNrzGAgKBmlzX2VuZFIFaXNFbmQSNwoNY3JlYXRlZF9hdF'
    '9tcxgLIAEoA0IT2vMYDwoNY3JlYXRlZF9hdF9tc1ILY3JlYXRlZEF0TXM60gHS8xjNAQoTbWVz'
    'c2FnZV9tdWx0aV9ibG9jaxI1Cg5tZXNzYWdlX2Jsb2NrcxIPY29udmVyc2F0aW9uX2lkEgZtc2'
    'dfaWQSCGJsb2NrX2lkGAESQgoUbWVzc2FnZV9ibG9ja3NfcmV0cnkSD2NvbnZlcnNhdGlvbl9p'
    'ZBIGbXNnX2lkEg9jbGllbnRfYmxvY2tfaWQYARI7ChNtZXNzYWdlX2Jsb2NrX21lZGlhEg9jb2'
    '52ZXJzYXRpb25faWQSBm1zZ19pZBILcmVzb3VyY2VfaWQ=');

@$core.Deprecated('Use modelBotEventDescriptor instead')
const ModelBotEvent$json = {
  '1': 'ModelBotEvent',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'event_type', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'eventType'},
    {'1': 'payload', '3': 3, '4': 1, '5': 12, '8': {}, '10': 'payload'},
    {'1': 'due_at_ms', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'dueAtMs'},
  ],
  '7': {},
};

/// Descriptor for `ModelBotEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelBotEventDescriptor = $convert.base64Decode(
    'Cg1Nb2RlbEJvdEV2ZW50EjEKCnJlY29yZF9rZXkYASABKAlCEtrzGA4KCnJlY29yZF9rZXkYAV'
    'IJcmVjb3JkS2V5Ei8KCmV2ZW50X3R5cGUYAiABKAlCENrzGAwKCmV2ZW50X3R5cGVSCWV2ZW50'
    'VHlwZRInCgdwYXlsb2FkGAMgASgMQg3a8xgJCgdwYXlsb2FkUgdwYXlsb2FkEisKCWR1ZV9hdF'
    '9tcxgEIAEoA0IP2vMYCwoJZHVlX2F0X21zUgdkdWVBdE1zOjbS8xgyChJtZXNzYWdlX2JvdF9v'
    'dXRib3gSHAoPbWVzc2FnZV9ib3RfZHVlEglkdWVfYXRfbXM=');

@$core.Deprecated('Use modelPushRetryDescriptor instead')
const ModelPushRetry$json = {
  '1': 'ModelPushRetry',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'payload', '3': 2, '4': 1, '5': 12, '8': {}, '10': 'payload'},
  ],
  '7': {},
};

/// Descriptor for `ModelPushRetry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPushRetryDescriptor = $convert.base64Decode(
    'Cg5Nb2RlbFB1c2hSZXRyeRIaCgJpZBgBIAEoCUIK2vMYBgoCaWQYAVICaWQSJwoHcGF5bG9hZB'
    'gCIAEoDEIN2vMYCQoHcGF5bG9hZFIHcGF5bG9hZDoY0vMYFAoSbWVzc2FnZV9wdXNoX3JldHJ5');
