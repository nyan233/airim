// This is a generated file - do not edit.
//
// Generated from client/protocol.proto.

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

@$core.Deprecated('Use invokeRequestDescriptor instead')
const InvokeRequest$json = {
  '1': 'InvokeRequest',
  '2': [
    {'1': 'route', '3': 1, '4': 1, '5': 9, '10': 'route'},
    {
      '1': 'request',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Any',
      '10': 'request'
    },
  ],
};

/// Descriptor for `InvokeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invokeRequestDescriptor = $convert.base64Decode(
    'Cg1JbnZva2VSZXF1ZXN0EhQKBXJvdXRlGAEgASgJUgVyb3V0ZRIuCgdyZXF1ZXN0GAIgASgLMh'
    'QuZ29vZ2xlLnByb3RvYnVmLkFueVIHcmVxdWVzdA==');

@$core.Deprecated('Use invokeResponseDescriptor instead')
const InvokeResponse$json = {
  '1': 'InvokeResponse',
  '2': [
    {
      '1': 'response',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Any',
      '9': 0,
      '10': 'response'
    },
    {
      '1': 'error',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.client.ServiceError',
      '9': 0,
      '10': 'error'
    },
  ],
  '8': [
    {'1': 'result'},
  ],
};

/// Descriptor for `InvokeResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invokeResponseDescriptor = $convert.base64Decode(
    'Cg5JbnZva2VSZXNwb25zZRIyCghyZXNwb25zZRgBIAEoCzIULmdvb2dsZS5wcm90b2J1Zi5Bbn'
    'lIAFIIcmVzcG9uc2USMgoFZXJyb3IYAiABKAsyGi5haXJpbS5jbGllbnQuU2VydmljZUVycm9y'
    'SABSBWVycm9yQggKBnJlc3VsdA==');

@$core.Deprecated('Use serviceErrorDescriptor instead')
const ServiceError$json = {
  '1': 'ServiceError',
  '2': [
    {'1': 'source', '3': 1, '4': 1, '5': 9, '10': 'source'},
    {'1': 'code', '3': 2, '4': 1, '5': 5, '10': 'code'},
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
    {'1': 'http_status', '3': 4, '4': 1, '5': 5, '10': 'httpStatus'},
    {'1': 'request_id', '3': 5, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `ServiceError`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceErrorDescriptor = $convert.base64Decode(
    'CgxTZXJ2aWNlRXJyb3ISFgoGc291cmNlGAEgASgJUgZzb3VyY2USEgoEY29kZRgCIAEoBVIEY2'
    '9kZRIYCgdtZXNzYWdlGAMgASgJUgdtZXNzYWdlEh8KC2h0dHBfc3RhdHVzGAQgASgFUgpodHRw'
    'U3RhdHVzEh0KCnJlcXVlc3RfaWQYBSABKAlSCXJlcXVlc3RJZA==');

@$core.Deprecated('Use deviceKeysDescriptor instead')
const DeviceKeys$json = {
  '1': 'DeviceKeys',
  '2': [
    {'1': 'identity_seed', '3': 1, '4': 1, '5': 12, '10': 'identitySeed'},
    {
      '1': 'agreement_private_key',
      '3': 2,
      '4': 1,
      '5': 12,
      '10': 'agreementPrivateKey'
    },
  ],
};

/// Descriptor for `DeviceKeys`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceKeysDescriptor = $convert.base64Decode(
    'CgpEZXZpY2VLZXlzEiMKDWlkZW50aXR5X3NlZWQYASABKAxSDGlkZW50aXR5U2VlZBIyChVhZ3'
    'JlZW1lbnRfcHJpdmF0ZV9rZXkYAiABKAxSE2FncmVlbWVudFByaXZhdGVLZXk=');

@$core.Deprecated('Use generateDeviceKeysRequestDescriptor instead')
const GenerateDeviceKeysRequest$json = {
  '1': 'GenerateDeviceKeysRequest',
};

/// Descriptor for `GenerateDeviceKeysRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List generateDeviceKeysRequestDescriptor =
    $convert.base64Decode('ChlHZW5lcmF0ZURldmljZUtleXNSZXF1ZXN0');

@$core.Deprecated('Use buildPublishRequestDescriptor instead')
const BuildPublishRequest$json = {
  '1': 'BuildPublishRequest',
  '2': [
    {
      '1': 'keys',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.client.DeviceKeys',
      '10': 'keys'
    },
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_id', '3': 3, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'expected_version', '3': 4, '4': 1, '5': 3, '10': 'expectedVersion'},
    {'1': 'session_token', '3': 5, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `BuildPublishRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List buildPublishRequestDescriptor = $convert.base64Decode(
    'ChNCdWlsZFB1Ymxpc2hSZXF1ZXN0EiwKBGtleXMYASABKAsyGC5haXJpbS5jbGllbnQuRGV2aW'
    'NlS2V5c1IEa2V5cxIXCgd1c2VyX2lkGAIgASgDUgZ1c2VySWQSGwoJZGV2aWNlX2lkGAMgASgJ'
    'UghkZXZpY2VJZBIpChBleHBlY3RlZF92ZXJzaW9uGAQgASgDUg9leHBlY3RlZFZlcnNpb24SIw'
    'oNc2Vzc2lvbl90b2tlbhgFIAEoCVIMc2Vzc2lvblRva2Vu');

@$core.Deprecated('Use verifyBundleRequestDescriptor instead')
const VerifyBundleRequest$json = {
  '1': 'VerifyBundleRequest',
  '2': [
    {
      '1': 'bundle',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Bundle',
      '10': 'bundle'
    },
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_id', '3': 3, '4': 1, '5': 9, '10': 'deviceId'},
    {
      '1': 'pinned_fingerprint',
      '3': 4,
      '4': 1,
      '5': 12,
      '10': 'pinnedFingerprint'
    },
  ],
};

/// Descriptor for `VerifyBundleRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List verifyBundleRequestDescriptor = $convert.base64Decode(
    'ChNWZXJpZnlCdW5kbGVSZXF1ZXN0EikKBmJ1bmRsZRgBIAEoCzIRLmFpcmltLmtleS5CdW5kbG'
    'VSBmJ1bmRsZRIXCgd1c2VyX2lkGAIgASgDUgZ1c2VySWQSGwoJZGV2aWNlX2lkGAMgASgJUghk'
    'ZXZpY2VJZBItChJwaW5uZWRfZmluZ2VycHJpbnQYBCABKAxSEXBpbm5lZEZpbmdlcnByaW50');

@$core.Deprecated('Use verifyBundleResponseDescriptor instead')
const VerifyBundleResponse$json = {
  '1': 'VerifyBundleResponse',
};

/// Descriptor for `VerifyBundleResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List verifyBundleResponseDescriptor =
    $convert.base64Decode('ChRWZXJpZnlCdW5kbGVSZXNwb25zZQ==');

@$core.Deprecated('Use exchangeRequestDescriptor instead')
const ExchangeRequest$json = {
  '1': 'ExchangeRequest',
  '2': [
    {
      '1': 'keys',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.client.DeviceKeys',
      '10': 'keys'
    },
    {
      '1': 'peer',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.client.VerifyBundleRequest',
      '10': 'peer'
    },
    {'1': 'user_id', '3': 3, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_id', '3': 4, '4': 1, '5': 9, '10': 'deviceId'},
  ],
};

/// Descriptor for `ExchangeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List exchangeRequestDescriptor = $convert.base64Decode(
    'Cg9FeGNoYW5nZVJlcXVlc3QSLAoEa2V5cxgBIAEoCzIYLmFpcmltLmNsaWVudC5EZXZpY2VLZX'
    'lzUgRrZXlzEjUKBHBlZXIYAiABKAsyIS5haXJpbS5jbGllbnQuVmVyaWZ5QnVuZGxlUmVxdWVz'
    'dFIEcGVlchIXCgd1c2VyX2lkGAMgASgDUgZ1c2VySWQSGwoJZGV2aWNlX2lkGAQgASgJUghkZX'
    'ZpY2VJZA==');

@$core.Deprecated('Use exchangeResponseDescriptor instead')
const ExchangeResponse$json = {
  '1': 'ExchangeResponse',
  '2': [
    {'1': 'session_key', '3': 1, '4': 1, '5': 12, '10': 'sessionKey'},
  ],
};

/// Descriptor for `ExchangeResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List exchangeResponseDescriptor = $convert.base64Decode(
    'ChBFeGNoYW5nZVJlc3BvbnNlEh8KC3Nlc3Npb25fa2V5GAEgASgMUgpzZXNzaW9uS2V5');
