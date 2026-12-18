// This is a generated file - do not edit.
//
// Generated from contact/model.proto.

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

@$core.Deprecated('Use modelPairDescriptor instead')
const ModelPair$json = {
  '1': 'ModelPair',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {'1': 'low_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'lowId'},
    {'1': 'high_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'highId'},
    {'1': 'requested_by', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'requestedBy'},
    {
      '1': 'application_version',
      '3': 5,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'applicationVersion'
    },
    {'1': 'state', '3': 6, '4': 1, '5': 3, '8': {}, '10': 'state'},
    {'1': 'low_remark', '3': 7, '4': 1, '5': 9, '8': {}, '10': 'lowRemark'},
    {'1': 'low_label', '3': 8, '4': 1, '5': 9, '8': {}, '10': 'lowLabel'},
    {'1': 'high_remark', '3': 9, '4': 1, '5': 9, '8': {}, '10': 'highRemark'},
    {'1': 'high_label', '3': 10, '4': 1, '5': 9, '8': {}, '10': 'highLabel'},
    {
      '1': 'applied_at_ms',
      '3': 11,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'appliedAtMs'
    },
    {
      '1': 'expires_at_ms',
      '3': 12,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'expiresAtMs'
    },
    {
      '1': 'accepted_at_ms',
      '3': 13,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'acceptedAtMs'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelPair`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPairDescriptor = $convert.base64Decode(
    'CglNb2RlbFBhaXISJAoDa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2V5GAFSA2tleRIjCgZsb3'
    'dfaWQYAiABKANCDNrzGAgKBmxvd19pZFIFbG93SWQSJgoHaGlnaF9pZBgDIAEoA0IN2vMYCQoH'
    'aGlnaF9pZFIGaGlnaElkEjUKDHJlcXVlc3RlZF9ieRgEIAEoA0IS2vMYDgoMcmVxdWVzdGVkX2'
    'J5UgtyZXF1ZXN0ZWRCeRJKChNhcHBsaWNhdGlvbl92ZXJzaW9uGAUgASgDQhna8xgVChNhcHBs'
    'aWNhdGlvbl92ZXJzaW9uUhJhcHBsaWNhdGlvblZlcnNpb24SIQoFc3RhdGUYBiABKANCC9rzGA'
    'cKBXN0YXRlUgVzdGF0ZRIvCgpsb3dfcmVtYXJrGAcgASgJQhDa8xgMCgpsb3dfcmVtYXJrUgls'
    'b3dSZW1hcmsSLAoJbG93X2xhYmVsGAggASgJQg/a8xgLCglsb3dfbGFiZWxSCGxvd0xhYmVsEj'
    'IKC2hpZ2hfcmVtYXJrGAkgASgJQhHa8xgNCgtoaWdoX3JlbWFya1IKaGlnaFJlbWFyaxIvCgpo'
    'aWdoX2xhYmVsGAogASgJQhDa8xgMCgpoaWdoX2xhYmVsUgloaWdoTGFiZWwSNwoNYXBwbGllZF'
    '9hdF9tcxgLIAEoA0IT2vMYDwoNYXBwbGllZF9hdF9tc1ILYXBwbGllZEF0TXMSNwoNZXhwaXJl'
    'c19hdF9tcxgMIAEoA0IT2vMYDwoNZXhwaXJlc19hdF9tc1ILZXhwaXJlc0F0TXMSOgoOYWNjZX'
    'B0ZWRfYXRfbXMYDSABKANCFNrzGBAKDmFjY2VwdGVkX2F0X21zUgxhY2NlcHRlZEF0TXM6YtLz'
    'GF4KDWNvbnRhY3RfcGFpcnMSJQoLY29udGFjdF9sb3cSBmxvd19pZBIFc3RhdGUSB2hpZ2hfaW'
    'QSJgoMY29udGFjdF9oaWdoEgdoaWdoX2lkEgVzdGF0ZRIGbG93X2lk');

@$core.Deprecated('Use modelOutboxDescriptor instead')
const ModelOutbox$json = {
  '1': 'ModelOutbox',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'userId'},
    {'1': 'peer_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'peerId'},
    {'1': 'due_at_ms', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'dueAtMs'},
    {'1': 'event_type', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'eventType'},
    {
      '1': 'application_version',
      '3': 6,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'applicationVersion'
    },
    {
      '1': 'accepted_at_ms',
      '3': 7,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'acceptedAtMs'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelOutbox`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelOutboxDescriptor = $convert.base64Decode(
    'CgtNb2RlbE91dGJveBIaCgJpZBgBIAEoCUIK2vMYBgoCaWQYAVICaWQSJgoHdXNlcl9pZBgCIA'
    'EoA0IN2vMYCQoHdXNlcl9pZFIGdXNlcklkEiYKB3BlZXJfaWQYAyABKANCDdrzGAkKB3BlZXJf'
    'aWRSBnBlZXJJZBIrCglkdWVfYXRfbXMYBCABKANCD9rzGAsKCWR1ZV9hdF9tc1IHZHVlQXRNcx'
    'IvCgpldmVudF90eXBlGAUgASgJQhDa8xgMCgpldmVudF90eXBlUglldmVudFR5cGUSSgoTYXBw'
    'bGljYXRpb25fdmVyc2lvbhgGIAEoA0IZ2vMYFQoTYXBwbGljYXRpb25fdmVyc2lvblISYXBwbG'
    'ljYXRpb25WZXJzaW9uEjoKDmFjY2VwdGVkX2F0X21zGAcgASgDQhTa8xgQCg5hY2NlcHRlZF9h'
    'dF9tc1IMYWNjZXB0ZWRBdE1zOjXS8xgxCg5jb250YWN0X291dGJveBIfChJjb250YWN0X291dG'
    'JveF9kdWUSCWR1ZV9hdF9tcw==');

@$core.Deprecated('Use modelApplicationRequestDescriptor instead')
const ModelApplicationRequest$json = {
  '1': 'ModelApplicationRequest',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'contact_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'contactId'},
    {'1': 'result', '3': 3, '4': 1, '5': 12, '8': {}, '10': 'result'},
  ],
  '7': {},
};

/// Descriptor for `ModelApplicationRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelApplicationRequestDescriptor = $convert.base64Decode(
    'ChdNb2RlbEFwcGxpY2F0aW9uUmVxdWVzdBIxCgpyZWNvcmRfa2V5GAEgASgJQhLa8xgOCgpyZW'
    'NvcmRfa2V5GAFSCXJlY29yZEtleRIvCgpjb250YWN0X2lkGAIgASgDQhDa8xgMCgpjb250YWN0'
    'X2lkUgljb250YWN0SWQSJAoGcmVzdWx0GAMgASgMQgza8xgICgZyZXN1bHRSBnJlc3VsdDoi0v'
    'MYHgocY29udGFjdF9hcHBsaWNhdGlvbl9yZXF1ZXN0cw==');
