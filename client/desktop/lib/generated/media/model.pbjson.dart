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
  ],
  '7': {},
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
    'lCDNrzGAgKBmtleV9pZFIFa2V5SWQ6RNLzGEAKDG1lZGlhX2Fzc2V0cxIwChZtZWRpYV91cGxv'
    'YWRfb3BlcmF0aW9uEghvd25lcl9pZBIKcmVxdWVzdF9pZBgB');

@$core.Deprecated('Use modelChunkDescriptor instead')
const ModelChunk$json = {
  '1': 'ModelChunk',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '8': {}, '10': 'key'},
    {'1': 'data', '3': 2, '4': 1, '5': 12, '8': {}, '10': 'data'},
  ],
  '7': {},
};

/// Descriptor for `ModelChunk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelChunkDescriptor = $convert.base64Decode(
    'CgpNb2RlbENodW5rEiQKA2tleRgBIAEoCUIS2vMYDgoKcmVjb3JkX2tleRgBUgNrZXkSHgoEZG'
    'F0YRgCIAEoDEIK2vMYBgoEZGF0YVIEZGF0YToS0vMYDgoMbWVkaWFfY2h1bmtz');
