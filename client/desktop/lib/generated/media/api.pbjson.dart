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
import '../infra/cronjob/api.pbjson.dart' as $2;
import '../infra/mq/api.pbjson.dart' as $1;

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
    {'1': 'MEDIA_EXPIRED', '2': 10005},
    {'1': 'MEDIA_REJECTED', '2': 10006},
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
    'T1VORBCSThITCg5NRURJQV9DT05GTElDVBCTThIWChFNRURJQV9VTkFWQUlMQUJMRRCUThISCg'
    '1NRURJQV9FWFBJUkVEEJVOEhMKDk1FRElBX1JFSkVDVEVEEJZOIhYI////////////ARD/////'
    '//////8BKg1NRURJQV9TVUNDRVNTKgxNRURJQV9TWVNURU0=');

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
    {'1': 'file_url', '3': 8, '4': 1, '5': 9, '10': 'fileUrl'},
    {'1': 'file_sha256', '3': 9, '4': 1, '5': 9, '10': 'fileSha256'},
    {'1': 'thumbnail_url', '3': 10, '4': 1, '5': 9, '10': 'thumbnailUrl'},
    {'1': 'cover_file_id', '3': 11, '4': 1, '5': 9, '10': 'coverFileId'},
    {'1': 'duration', '3': 12, '4': 1, '5': 3, '10': 'duration'},
    {'1': 'width', '3': 13, '4': 1, '5': 3, '10': 'width'},
    {'1': 'height', '3': 14, '4': 1, '5': 3, '10': 'height'},
    {'1': 'file_id', '3': 15, '4': 1, '5': 9, '10': 'fileId'},
    {'1': 'file_size', '3': 16, '4': 1, '5': 3, '10': 'fileSize'},
    {
      '1': 'file_content_type',
      '3': 17,
      '4': 1,
      '5': 9,
      '10': 'fileContentType'
    },
    {
      '1': 'download_auth',
      '3': 18,
      '4': 1,
      '5': 11,
      '6': '.airim.media.DownloadAuth',
      '10': 'downloadAuth'
    },
    {'1': 'decrypt_key', '3': 19, '4': 1, '5': 12, '10': 'decryptKey'},
    {
      '1': 'encryption',
      '3': 20,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Encryption',
      '10': 'encryption'
    },
    {'1': 'purpose', '3': 21, '4': 1, '5': 9, '10': 'purpose'},
    {'1': 'state', '3': 22, '4': 1, '5': 9, '10': 'state'},
  ],
};

/// Descriptor for `Asset`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assetDescriptor = $convert.base64Decode(
    'CgVBc3NldBIfCgtyZXNvdXJjZV9pZBgBIAEoCVIKcmVzb3VyY2VJZBISCgRzaXplGAIgASgDUg'
    'RzaXplEh0KCm1lZGlhX3R5cGUYAyABKAlSCW1lZGlhVHlwZRIaCghmaWxlbmFtZRgEIAEoCVII'
    'ZmlsZW5hbWUSJQoEbW9kZRgFIAEoDjIRLmFpcmltLm1lZGlhLk1vZGVSBG1vZGUSFAoFcmVhZH'
    'kYBiABKAhSBXJlYWR5Eh0KCmNodW5rX3NpemUYByABKANSCWNodW5rU2l6ZRIZCghmaWxlX3Vy'
    'bBgIIAEoCVIHZmlsZVVybBIfCgtmaWxlX3NoYTI1NhgJIAEoCVIKZmlsZVNoYTI1NhIjCg10aH'
    'VtYm5haWxfdXJsGAogASgJUgx0aHVtYm5haWxVcmwSIgoNY292ZXJfZmlsZV9pZBgLIAEoCVIL'
    'Y292ZXJGaWxlSWQSGgoIZHVyYXRpb24YDCABKANSCGR1cmF0aW9uEhQKBXdpZHRoGA0gASgDUg'
    'V3aWR0aBIWCgZoZWlnaHQYDiABKANSBmhlaWdodBIXCgdmaWxlX2lkGA8gASgJUgZmaWxlSWQS'
    'GwoJZmlsZV9zaXplGBAgASgDUghmaWxlU2l6ZRIqChFmaWxlX2NvbnRlbnRfdHlwZRgRIAEoCV'
    'IPZmlsZUNvbnRlbnRUeXBlEj4KDWRvd25sb2FkX2F1dGgYEiABKAsyGS5haXJpbS5tZWRpYS5E'
    'b3dubG9hZEF1dGhSDGRvd25sb2FkQXV0aBIfCgtkZWNyeXB0X2tleRgTIAEoDFIKZGVjcnlwdE'
    'tleRI3CgplbmNyeXB0aW9uGBQgASgLMhcuYWlyaW0ubWVkaWEuRW5jcnlwdGlvblIKZW5jcnlw'
    'dGlvbhIYCgdwdXJwb3NlGBUgASgJUgdwdXJwb3NlEhQKBXN0YXRlGBYgASgJUgVzdGF0ZQ==');

@$core.Deprecated('Use downloadAuthDescriptor instead')
const DownloadAuth$json = {
  '1': 'DownloadAuth',
  '2': [
    {
      '1': 'headers',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.media.DownloadAuth.HeadersEntry',
      '10': 'headers'
    },
  ],
  '3': [DownloadAuth_HeadersEntry$json],
};

@$core.Deprecated('Use downloadAuthDescriptor instead')
const DownloadAuth_HeadersEntry$json = {
  '1': 'HeadersEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `DownloadAuth`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List downloadAuthDescriptor = $convert.base64Decode(
    'CgxEb3dubG9hZEF1dGgSQAoHaGVhZGVycxgBIAMoCzImLmFpcmltLm1lZGlhLkRvd25sb2FkQX'
    'V0aC5IZWFkZXJzRW50cnlSB2hlYWRlcnMaOgoMSGVhZGVyc0VudHJ5EhAKA2tleRgBIAEoCVID'
    'a2V5EhQKBXZhbHVlGAIgASgJUgV2YWx1ZToCOAE=');

@$core.Deprecated('Use encryptionDescriptor instead')
const Encryption$json = {
  '1': 'Encryption',
  '2': [
    {'1': 'nonce_prefix', '3': 1, '4': 1, '5': 12, '10': 'noncePrefix'},
    {'1': 'context_id', '3': 2, '4': 1, '5': 12, '10': 'contextId'},
    {
      '1': 'plaintext_chunk_size',
      '3': 3,
      '4': 1,
      '5': 3,
      '10': 'plaintextChunkSize'
    },
    {'1': 'version', '3': 4, '4': 1, '5': 5, '10': 'version'},
  ],
};

/// Descriptor for `Encryption`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List encryptionDescriptor = $convert.base64Decode(
    'CgpFbmNyeXB0aW9uEiEKDG5vbmNlX3ByZWZpeBgBIAEoDFILbm9uY2VQcmVmaXgSHQoKY29udG'
    'V4dF9pZBgCIAEoDFIJY29udGV4dElkEjAKFHBsYWludGV4dF9jaHVua19zaXplGAMgASgDUhJw'
    'bGFpbnRleHRDaHVua1NpemUSGAoHdmVyc2lvbhgEIAEoBVIHdmVyc2lvbg==');

@$core.Deprecated('Use uploadPartDescriptor instead')
const UploadPart$json = {
  '1': 'UploadPart',
  '2': [
    {'1': 'number', '3': 1, '4': 1, '5': 5, '10': 'number'},
    {'1': 'upload_url', '3': 2, '4': 1, '5': 9, '10': 'uploadUrl'},
    {'1': 'authorization', '3': 3, '4': 1, '5': 9, '10': 'authorization'},
    {'1': 'size', '3': 4, '4': 1, '5': 3, '10': 'size'},
    {'1': 'uploaded', '3': 5, '4': 1, '5': 8, '10': 'uploaded'},
  ],
};

/// Descriptor for `UploadPart`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadPartDescriptor = $convert.base64Decode(
    'CgpVcGxvYWRQYXJ0EhYKBm51bWJlchgBIAEoBVIGbnVtYmVyEh0KCnVwbG9hZF91cmwYAiABKA'
    'lSCXVwbG9hZFVybBIkCg1hdXRob3JpemF0aW9uGAMgASgJUg1hdXRob3JpemF0aW9uEhIKBHNp'
    'emUYBCABKANSBHNpemUSGgoIdXBsb2FkZWQYBSABKAhSCHVwbG9hZGVk');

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
    {'1': 'purpose', '3': 7, '4': 1, '5': 9, '10': 'purpose'},
    {'1': 'file_sha256', '3': 8, '4': 1, '5': 9, '10': 'fileSha256'},
    {'1': 'cover_file_id', '3': 9, '4': 1, '5': 9, '10': 'coverFileId'},
    {'1': 'duration', '3': 10, '4': 1, '5': 3, '10': 'duration'},
  ],
};

/// Descriptor for `BeginUploadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List beginUploadRequestDescriptor = $convert.base64Decode(
    'ChJCZWdpblVwbG9hZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEh0KCnJlcXVlc3RfaWQYAiABKAlSCXJlcXVlc3RJZBISCgRzaXplGAMgASgDUgRzaXplEh0K'
    'Cm1lZGlhX3R5cGUYBCABKAlSCW1lZGlhVHlwZRIaCghmaWxlbmFtZRgFIAEoCVIIZmlsZW5hbW'
    'USJQoEbW9kZRgGIAEoDjIRLmFpcmltLm1lZGlhLk1vZGVSBG1vZGUSGAoHcHVycG9zZRgHIAEo'
    'CVIHcHVycG9zZRIfCgtmaWxlX3NoYTI1NhgIIAEoCVIKZmlsZVNoYTI1NhIiCg1jb3Zlcl9maW'
    'xlX2lkGAkgASgJUgtjb3ZlckZpbGVJZBIaCghkdXJhdGlvbhgKIAEoA1IIZHVyYXRpb24=');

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
    {'1': 'upload_id', '3': 3, '4': 1, '5': 9, '10': 'uploadId'},
  ],
};

/// Descriptor for `CompleteUploadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List completeUploadRequestDescriptor = $convert.base64Decode(
    'ChVDb21wbGV0ZVVwbG9hZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2VuEh8KC3Jlc291cmNlX2lkGAIgASgJUgpyZXNvdXJjZUlkEhsKCXVwbG9hZF9pZBgDIAEo'
    'CVIIdXBsb2FkSWQ=');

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
    {'1': 'upload_id', '3': 4, '4': 1, '5': 9, '10': 'uploadId'},
    {'1': 'upload_deadline', '3': 5, '4': 1, '5': 3, '10': 'uploadDeadline'},
    {'1': 'expires_at', '3': 6, '4': 1, '5': 3, '10': 'expiresAt'},
    {'1': 'aes_key', '3': 7, '4': 1, '5': 12, '10': 'aesKey'},
    {
      '1': 'encryption',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Encryption',
      '10': 'encryption'
    },
    {
      '1': 'parts',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.airim.media.UploadPart',
      '10': 'parts'
    },
  ],
};

/// Descriptor for `UploadResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadResponseDescriptor = $convert.base64Decode(
    'Cg5VcGxvYWRSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXMSKAoFYXNzZXQYAiABKAsyEi5haXJpbS5tZWRpYS5Bc3NldFIFYXNzZXQSHQoKbmV4'
    'dF9jaHVuaxgDIAEoA1IJbmV4dENodW5rEhsKCXVwbG9hZF9pZBgEIAEoCVIIdXBsb2FkSWQSJw'
    'oPdXBsb2FkX2RlYWRsaW5lGAUgASgDUg51cGxvYWREZWFkbGluZRIdCgpleHBpcmVzX2F0GAYg'
    'ASgDUglleHBpcmVzQXQSFwoHYWVzX2tleRgHIAEoDFIGYWVzS2V5EjcKCmVuY3J5cHRpb24YCC'
    'ABKAsyFy5haXJpbS5tZWRpYS5FbmNyeXB0aW9uUgplbmNyeXB0aW9uEi0KBXBhcnRzGAkgAygL'
    'MhcuYWlyaW0ubWVkaWEuVXBsb2FkUGFydFIFcGFydHM=');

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
    {'1': 'avatar_user_id', '3': 7, '4': 1, '5': 3, '10': 'avatarUserId'},
    {'1': 'parent_file_id', '3': 8, '4': 1, '5': 9, '10': 'parentFileId'},
  ],
};

/// Descriptor for `DownloadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List downloadRequestDescriptor = $convert.base64Decode(
    'Cg9Eb3dubG9hZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2VuEh'
    '8KC3Jlc291cmNlX2lkGAIgASgJUgpyZXNvdXJjZUlkEhcKB3BlZXJfaWQYAyABKANSBnBlZXJJ'
    'ZBIZCghncm91cF9pZBgEIAEoCVIHZ3JvdXBJZBIVCgZtc2dfaWQYBSABKANSBW1zZ0lkEhcKB3'
    'Bvc3RfaWQYBiABKAlSBnBvc3RJZBIkCg5hdmF0YXJfdXNlcl9pZBgHIAEoA1IMYXZhdGFyVXNl'
    'cklkEiQKDnBhcmVudF9maWxlX2lkGAggASgJUgxwYXJlbnRGaWxlSWQ=');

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

@$core.Deprecated('Use inspectFileRequestDescriptor instead')
const InspectFileRequest$json = {
  '1': 'InspectFileRequest',
  '2': [
    {'1': 'file_id', '3': 1, '4': 1, '5': 9, '10': 'fileId'},
    {'1': 'authorization', '3': 2, '4': 1, '5': 9, '10': 'authorization'},
  ],
};

/// Descriptor for `InspectFileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List inspectFileRequestDescriptor = $convert.base64Decode(
    'ChJJbnNwZWN0RmlsZVJlcXVlc3QSFwoHZmlsZV9pZBgBIAEoCVIGZmlsZUlkEiQKDWF1dGhvcm'
    'l6YXRpb24YAiABKAlSDWF1dGhvcml6YXRpb24=');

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
      '1': 'PreUpload',
      '2': '.airim.media.BeginUploadRequest',
      '3': '.airim.media.UploadResponse',
      '4': {}
    },
    {
      '1': 'HandleStorage',
      '2': '.airim.mq.DeliveryRequest',
      '3': '.airim.mq.DeliveryResponse',
      '4': {}
    },
    {
      '1': 'InspectFile',
      '2': '.airim.media.InspectFileRequest',
      '3': '.airim.media.AssetResponse',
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
    {
      '1': 'ExecuteCronJob',
      '2': '.airim.infra.cronjob.ExecuteRequest',
      '3': '.airim.infra.cronjob.ExecuteResponse',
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
  '.airim.media.DownloadAuth': DownloadAuth$json,
  '.airim.media.DownloadAuth.HeadersEntry': DownloadAuth_HeadersEntry$json,
  '.airim.media.Encryption': Encryption$json,
  '.airim.media.UploadPart': UploadPart$json,
  '.airim.mq.DeliveryRequest': $1.DeliveryRequest$json,
  '.airim.mq.Message': $1.Message$json,
  '.airim.mq.HeaderKeyValue': $1.HeaderKeyValue$json,
  '.airim.mq.DeliveryResponse': $1.DeliveryResponse$json,
  '.airim.media.InspectFileRequest': InspectFileRequest$json,
  '.airim.media.AssetResponse': AssetResponse$json,
  '.airim.media.DownloadRequest': DownloadRequest$json,
  '.airim.media.DownloadChunkRequest': DownloadChunkRequest$json,
  '.airim.media.ChunkResponse': ChunkResponse$json,
  '.airim.media.CheckAttachmentRequest': CheckAttachmentRequest$json,
  '.airim.infra.cronjob.ExecuteRequest': $2.ExecuteRequest$json,
  '.airim.infra.cronjob.ExecuteResponse': $2.ExecuteResponse$json,
};

/// Descriptor for `media`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List mediaServiceDescriptor = $convert.base64Decode(
    'CgVtZWRpYRJZCgtVcGxvYWRBc0JvdBIdLmFpcmltLm1lZGlhLkJvdFVwbG9hZFJlcXVlc3QaGy'
    '5haXJpbS5tZWRpYS5VcGxvYWRSZXNwb25zZSIOyvMYBmJvdC5nb9DzGAESXAoJUHJlVXBsb2Fk'
    'Eh8uYWlyaW0ubWVkaWEuQmVnaW5VcGxvYWRSZXF1ZXN0GhsuYWlyaW0ubWVkaWEuVXBsb2FkUm'
    'VzcG9uc2UiEcrzGAl1cGxvYWQuZ2/Q8xgCElkKDUhhbmRsZVN0b3JhZ2USGS5haXJpbS5tcS5E'
    'ZWxpdmVyeVJlcXVlc3QaGi5haXJpbS5tcS5EZWxpdmVyeVJlc3BvbnNlIhHK8xgJd29ya2VyLm'
    'dv0PMYARJQCgtJbnNwZWN0RmlsZRIfLmFpcmltLm1lZGlhLkluc3BlY3RGaWxlUmVxdWVzdBoa'
    'LmFpcmltLm1lZGlhLkFzc2V0UmVzcG9uc2UiBNDzGAESUQoLQmVnaW5VcGxvYWQSHy5haXJpbS'
    '5tZWRpYS5CZWdpblVwbG9hZFJlcXVlc3QaGy5haXJpbS5tZWRpYS5VcGxvYWRSZXNwb25zZSIE'
    '0PMYAhJRCgtVcGxvYWRDaHVuaxIfLmFpcmltLm1lZGlhLlVwbG9hZENodW5rUmVxdWVzdBobLm'
    'FpcmltLm1lZGlhLlVwbG9hZFJlc3BvbnNlIgTQ8xgCElcKDkNvbXBsZXRlVXBsb2FkEiIuYWly'
    'aW0ubWVkaWEuQ29tcGxldGVVcGxvYWRSZXF1ZXN0GhsuYWlyaW0ubWVkaWEuVXBsb2FkUmVzcG'
    '9uc2UiBNDzGAISRQoDR2V0EhwuYWlyaW0ubWVkaWEuRG93bmxvYWRSZXF1ZXN0GhouYWlyaW0u'
    'bWVkaWEuQXNzZXRSZXNwb25zZSIE0PMYAhJUCg1Eb3dubG9hZENodW5rEiEuYWlyaW0ubWVkaW'
    'EuRG93bmxvYWRDaHVua1JlcXVlc3QaGi5haXJpbS5tZWRpYS5DaHVua1Jlc3BvbnNlIgTQ8xgC'
    'ElgKD0NoZWNrQXR0YWNobWVudBIjLmFpcmltLm1lZGlhLkNoZWNrQXR0YWNobWVudFJlcXVlc3'
    'QaGi5haXJpbS5tZWRpYS5Bc3NldFJlc3BvbnNlIgTQ8xgBEnMKDkV4ZWN1dGVDcm9uSm9iEiMu'
    'YWlyaW0uaW5mcmEuY3JvbmpvYi5FeGVjdXRlUmVxdWVzdBokLmFpcmltLmluZnJhLmNyb25qb2'
    'IuRXhlY3V0ZVJlc3BvbnNlIhbK8xgObWFpbnRlbmFuY2UuZ2/Q8xgBGgjg8xgB6PMYAg==');
