// This is a generated file - do not edit.
//
// Generated from media/api.proto.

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
    {'1': 'MEDIA_SUCCESS', '2': 0},
    {'1': 'MEDIA_SYSTEM', '2': -1},
    {'1': 'MEDIA_INVALID_ARGUMENT', '2': 10000},
    {'1': 'MEDIA_FORBIDDEN', '2': 10001},
    {'1': 'MEDIA_NOT_FOUND', '2': 10002},
    {'1': 'MEDIA_CONFLICT', '2': 10003},
    {'1': 'MEDIA_UNAVAILABLE', '2': 10004},
  ],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSEQoNTUVESUFfU1VDQ0VTUxAAEhkKDE1FRElBX1NZU1RFTRD///////////'
    '8BEhsKFk1FRElBX0lOVkFMSURfQVJHVU1FTlQQkE4SFAoPTUVESUFfRk9SQklEREVOEJFOEhQK'
    'D01FRElBX05PVF9GT1VORBCSThITCg5NRURJQV9DT05GTElDVBCTThIWChFNRURJQV9VTkFWQU'
    'lMQUJMRRCUTg==');

@$core.Deprecated('Use modeDescriptor instead')
const Mode$json = {
  '1': 'Mode',
  '2': [
    {'1': 'MODE_UNSPECIFIED', '2': 0},
    {'1': 'MODE_SERVER_ENCRYPTED', '2': 1},
    {'1': 'MODE_CLIENT_ENCRYPTED', '2': 2},
  ],
};

/// Descriptor for `Mode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List modeDescriptor = $convert.base64Decode(
    'CgRNb2RlEhQKEE1PREVfVU5TUEVDSUZJRUQQABIZChVNT0RFX1NFUlZFUl9FTkNSWVBURUQQAR'
    'IZChVNT0RFX0NMSUVOVF9FTkNSWVBURUQQAg==');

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
      '6': '.airim.media.ErrorCode',
      '10': 'code'
    },
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `Status`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statusDescriptor = $convert.base64Decode(
    'CgZTdGF0dXMSFgoGc291cmNlGAEgASgJUgZzb3VyY2USKgoEY29kZRgCIAEoDjIWLmFpcmltLm'
    '1lZGlhLkVycm9yQ29kZVIEY29kZRIYCgdtZXNzYWdlGAMgASgJUgdtZXNzYWdl');

@$core.Deprecated('Use assetDescriptor instead')
const Asset$json = {
  '1': 'Asset',
  '2': [
    {'1': 'resource_id', '3': 1, '4': 1, '5': 9, '10': 'resourceId'},
    {'1': 'size', '3': 2, '4': 1, '5': 3, '10': 'size'},
    {'1': 'media_type', '3': 3, '4': 1, '5': 9, '10': 'mediaType'},
    {'1': 'filename', '3': 4, '4': 1, '5': 9, '10': 'filename'},
    {
      '1': 'mode',
      '3': 5,
      '4': 1,
      '5': 14,
      '6': '.airim.media.Mode',
      '10': 'mode'
    },
    {'1': 'ready', '3': 6, '4': 1, '5': 8, '10': 'ready'},
    {'1': 'chunk_size', '3': 7, '4': 1, '5': 3, '10': 'chunkSize'},
  ],
};

/// Descriptor for `Asset`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assetDescriptor = $convert.base64Decode(
    'CgVBc3NldBIfCgtyZXNvdXJjZV9pZBgBIAEoCVIKcmVzb3VyY2VJZBISCgRzaXplGAIgASgDUg'
    'RzaXplEh0KCm1lZGlhX3R5cGUYAyABKAlSCW1lZGlhVHlwZRIaCghmaWxlbmFtZRgEIAEoCVII'
    'ZmlsZW5hbWUSJQoEbW9kZRgFIAEoDjIRLmFpcmltLm1lZGlhLk1vZGVSBG1vZGUSFAoFcmVhZH'
    'kYBiABKAhSBXJlYWR5Eh0KCmNodW5rX3NpemUYByABKANSCWNodW5rU2l6ZQ==');

@$core.Deprecated('Use beginUploadRequestDescriptor instead')
const BeginUploadRequest$json = {
  '1': 'BeginUploadRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'request_id', '3': 2, '4': 1, '5': 9, '10': 'requestId'},
    {'1': 'size', '3': 3, '4': 1, '5': 3, '10': 'size'},
    {'1': 'media_type', '3': 4, '4': 1, '5': 9, '10': 'mediaType'},
    {'1': 'filename', '3': 5, '4': 1, '5': 9, '10': 'filename'},
    {
      '1': 'mode',
      '3': 6,
      '4': 1,
      '5': 14,
      '6': '.airim.media.Mode',
      '10': 'mode'
    },
  ],
};

/// Descriptor for `BeginUploadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List beginUploadRequestDescriptor = $convert.base64Decode(
    'ChJCZWdpblVwbG9hZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEh0KCnJlcXVlc3RfaWQYAiABKAlSCXJlcXVlc3RJZBISCgRzaXplGAMgASgDUgRzaXplEh0K'
    'Cm1lZGlhX3R5cGUYBCABKAlSCW1lZGlhVHlwZRIaCghmaWxlbmFtZRgFIAEoCVIIZmlsZW5hbW'
    'USJQoEbW9kZRgGIAEoDjIRLmFpcmltLm1lZGlhLk1vZGVSBG1vZGU=');

@$core.Deprecated('Use uploadChunkRequestDescriptor instead')
const UploadChunkRequest$json = {
  '1': 'UploadChunkRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'resource_id', '3': 2, '4': 1, '5': 9, '10': 'resourceId'},
    {'1': 'index', '3': 3, '4': 1, '5': 3, '10': 'index'},
    {'1': 'data', '3': 4, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `UploadChunkRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadChunkRequestDescriptor = $convert.base64Decode(
    'ChJVcGxvYWRDaHVua1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEh8KC3Jlc291cmNlX2lkGAIgASgJUgpyZXNvdXJjZUlkEhQKBWluZGV4GAMgASgDUgVpbmRl'
    'eBISCgRkYXRhGAQgASgMUgRkYXRh');

@$core.Deprecated('Use completeUploadRequestDescriptor instead')
const CompleteUploadRequest$json = {
  '1': 'CompleteUploadRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'resource_id', '3': 2, '4': 1, '5': 9, '10': 'resourceId'},
  ],
};

/// Descriptor for `CompleteUploadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List completeUploadRequestDescriptor = $convert.base64Decode(
    'ChVDb21wbGV0ZVVwbG9hZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2VuEh8KC3Jlc291cmNlX2lkGAIgASgJUgpyZXNvdXJjZUlk');

@$core.Deprecated('Use uploadResponseDescriptor instead')
const UploadResponse$json = {
  '1': 'UploadResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Status',
      '10': 'status'
    },
    {
      '1': 'asset',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Asset',
      '10': 'asset'
    },
    {'1': 'next_chunk', '3': 3, '4': 1, '5': 3, '10': 'nextChunk'},
  ],
};

/// Descriptor for `UploadResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadResponseDescriptor = $convert.base64Decode(
    'Cg5VcGxvYWRSZXNwb25zZRIrCgZzdGF0dXMYASABKAsyEy5haXJpbS5tZWRpYS5TdGF0dXNSBn'
    'N0YXR1cxIoCgVhc3NldBgCIAEoCzISLmFpcmltLm1lZGlhLkFzc2V0UgVhc3NldBIdCgpuZXh0'
    'X2NodW5rGAMgASgDUgluZXh0Q2h1bms=');

@$core.Deprecated('Use downloadRequestDescriptor instead')
const DownloadRequest$json = {
  '1': 'DownloadRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'resource_id', '3': 2, '4': 1, '5': 9, '10': 'resourceId'},
    {'1': 'peer_id', '3': 3, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 4, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'msg_id', '3': 5, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'post_id', '3': 6, '4': 1, '5': 9, '10': 'postId'},
  ],
};

/// Descriptor for `DownloadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List downloadRequestDescriptor = $convert.base64Decode(
    'Cg9Eb3dubG9hZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2VuEh'
    '8KC3Jlc291cmNlX2lkGAIgASgJUgpyZXNvdXJjZUlkEhcKB3BlZXJfaWQYAyABKANSBnBlZXJJ'
    'ZBIZCghncm91cF9pZBgEIAEoCVIHZ3JvdXBJZBIVCgZtc2dfaWQYBSABKANSBW1zZ0lkEhcKB3'
    'Bvc3RfaWQYBiABKAlSBnBvc3RJZA==');

@$core.Deprecated('Use downloadChunkRequestDescriptor instead')
const DownloadChunkRequest$json = {
  '1': 'DownloadChunkRequest',
  '2': [
    {
      '1': 'resource',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.media.DownloadRequest',
      '10': 'resource'
    },
    {'1': 'index', '3': 2, '4': 1, '5': 3, '10': 'index'},
    {'1': 'session_token', '3': 3, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `DownloadChunkRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List downloadChunkRequestDescriptor = $convert.base64Decode(
    'ChREb3dubG9hZENodW5rUmVxdWVzdBI4CghyZXNvdXJjZRgBIAEoCzIcLmFpcmltLm1lZGlhLk'
    'Rvd25sb2FkUmVxdWVzdFIIcmVzb3VyY2USFAoFaW5kZXgYAiABKANSBWluZGV4EiMKDXNlc3Np'
    'b25fdG9rZW4YAyABKAlSDHNlc3Npb25Ub2tlbg==');

@$core.Deprecated('Use assetResponseDescriptor instead')
const AssetResponse$json = {
  '1': 'AssetResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Status',
      '10': 'status'
    },
    {
      '1': 'asset',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Asset',
      '10': 'asset'
    },
  ],
};

/// Descriptor for `AssetResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assetResponseDescriptor = $convert.base64Decode(
    'Cg1Bc3NldFJlc3BvbnNlEisKBnN0YXR1cxgBIAEoCzITLmFpcmltLm1lZGlhLlN0YXR1c1IGc3'
    'RhdHVzEigKBWFzc2V0GAIgASgLMhIuYWlyaW0ubWVkaWEuQXNzZXRSBWFzc2V0');

@$core.Deprecated('Use chunkResponseDescriptor instead')
const ChunkResponse$json = {
  '1': 'ChunkResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Status',
      '10': 'status'
    },
    {'1': 'data', '3': 2, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `ChunkResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chunkResponseDescriptor = $convert.base64Decode(
    'Cg1DaHVua1Jlc3BvbnNlEisKBnN0YXR1cxgBIAEoCzITLmFpcmltLm1lZGlhLlN0YXR1c1IGc3'
    'RhdHVzEhIKBGRhdGEYAiABKAxSBGRhdGE=');

@$core.Deprecated('Use checkAttachmentRequestDescriptor instead')
const CheckAttachmentRequest$json = {
  '1': 'CheckAttachmentRequest',
  '2': [
    {'1': 'resource_id', '3': 1, '4': 1, '5': 9, '10': 'resourceId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
  ],
};

/// Descriptor for `CheckAttachmentRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List checkAttachmentRequestDescriptor =
    $convert.base64Decode(
        'ChZDaGVja0F0dGFjaG1lbnRSZXF1ZXN0Eh8KC3Jlc291cmNlX2lkGAEgASgJUgpyZXNvdXJjZU'
        'lkEhcKB3VzZXJfaWQYAiABKANSBnVzZXJJZA==');

const $core.Map<$core.String, $core.dynamic> mediaServiceBase$json = {
  '1': 'media',
  '2': [
    {
      '1': 'BeginUpload',
      '2': '.airim.media.BeginUploadRequest',
      '3': '.airim.media.UploadResponse',
      '4': {}
    },
    {
      '1': 'UploadChunk',
      '2': '.airim.media.UploadChunkRequest',
      '3': '.airim.media.UploadResponse',
      '4': {}
    },
    {
      '1': 'CompleteUpload',
      '2': '.airim.media.CompleteUploadRequest',
      '3': '.airim.media.UploadResponse',
      '4': {}
    },
    {
      '1': 'Get',
      '2': '.airim.media.DownloadRequest',
      '3': '.airim.media.AssetResponse',
      '4': {}
    },
    {
      '1': 'DownloadChunk',
      '2': '.airim.media.DownloadChunkRequest',
      '3': '.airim.media.ChunkResponse',
      '4': {}
    },
    {
      '1': 'CheckAttachment',
      '2': '.airim.media.CheckAttachmentRequest',
      '3': '.airim.media.AssetResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use mediaServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    mediaServiceBase$messageJson = {
  '.airim.media.BeginUploadRequest': BeginUploadRequest$json,
  '.airim.media.UploadResponse': UploadResponse$json,
  '.airim.media.Status': Status$json,
  '.airim.media.Asset': Asset$json,
  '.airim.media.UploadChunkRequest': UploadChunkRequest$json,
  '.airim.media.CompleteUploadRequest': CompleteUploadRequest$json,
  '.airim.media.DownloadRequest': DownloadRequest$json,
  '.airim.media.AssetResponse': AssetResponse$json,
  '.airim.media.DownloadChunkRequest': DownloadChunkRequest$json,
  '.airim.media.ChunkResponse': ChunkResponse$json,
  '.airim.media.CheckAttachmentRequest': CheckAttachmentRequest$json,
};

/// Descriptor for `media`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List mediaServiceDescriptor = $convert.base64Decode(
    'CgVtZWRpYRJRCgtCZWdpblVwbG9hZBIfLmFpcmltLm1lZGlhLkJlZ2luVXBsb2FkUmVxdWVzdB'
    'obLmFpcmltLm1lZGlhLlVwbG9hZFJlc3BvbnNlIgTQ8xgCElEKC1VwbG9hZENodW5rEh8uYWly'
    'aW0ubWVkaWEuVXBsb2FkQ2h1bmtSZXF1ZXN0GhsuYWlyaW0ubWVkaWEuVXBsb2FkUmVzcG9uc2'
    'UiBNDzGAISVwoOQ29tcGxldGVVcGxvYWQSIi5haXJpbS5tZWRpYS5Db21wbGV0ZVVwbG9hZFJl'
    'cXVlc3QaGy5haXJpbS5tZWRpYS5VcGxvYWRSZXNwb25zZSIE0PMYAhJFCgNHZXQSHC5haXJpbS'
    '5tZWRpYS5Eb3dubG9hZFJlcXVlc3QaGi5haXJpbS5tZWRpYS5Bc3NldFJlc3BvbnNlIgTQ8xgC'
    'ElQKDURvd25sb2FkQ2h1bmsSIS5haXJpbS5tZWRpYS5Eb3dubG9hZENodW5rUmVxdWVzdBoaLm'
    'FpcmltLm1lZGlhLkNodW5rUmVzcG9uc2UiBNDzGAISWAoPQ2hlY2tBdHRhY2htZW50EiMuYWly'
    'aW0ubWVkaWEuQ2hlY2tBdHRhY2htZW50UmVxdWVzdBoaLmFpcmltLm1lZGlhLkFzc2V0UmVzcG'
    '9uc2UiBNDzGAEaCODzGAHo8xgC');
