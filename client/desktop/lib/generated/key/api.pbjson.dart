// This is a generated file - do not edit.
//
// Generated from key/api.proto.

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
    {'1': 'KEY_SUCCESS', '2': 0},
    {'1': 'KEY_SYSTEM', '2': -1},
    {'1': 'KEY_INVALID_ARGUMENT', '2': 10000},
    {'1': 'KEY_FORBIDDEN', '2': 10001},
    {'1': 'KEY_NOT_FOUND', '2': 10002},
    {'1': 'KEY_VERSION_CONFLICT', '2': 10003},
    {'1': 'KEY_RECIPIENT_OFFLINE', '2': 10004},
  ],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSDwoLS0VZX1NVQ0NFU1MQABIXCgpLRVlfU1lTVEVNEP///////////wESGQ'
    'oUS0VZX0lOVkFMSURfQVJHVU1FTlQQkE4SEgoNS0VZX0ZPUkJJRERFThCRThISCg1LRVlfTk9U'
    'X0ZPVU5EEJJOEhkKFEtFWV9WRVJTSU9OX0NPTkZMSUNUEJNOEhoKFUtFWV9SRUNJUElFTlRfT0'
    'ZGTElORRCUTg==');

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
      '6': '.airim.key.ErrorCode',
      '10': 'code'
    },
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `Status`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statusDescriptor = $convert.base64Decode(
    'CgZTdGF0dXMSFgoGc291cmNlGAEgASgJUgZzb3VyY2USKAoEY29kZRgCIAEoDjIULmFpcmltLm'
    'tleS5FcnJvckNvZGVSBGNvZGUSGAoHbWVzc2FnZRgDIAEoCVIHbWVzc2FnZQ==');

@$core.Deprecated('Use bundleDescriptor instead')
const Bundle$json = {
  '1': 'Bundle',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_id', '3': 2, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'version', '3': 3, '4': 1, '5': 3, '10': 'version'},
    {
      '1': 'identity_public_key',
      '3': 4,
      '4': 1,
      '5': 12,
      '10': 'identityPublicKey'
    },
    {
      '1': 'agreement_public_key',
      '3': 5,
      '4': 1,
      '5': 12,
      '10': 'agreementPublicKey'
    },
    {'1': 'signature', '3': 6, '4': 1, '5': 12, '10': 'signature'},
    {'1': 'fingerprint', '3': 7, '4': 1, '5': 12, '10': 'fingerprint'},
    {'1': 'revoked', '3': 8, '4': 1, '5': 8, '10': 'revoked'},
    {'1': 'online', '3': 9, '4': 1, '5': 8, '10': 'online'},
  ],
};

/// Descriptor for `Bundle`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bundleDescriptor = $convert.base64Decode(
    'CgZCdW5kbGUSFwoHdXNlcl9pZBgBIAEoA1IGdXNlcklkEhsKCWRldmljZV9pZBgCIAEoCVIIZG'
    'V2aWNlSWQSGAoHdmVyc2lvbhgDIAEoA1IHdmVyc2lvbhIuChNpZGVudGl0eV9wdWJsaWNfa2V5'
    'GAQgASgMUhFpZGVudGl0eVB1YmxpY0tleRIwChRhZ3JlZW1lbnRfcHVibGljX2tleRgFIAEoDF'
    'ISYWdyZWVtZW50UHVibGljS2V5EhwKCXNpZ25hdHVyZRgGIAEoDFIJc2lnbmF0dXJlEiAKC2Zp'
    'bmdlcnByaW50GAcgASgMUgtmaW5nZXJwcmludBIYCgdyZXZva2VkGAggASgIUgdyZXZva2VkEh'
    'YKBm9ubGluZRgJIAEoCFIGb25saW5l');

@$core.Deprecated('Use publishRequestDescriptor instead')
const PublishRequest$json = {
  '1': 'PublishRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'expected_version', '3': 2, '4': 1, '5': 3, '10': 'expectedVersion'},
    {
      '1': 'identity_public_key',
      '3': 3,
      '4': 1,
      '5': 12,
      '10': 'identityPublicKey'
    },
    {
      '1': 'agreement_public_key',
      '3': 4,
      '4': 1,
      '5': 12,
      '10': 'agreementPublicKey'
    },
    {'1': 'signature', '3': 5, '4': 1, '5': 12, '10': 'signature'},
  ],
};

/// Descriptor for `PublishRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishRequestDescriptor = $convert.base64Decode(
    'Cg5QdWJsaXNoUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SKQ'
    'oQZXhwZWN0ZWRfdmVyc2lvbhgCIAEoA1IPZXhwZWN0ZWRWZXJzaW9uEi4KE2lkZW50aXR5X3B1'
    'YmxpY19rZXkYAyABKAxSEWlkZW50aXR5UHVibGljS2V5EjAKFGFncmVlbWVudF9wdWJsaWNfa2'
    'V5GAQgASgMUhJhZ3JlZW1lbnRQdWJsaWNLZXkSHAoJc2lnbmF0dXJlGAUgASgMUglzaWduYXR1'
    'cmU=');

@$core.Deprecated('Use revokeRequestDescriptor instead')
const RevokeRequest$json = {
  '1': 'RevokeRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'expected_version', '3': 2, '4': 1, '5': 3, '10': 'expectedVersion'},
  ],
};

/// Descriptor for `RevokeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List revokeRequestDescriptor = $convert.base64Decode(
    'Cg1SZXZva2VSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIpCh'
    'BleHBlY3RlZF92ZXJzaW9uGAIgASgDUg9leHBlY3RlZFZlcnNpb24=');

@$core.Deprecated('Use listRequestDescriptor instead')
const ListRequest$json = {
  '1': 'ListRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'after_device_id', '3': 3, '4': 1, '5': 9, '10': 'afterDeviceId'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listRequestDescriptor = $convert.base64Decode(
    'CgtMaXN0UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFwoHdX'
    'Nlcl9pZBgCIAEoA1IGdXNlcklkEiYKD2FmdGVyX2RldmljZV9pZBgDIAEoCVINYWZ0ZXJEZXZp'
    'Y2VJZBIUCgVsaW1pdBgEIAEoDVIFbGltaXQ=');

@$core.Deprecated('Use bundleResponseDescriptor instead')
const BundleResponse$json = {
  '1': 'BundleResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Status',
      '10': 'status'
    },
    {
      '1': 'bundle',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Bundle',
      '10': 'bundle'
    },
  ],
};

/// Descriptor for `BundleResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bundleResponseDescriptor = $convert.base64Decode(
    'Cg5CdW5kbGVSZXNwb25zZRIpCgZzdGF0dXMYASABKAsyES5haXJpbS5rZXkuU3RhdHVzUgZzdG'
    'F0dXMSKQoGYnVuZGxlGAIgASgLMhEuYWlyaW0ua2V5LkJ1bmRsZVIGYnVuZGxl');

@$core.Deprecated('Use listResponseDescriptor instead')
const ListResponse$json = {
  '1': 'ListResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Status',
      '10': 'status'
    },
    {
      '1': 'bundles',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.key.Bundle',
      '10': 'bundles'
    },
    {'1': 'next_device_id', '3': 3, '4': 1, '5': 9, '10': 'nextDeviceId'},
  ],
};

/// Descriptor for `ListResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listResponseDescriptor = $convert.base64Decode(
    'CgxMaXN0UmVzcG9uc2USKQoGc3RhdHVzGAEgASgLMhEuYWlyaW0ua2V5LlN0YXR1c1IGc3RhdH'
    'VzEisKB2J1bmRsZXMYAiADKAsyES5haXJpbS5rZXkuQnVuZGxlUgdidW5kbGVzEiQKDm5leHRf'
    'ZGV2aWNlX2lkGAMgASgJUgxuZXh0RGV2aWNlSWQ=');

@$core.Deprecated('Use recipientDescriptor instead')
const Recipient$json = {
  '1': 'Recipient',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'bundle_version', '3': 2, '4': 1, '5': 3, '10': 'bundleVersion'},
  ],
};

/// Descriptor for `Recipient`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List recipientDescriptor = $convert.base64Decode(
    'CglSZWNpcGllbnQSGwoJZGV2aWNlX2lkGAEgASgJUghkZXZpY2VJZBIlCg5idW5kbGVfdmVyc2'
    'lvbhgCIAEoA1INYnVuZGxlVmVyc2lvbg==');

@$core.Deprecated('Use checkRecipientsRequestDescriptor instead')
const CheckRecipientsRequest$json = {
  '1': 'CheckRecipientsRequest',
  '2': [
    {'1': 'sender_id', '3': 1, '4': 1, '5': 3, '10': 'senderId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'recipients',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.key.Recipient',
      '10': 'recipients'
    },
  ],
};

/// Descriptor for `CheckRecipientsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List checkRecipientsRequestDescriptor = $convert.base64Decode(
    'ChZDaGVja1JlY2lwaWVudHNSZXF1ZXN0EhsKCXNlbmRlcl9pZBgBIAEoA1IIc2VuZGVySWQSFw'
    'oHcGVlcl9pZBgCIAEoA1IGcGVlcklkEjQKCnJlY2lwaWVudHMYAyADKAsyFC5haXJpbS5rZXku'
    'UmVjaXBpZW50UgpyZWNpcGllbnRz');

@$core.Deprecated('Use checkRecipientsResponseDescriptor instead')
const CheckRecipientsResponse$json = {
  '1': 'CheckRecipientsResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.key.Status',
      '10': 'status'
    },
  ],
};

/// Descriptor for `CheckRecipientsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List checkRecipientsResponseDescriptor =
    $convert.base64Decode(
        'ChdDaGVja1JlY2lwaWVudHNSZXNwb25zZRIpCgZzdGF0dXMYASABKAsyES5haXJpbS5rZXkuU3'
        'RhdHVzUgZzdGF0dXM=');

const $core.Map<$core.String, $core.dynamic> keyServiceBase$json = {
  '1': 'key',
  '2': [
    {
      '1': 'Publish',
      '2': '.airim.key.PublishRequest',
      '3': '.airim.key.BundleResponse',
      '4': {}
    },
    {
      '1': 'Revoke',
      '2': '.airim.key.RevokeRequest',
      '3': '.airim.key.BundleResponse',
      '4': {}
    },
    {
      '1': 'List',
      '2': '.airim.key.ListRequest',
      '3': '.airim.key.ListResponse',
      '4': {}
    },
    {
      '1': 'CheckRecipients',
      '2': '.airim.key.CheckRecipientsRequest',
      '3': '.airim.key.CheckRecipientsResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use keyServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    keyServiceBase$messageJson = {
  '.airim.key.PublishRequest': PublishRequest$json,
  '.airim.key.BundleResponse': BundleResponse$json,
  '.airim.key.Status': Status$json,
  '.airim.key.Bundle': Bundle$json,
  '.airim.key.RevokeRequest': RevokeRequest$json,
  '.airim.key.ListRequest': ListRequest$json,
  '.airim.key.ListResponse': ListResponse$json,
  '.airim.key.CheckRecipientsRequest': CheckRecipientsRequest$json,
  '.airim.key.Recipient': Recipient$json,
  '.airim.key.CheckRecipientsResponse': CheckRecipientsResponse$json,
};

/// Descriptor for `key`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List keyServiceDescriptor = $convert.base64Decode(
    'CgNrZXkSRQoHUHVibGlzaBIZLmFpcmltLmtleS5QdWJsaXNoUmVxdWVzdBoZLmFpcmltLmtleS'
    '5CdW5kbGVSZXNwb25zZSIE0PMYAhJDCgZSZXZva2USGC5haXJpbS5rZXkuUmV2b2tlUmVxdWVz'
    'dBoZLmFpcmltLmtleS5CdW5kbGVSZXNwb25zZSIE0PMYAhI9CgRMaXN0EhYuYWlyaW0ua2V5Lk'
    'xpc3RSZXF1ZXN0GhcuYWlyaW0ua2V5Lkxpc3RSZXNwb25zZSIE0PMYAhJeCg9DaGVja1JlY2lw'
    'aWVudHMSIS5haXJpbS5rZXkuQ2hlY2tSZWNpcGllbnRzUmVxdWVzdBoiLmFpcmltLmtleS5DaG'
    'Vja1JlY2lwaWVudHNSZXNwb25zZSIE0PMYARoI4PMYAejzGAI=');
