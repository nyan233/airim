// This is a generated file - do not edit.
//
// Generated from call/api.proto.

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

import '../common/error.pbjson.dart' as $0;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'CALL_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'CALL_INVALID_ARGUMENT', '2': 10000},
    {'1': 'CALL_FORBIDDEN', '2': 10001},
    {'1': 'CALL_BUSY', '2': 10002},
    {'1': 'CALL_NOT_FOUND', '2': 10003},
    {'1': 'CALL_CONFLICT', '2': 10004},
    {'1': 'CALL_SIGNAL_ORDER', '2': 10005},
  ],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSHwobQ0FMTF9FUlJPUl9DT0RFX1VOU1BFQ0lGSUVEEAASGgoVQ0FMTF9JTl'
    'ZBTElEX0FSR1VNRU5UEJBOEhMKDkNBTExfRk9SQklEREVOEJFOEg4KCUNBTExfQlVTWRCSThIT'
    'Cg5DQUxMX05PVF9GT1VORBCTThISCg1DQUxMX0NPTkZMSUNUEJROEhYKEUNBTExfU0lHTkFMX0'
    '9SREVSEJVO');

@$core.Deprecated('Use phaseDescriptor instead')
const Phase$json = {
  '1': 'Phase',
  '2': [
    {'1': 'PHASE_UNSPECIFIED', '2': 0},
    {'1': 'RINGING', '2': 1},
    {'1': 'CONNECTING', '2': 2},
    {'1': 'CONNECTED', '2': 3},
    {'1': 'ENDED', '2': 4},
  ],
};

/// Descriptor for `Phase`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List phaseDescriptor = $convert.base64Decode(
    'CgVQaGFzZRIVChFQSEFTRV9VTlNQRUNJRklFRBAAEgsKB1JJTkdJTkcQARIOCgpDT05ORUNUSU'
    '5HEAISDQoJQ09OTkVDVEVEEAMSCQoFRU5ERUQQBA==');

@$core.Deprecated('Use reasonDescriptor instead')
const Reason$json = {
  '1': 'Reason',
  '2': [
    {'1': 'REASON_UNSPECIFIED', '2': 0},
    {'1': 'CANCELLED', '2': 1},
    {'1': 'DECLINED', '2': 2},
    {'1': 'MISSED', '2': 3},
    {'1': 'FAILED', '2': 4},
    {'1': 'COMPLETED', '2': 5},
    {'1': 'BUSY', '2': 6},
  ],
};

/// Descriptor for `Reason`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List reasonDescriptor = $convert.base64Decode(
    'CgZSZWFzb24SFgoSUkVBU09OX1VOU1BFQ0lGSUVEEAASDQoJQ0FOQ0VMTEVEEAESDAoIREVDTE'
    'lORUQQAhIKCgZNSVNTRUQQAxIKCgZGQUlMRUQQBBINCglDT01QTEVURUQQBRIICgRCVVNZEAY=');

@$core.Deprecated('Use signalKindDescriptor instead')
const SignalKind$json = {
  '1': 'SignalKind',
  '2': [
    {'1': 'SIGNAL_UNSPECIFIED', '2': 0},
    {'1': 'OFFER', '2': 1},
    {'1': 'ANSWER', '2': 2},
    {'1': 'ICE', '2': 3},
  ],
};

/// Descriptor for `SignalKind`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List signalKindDescriptor = $convert.base64Decode(
    'CgpTaWduYWxLaW5kEhYKElNJR05BTF9VTlNQRUNJRklFRBAAEgkKBU9GRkVSEAESCgoGQU5TV0'
    'VSEAISBwoDSUNFEAM=');

@$core.Deprecated('Use callDescriptor instead')
const Call$json = {
  '1': 'Call',
  '2': [
    {'1': 'call_id', '3': 1, '4': 1, '5': 9, '10': 'callId'},
    {'1': 'caller_id', '3': 2, '4': 1, '5': 3, '10': 'callerId'},
    {'1': 'callee_id', '3': 3, '4': 1, '5': 3, '10': 'calleeId'},
    {'1': 'video', '3': 4, '4': 1, '5': 8, '10': 'video'},
    {
      '1': 'phase',
      '3': 5,
      '4': 1,
      '5': 14,
      '6': '.airim.call.Phase',
      '10': 'phase'
    },
    {
      '1': 'reason',
      '3': 6,
      '4': 1,
      '5': 14,
      '6': '.airim.call.Reason',
      '10': 'reason'
    },
    {'1': 'version', '3': 7, '4': 1, '5': 3, '10': 'version'},
    {'1': 'created_at_ms', '3': 8, '4': 1, '5': 3, '10': 'createdAtMs'},
    {'1': 'connected_at_ms', '3': 9, '4': 1, '5': 3, '10': 'connectedAtMs'},
    {'1': 'ended_at_ms', '3': 10, '4': 1, '5': 3, '10': 'endedAtMs'},
    {'1': 'expires_at_ms', '3': 11, '4': 1, '5': 3, '10': 'expiresAtMs'},
    {'1': 'generation', '3': 12, '4': 1, '5': 13, '10': 'generation'},
  ],
};

/// Descriptor for `Call`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List callDescriptor = $convert.base64Decode(
    'CgRDYWxsEhcKB2NhbGxfaWQYASABKAlSBmNhbGxJZBIbCgljYWxsZXJfaWQYAiABKANSCGNhbG'
    'xlcklkEhsKCWNhbGxlZV9pZBgDIAEoA1IIY2FsbGVlSWQSFAoFdmlkZW8YBCABKAhSBXZpZGVv'
    'EicKBXBoYXNlGAUgASgOMhEuYWlyaW0uY2FsbC5QaGFzZVIFcGhhc2USKgoGcmVhc29uGAYgAS'
    'gOMhIuYWlyaW0uY2FsbC5SZWFzb25SBnJlYXNvbhIYCgd2ZXJzaW9uGAcgASgDUgd2ZXJzaW9u'
    'EiIKDWNyZWF0ZWRfYXRfbXMYCCABKANSC2NyZWF0ZWRBdE1zEiYKD2Nvbm5lY3RlZF9hdF9tcx'
    'gJIAEoA1INY29ubmVjdGVkQXRNcxIeCgtlbmRlZF9hdF9tcxgKIAEoA1IJZW5kZWRBdE1zEiIK'
    'DWV4cGlyZXNfYXRfbXMYCyABKANSC2V4cGlyZXNBdE1zEh4KCmdlbmVyYXRpb24YDCABKA1SCm'
    'dlbmVyYXRpb24=');

@$core.Deprecated('Use inviteRequestDescriptor instead')
const InviteRequest$json = {
  '1': 'InviteRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'video', '3': 3, '4': 1, '5': 8, '10': 'video'},
    {'1': 'request_id', '3': 4, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `InviteRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List inviteRequestDescriptor = $convert.base64Decode(
    'Cg1JbnZpdGVSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIXCg'
    'dwZWVyX2lkGAIgASgDUgZwZWVySWQSFAoFdmlkZW8YAyABKAhSBXZpZGVvEh0KCnJlcXVlc3Rf'
    'aWQYBCABKAlSCXJlcXVlc3RJZA==');

@$core.Deprecated('Use actionRequestDescriptor instead')
const ActionRequest$json = {
  '1': 'ActionRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'call_id', '3': 2, '4': 1, '5': 9, '10': 'callId'},
  ],
};

/// Descriptor for `ActionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List actionRequestDescriptor = $convert.base64Decode(
    'Cg1BY3Rpb25SZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIXCg'
    'djYWxsX2lkGAIgASgJUgZjYWxsSWQ=');

@$core.Deprecated('Use candidateDescriptor instead')
const Candidate$json = {
  '1': 'Candidate',
  '2': [
    {'1': 'candidate', '3': 1, '4': 1, '5': 9, '10': 'candidate'},
    {'1': 'mid', '3': 2, '4': 1, '5': 9, '10': 'mid'},
    {'1': 'index', '3': 3, '4': 1, '5': 5, '10': 'index'},
  ],
};

/// Descriptor for `Candidate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List candidateDescriptor = $convert.base64Decode(
    'CglDYW5kaWRhdGUSHAoJY2FuZGlkYXRlGAEgASgJUgljYW5kaWRhdGUSEAoDbWlkGAIgASgJUg'
    'NtaWQSFAoFaW5kZXgYAyABKAVSBWluZGV4');

@$core.Deprecated('Use signalDescriptor instead')
const Signal$json = {
  '1': 'Signal',
  '2': [
    {
      '1': 'kind',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.airim.call.SignalKind',
      '10': 'kind'
    },
    {'1': 'generation', '3': 2, '4': 1, '5': 13, '10': 'generation'},
    {'1': 'seq', '3': 3, '4': 1, '5': 13, '10': 'seq'},
    {'1': 'sdp', '3': 4, '4': 1, '5': 9, '10': 'sdp'},
    {
      '1': 'candidates',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.airim.call.Candidate',
      '10': 'candidates'
    },
    {'1': 'complete', '3': 6, '4': 1, '5': 8, '10': 'complete'},
  ],
};

/// Descriptor for `Signal`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List signalDescriptor = $convert.base64Decode(
    'CgZTaWduYWwSKgoEa2luZBgBIAEoDjIWLmFpcmltLmNhbGwuU2lnbmFsS2luZFIEa2luZBIeCg'
    'pnZW5lcmF0aW9uGAIgASgNUgpnZW5lcmF0aW9uEhAKA3NlcRgDIAEoDVIDc2VxEhAKA3NkcBgE'
    'IAEoCVIDc2RwEjUKCmNhbmRpZGF0ZXMYBSADKAsyFS5haXJpbS5jYWxsLkNhbmRpZGF0ZVIKY2'
    'FuZGlkYXRlcxIaCghjb21wbGV0ZRgGIAEoCFIIY29tcGxldGU=');

@$core.Deprecated('Use signalRequestDescriptor instead')
const SignalRequest$json = {
  '1': 'SignalRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'call_id', '3': 2, '4': 1, '5': 9, '10': 'callId'},
    {
      '1': 'signal',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.call.Signal',
      '10': 'signal'
    },
  ],
};

/// Descriptor for `SignalRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List signalRequestDescriptor = $convert.base64Decode(
    'Cg1TaWduYWxSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIXCg'
    'djYWxsX2lkGAIgASgJUgZjYWxsSWQSKgoGc2lnbmFsGAMgASgLMhIuYWlyaW0uY2FsbC5TaWdu'
    'YWxSBnNpZ25hbA==');

@$core.Deprecated('Use syncRequestDescriptor instead')
const SyncRequest$json = {
  '1': 'SyncRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'call_id', '3': 2, '4': 1, '5': 9, '10': 'callId'},
    {'1': 'generation', '3': 3, '4': 1, '5': 13, '10': 'generation'},
    {'1': 'after_seq', '3': 4, '4': 1, '5': 13, '10': 'afterSeq'},
    {'1': 'ringing', '3': 5, '4': 1, '5': 8, '10': 'ringing'},
    {'1': 'connected', '3': 6, '4': 1, '5': 8, '10': 'connected'},
  ],
};

/// Descriptor for `SyncRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List syncRequestDescriptor = $convert.base64Decode(
    'CgtTeW5jUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFwoHY2'
    'FsbF9pZBgCIAEoCVIGY2FsbElkEh4KCmdlbmVyYXRpb24YAyABKA1SCmdlbmVyYXRpb24SGwoJ'
    'YWZ0ZXJfc2VxGAQgASgNUghhZnRlclNlcRIYCgdyaW5naW5nGAUgASgIUgdyaW5naW5nEhwKCW'
    'Nvbm5lY3RlZBgGIAEoCFIJY29ubmVjdGVk');

@$core.Deprecated('Use updateDescriptor instead')
const Update$json = {
  '1': 'Update',
  '2': [
    {
      '1': 'call',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.call.Call',
      '10': 'call'
    },
    {
      '1': 'answered_elsewhere',
      '3': 2,
      '4': 1,
      '5': 8,
      '10': 'answeredElsewhere'
    },
    {
      '1': 'signals',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.call.Signal',
      '10': 'signals'
    },
  ],
};

/// Descriptor for `Update`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateDescriptor = $convert.base64Decode(
    'CgZVcGRhdGUSJAoEY2FsbBgBIAEoCzIQLmFpcmltLmNhbGwuQ2FsbFIEY2FsbBItChJhbnN3ZX'
    'JlZF9lbHNld2hlcmUYAiABKAhSEWFuc3dlcmVkRWxzZXdoZXJlEiwKB3NpZ25hbHMYAyADKAsy'
    'Ei5haXJpbS5jYWxsLlNpZ25hbFIHc2lnbmFscw==');

@$core.Deprecated('Use iceServerDescriptor instead')
const IceServer$json = {
  '1': 'IceServer',
  '2': [
    {'1': 'urls', '3': 1, '4': 3, '5': 9, '10': 'urls'},
    {'1': 'username', '3': 2, '4': 1, '5': 9, '10': 'username'},
    {'1': 'credential', '3': 3, '4': 1, '5': 9, '10': 'credential'},
  ],
};

/// Descriptor for `IceServer`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List iceServerDescriptor = $convert.base64Decode(
    'CglJY2VTZXJ2ZXISEgoEdXJscxgBIAMoCVIEdXJscxIaCgh1c2VybmFtZRgCIAEoCVIIdXNlcm'
    '5hbWUSHgoKY3JlZGVudGlhbBgDIAEoCVIKY3JlZGVudGlhbA==');

@$core.Deprecated('Use callResponseDescriptor instead')
const CallResponse$json = {
  '1': 'CallResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {
      '1': 'update',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.call.Update',
      '10': 'update'
    },
    {
      '1': 'ice_servers',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.call.IceServer',
      '10': 'iceServers'
    },
  ],
};

/// Descriptor for `CallResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List callResponseDescriptor = $convert.base64Decode(
    'CgxDYWxsUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEioKBnVwZGF0ZRgCIAEoCzISLmFpcmltLmNhbGwuVXBkYXRlUgZ1cGRhdGUSNgoLaWNl'
    'X3NlcnZlcnMYAyADKAsyFS5haXJpbS5jYWxsLkljZVNlcnZlclIKaWNlU2VydmVycw==');

const $core.Map<$core.String, $core.dynamic> callServiceBase$json = {
  '1': 'call',
  '2': [
    {
      '1': 'Invite',
      '2': '.airim.call.InviteRequest',
      '3': '.airim.call.CallResponse',
      '4': {}
    },
    {
      '1': 'Accept',
      '2': '.airim.call.ActionRequest',
      '3': '.airim.call.CallResponse',
      '4': {}
    },
    {
      '1': 'Reject',
      '2': '.airim.call.ActionRequest',
      '3': '.airim.call.CallResponse',
      '4': {}
    },
    {
      '1': 'Hangup',
      '2': '.airim.call.ActionRequest',
      '3': '.airim.call.CallResponse',
      '4': {}
    },
    {
      '1': 'Signal',
      '2': '.airim.call.SignalRequest',
      '3': '.airim.call.CallResponse',
      '4': {}
    },
    {
      '1': 'Sync',
      '2': '.airim.call.SyncRequest',
      '3': '.airim.call.CallResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use callServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    callServiceBase$messageJson = {
  '.airim.call.InviteRequest': InviteRequest$json,
  '.airim.call.CallResponse': CallResponse$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.call.Update': Update$json,
  '.airim.call.Call': Call$json,
  '.airim.call.Signal': Signal$json,
  '.airim.call.Candidate': Candidate$json,
  '.airim.call.IceServer': IceServer$json,
  '.airim.call.ActionRequest': ActionRequest$json,
  '.airim.call.SignalRequest': SignalRequest$json,
  '.airim.call.SyncRequest': SyncRequest$json,
};

/// Descriptor for `call`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List callServiceDescriptor = $convert.base64Decode(
    'CgRjYWxsElMKBkludml0ZRIZLmFpcmltLmNhbGwuSW52aXRlUmVxdWVzdBoYLmFpcmltLmNhbG'
    'wuQ2FsbFJlc3BvbnNlIhTK8xgIY2FsbHMuZ2/Q8xgC2PMYAhJPCgZBY2NlcHQSGS5haXJpbS5j'
    'YWxsLkFjdGlvblJlcXVlc3QaGC5haXJpbS5jYWxsLkNhbGxSZXNwb25zZSIQyvMYCGNhbGxzLm'
    'dv0PMYAhJPCgZSZWplY3QSGS5haXJpbS5jYWxsLkFjdGlvblJlcXVlc3QaGC5haXJpbS5jYWxs'
    'LkNhbGxSZXNwb25zZSIQyvMYCGNhbGxzLmdv0PMYAhJPCgZIYW5ndXASGS5haXJpbS5jYWxsLk'
    'FjdGlvblJlcXVlc3QaGC5haXJpbS5jYWxsLkNhbGxSZXNwb25zZSIQyvMYCGNhbGxzLmdv0PMY'
    'AhJPCgZTaWduYWwSGS5haXJpbS5jYWxsLlNpZ25hbFJlcXVlc3QaGC5haXJpbS5jYWxsLkNhbG'
    'xSZXNwb25zZSIQyvMYCGNhbGxzLmdv0PMYAhJLCgRTeW5jEhcuYWlyaW0uY2FsbC5TeW5jUmVx'
    'dWVzdBoYLmFpcmltLmNhbGwuQ2FsbFJlc3BvbnNlIhDK8xgIY2FsbHMuZ2/Q8xgCGgjg8xgB6P'
    'MYAg==');
