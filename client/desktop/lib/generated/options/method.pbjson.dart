// This is a generated file - do not edit.
//
// Generated from options/method.proto.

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

@$core.Deprecated('Use serviceKindDescriptor instead')
const ServiceKind$json = {
  '1': 'ServiceKind',
  '2': [
    {'1': 'SERVICE_KIND_UNSPECIFIED', '2': 0},
    {'1': 'SERVICE_KIND_INFRA', '2': 1},
    {'1': 'SERVICE_KIND_BIZ', '2': 2},
  ],
};

/// Descriptor for `ServiceKind`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List serviceKindDescriptor = $convert.base64Decode(
    'CgtTZXJ2aWNlS2luZBIcChhTRVJWSUNFX0tJTkRfVU5TUEVDSUZJRUQQABIWChJTRVJWSUNFX0'
    'tJTkRfSU5GUkEQARIUChBTRVJWSUNFX0tJTkRfQklaEAI=');

@$core.Deprecated('Use methodVisibilityDescriptor instead')
const MethodVisibility$json = {
  '1': 'MethodVisibility',
  '2': [
    {'1': 'METHOD_VISIBILITY_UNSPECIFIED', '2': 0},
    {'1': 'METHOD_VISIBILITY_INTERNAL', '2': 1},
    {'1': 'METHOD_VISIBILITY_EXTERNAL', '2': 2},
  ],
};

/// Descriptor for `MethodVisibility`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List methodVisibilityDescriptor = $convert.base64Decode(
    'ChBNZXRob2RWaXNpYmlsaXR5EiEKHU1FVEhPRF9WSVNJQklMSVRZX1VOU1BFQ0lGSUVEEAASHg'
    'oaTUVUSE9EX1ZJU0lCSUxJVFlfSU5URVJOQUwQARIeChpNRVRIT0RfVklTSUJJTElUWV9FWFRF'
    'Uk5BTBAC');

@$core.Deprecated('Use serviceMetadataDescriptor instead')
const ServiceMetadata$json = {
  '1': 'ServiceMetadata',
  '2': [
    {'1': 'service', '3': 1, '4': 1, '5': 9, '10': 'service'},
    {
      '1': 'kind',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.ServiceKind',
      '10': 'kind'
    },
    {
      '1': 'methods',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.MethodMetadata',
      '10': 'methods'
    },
  ],
};

/// Descriptor for `ServiceMetadata`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceMetadataDescriptor = $convert.base64Decode(
    'Cg9TZXJ2aWNlTWV0YWRhdGESGAoHc2VydmljZRgBIAEoCVIHc2VydmljZRImCgRraW5kGAIgAS'
    'gOMhIuYWlyaW0uU2VydmljZUtpbmRSBGtpbmQSLwoHbWV0aG9kcxgDIAMoCzIVLmFpcmltLk1l'
    'dGhvZE1ldGFkYXRhUgdtZXRob2Rz');

@$core.Deprecated('Use methodMetadataDescriptor instead')
const MethodMetadata$json = {
  '1': 'MethodMetadata',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'visibility',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.MethodVisibility',
      '10': 'visibility'
    },
    {'1': 'rate_per_second', '3': 3, '4': 1, '5': 13, '10': 'ratePerSecond'},
    {'1': 'burst', '3': 4, '4': 1, '5': 13, '10': 'burst'},
    {'1': 'credential', '3': 5, '4': 1, '5': 9, '10': 'credential'},
    {'1': 'allow_anonymous', '3': 6, '4': 1, '5': 8, '10': 'allowAnonymous'},
    {'1': 'raw_http', '3': 7, '4': 1, '5': 8, '10': 'rawHttp'},
  ],
};

/// Descriptor for `MethodMetadata`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List methodMetadataDescriptor = $convert.base64Decode(
    'Cg5NZXRob2RNZXRhZGF0YRISCgRuYW1lGAEgASgJUgRuYW1lEjcKCnZpc2liaWxpdHkYAiABKA'
    '4yFy5haXJpbS5NZXRob2RWaXNpYmlsaXR5Ugp2aXNpYmlsaXR5EiYKD3JhdGVfcGVyX3NlY29u'
    'ZBgDIAEoDVINcmF0ZVBlclNlY29uZBIUCgVidXJzdBgEIAEoDVIFYnVyc3QSHgoKY3JlZGVudG'
    'lhbBgFIAEoCVIKY3JlZGVudGlhbBInCg9hbGxvd19hbm9ueW1vdXMYBiABKAhSDmFsbG93QW5v'
    'bnltb3VzEhkKCHJhd19odHRwGAcgASgIUgdyYXdIdHRw');
