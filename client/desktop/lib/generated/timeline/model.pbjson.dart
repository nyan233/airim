// This is a generated file - do not edit.
//
// Generated from timeline/model.proto.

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

@$core.Deprecated('Use modelClockDescriptor instead')
const ModelClock$json = {
  '1': 'ModelClock',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'secret', '3': 2, '4': 1, '5': 12, '8': {}, '10': 'secret'},
    {'1': 'latest_seq', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'latestSeq'},
  ],
  '7': {},
};

/// Descriptor for `ModelClock`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelClockDescriptor = $convert.base64Decode(
    'CgpNb2RlbENsb2NrEjEKCnJlY29yZF9rZXkYASABKAlCEtrzGA4KCnJlY29yZF9rZXkYAVIJcm'
    'Vjb3JkS2V5EiQKBnNlY3JldBgCIAEoDEIM2vMYCAoGc2VjcmV0UgZzZWNyZXQSLwoKbGF0ZXN0'
    'X3NlcRgDIAEoA0IQ2vMYDAoKbGF0ZXN0X3NlcVIJbGF0ZXN0U2VxOhTS8xgQCg50aW1lbGluZV'
    '9jbG9jaw==');

@$core.Deprecated('Use modelAccountDescriptor instead')
const ModelAccount$json = {
  '1': 'ModelAccount',
  '2': [
    {'1': 'owner_id', '3': 1, '4': 1, '5': 3, '8': {}, '10': 'ownerId'},
    {
      '1': 'visibility_window',
      '3': 2,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'visibilityWindow'
    },
    {'1': 'version', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'version'},
    {
      '1': 'updated_at_ms',
      '3': 4,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'updatedAtMs'
    },
    {'1': 'latest_seq', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'latestSeq'},
    {'1': 'read_through', '3': 6, '4': 1, '5': 3, '8': {}, '10': 'readThrough'},
    {'1': 'revision', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'revision'},
  ],
  '7': {},
};

/// Descriptor for `ModelAccount`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelAccountDescriptor = $convert.base64Decode(
    'CgxNb2RlbEFjY291bnQSKwoIb3duZXJfaWQYASABKANCENrzGAwKCG93bmVyX2lkGAFSB293bm'
    'VySWQSRAoRdmlzaWJpbGl0eV93aW5kb3cYAiABKANCF9rzGBMKEXZpc2liaWxpdHlfd2luZG93'
    'UhB2aXNpYmlsaXR5V2luZG93EicKB3ZlcnNpb24YAyABKANCDdrzGAkKB3ZlcnNpb25SB3Zlcn'
    'Npb24SNwoNdXBkYXRlZF9hdF9tcxgEIAEoA0IT2vMYDwoNdXBkYXRlZF9hdF9tc1ILdXBkYXRl'
    'ZEF0TXMSLwoKbGF0ZXN0X3NlcRgFIAEoA0IQ2vMYDAoKbGF0ZXN0X3NlcVIJbGF0ZXN0U2VxEj'
    'UKDHJlYWRfdGhyb3VnaBgGIAEoA0IS2vMYDgoMcmVhZF90aHJvdWdoUgtyZWFkVGhyb3VnaBIq'
    'CghyZXZpc2lvbhgHIAEoA0IO2vMYCgoIcmV2aXNpb25SCHJldmlzaW9uOhfS8xgTChF0aW1lbG'
    'luZV9hY2NvdW50cw==');

@$core.Deprecated('Use modelPermissionDescriptor instead')
const ModelPermission$json = {
  '1': 'ModelPermission',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'owner_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'ownerId'},
    {'1': 'peer_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'peerId'},
    {'1': 'allow_view', '3': 4, '4': 1, '5': 8, '8': {}, '10': 'allowView'},
    {'1': 'version', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'version'},
    {
      '1': 'updated_at_ms',
      '3': 6,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'updatedAtMs'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelPermission`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPermissionDescriptor = $convert.base64Decode(
    'Cg9Nb2RlbFBlcm1pc3Npb24SMQoKcmVjb3JkX2tleRgBIAEoCUIS2vMYDgoKcmVjb3JkX2tleR'
    'gBUglyZWNvcmRLZXkSKQoIb3duZXJfaWQYAiABKANCDtrzGAoKCG93bmVyX2lkUgdvd25lcklk'
    'EiYKB3BlZXJfaWQYAyABKANCDdrzGAkKB3BlZXJfaWRSBnBlZXJJZBIvCgphbGxvd192aWV3GA'
    'QgASgIQhDa8xgMCgphbGxvd192aWV3UglhbGxvd1ZpZXcSJwoHdmVyc2lvbhgFIAEoA0IN2vMY'
    'CQoHdmVyc2lvblIHdmVyc2lvbhI3Cg11cGRhdGVkX2F0X21zGAYgASgDQhPa8xgPCg11cGRhdG'
    'VkX2F0X21zUgt1cGRhdGVkQXRNczpW0vMYUgoUdGltZWxpbmVfcGVybWlzc2lvbnMSOgoldGlt'
    'ZWxpbmVfcGVybWlzc2lvbnNfb3duZXJfaWRfcGVlcl9pZBIIb3duZXJfaWQSB3BlZXJfaWQ=');

@$core.Deprecated('Use modelPostDescriptor instead')
const ModelPost$json = {
  '1': 'ModelPost',
  '2': [
    {'1': 'post_id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'postId'},
    {'1': 'author_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'authorId'},
    {
      '1': 'published_at_ms',
      '3': 3,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'publishedAtMs'
    },
    {'1': 'sort_key', '3': 4, '4': 1, '5': 9, '8': {}, '10': 'sortKey'},
    {
      '1': 'published_seq',
      '3': 5,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'publishedSeq'
    },
    {
      '1': 'revoked_at_ms',
      '3': 6,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'revokedAtMs'
    },
    {'1': 'version', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'version'},
    {'1': 'content', '3': 8, '4': 1, '5': 12, '8': {}, '10': 'content'},
    {
      '1': 'interaction_seq',
      '3': 9,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'interactionSeq'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelPost`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelPostDescriptor = $convert.base64Decode(
    'CglNb2RlbFBvc3QSKAoHcG9zdF9pZBgBIAEoCUIP2vMYCwoHcG9zdF9pZBgBUgZwb3N0SWQSLA'
    'oJYXV0aG9yX2lkGAIgASgDQg/a8xgLCglhdXRob3JfaWRSCGF1dGhvcklkEj0KD3B1Ymxpc2hl'
    'ZF9hdF9tcxgDIAEoA0IV2vMYEQoPcHVibGlzaGVkX2F0X21zUg1wdWJsaXNoZWRBdE1zEikKCH'
    'NvcnRfa2V5GAQgASgJQg7a8xgKCghzb3J0X2tleVIHc29ydEtleRI4Cg1wdWJsaXNoZWRfc2Vx'
    'GAUgASgDQhPa8xgPCg1wdWJsaXNoZWRfc2VxUgxwdWJsaXNoZWRTZXESNwoNcmV2b2tlZF9hdF'
    '9tcxgGIAEoA0IT2vMYDwoNcmV2b2tlZF9hdF9tc1ILcmV2b2tlZEF0TXMSJwoHdmVyc2lvbhgH'
    'IAEoA0IN2vMYCQoHdmVyc2lvblIHdmVyc2lvbhInCgdjb250ZW50GAggASgMQg3a8xgJCgdjb2'
    '50ZW50Ugdjb250ZW50Ej4KD2ludGVyYWN0aW9uX3NlcRgJIAEoA0IV2vMYEQoPaW50ZXJhY3Rp'
    'b25fc2VxUg5pbnRlcmFjdGlvblNlcTpz0vMYbwoOdGltZWxpbmVfcG9zdHMSIwoXdGltZWxpbm'
    'VfcG9zdHNfc29ydF9rZXkSCHNvcnRfa2V5EjgKIXRpbWVsaW5lX3Bvc3RzX2F1dGhvcl9pZF9z'
    'b3J0X2tleRIJYXV0aG9yX2lkEghzb3J0X2tleQ==');

@$core.Deprecated('Use modelReferenceDescriptor instead')
const ModelReference$json = {
  '1': 'ModelReference',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'postId'},
    {'1': 'resource_id', '3': 3, '4': 1, '5': 9, '8': {}, '10': 'resourceId'},
    {'1': 'purpose', '3': 4, '4': 1, '5': 9, '8': {}, '10': 'purpose'},
    {'1': 'position', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'position'},
  ],
  '7': {},
};

/// Descriptor for `ModelReference`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelReferenceDescriptor = $convert.base64Decode(
    'Cg5Nb2RlbFJlZmVyZW5jZRIxCgpyZWNvcmRfa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2V5GA'
    'FSCXJlY29yZEtleRImCgdwb3N0X2lkGAIgASgJQg3a8xgJCgdwb3N0X2lkUgZwb3N0SWQSMgoL'
    'cmVzb3VyY2VfaWQYAyABKAlCEdrzGA0KC3Jlc291cmNlX2lkUgpyZXNvdXJjZUlkEicKB3B1cn'
    'Bvc2UYBCABKAlCDdrzGAkKB3B1cnBvc2VSB3B1cnBvc2USKgoIcG9zaXRpb24YBSABKANCDtrz'
    'GAoKCHBvc2l0aW9uUghwb3NpdGlvbjo30vMYMwoOdGltZWxpbmVfbWVkaWESIQoWdGltZWxpbm'
    'VfbWVkaWFfcG9zdF9pZBIHcG9zdF9pZA==');

@$core.Deprecated('Use modelInteractionDescriptor instead')
const ModelInteraction$json = {
  '1': 'ModelInteraction',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'postId'},
    {'1': 'actor_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'actorId'},
    {'1': 'kind', '3': 4, '4': 1, '5': 9, '8': {}, '10': 'kind'},
    {'1': 'seq', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'seq'},
    {
      '1': 'created_at_ms',
      '3': 6,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'createdAtMs'
    },
    {'1': 'content_text', '3': 7, '4': 1, '5': 9, '8': {}, '10': 'contentText'},
    {'1': 'active', '3': 8, '4': 1, '5': 8, '8': {}, '10': 'active'},
    {
      '1': 'notification_id',
      '3': 9,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'notificationId'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelInteraction`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelInteractionDescriptor = $convert.base64Decode(
    'ChBNb2RlbEludGVyYWN0aW9uEjEKCnJlY29yZF9rZXkYASABKAlCEtrzGA4KCnJlY29yZF9rZX'
    'kYAVIJcmVjb3JkS2V5EiYKB3Bvc3RfaWQYAiABKAlCDdrzGAkKB3Bvc3RfaWRSBnBvc3RJZBIp'
    'CghhY3Rvcl9pZBgDIAEoA0IO2vMYCgoIYWN0b3JfaWRSB2FjdG9ySWQSHgoEa2luZBgEIAEoCU'
    'IK2vMYBgoEa2luZFIEa2luZBIbCgNzZXEYBSABKANCCdrzGAUKA3NlcVIDc2VxEjcKDWNyZWF0'
    'ZWRfYXRfbXMYBiABKANCE9rzGA8KDWNyZWF0ZWRfYXRfbXNSC2NyZWF0ZWRBdE1zEjUKDGNvbn'
    'RlbnRfdGV4dBgHIAEoCUIS2vMYDgoMY29udGVudF90ZXh0Ugtjb250ZW50VGV4dBIkCgZhY3Rp'
    'dmUYCCABKAhCDNrzGAgKBmFjdGl2ZVIGYWN0aXZlEj4KD25vdGlmaWNhdGlvbl9pZBgJIAEoCU'
    'IV2vMYEQoPbm90aWZpY2F0aW9uX2lkUg5ub3RpZmljYXRpb25JZDpo0vMYZAoVdGltZWxpbmVf'
    'aW50ZXJhY3Rpb25zEksKLXRpbWVsaW5lX2ludGVyYWN0aW9uc19wb3N0X2lkX2tpbmRfYWN0aX'
    'ZlX3NlcRIHcG9zdF9pZBIEa2luZBIGYWN0aXZlEgNzZXE=');

@$core.Deprecated('Use modelNotificationDescriptor instead')
const ModelNotification$json = {
  '1': 'ModelNotification',
  '2': [
    {
      '1': 'notification_id',
      '3': 1,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'notificationId'
    },
    {'1': 'recipient_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'recipientId'},
    {'1': 'seq', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'seq'},
    {'1': 'post_id', '3': 4, '4': 1, '5': 9, '8': {}, '10': 'postId'},
    {'1': 'actor_id', '3': 5, '4': 1, '5': 3, '8': {}, '10': 'actorId'},
    {'1': 'kind', '3': 6, '4': 1, '5': 9, '8': {}, '10': 'kind'},
    {
      '1': 'interaction_key',
      '3': 7,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'interactionKey'
    },
    {
      '1': 'created_at_ms',
      '3': 8,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'createdAtMs'
    },
    {'1': 'active', '3': 9, '4': 1, '5': 8, '8': {}, '10': 'active'},
    {
      '1': 'friendship_version',
      '3': 10,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'friendshipVersion'
    },
    {
      '1': 'block_version',
      '3': 11,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'blockVersion'
    },
    {
      '1': 'permission_version',
      '3': 12,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'permissionVersion'
    },
  ],
  '7': {},
};

/// Descriptor for `ModelNotification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelNotificationDescriptor = $convert.base64Decode(
    'ChFNb2RlbE5vdGlmaWNhdGlvbhJACg9ub3RpZmljYXRpb25faWQYASABKAlCF9rzGBMKD25vdG'
    'lmaWNhdGlvbl9pZBgBUg5ub3RpZmljYXRpb25JZBI1CgxyZWNpcGllbnRfaWQYAiABKANCEtrz'
    'GA4KDHJlY2lwaWVudF9pZFILcmVjaXBpZW50SWQSGwoDc2VxGAMgASgDQgna8xgFCgNzZXFSA3'
    'NlcRImCgdwb3N0X2lkGAQgASgJQg3a8xgJCgdwb3N0X2lkUgZwb3N0SWQSKQoIYWN0b3JfaWQY'
    'BSABKANCDtrzGAoKCGFjdG9yX2lkUgdhY3RvcklkEh4KBGtpbmQYBiABKAlCCtrzGAYKBGtpbm'
    'RSBGtpbmQSPgoPaW50ZXJhY3Rpb25fa2V5GAcgASgJQhXa8xgRCg9pbnRlcmFjdGlvbl9rZXlS'
    'DmludGVyYWN0aW9uS2V5EjcKDWNyZWF0ZWRfYXRfbXMYCCABKANCE9rzGA8KDWNyZWF0ZWRfYX'
    'RfbXNSC2NyZWF0ZWRBdE1zEiQKBmFjdGl2ZRgJIAEoCEIM2vMYCAoGYWN0aXZlUgZhY3RpdmUS'
    'RwoSZnJpZW5kc2hpcF92ZXJzaW9uGAogASgDQhja8xgUChJmcmllbmRzaGlwX3ZlcnNpb25SEW'
    'ZyaWVuZHNoaXBWZXJzaW9uEjgKDWJsb2NrX3ZlcnNpb24YCyABKANCE9rzGA8KDWJsb2NrX3Zl'
    'cnNpb25SDGJsb2NrVmVyc2lvbhJHChJwZXJtaXNzaW9uX3ZlcnNpb24YDCABKANCGNrzGBQKEn'
    'Blcm1pc3Npb25fdmVyc2lvblIRcGVybWlzc2lvblZlcnNpb246hgHS8xiBAQoWdGltZWxpbmVf'
    'bm90aWZpY2F0aW9ucxI8Cid0aW1lbGluZV9ub3RpZmljYXRpb25zX3JlY2lwaWVudF9pZF9zZX'
    'ESDHJlY2lwaWVudF9pZBIDc2VxEikKHnRpbWVsaW5lX25vdGlmaWNhdGlvbnNfcG9zdF9pZBIH'
    'cG9zdF9pZA==');

@$core.Deprecated('Use modelOperationDescriptor instead')
const ModelOperation$json = {
  '1': 'ModelOperation',
  '2': [
    {'1': 'record_key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'recordKey'},
    {'1': 'fingerprint', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'fingerprint'},
    {'1': 'result', '3': 3, '4': 1, '5': 12, '8': {}, '10': 'result'},
  ],
  '7': {},
};

/// Descriptor for `ModelOperation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelOperationDescriptor = $convert.base64Decode(
    'Cg5Nb2RlbE9wZXJhdGlvbhIxCgpyZWNvcmRfa2V5GAEgASgJQhLa8xgOCgpyZWNvcmRfa2V5GA'
    'FSCXJlY29yZEtleRIzCgtmaW5nZXJwcmludBgCIAEoCUIR2vMYDQoLZmluZ2VycHJpbnRSC2Zp'
    'bmdlcnByaW50EiQKBnJlc3VsdBgDIAEoDEIM2vMYCAoGcmVzdWx0UgZyZXN1bHQ6GdLzGBUKE3'
    'RpbWVsaW5lX29wZXJhdGlvbnM=');

@$core.Deprecated('Use modelOutboxDescriptor instead')
const ModelOutbox$json = {
  '1': 'ModelOutbox',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'eventId'},
    {'1': 'event_type', '3': 2, '4': 1, '5': 9, '8': {}, '10': 'eventType'},
    {'1': 'recipient_id', '3': 3, '4': 1, '5': 3, '8': {}, '10': 'recipientId'},
    {'1': 'author_id', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'authorId'},
    {'1': 'post_id', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'postId'},
    {
      '1': 'notification_id',
      '3': 6,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'notificationId'
    },
    {'1': 'due_at_ms', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'dueAtMs'},
  ],
  '7': {},
};

/// Descriptor for `ModelOutbox`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelOutboxDescriptor = $convert.base64Decode(
    'CgtNb2RlbE91dGJveBIrCghldmVudF9pZBgBIAEoCUIQ2vMYDAoIZXZlbnRfaWQYAVIHZXZlbn'
    'RJZBIvCgpldmVudF90eXBlGAIgASgJQhDa8xgMCgpldmVudF90eXBlUglldmVudFR5cGUSNQoM'
    'cmVjaXBpZW50X2lkGAMgASgDQhLa8xgOCgxyZWNpcGllbnRfaWRSC3JlY2lwaWVudElkEiwKCW'
    'F1dGhvcl9pZBgEIAEoA0IP2vMYCwoJYXV0aG9yX2lkUghhdXRob3JJZBImCgdwb3N0X2lkGAUg'
    'ASgJQg3a8xgJCgdwb3N0X2lkUgZwb3N0SWQSPgoPbm90aWZpY2F0aW9uX2lkGAYgASgJQhXa8x'
    'gRCg9ub3RpZmljYXRpb25faWRSDm5vdGlmaWNhdGlvbklkEisKCWR1ZV9hdF9tcxgHIAEoA0IP'
    '2vMYCwoJZHVlX2F0X21zUgdkdWVBdE1zOj3S8xg5Cg90aW1lbGluZV9vdXRib3gSJgoZdGltZW'
    'xpbmVfb3V0Ym94X2R1ZV9hdF9tcxIJZHVlX2F0X21z');
