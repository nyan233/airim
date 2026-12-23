// This is a generated file - do not edit.
//
// Generated from media/model.proto.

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

@$core.Deprecated('Use modelAssetDescriptor instead')
const ModelAsset$json = {
  '1': 'ModelAsset',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'id'},
    {'1': 'owner_id', '3': 2, '4': 1, '5': 3, '8': {}, '10': 'ownerId'},
    {'1': 'request_id', '3': 3, '4': 1, '5': 9, '8': {}, '10': 'requestId'},
    {'1': 'size', '3': 4, '4': 1, '5': 3, '8': {}, '10': 'size'},
    {'1': 'media_type', '3': 5, '4': 1, '5': 9, '8': {}, '10': 'mediaType'},
    {'1': 'filename', '3': 6, '4': 1, '5': 9, '8': {}, '10': 'filename'},
    {'1': 'mode', '3': 7, '4': 1, '5': 3, '8': {}, '10': 'mode'},
    {'1': 'next_chunk', '3': 8, '4': 1, '5': 3, '8': {}, '10': 'nextChunk'},
    {'1': 'ready', '3': 9, '4': 1, '5': 8, '8': {}, '10': 'ready'},
    {'1': 'key_id', '3': 10, '4': 1, '5': 9, '8': {}, '10': 'keyId'},
    {'1': 'upload_id', '3': 11, '4': 1, '5': 9, '8': {}, '10': 'uploadId'},
    {'1': 'purpose', '3': 12, '4': 1, '5': 9, '8': {}, '10': 'purpose'},
    {'1': 'state', '3': 13, '4': 1, '5': 9, '8': {}, '10': 'state'},
    {'1': 'sealed_key', '3': 14, '4': 1, '5': 9, '8': {}, '10': 'sealedKey'},
    {'1': 'file_sha256', '3': 17, '4': 1, '5': 9, '8': {}, '10': 'fileSha256'},
    {
      '1': 'cover_file_id',
      '3': 18,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'coverFileId'
    },
    {
      '1': 'thumbnail_url',
      '3': 19,
      '4': 1,
      '5': 9,
      '8': {},
      '10': 'thumbnailUrl'
    },
    {'1': 'duration', '3': 20, '4': 1, '5': 3, '8': {}, '10': 'duration'},
    {'1': 'width', '3': 21, '4': 1, '5': 3, '8': {}, '10': 'width'},
    {'1': 'height', '3': 22, '4': 1, '5': 3, '8': {}, '10': 'height'},
    {
      '1': 'next_check_at',
      '3': 23,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'nextCheckAt'
    },
    {
      '1': 'upload_deadline',
      '3': 25,
      '4': 1,
      '5': 3,
      '8': {},
      '10': 'uploadDeadline'
    },
  ],
  '7': {},
  '9': [
    {'1': 15, '2': 16},
    {'1': 16, '2': 17},
    {'1': 24, '2': 25},
  ],
};

/// Descriptor for `ModelAsset`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelAssetDescriptor = $convert.base64Decode(
    'CgpNb2RlbEFzc2V0EhoKAmlkGAEgASgJQgra8xgGCgJpZBgBUgJpZBIpCghvd25lcl9pZBgCIA'
    'EoA0IO2vMYCgoIb3duZXJfaWRSB293bmVySWQSLwoKcmVxdWVzdF9pZBgDIAEoCUIQ2vMYDAoK'
    'cmVxdWVzdF9pZFIJcmVxdWVzdElkEh4KBHNpemUYBCABKANCCtrzGAYKBHNpemVSBHNpemUSLw'
    'oKbWVkaWFfdHlwZRgFIAEoCUIQ2vMYDAoKbWVkaWFfdHlwZVIJbWVkaWFUeXBlEioKCGZpbGVu'
    'YW1lGAYgASgJQg7a8xgKCghmaWxlbmFtZVIIZmlsZW5hbWUSHgoEbW9kZRgHIAEoA0IK2vMYBg'
    'oEbW9kZVIEbW9kZRIvCgpuZXh0X2NodW5rGAggASgDQhDa8xgMCgpuZXh0X2NodW5rUgluZXh0'
    'Q2h1bmsSIQoFcmVhZHkYCSABKAhCC9rzGAcKBXJlYWR5UgVyZWFkeRIjCgZrZXlfaWQYCiABKA'
    'lCDNrzGAgKBmtleV9pZFIFa2V5SWQSLAoJdXBsb2FkX2lkGAsgASgJQg/a8xgLCgl1cGxvYWRf'
    'aWRSCHVwbG9hZElkEicKB3B1cnBvc2UYDCABKAlCDdrzGAkKB3B1cnBvc2VSB3B1cnBvc2USIQ'
    'oFc3RhdGUYDSABKAlCC9rzGAcKBXN0YXRlUgVzdGF0ZRIvCgpzZWFsZWRfa2V5GA4gASgJQhDa'
    '8xgMCgpzZWFsZWRfa2V5UglzZWFsZWRLZXkSMgoLZmlsZV9zaGEyNTYYESABKAlCEdrzGA0KC2'
    'ZpbGVfc2hhMjU2UgpmaWxlU2hhMjU2EjcKDWNvdmVyX2ZpbGVfaWQYEiABKAlCE9rzGA8KDWNv'
    'dmVyX2ZpbGVfaWRSC2NvdmVyRmlsZUlkEjgKDXRodW1ibmFpbF91cmwYEyABKAlCE9rzGA8KDX'
    'RodW1ibmFpbF91cmxSDHRodW1ibmFpbFVybBIqCghkdXJhdGlvbhgUIAEoA0IO2vMYCgoIZHVy'
    'YXRpb25SCGR1cmF0aW9uEiEKBXdpZHRoGBUgASgDQgva8xgHCgV3aWR0aFIFd2lkdGgSJAoGaG'
    'VpZ2h0GBYgASgDQgza8xgICgZoZWlnaHRSBmhlaWdodBI3Cg1uZXh0X2NoZWNrX2F0GBcgASgD'
    'QhPa8xgPCg1uZXh0X2NoZWNrX2F0UgtuZXh0Q2hlY2tBdBI+Cg91cGxvYWRfZGVhZGxpbmUYGS'
    'ABKANCFdrzGBEKD3VwbG9hZF9kZWFkbGluZVIOdXBsb2FkRGVhZGxpbmU6Q9LzGD8KC21lZGlh'
    'X2ZpbGVzEjAKFm1lZGlhX3VwbG9hZF9vcGVyYXRpb24SCG93bmVyX2lkEgpyZXF1ZXN0X2lkGA'
    'FKBAgPEBBKBAgQEBFKBAgYEBk=');
