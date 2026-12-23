// This is a generated file - do not edit.
//
// Generated from common/http.proto.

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

@$core.Deprecated('Use rawHeaderDescriptor instead')
const RawHeader$json = {
  '1': 'RawHeader',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
};

/// Descriptor for `RawHeader`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rawHeaderDescriptor = $convert.base64Decode(
    'CglSYXdIZWFkZXISEgoEbmFtZRgBIAEoCVIEbmFtZRIUCgV2YWx1ZRgCIAEoCVIFdmFsdWU=');

@$core.Deprecated('Use rawReqDescriptor instead')
const RawReq$json = {
  '1': 'RawReq',
  '2': [
    {'1': 'content_type', '3': 1, '4': 1, '5': 9, '10': 'contentType'},
    {'1': 'body', '3': 2, '4': 1, '5': 12, '10': 'body'},
    {'1': 'method', '3': 3, '4': 1, '5': 9, '10': 'method'},
    {'1': 'request_uri', '3': 4, '4': 1, '5': 9, '10': 'requestUri'},
    {
      '1': 'headers',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.airim.common.RawHeader',
      '10': 'headers'
    },
    {'1': 'host', '3': 6, '4': 1, '5': 9, '10': 'host'},
  ],
};

/// Descriptor for `RawReq`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rawReqDescriptor = $convert.base64Decode(
    'CgZSYXdSZXESIQoMY29udGVudF90eXBlGAEgASgJUgtjb250ZW50VHlwZRISCgRib2R5GAIgAS'
    'gMUgRib2R5EhYKBm1ldGhvZBgDIAEoCVIGbWV0aG9kEh8KC3JlcXVlc3RfdXJpGAQgASgJUgpy'
    'ZXF1ZXN0VXJpEjEKB2hlYWRlcnMYBSADKAsyFy5haXJpbS5jb21tb24uUmF3SGVhZGVyUgdoZW'
    'FkZXJzEhIKBGhvc3QYBiABKAlSBGhvc3Q=');

@$core.Deprecated('Use rawRspDescriptor instead')
const RawRsp$json = {
  '1': 'RawRsp',
  '2': [
    {'1': 'http_code', '3': 1, '4': 1, '5': 5, '10': 'httpCode'},
    {
      '1': 'headers',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.common.RawHeader',
      '10': 'headers'
    },
    {'1': 'content_type', '3': 3, '4': 1, '5': 9, '10': 'contentType'},
    {'1': 'body', '3': 4, '4': 1, '5': 12, '10': 'body'},
    {
      '1': 'status',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
  ],
};

/// Descriptor for `RawRsp`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rawRspDescriptor = $convert.base64Decode(
    'CgZSYXdSc3ASGwoJaHR0cF9jb2RlGAEgASgFUghodHRwQ29kZRIxCgdoZWFkZXJzGAIgAygLMh'
    'cuYWlyaW0uY29tbW9uLlJhd0hlYWRlclIHaGVhZGVycxIhCgxjb250ZW50X3R5cGUYAyABKAlS'
    'C2NvbnRlbnRUeXBlEhIKBGJvZHkYBCABKAxSBGJvZHkSLAoGc3RhdHVzGAUgASgLMhQuYWlyaW'
    '0uY29tbW9uLlN0YXR1c1IGc3RhdHVz');
