// This is a generated file - do not edit.
//
// Generated from bot/model.proto.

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

@$core.Deprecated('Use modelMerchantDescriptor instead')
const ModelMerchant$json = {
  '1': 'ModelMerchant',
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
    {'1': 'disabled', '3': 5, '4': 1, '5': 8, '8': {}, '10': 'disabled'},
    {'1': 'epoch', '3': 6, '4': 1, '5': 3, '8': {}, '10': 'epoch'},
  ],
  '7': {},
};

/// Descriptor for `ModelMerchant`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelMerchantDescriptor = $convert.base64Decode(
    'Cg1Nb2RlbE1lcmNoYW50EhwKAmlkGAEgASgDQgza8xgICgJpZBgBIAFSAmlkEicKB2FjY291bn'
    'QYAiABKAlCDdrzGAkKB2FjY291bnRSB2FjY291bnQSOAoNcGFzc3dvcmRfaGFzaBgDIAEoCUIT'
    '2vMYDwoNcGFzc3dvcmRfaGFzaFIMcGFzc3dvcmRIYXNoEh4KBG5hbWUYBCABKAlCCtrzGAYKBG'
    '5hbWVSBG5hbWUSKgoIZGlzYWJsZWQYBSABKAhCDtrzGAoKCGRpc2FibGVkUghkaXNhYmxlZBIh'
    'CgVlcG9jaBgGIAEoA0IL2vMYBwoFZXBvY2hSBWVwb2NoOjfS8xgzCg1ib3RfbWVyY2hhbnRzEi'
    'IKFWJvdF9tZXJjaGFudHNfYWNjb3VudBIHYWNjb3VudBgB');

@$core.Deprecated('Use modelSessionDescriptor instead')
const ModelSession$json = {
  '1': 'ModelSession',
  '2': [
    {'1': 'digest', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'digest'},
    {'1': 'merchant_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'merchantId'},
    {'1': 'epoch', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'epoch'},
    {'1': 'expires_at', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'expiresAt'},
  ],
  '7': {},
};

/// Descriptor for `ModelSession`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelSessionDescriptor = $convert.base64Decode(
    'CgxNb2RlbFNlc3Npb24SJgoGZGlnZXN0GAEgASgJQg7a8xgKCgZkaWdlc3QYAVIGZGlnZXN0Ej'
    'IKC21lcmNoYW50X2lkGAIgASgDQhHa8xgNCgttZXJjaGFudF9pZFIKbWVyY2hhbnRJZBIhCgVl'
    'cG9jaBgDIAEoA0IL2vMYBwoFZXBvY2hSBWVwb2NoEi8KCmV4cGlyZXNfYXQYBCABKANCENrzGA'
    'wKCmV4cGlyZXNfYXRSCWV4cGlyZXNBdDoS0vMYDgoMYm90X3Nlc3Npb25z');

@$core.Deprecated('Use modelBotDescriptor instead')
const ModelBot$json = {
  '1': 'ModelBot',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'username', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'username'},
    {'1': 'user_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'merchant_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'merchantId'},
    {'1': 'name', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'name'},
    {'1': 'description', '3': 6, '4': 1, '5': 9, '8': {}, '10': 'description'},
    {'1': 'avatar_url', '3': 7, '4': 1, '5': 9, '8': {}, '10': 'avatarUrl'},
    {'1': 'category', '3': 8, '4': 1, '5': 9, '8': {}, '10': 'category'},
    {'1': 'webhook_url', '3': 9, '4': 1, '5': 9, '8': {}, '10': 'webhookUrl'},
    {'1': 'token_hash', '3': 10, '4': 1, '5': 9, '8': {}, '10': 'tokenHash'},
    {'1': 'listed', '3': 11, '4': 1, '5': 8, '8': {}, '10': 'listed'},
    {'1': 'disabled', '3': 12, '4': 1, '5': 8, '8': {}, '10': 'disabled'},
    {'1': 'banned', '3': 13, '4': 1, '5': 8, '8': {}, '10': 'banned'},
    {'1': 'can_read_all', '3': 14, '4': 1, '5': 8, '8': {}, '10': 'canReadAll'},
    {
      '1': 'can_send_message',
      '3': 15,
      '4': 1,
      '5': 8,
      '8': {},
      '10': 'canSendMessage'
    },
    {'1': 'epoch', '3': 16, '4': 1, '5': 3, '8': {}, '10': 'epoch'},
    {'1': 'commands', '3': 17, '4': 1, '5': 12, '8': {}, '10': 'commands'},
    {'1': 'menu', '3': 18, '4': 1, '5': 12, '8': {}, '10': 'menu'},
  ],
  '7': {},
};

/// Descriptor for `ModelBot`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelBotDescriptor = $convert.base64Decode(
    'CghNb2RlbEJvdBIaCgJpZBgBIAEoCUIK2vMYBgoCaWQYAVICaWQSKgoIdXNlcm5hbWUYAiABKA'
    'lCDtrzGAoKCHVzZXJuYW1lUgh1c2VybmFtZRImCgd1c2VyX2lkGAMgASgDQg3a8xgJCgd1c2Vy'
    'X2lkUgZ1c2VySWQSMgoLbWVyY2hhbnRfaWQYBCABKANCEdrzGA0KC21lcmNoYW50X2lkUgptZX'
    'JjaGFudElkEh4KBG5hbWUYBSABKAlCCtrzGAYKBG5hbWVSBG5hbWUSMwoLZGVzY3JpcHRpb24Y'
    'BiABKAlCEdrzGA0KC2Rlc2NyaXB0aW9uUgtkZXNjcmlwdGlvbhIvCgphdmF0YXJfdXJsGAcgAS'
    'gJQhDa8xgMCgphdmF0YXJfdXJsUglhdmF0YXJVcmwSKgoIY2F0ZWdvcnkYCCABKAlCDtrzGAoK'
    'CGNhdGVnb3J5UghjYXRlZ29yeRIyCgt3ZWJob29rX3VybBgJIAEoCUIR2vMYDQoLd2ViaG9va1'
    '91cmxSCndlYmhvb2tVcmwSLwoKdG9rZW5faGFzaBgKIAEoCUIQ2vMYDAoKdG9rZW5faGFzaFIJ'
    'dG9rZW5IYXNoEiQKBmxpc3RlZBgLIAEoCEIM2vMYCAoGbGlzdGVkUgZsaXN0ZWQSKgoIZGlzYW'
    'JsZWQYDCABKAhCDtrzGAoKCGRpc2FibGVkUghkaXNhYmxlZBIkCgZiYW5uZWQYDSABKAhCDNrz'
    'GAgKBmJhbm5lZFIGYmFubmVkEjQKDGNhbl9yZWFkX2FsbBgOIAEoCEIS2vMYDgoMY2FuX3JlYW'
    'RfYWxsUgpjYW5SZWFkQWxsEkAKEGNhbl9zZW5kX21lc3NhZ2UYDyABKAhCFtrzGBIKEGNhbl9z'
    'ZW5kX21lc3NhZ2VSDmNhblNlbmRNZXNzYWdlEiEKBWVwb2NoGBAgASgDQgva8xgHCgVlcG9jaF'
    'IFZXBvY2gSKgoIY29tbWFuZHMYESABKAxCDtrzGAoKCGNvbW1hbmRzUghjb21tYW5kcxIeCgRt'
    'ZW51GBIgASgMQgra8xgGCgRtZW51UgRtZW51OnrS8xh2Cgxib3RfYWNjb3VudHMSGgoMYm90X3'
    'VzZXJuYW1lEgh1c2VybmFtZRgBEhUKCGJvdF91c2VyEgd1c2VyX2lkGAESGQoJYm90X3Rva2Vu'
    'Egp0b2tlbl9oYXNoGAESGAoJYm90X293bmVkEgttZXJjaGFudF9pZA==');

@$core.Deprecated('Use modelInviteDescriptor instead')
const ModelInvite$json = {
  '1': 'ModelInvite',
  '2': [
    {'1': 'digest', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'digest'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'botId'},
    {'1': 'scope', '3': 3, '4': 1, '5': 9, '8': {}, '10': 'scope'},
    {'1': 'max_uses', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'maxUses'},
    {'1': 'uses', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'uses'},
    {
      '1': 'expires_at_ms',
      '3': 6,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'expiresAtMs'
    },
    {'1': 'disabled', '3': 7, '4': 1, '5': 8, '8': {}, '10': 'disabled'},
  ],
  '7': {},
};

/// Descriptor for `ModelInvite`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelInviteDescriptor = $convert.base64Decode(
    'CgtNb2RlbEludml0ZRImCgZkaWdlc3QYASABKAlCDtrzGAoKBmRpZ2VzdBgBUgZkaWdlc3QSIw'
    'oGYm90X2lkGAIgASgJQgza8xgICgZib3RfaWRSBWJvdElkEiEKBXNjb3BlGAMgASgJQgva8xgH'
    'CgVzY29wZVIFc2NvcGUSKQoIbWF4X3VzZXMYBCABKANCDtrzGAoKCG1heF91c2VzUgdtYXhVc2'
    'VzEh4KBHVzZXMYBSABKANCCtrzGAYKBHVzZXNSBHVzZXMSNwoNZXhwaXJlc19hdF9tcxgGIAEo'
    'A0IT2vMYDwoNZXhwaXJlc19hdF9tc1ILZXhwaXJlc0F0TXMSKgoIZGlzYWJsZWQYByABKAhCDt'
    'rzGAoKCGRpc2FibGVkUghkaXNhYmxlZDoV0vMYEQoPYm90X2ludml0YXRpb25z');

@$core.Deprecated('Use modelInstallationDescriptor instead')
const ModelInstallation$json = {
  '1': 'ModelInstallation',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'bot_id', '3': 3, '4': 1, '5': 9, '8': {}, '10': 'botId'},
    {'1': 'target_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'targetId'},
    {'1': 'group_id', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'groupId'},
    {
      '1': 'conversation_id',
      '3': 6,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'conversationId'
    },
    {'1': 'mode', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'mode'},
    {
      '1': 'can_send_message',
      '3': 8,
      '4': 1,
      '5': 8,
      '8': {},
      '10': 'canSendMessage'
    },
    {'1': 'active', '3': 9, '4': 1, '5': 8, '8': {}, '10': 'active'},
    {'1': 'request_id', '3': 10, '4': 1, '5': 9, '8': {}, '10': 'requestId'},
    {'1': 'fingerprint', '3': 11, '4': 1, '5': 9, '8': {}, '10': 'fingerprint'},
    {
      '1': 'invite_digest',
      '3': 12,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'inviteDigest'
    },
    {'1': 'boundary', '3': 13, '4': 1, '5': 3, '8': {}, '10': 'boundary'},
    {'1': 'epoch', '3': 14, '4': 1, '5': 3, '8': {}, '10': 'epoch'},
    {
      '1': 'created_at_ms',
      '3': 15,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'createdAtMs'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelInstallation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelInstallationDescriptor = $convert.base64Decode(
    'ChFNb2RlbEluc3RhbGxhdGlvbhIxCgpyZWNvcmRfa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2'
    'V5GAFSCXJlY29yZEtleRIYCgJpZBgCIAEoCUII2vMYBAoCaWRSAmlkEiMKBmJvdF9pZBgDIAEo'
    'CUIM2vMYCAoGYm90X2lkUgVib3RJZBIsCgl0YXJnZXRfaWQYBCABKANCD9rzGAsKCXRhcmdldF'
    '9pZFIIdGFyZ2V0SWQSKQoIZ3JvdXBfaWQYBSABKAlCDtrzGAoKCGdyb3VwX2lkUgdncm91cElk'
    'Ej4KD2NvbnZlcnNhdGlvbl9pZBgGIAEoCUIV2vMYEQoPY29udmVyc2F0aW9uX2lkUg5jb252ZX'
    'JzYXRpb25JZBIeCgRtb2RlGAcgASgDQgra8xgGCgRtb2RlUgRtb2RlEkAKEGNhbl9zZW5kX21l'
    'c3NhZ2UYCCABKAhCFtrzGBIKEGNhbl9zZW5kX21lc3NhZ2VSDmNhblNlbmRNZXNzYWdlEiQKBm'
    'FjdGl2ZRgJIAEoCEIM2vMYCAoGYWN0aXZlUgZhY3RpdmUSLwoKcmVxdWVzdF9pZBgKIAEoCUIQ'
    '2vMYDAoKcmVxdWVzdF9pZFIJcmVxdWVzdElkEjMKC2ZpbmdlcnByaW50GAsgASgJQhHa8xgNCg'
    'tmaW5nZXJwcmludFILZmluZ2VycHJpbnQSOAoNaW52aXRlX2RpZ2VzdBgMIAEoCUIT2vMYDwoN'
    'aW52aXRlX2RpZ2VzdFIMaW52aXRlRGlnZXN0EioKCGJvdW5kYXJ5GA0gASgDQg7a8xgKCghib3'
    'VuZGFyeVIIYm91bmRhcnkSIQoFZXBvY2gYDiABKANCC9rzGAcKBWVwb2NoUgVlcG9jaBI3Cg1j'
    'cmVhdGVkX2F0X21zGA8gASgDQhPa8xgPCg1jcmVhdGVkX2F0X21zUgtjcmVhdGVkQXRNczqBAd'
    'LzGH0KEWJvdF9pbnN0YWxsYXRpb25zEhYKDmJvdF9pbnN0YWxsX2lkEgJpZBgBEiEKCmJvdF90'
    'YXJnZXQSCGdyb3VwX2lkEgl0YXJnZXRfaWQSLQoQYm90X2NvbnZlcnNhdGlvbhIGYm90X2lkEg'
    '9jb252ZXJzYXRpb25faWQYAQ==');

@$core.Deprecated('Use modelDeliveryDescriptor instead')
const ModelDelivery$json = {
  '1': 'ModelDelivery',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'event_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'eventId'},
    {'1': 'event_type', '3': 3, '4': 1, '5': 9, '8': {}, '10': 'eventType'},
    {
      '1': 'installation_id',
      '3': 4,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'installationId'
    },
    {'1': 'bot_id', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'botId'},
    {'1': 'bot_epoch', '3': 6, '4': 1, '5': 3, '8': {}, '10': 'botEpoch'},
    {
      '1': 'merchant_epoch',
      '3': 7,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'merchantEpoch'
    },
    {
      '1': 'permission_epoch',
      '3': 8,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'permissionEpoch'
    },
    {'1': 'actor_id', '3': 9, '4': 1, '5': 3, '8': {}, '10': 'actorId'},
    {'1': 'msg_id', '3': 10, '4': 1, '5': 3, '8': {}, '10': 'msgId'},
    {'1': 'event_time', '3': 11, '4': 1, '5': 3, '8': {}, '10': 'eventTime'},
    {'1': 'payload', '3': 12, '4': 1, '5': 12, '8': {}, '10': 'payload'},
    {'1': 'state', '3': 13, '4': 1, '5': 9, '8': {}, '10': 'state'},
    {'1': 'attempts', '3': 14, '4': 1, '5': 3, '8': {}, '10': 'attempts'},
    {'1': 'due_at_ms', '3': 15, '4': 1, '5': 3, '8': {}, '10': 'dueAtMs'},
    {'1': 'stream_key', '3': 16, '4': 1, '5': 9, '8': {}, '10': 'streamKey'},
  ],
  '7': {},
};

/// Descriptor for `ModelDelivery`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelDeliveryDescriptor = $convert.base64Decode(
    'Cg1Nb2RlbERlbGl2ZXJ5EjEKCnJlY29yZF9rZXkYASABKAlCEtrzGA4KCnJlY29yZF9rZXkYAV'
    'IJcmVjb3JkS2V5EikKCGV2ZW50X2lkGAIgASgJQg7a8xgKCghldmVudF9pZFIHZXZlbnRJZBIv'
    'CgpldmVudF90eXBlGAMgASgJQhDa8xgMCgpldmVudF90eXBlUglldmVudFR5cGUSPgoPaW5zdG'
    'FsbGF0aW9uX2lkGAQgASgJQhXa8xgRCg9pbnN0YWxsYXRpb25faWRSDmluc3RhbGxhdGlvbklk'
    'EiMKBmJvdF9pZBgFIAEoCUIM2vMYCAoGYm90X2lkUgVib3RJZBIsCglib3RfZXBvY2gYBiABKA'
    'NCD9rzGAsKCWJvdF9lcG9jaFIIYm90RXBvY2gSOwoObWVyY2hhbnRfZXBvY2gYByABKANCFNrz'
    'GBAKDm1lcmNoYW50X2Vwb2NoUg1tZXJjaGFudEVwb2NoEkEKEHBlcm1pc3Npb25fZXBvY2gYCC'
    'ABKANCFtrzGBIKEHBlcm1pc3Npb25fZXBvY2hSD3Blcm1pc3Npb25FcG9jaBIpCghhY3Rvcl9p'
    'ZBgJIAEoA0IO2vMYCgoIYWN0b3JfaWRSB2FjdG9ySWQSIwoGbXNnX2lkGAogASgDQgza8xgICg'
    'Ztc2dfaWRSBW1zZ0lkEi8KCmV2ZW50X3RpbWUYCyABKANCENrzGAwKCmV2ZW50X3RpbWVSCWV2'
    'ZW50VGltZRInCgdwYXlsb2FkGAwgASgMQg3a8xgJCgdwYXlsb2FkUgdwYXlsb2FkEiEKBXN0YX'
    'RlGA0gASgJQgva8xgHCgVzdGF0ZVIFc3RhdGUSKgoIYXR0ZW1wdHMYDiABKANCDtrzGAoKCGF0'
    'dGVtcHRzUghhdHRlbXB0cxIrCglkdWVfYXRfbXMYDyABKANCD9rzGAsKCWR1ZV9hdF9tc1IHZH'
    'VlQXRNcxIvCgpzdHJlYW1fa2V5GBAgASgJQhDa8xgMCgpzdHJlYW1fa2V5UglzdHJlYW1LZXk6'
    'a9LzGGcKDmJvdF9kZWxpdmVyaWVzEhsKB2JvdF9kdWUSBXN0YXRlEglkdWVfYXRfbXMSFwoJYm'
    '90X3JlcGx5EgpzdHJlYW1fa2V5Eh8KCWJvdF9hdWRpdBIGYm90X2lkEgpldmVudF90aW1l');

@$core.Deprecated('Use modelStreamDescriptor instead')
const ModelStream$json = {
  '1': 'ModelStream',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'botId'},
    {
      '1': 'installation_id',
      '3': 3,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'installationId'
    },
    {'1': 'msg_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'msgId'},
    {
      '1': 'last_block_id',
      '3': 5,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'lastBlockId'
    },
    {'1': 'ended', '3': 6, '4': 1, '5': 8, '8': {}, '10': 'ended'},
    {
      '1': 'permission_epoch',
      '3': 7,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'permissionEpoch'
    },
    {'1': 'bot_epoch', '3': 8, '4': 1, '5': 3, '8': {}, '10': 'botEpoch'},
    {
      '1': 'merchant_epoch',
      '3': 9,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'merchantEpoch'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelStream`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelStreamDescriptor = $convert.base64Decode(
    'CgtNb2RlbFN0cmVhbRIaCgJpZBgBIAEoCUIK2vMYBgoCaWQYAVICaWQSIwoGYm90X2lkGAIgAS'
    'gJQgza8xgICgZib3RfaWRSBWJvdElkEj4KD2luc3RhbGxhdGlvbl9pZBgDIAEoCUIV2vMYEQoP'
    'aW5zdGFsbGF0aW9uX2lkUg5pbnN0YWxsYXRpb25JZBIjCgZtc2dfaWQYBCABKANCDNrzGAgKBm'
    '1zZ19pZFIFbXNnSWQSNwoNbGFzdF9ibG9ja19pZBgFIAEoA0IT2vMYDwoNbGFzdF9ibG9ja19p'
    'ZFILbGFzdEJsb2NrSWQSIQoFZW5kZWQYBiABKAhCC9rzGAcKBWVuZGVkUgVlbmRlZBJBChBwZX'
    'JtaXNzaW9uX2Vwb2NoGAcgASgDQhba8xgSChBwZXJtaXNzaW9uX2Vwb2NoUg9wZXJtaXNzaW9u'
    'RXBvY2gSLAoJYm90X2Vwb2NoGAggASgDQg/a8xgLCglib3RfZXBvY2hSCGJvdEVwb2NoEjsKDm'
    '1lcmNoYW50X2Vwb2NoGAkgASgDQhTa8xgQCg5tZXJjaGFudF9lcG9jaFINbWVyY2hhbnRFcG9j'
    'aDoR0vMYDQoLYm90X3N0cmVhbXM=');

@$core.Deprecated('Use modelResourceDescriptor instead')
const ModelResource$json = {
  '1': 'ModelResource',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'botId'},
    {'1': 'resource_id', '3': 3, '4': 1, '5': 9, '8': {}, '10': 'resourceId'},
  ],
  '7': {},
};

/// Descriptor for `ModelResource`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelResourceDescriptor = $convert.base64Decode(
    'Cg1Nb2RlbFJlc291cmNlEhoKAmlkGAEgASgJQgra8xgGCgJpZBgBUgJpZBIjCgZib3RfaWQYAi'
    'ABKAlCDNrzGAgKBmJvdF9pZFIFYm90SWQSMgoLcmVzb3VyY2VfaWQYAyABKAlCEdrzGA0KC3Jl'
    'c291cmNlX2lkUgpyZXNvdXJjZUlkOhPS8xgPCg1ib3RfcmVzb3VyY2Vz');
