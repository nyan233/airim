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

import '../common/error.pbjson.dart' as $0;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'MEDIA_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'MEDIA_INVALID_ARGUMENT', '2': 10000},
    {'1': 'MEDIA_FORBIDDEN', '2': 10001},
    {'1': 'MEDIA_NOT_FOUND', '2': 10002},
    {'1': 'MEDIA_CONFLICT', '2': 10003},
    {'1': 'MEDIA_UNAVAILABLE', '2': 10004},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['MEDIA_SUCCESS', 'MEDIA_SYSTEM'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSIAocTUVESUFfRVJST1JfQ09ERV9VTlNQRUNJRklFRBAAEhsKFk1FRElBX0'
    'lOVkFMSURfQVJHVU1FTlQQkE4SFAoPTUVESUFfRk9SQklEREVOEJFOEhQKD01FRElBX05PVF9G'
    'T1VORBCSThITCg5NRURJQV9DT05GTElDVBCTThIWChFNRURJQV9VTkFWQUlMQUJMRRCUTiIWCP'
    '///////////wEQ////////////ASoNTUVESUFfU1VDQ0VTUyoMTUVESUFfU1lTVEVN');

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
      '6': '.airim.common.Status',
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
    'Cg5VcGxvYWRSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXMSKAoFYXNzZXQYAiABKAsyEi5haXJpbS5tZWRpYS5Bc3NldFIFYXNzZXQSHQoKbmV4'
    'dF9jaHVuaxgDIAEoA1IJbmV4dENodW5r');

@$core.Deprecated('Use botUploadRequestDescriptor instead')
const BotUploadRequest$json = {
  '1': 'BotUploadRequest',
  '2': [
    {'1': 'bot_user_id', '3': 1, '4': 1, '5': 3, '10': 'botUserId'},
    {
      '1': 'begin',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.media.BeginUploadRequest',
      '10': 'begin'
    },
    {
      '1': 'chunk',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.media.UploadChunkRequest',
      '10': 'chunk'
    },
    {
      '1': 'complete',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.airim.media.CompleteUploadRequest',
      '10': 'complete'
    },
  ],
};

/// Descriptor for `BotUploadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List botUploadRequestDescriptor = $convert.base64Decode(
    'ChBCb3RVcGxvYWRSZXF1ZXN0Eh4KC2JvdF91c2VyX2lkGAEgASgDUglib3RVc2VySWQSNQoFYm'
    'VnaW4YAiABKAsyHy5haXJpbS5tZWRpYS5CZWdpblVwbG9hZFJlcXVlc3RSBWJlZ2luEjUKBWNo'
    'dW5rGAMgASgLMh8uYWlyaW0ubWVkaWEuVXBsb2FkQ2h1bmtSZXF1ZXN0UgVjaHVuaxI+Cghjb2'
    '1wbGV0ZRgEIAEoCzIiLmFpcmltLm1lZGlhLkNvbXBsZXRlVXBsb2FkUmVxdWVzdFIIY29tcGxl'
    'dGU=');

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
      '6': '.airim.common.Status',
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
    'Cg1Bc3NldFJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dXNSBn'
    'N0YXR1cxIoCgVhc3NldBgCIAEoCzISLmFpcmltLm1lZGlhLkFzc2V0UgVhc3NldA==');

@$core.Deprecated('Use chunkResponseDescriptor instead')
const ChunkResponse$json = {
  '1': 'ChunkResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'data', '3': 2, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `ChunkResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chunkResponseDescriptor = $convert.base64Decode(
    'Cg1DaHVua1Jlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dXNSBn'
    'N0YXR1cxISCgRkYXRhGAIgASgMUgRkYXRh');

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
      '1': 'UploadAsBot',
      '2': '.airim.media.BotUploadRequest',
      '3': '.airim.media.UploadResponse',
      '4': {}
    },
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
  '.airim.media.BotUploadRequest': BotUploadRequest$json,
  '.airim.media.BeginUploadRequest': BeginUploadRequest$json,
  '.airim.media.UploadChunkRequest': UploadChunkRequest$json,
  '.airim.media.CompleteUploadRequest': CompleteUploadRequest$json,
  '.airim.media.UploadResponse': UploadResponse$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.media.Asset': Asset$json,
  '.airim.media.DownloadRequest': DownloadRequest$json,
  '.airim.media.AssetResponse': AssetResponse$json,
  '.airim.media.DownloadChunkRequest': DownloadChunkRequest$json,
  '.airim.media.ChunkResponse': ChunkResponse$json,
  '.airim.media.CheckAttachmentRequest': CheckAttachmentRequest$json,
};

/// Descriptor for `media`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List mediaServiceDescriptor = $convert.base64Decode(
    'CgVtZWRpYRJZCgtVcGxvYWRBc0JvdBIdLmFpcmltLm1lZGlhLkJvdFVwbG9hZFJlcXVlc3QaGy'
    '5haXJpbS5tZWRpYS5VcGxvYWRSZXNwb25zZSIOyvMYBmJvdC5nb9DzGAESUQoLQmVnaW5VcGxv'
    'YWQSHy5haXJpbS5tZWRpYS5CZWdpblVwbG9hZFJlcXVlc3QaGy5haXJpbS5tZWRpYS5VcGxvYW'
    'RSZXNwb25zZSIE0PMYAhJRCgtVcGxvYWRDaHVuaxIfLmFpcmltLm1lZGlhLlVwbG9hZENodW5r'
    'UmVxdWVzdBobLmFpcmltLm1lZGlhLlVwbG9hZFJlc3BvbnNlIgTQ8xgCElcKDkNvbXBsZXRlVX'
    'Bsb2FkEiIuYWlyaW0ubWVkaWEuQ29tcGxldGVVcGxvYWRSZXF1ZXN0GhsuYWlyaW0ubWVkaWEu'
    'VXBsb2FkUmVzcG9uc2UiBNDzGAISRQoDR2V0EhwuYWlyaW0ubWVkaWEuRG93bmxvYWRSZXF1ZX'
    'N0GhouYWlyaW0ubWVkaWEuQXNzZXRSZXNwb25zZSIE0PMYAhJUCg1Eb3dubG9hZENodW5rEiEu'
    'YWlyaW0ubWVkaWEuRG93bmxvYWRDaHVua1JlcXVlc3QaGi5haXJpbS5tZWRpYS5DaHVua1Jlc3'
    'BvbnNlIgTQ8xgCElgKD0NoZWNrQXR0YWNobWVudBIjLmFpcmltLm1lZGlhLkNoZWNrQXR0YWNo'
    'bWVudFJlcXVlc3QaGi5haXJpbS5tZWRpYS5Bc3NldFJlc3BvbnNlIgTQ8xgBGgjg8xgB6PMYAg'
    '==');
