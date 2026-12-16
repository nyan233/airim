// This is a generated file - do not edit.
//
// Generated from client/bindings.proto.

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

@$core.Deprecated('Use runtimeCredentialsDescriptor instead')
const RuntimeCredentials$json = {
  '1': 'RuntimeCredentials',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 9, '10': 'account'},
    {'1': 'password', '3': 2, '4': 1, '5': 9, '10': 'password'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'invitation_code', '3': 4, '4': 1, '5': 9, '10': 'invitationCode'},
  ],
};

/// Descriptor for `RuntimeCredentials`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeCredentialsDescriptor = $convert.base64Decode(
    'ChJSdW50aW1lQ3JlZGVudGlhbHMSGAoHYWNjb3VudBgBIAEoCVIHYWNjb3VudBIaCghwYXNzd2'
    '9yZBgCIAEoCVIIcGFzc3dvcmQSEgoEbmFtZRgDIAEoCVIEbmFtZRInCg9pbnZpdGF0aW9uX2Nv'
    'ZGUYBCABKAlSDmludml0YXRpb25Db2Rl');

@$core.Deprecated('Use runtimeSendTextDescriptor instead')
const RuntimeSendText$json = {
  '1': 'RuntimeSendText',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 2, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '10': 'text'},
  ],
};

/// Descriptor for `RuntimeSendText`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeSendTextDescriptor = $convert.base64Decode(
    'Cg9SdW50aW1lU2VuZFRleHQSFwoHcGVlcl9pZBgBIAEoA1IGcGVlcklkEhkKCGdyb3VwX2lkGA'
    'IgASgJUgdncm91cElkEhIKBHRleHQYAyABKAlSBHRleHQ=');

@$core.Deprecated('Use runtimeActiveDescriptor instead')
const RuntimeActive$json = {
  '1': 'RuntimeActive',
  '2': [
    {'1': 'active', '3': 1, '4': 1, '5': 8, '10': 'active'},
  ],
};

/// Descriptor for `RuntimeActive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeActiveDescriptor = $convert
    .base64Decode('Cg1SdW50aW1lQWN0aXZlEhYKBmFjdGl2ZRgBIAEoCFIGYWN0aXZl');

@$core.Deprecated('Use runtimeContactTargetDescriptor instead')
const RuntimeContactTarget$json = {
  '1': 'RuntimeContactTarget',
  '2': [
    {'1': 'owner_id', '3': 1, '4': 1, '5': 3, '10': 'ownerId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
  ],
};

/// Descriptor for `RuntimeContactTarget`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeContactTargetDescriptor = $convert.base64Decode(
    'ChRSdW50aW1lQ29udGFjdFRhcmdldBIZCghvd25lcl9pZBgBIAEoA1IHb3duZXJJZBIXCgdwZW'
    'VyX2lkGAIgASgDUgZwZWVySWQ=');

@$core.Deprecated('Use runtimeContactPreviewDescriptor instead')
const RuntimeContactPreview$json = {
  '1': 'RuntimeContactPreview',
  '2': [
    {
      '1': 'profile',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.user.Profile',
      '10': 'profile'
    },
    {
      '1': 'contact',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.contact.Contact',
      '10': 'contact'
    },
  ],
};

/// Descriptor for `RuntimeContactPreview`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeContactPreviewDescriptor = $convert.base64Decode(
    'ChVSdW50aW1lQ29udGFjdFByZXZpZXcSLQoHcHJvZmlsZRgBIAEoCzITLmFpcmltLnVzZXIuUH'
    'JvZmlsZVIHcHJvZmlsZRIwCgdjb250YWN0GAIgASgLMhYuYWlyaW0uY29udGFjdC5Db250YWN0'
    'Ugdjb250YWN0');

@$core.Deprecated('Use runtimeContactImageDescriptor instead')
const RuntimeContactImage$json = {
  '1': 'RuntimeContactImage',
  '2': [
    {'1': 'image', '3': 1, '4': 1, '5': 12, '10': 'image'},
    {'1': 'expires_at', '3': 2, '4': 1, '5': 3, '10': 'expiresAt'},
  ],
};

/// Descriptor for `RuntimeContactImage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeContactImageDescriptor = $convert.base64Decode(
    'ChNSdW50aW1lQ29udGFjdEltYWdlEhQKBWltYWdlGAEgASgMUgVpbWFnZRIdCgpleHBpcmVzX2'
    'F0GAIgASgDUglleHBpcmVzQXQ=');

@$core.Deprecated('Use runtimeProxyDescriptor instead')
const RuntimeProxy$json = {
  '1': 'RuntimeProxy',
  '2': [
    {'1': 'address', '3': 1, '4': 1, '5': 9, '10': 'address'},
  ],
};

/// Descriptor for `RuntimeProxy`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeProxyDescriptor = $convert
    .base64Decode('CgxSdW50aW1lUHJveHkSGAoHYWRkcmVzcxgBIAEoCVIHYWRkcmVzcw==');

@$core.Deprecated('Use runtimeAvatarRequestDescriptor instead')
const RuntimeAvatarRequest$json = {
  '1': 'RuntimeAvatarRequest',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
  ],
};

/// Descriptor for `RuntimeAvatarRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeAvatarRequestDescriptor = $convert
    .base64Decode('ChRSdW50aW1lQXZhdGFyUmVxdWVzdBIQCgN1cmwYASABKAlSA3VybA==');

@$core.Deprecated('Use runtimeAvatarResponseDescriptor instead')
const RuntimeAvatarResponse$json = {
  '1': 'RuntimeAvatarResponse',
  '2': [
    {'1': 'data', '3': 1, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `RuntimeAvatarResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runtimeAvatarResponseDescriptor =
    $convert.base64Decode(
        'ChVSdW50aW1lQXZhdGFyUmVzcG9uc2USEgoEZGF0YRgBIAEoDFIEZGF0YQ==');
