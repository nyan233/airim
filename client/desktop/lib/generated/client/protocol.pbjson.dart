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
    {'1': 'retry_after', '3': 6, '4': 1, '5': 9, '10': 'retryAfter'},
  ],
};

/// Descriptor for `ServiceError`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceErrorDescriptor = $convert.base64Decode(
    'CgxTZXJ2aWNlRXJyb3ISFgoGc291cmNlGAEgASgJUgZzb3VyY2USEgoEY29kZRgCIAEoBVIEY2'
    '9kZRIYCgdtZXNzYWdlGAMgASgJUgdtZXNzYWdlEh8KC2h0dHBfc3RhdHVzGAQgASgFUgpodHRw'
    'U3RhdHVzEh0KCnJlcXVlc3RfaWQYBSABKAlSCXJlcXVlc3RJZBIfCgtyZXRyeV9hZnRlchgGIA'
    'EoCVIKcmV0cnlBZnRlcg==');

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

@$core.Deprecated('Use sealTextRequestDescriptor instead')
const SealTextRequest$json = {
  '1': 'SealTextRequest',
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
      '1': 'sender',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Bundle',
      '10': 'sender'
    },
    {
      '1': 'recipients',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.key.Bundle',
      '10': 'recipients'
    },
    {'1': 'peer_id', '3': 4, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'client_msg_id', '3': 5, '4': 1, '5': 9, '10': 'clientMsgId'},
    {'1': 'text', '3': 6, '4': 1, '5': 9, '10': 'text'},
  ],
};

/// Descriptor for `SealTextRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sealTextRequestDescriptor = $convert.base64Decode(
    'Cg9TZWFsVGV4dFJlcXVlc3QSLAoEa2V5cxgBIAEoCzIYLmFpcmltLmNsaWVudC5EZXZpY2VLZX'
    'lzUgRrZXlzEikKBnNlbmRlchgCIAEoCzIRLmFpcmltLmtleS5CdW5kbGVSBnNlbmRlchIxCgpy'
    'ZWNpcGllbnRzGAMgAygLMhEuYWlyaW0ua2V5LkJ1bmRsZVIKcmVjaXBpZW50cxIXCgdwZWVyX2'
    'lkGAQgASgDUgZwZWVySWQSIgoNY2xpZW50X21zZ19pZBgFIAEoCVILY2xpZW50TXNnSWQSEgoE'
    'dGV4dBgGIAEoCVIEdGV4dA==');

@$core.Deprecated('Use sealedEnvelopeDescriptor instead')
const SealedEnvelope$json = {
  '1': 'SealedEnvelope',
  '2': [
    {
      '1': 'sender',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Bundle',
      '10': 'sender'
    },
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'client_msg_id', '3': 3, '4': 1, '5': 9, '10': 'clientMsgId'},
    {'1': 'recipient_user_id', '3': 4, '4': 1, '5': 3, '10': 'recipientUserId'},
    {
      '1': 'recipient_device_id',
      '3': 5,
      '4': 1,
      '5': 9,
      '10': 'recipientDeviceId'
    },
    {
      '1': 'recipient_fingerprint',
      '3': 6,
      '4': 1,
      '5': 12,
      '10': 'recipientFingerprint'
    },
    {'1': 'ciphertext', '3': 7, '4': 1, '5': 12, '10': 'ciphertext'},
    {'1': 'signature', '3': 8, '4': 1, '5': 12, '10': 'signature'},
  ],
};

/// Descriptor for `SealedEnvelope`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sealedEnvelopeDescriptor = $convert.base64Decode(
    'Cg5TZWFsZWRFbnZlbG9wZRIpCgZzZW5kZXIYASABKAsyES5haXJpbS5rZXkuQnVuZGxlUgZzZW'
    '5kZXISFwoHcGVlcl9pZBgCIAEoA1IGcGVlcklkEiIKDWNsaWVudF9tc2dfaWQYAyABKAlSC2Ns'
    'aWVudE1zZ0lkEioKEXJlY2lwaWVudF91c2VyX2lkGAQgASgDUg9yZWNpcGllbnRVc2VySWQSLg'
    'oTcmVjaXBpZW50X2RldmljZV9pZBgFIAEoCVIRcmVjaXBpZW50RGV2aWNlSWQSMwoVcmVjaXBp'
    'ZW50X2ZpbmdlcnByaW50GAYgASgMUhRyZWNpcGllbnRGaW5nZXJwcmludBIeCgpjaXBoZXJ0ZX'
    'h0GAcgASgMUgpjaXBoZXJ0ZXh0EhwKCXNpZ25hdHVyZRgIIAEoDFIJc2lnbmF0dXJl');

@$core.Deprecated('Use sealedTextDescriptor instead')
const SealedText$json = {
  '1': 'SealedText',
  '2': [
    {
      '1': 'envelopes',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.client.SealedEnvelope',
      '10': 'envelopes'
    },
  ],
};

/// Descriptor for `SealedText`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sealedTextDescriptor = $convert.base64Decode(
    'CgpTZWFsZWRUZXh0EjoKCWVudmVsb3BlcxgBIAMoCzIcLmFpcmltLmNsaWVudC5TZWFsZWRFbn'
    'ZlbG9wZVIJZW52ZWxvcGVz');

@$core.Deprecated('Use openTextRequestDescriptor instead')
const OpenTextRequest$json = {
  '1': 'OpenTextRequest',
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
      '1': 'local',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Bundle',
      '10': 'local'
    },
    {
      '1': 'envelope',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.client.SealedEnvelope',
      '10': 'envelope'
    },
    {'1': 'sender_id', '3': 4, '4': 1, '5': 3, '10': 'senderId'},
    {'1': 'peer_id', '3': 5, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'pinned_fingerprint',
      '3': 6,
      '4': 1,
      '5': 12,
      '10': 'pinnedFingerprint'
    },
  ],
};

/// Descriptor for `OpenTextRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List openTextRequestDescriptor = $convert.base64Decode(
    'Cg9PcGVuVGV4dFJlcXVlc3QSLAoEa2V5cxgBIAEoCzIYLmFpcmltLmNsaWVudC5EZXZpY2VLZX'
    'lzUgRrZXlzEicKBWxvY2FsGAIgASgLMhEuYWlyaW0ua2V5LkJ1bmRsZVIFbG9jYWwSOAoIZW52'
    'ZWxvcGUYAyABKAsyHC5haXJpbS5jbGllbnQuU2VhbGVkRW52ZWxvcGVSCGVudmVsb3BlEhsKCX'
    'NlbmRlcl9pZBgEIAEoA1IIc2VuZGVySWQSFwoHcGVlcl9pZBgFIAEoA1IGcGVlcklkEi0KEnBp'
    'bm5lZF9maW5nZXJwcmludBgGIAEoDFIRcGlubmVkRmluZ2VycHJpbnQ=');

@$core.Deprecated('Use openTextResponseDescriptor instead')
const OpenTextResponse$json = {
  '1': 'OpenTextResponse',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
  ],
};

/// Descriptor for `OpenTextResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List openTextResponseDescriptor = $convert
    .base64Decode('ChBPcGVuVGV4dFJlc3BvbnNlEhIKBHRleHQYASABKAlSBHRleHQ=');

@$core.Deprecated('Use linkPreviewRequestDescriptor instead')
const LinkPreviewRequest$json = {
  '1': 'LinkPreviewRequest',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
  ],
};

/// Descriptor for `LinkPreviewRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List linkPreviewRequestDescriptor = $convert
    .base64Decode('ChJMaW5rUHJldmlld1JlcXVlc3QSEAoDdXJsGAEgASgJUgN1cmw=');

@$core.Deprecated('Use linkPreviewResponseDescriptor instead')
const LinkPreviewResponse$json = {
  '1': 'LinkPreviewResponse',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'logo_png', '3': 4, '4': 1, '5': 12, '10': 'logoPng'},
  ],
};

/// Descriptor for `LinkPreviewResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List linkPreviewResponseDescriptor = $convert.base64Decode(
    'ChNMaW5rUHJldmlld1Jlc3BvbnNlEhAKA3VybBgBIAEoCVIDdXJsEhQKBXRpdGxlGAIgASgJUg'
    'V0aXRsZRIgCgtkZXNjcmlwdGlvbhgDIAEoCVILZGVzY3JpcHRpb24SGQoIbG9nb19wbmcYBCAB'
    'KAxSB2xvZ29Qbmc=');

@$core.Deprecated('Use generateMediaKeyRequestDescriptor instead')
const GenerateMediaKeyRequest$json = {
  '1': 'GenerateMediaKeyRequest',
};

/// Descriptor for `GenerateMediaKeyRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List generateMediaKeyRequestDescriptor =
    $convert.base64Decode('ChdHZW5lcmF0ZU1lZGlhS2V5UmVxdWVzdA==');

@$core.Deprecated('Use mediaKeyDescriptor instead')
const MediaKey$json = {
  '1': 'MediaKey',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 12, '10': 'key'},
    {'1': 'nonce_prefix', '3': 2, '4': 1, '5': 12, '10': 'noncePrefix'},
    {'1': 'context_id', '3': 3, '4': 1, '5': 12, '10': 'contextId'},
  ],
};

/// Descriptor for `MediaKey`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mediaKeyDescriptor = $convert.base64Decode(
    'CghNZWRpYUtleRIQCgNrZXkYASABKAxSA2tleRIhCgxub25jZV9wcmVmaXgYAiABKAxSC25vbm'
    'NlUHJlZml4Eh0KCmNvbnRleHRfaWQYAyABKAxSCWNvbnRleHRJZA==');

@$core.Deprecated('Use mediaChunkRequestDescriptor instead')
const MediaChunkRequest$json = {
  '1': 'MediaChunkRequest',
  '2': [
    {
      '1': 'key',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.client.MediaKey',
      '10': 'key'
    },
    {'1': 'index', '3': 2, '4': 1, '5': 13, '10': 'index'},
    {'1': 'plaintext_size', '3': 3, '4': 1, '5': 3, '10': 'plaintextSize'},
    {'1': 'data', '3': 4, '4': 1, '5': 12, '10': 'data'},
    {'1': 'decrypt', '3': 5, '4': 1, '5': 8, '10': 'decrypt'},
  ],
};

/// Descriptor for `MediaChunkRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mediaChunkRequestDescriptor = $convert.base64Decode(
    'ChFNZWRpYUNodW5rUmVxdWVzdBIoCgNrZXkYASABKAsyFi5haXJpbS5jbGllbnQuTWVkaWFLZX'
    'lSA2tleRIUCgVpbmRleBgCIAEoDVIFaW5kZXgSJQoOcGxhaW50ZXh0X3NpemUYAyABKANSDXBs'
    'YWludGV4dFNpemUSEgoEZGF0YRgEIAEoDFIEZGF0YRIYCgdkZWNyeXB0GAUgASgIUgdkZWNyeX'
    'B0');

@$core.Deprecated('Use mediaChunkResponseDescriptor instead')
const MediaChunkResponse$json = {
  '1': 'MediaChunkResponse',
  '2': [
    {'1': 'data', '3': 1, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `MediaChunkResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mediaChunkResponseDescriptor = $convert
    .base64Decode('ChJNZWRpYUNodW5rUmVzcG9uc2USEgoEZGF0YRgBIAEoDFIEZGF0YQ==');

@$core.Deprecated('Use uploadAvatarRequestDescriptor instead')
const UploadAvatarRequest$json = {
  '1': 'UploadAvatarRequest',
  '2': [
    {'1': 'data', '3': 1, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `UploadAvatarRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadAvatarRequestDescriptor = $convert
    .base64Decode('ChNVcGxvYWRBdmF0YXJSZXF1ZXN0EhIKBGRhdGEYASABKAxSBGRhdGE=');
