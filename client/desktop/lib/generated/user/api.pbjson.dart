// This is a generated file - do not edit.
//
// Generated from user/api.proto.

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
import '../infra/mq/api.pbjson.dart' as $1;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'USER_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'USER_INVALID_ARGUMENT', '2': 10000},
    {'1': 'USER_UNAUTHENTICATED', '2': 10001},
    {'1': 'USER_NOT_FOUND', '2': 10002},
    {'1': 'USER_CONFLICT', '2': 10003},
    {'1': 'USER_FORBIDDEN', '2': 10004},
    {'1': 'USER_ACCOUNT_DISABLED', '2': 10005},
    {'1': 'USER_INVITATION_CODE_INVALID', '2': 10006},
    {'1': 'USER_INVITATION_CODE_USED', '2': 10007},
    {'1': 'USER_INVITATION_CODE_DISABLED', '2': 10008},
    {'1': 'USER_PRESENCE_BUSY', '2': 10009},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['USER_SUCCESS', 'USER_SYSTEM'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSHwobVVNFUl9FUlJPUl9DT0RFX1VOU1BFQ0lGSUVEEAASGgoVVVNFUl9JTl'
    'ZBTElEX0FSR1VNRU5UEJBOEhkKFFVTRVJfVU5BVVRIRU5USUNBVEVEEJFOEhMKDlVTRVJfTk9U'
    'X0ZPVU5EEJJOEhIKDVVTRVJfQ09ORkxJQ1QQk04SEwoOVVNFUl9GT1JCSURERU4QlE4SGgoVVV'
    'NFUl9BQ0NPVU5UX0RJU0FCTEVEEJVOEiEKHFVTRVJfSU5WSVRBVElPTl9DT0RFX0lOVkFMSUQQ'
    'lk4SHgoZVVNFUl9JTlZJVEFUSU9OX0NPREVfVVNFRBCXThIiCh1VU0VSX0lOVklUQVRJT05fQ0'
    '9ERV9ESVNBQkxFRBCYThIXChJVU0VSX1BSRVNFTkNFX0JVU1kQmU4iFgj///////////8BEP//'
    '/////////wEqDFVTRVJfU1VDQ0VTUyoLVVNFUl9TWVNURU0=');

@$core.Deprecated('Use profileDescriptor instead')
const Profile$json = {
  '1': 'Profile',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 3, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'avatar_url', '3': 3, '4': 1, '5': 9, '10': 'avatarUrl'},
    {'1': 'gender', '3': 4, '4': 1, '5': 9, '10': 'gender'},
    {'1': 'signature', '3': 5, '4': 1, '5': 9, '10': 'signature'},
    {'1': 'mood', '3': 6, '4': 1, '5': 9, '10': 'mood'},
    {'1': 'created_at', '3': 7, '4': 1, '5': 3, '10': 'createdAt'},
    {'1': 'updated_at', '3': 8, '4': 1, '5': 3, '10': 'updatedAt'},
    {'1': 'is_bot', '3': 9, '4': 1, '5': 8, '10': 'isBot'},
  ],
};

/// Descriptor for `Profile`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List profileDescriptor = $convert.base64Decode(
    'CgdQcm9maWxlEg4KAmlkGAEgASgDUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEh0KCmF2YXRhcl'
    '91cmwYAyABKAlSCWF2YXRhclVybBIWCgZnZW5kZXIYBCABKAlSBmdlbmRlchIcCglzaWduYXR1'
    'cmUYBSABKAlSCXNpZ25hdHVyZRISCgRtb29kGAYgASgJUgRtb29kEh0KCmNyZWF0ZWRfYXQYBy'
    'ABKANSCWNyZWF0ZWRBdBIdCgp1cGRhdGVkX2F0GAggASgDUgl1cGRhdGVkQXQSFQoGaXNfYm90'
    'GAkgASgIUgVpc0JvdA==');

@$core.Deprecated('Use registerRequestDescriptor instead')
const RegisterRequest$json = {
  '1': 'RegisterRequest',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 9, '10': 'account'},
    {'1': 'password', '3': 2, '4': 1, '5': 9, '10': 'password'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'device_instance_id',
      '3': 4,
      '4': 1,
      '5': 9,
      '10': 'deviceInstanceId'
    },
    {'1': 'invitation_code', '3': 5, '4': 1, '5': 9, '10': 'invitationCode'},
  ],
};

/// Descriptor for `RegisterRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List registerRequestDescriptor = $convert.base64Decode(
    'Cg9SZWdpc3RlclJlcXVlc3QSGAoHYWNjb3VudBgBIAEoCVIHYWNjb3VudBIaCghwYXNzd29yZB'
    'gCIAEoCVIIcGFzc3dvcmQSEgoEbmFtZRgDIAEoCVIEbmFtZRIsChJkZXZpY2VfaW5zdGFuY2Vf'
    'aWQYBCABKAlSEGRldmljZUluc3RhbmNlSWQSJwoPaW52aXRhdGlvbl9jb2RlGAUgASgJUg5pbn'
    'ZpdGF0aW9uQ29kZQ==');

@$core.Deprecated('Use loginRequestDescriptor instead')
const LoginRequest$json = {
  '1': 'LoginRequest',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 9, '10': 'account'},
    {'1': 'password', '3': 2, '4': 1, '5': 9, '10': 'password'},
    {
      '1': 'device_instance_id',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'deviceInstanceId'
    },
  ],
};

/// Descriptor for `LoginRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loginRequestDescriptor = $convert.base64Decode(
    'CgxMb2dpblJlcXVlc3QSGAoHYWNjb3VudBgBIAEoCVIHYWNjb3VudBIaCghwYXNzd29yZBgCIA'
    'EoCVIIcGFzc3dvcmQSLAoSZGV2aWNlX2luc3RhbmNlX2lkGAMgASgJUhBkZXZpY2VJbnN0YW5j'
    'ZUlk');

@$core.Deprecated('Use authResponseDescriptor instead')
const AuthResponse$json = {
  '1': 'AuthResponse',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'expires_at', '3': 2, '4': 1, '5': 3, '10': 'expiresAt'},
    {
      '1': 'profile',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.user.Profile',
      '10': 'profile'
    },
    {
      '1': 'status',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'device_id', '3': 5, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'device_key', '3': 6, '4': 1, '5': 9, '10': 'deviceKey'},
    {'1': 'mqtt_topic', '3': 7, '4': 1, '5': 9, '10': 'mqttTopic'},
    {'1': 'mqtt_url', '3': 8, '4': 1, '5': 9, '10': 'mqttUrl'},
    {'1': 'contact_issuer', '3': 9, '4': 1, '5': 9, '10': 'contactIssuer'},
  ],
};

/// Descriptor for `AuthResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authResponseDescriptor = $convert.base64Decode(
    'CgxBdXRoUmVzcG9uc2USIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2VuEh0KCm'
    'V4cGlyZXNfYXQYAiABKANSCWV4cGlyZXNBdBItCgdwcm9maWxlGAMgASgLMhMuYWlyaW0udXNl'
    'ci5Qcm9maWxlUgdwcm9maWxlEiwKBnN0YXR1cxgEIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dX'
    'NSBnN0YXR1cxIbCglkZXZpY2VfaWQYBSABKAlSCGRldmljZUlkEh0KCmRldmljZV9rZXkYBiAB'
    'KAlSCWRldmljZUtleRIdCgptcXR0X3RvcGljGAcgASgJUgltcXR0VG9waWMSGQoIbXF0dF91cm'
    'wYCCABKAlSB21xdHRVcmwSJQoOY29udGFjdF9pc3N1ZXIYCSABKAlSDWNvbnRhY3RJc3N1ZXI=');

@$core.Deprecated('Use logoutRequestDescriptor instead')
const LogoutRequest$json = {
  '1': 'LogoutRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `LogoutRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List logoutRequestDescriptor = $convert.base64Decode(
    'Cg1Mb2dvdXRSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbg==');

@$core.Deprecated('Use logoutResponseDescriptor instead')
const LogoutResponse$json = {
  '1': 'LogoutResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
  ],
};

/// Descriptor for `LogoutResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List logoutResponseDescriptor = $convert.base64Decode(
    'Cg5Mb2dvdXRSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXM=');

@$core.Deprecated('Use getProfileRequestDescriptor instead')
const GetProfileRequest$json = {
  '1': 'GetProfileRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
  ],
};

/// Descriptor for `GetProfileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getProfileRequestDescriptor = $convert.base64Decode(
    'ChFHZXRQcm9maWxlUmVxdWVzdBIXCgd1c2VyX2lkGAEgASgDUgZ1c2VySWQ=');

@$core.Deprecated('Use profileResponseDescriptor instead')
const ProfileResponse$json = {
  '1': 'ProfileResponse',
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
      '1': 'status',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
  ],
};

/// Descriptor for `ProfileResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List profileResponseDescriptor = $convert.base64Decode(
    'Cg9Qcm9maWxlUmVzcG9uc2USLQoHcHJvZmlsZRgBIAEoCzITLmFpcmltLnVzZXIuUHJvZmlsZV'
    'IHcHJvZmlsZRIsCgZzdGF0dXMYAiABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUgZzdGF0dXM=');

@$core.Deprecated('Use getMyProfileRequestDescriptor instead')
const GetMyProfileRequest$json = {
  '1': 'GetMyProfileRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `GetMyProfileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getMyProfileRequestDescriptor = $convert.base64Decode(
    'ChNHZXRNeVByb2ZpbGVSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2'
    'tlbg==');

@$core.Deprecated('Use myProfileResponseDescriptor instead')
const MyProfileResponse$json = {
  '1': 'MyProfileResponse',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 9, '10': 'account'},
    {
      '1': 'profile',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.Profile',
      '10': 'profile'
    },
    {
      '1': 'status',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
  ],
};

/// Descriptor for `MyProfileResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List myProfileResponseDescriptor = $convert.base64Decode(
    'ChFNeVByb2ZpbGVSZXNwb25zZRIYCgdhY2NvdW50GAEgASgJUgdhY2NvdW50Ei0KB3Byb2ZpbG'
    'UYAiABKAsyEy5haXJpbS51c2VyLlByb2ZpbGVSB3Byb2ZpbGUSLAoGc3RhdHVzGAMgASgLMhQu'
    'YWlyaW0uY29tbW9uLlN0YXR1c1IGc3RhdHVz');

@$core.Deprecated('Use updateProfileRequestDescriptor instead')
const UpdateProfileRequest$json = {
  '1': 'UpdateProfileRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'gender', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'gender', '17': true},
    {
      '1': 'signature',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'signature',
      '17': true
    },
    {'1': 'mood', '3': 5, '4': 1, '5': 9, '9': 3, '10': 'mood', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_gender'},
    {'1': '_signature'},
    {'1': '_mood'},
  ],
};

/// Descriptor for `UpdateProfileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateProfileRequestDescriptor = $convert.base64Decode(
    'ChRVcGRhdGVQcm9maWxlUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG'
    '9rZW4SFwoEbmFtZRgCIAEoCUgAUgRuYW1liAEBEhsKBmdlbmRlchgDIAEoCUgBUgZnZW5kZXKI'
    'AQESIQoJc2lnbmF0dXJlGAQgASgJSAJSCXNpZ25hdHVyZYgBARIXCgRtb29kGAUgASgJSANSBG'
    '1vb2SIAQFCBwoFX25hbWVCCQoHX2dlbmRlckIMCgpfc2lnbmF0dXJlQgcKBV9tb29k');

@$core.Deprecated('Use applyAvatarUploadRequestDescriptor instead')
const ApplyAvatarUploadRequest$json = {
  '1': 'ApplyAvatarUploadRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'size', '3': 2, '4': 1, '5': 3, '10': 'size'},
    {'1': 'media_type', '3': 3, '4': 1, '5': 9, '10': 'mediaType'},
  ],
};

/// Descriptor for `ApplyAvatarUploadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List applyAvatarUploadRequestDescriptor = $convert.base64Decode(
    'ChhBcHBseUF2YXRhclVwbG9hZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2'
    'lvblRva2VuEhIKBHNpemUYAiABKANSBHNpemUSHQoKbWVkaWFfdHlwZRgDIAEoCVIJbWVkaWFU'
    'eXBl');

@$core.Deprecated('Use applyAvatarUploadResponseDescriptor instead')
const ApplyAvatarUploadResponse$json = {
  '1': 'ApplyAvatarUploadResponse',
  '2': [
    {'1': 'upload_url', '3': 1, '4': 1, '5': 9, '10': 'uploadUrl'},
    {'1': 'expires_at', '3': 2, '4': 1, '5': 3, '10': 'expiresAt'},
    {
      '1': 'status',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
  ],
};

/// Descriptor for `ApplyAvatarUploadResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List applyAvatarUploadResponseDescriptor = $convert.base64Decode(
    'ChlBcHBseUF2YXRhclVwbG9hZFJlc3BvbnNlEh0KCnVwbG9hZF91cmwYASABKAlSCXVwbG9hZF'
    'VybBIdCgpleHBpcmVzX2F0GAIgASgDUglleHBpcmVzQXQSLAoGc3RhdHVzGAMgASgLMhQuYWly'
    'aW0uY29tbW9uLlN0YXR1c1IGc3RhdHVz');

@$core.Deprecated('Use setAvatarRequestDescriptor instead')
const SetAvatarRequest$json = {
  '1': 'SetAvatarRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'avatar_url', '3': 2, '4': 1, '5': 9, '10': 'avatarUrl'},
  ],
};

/// Descriptor for `SetAvatarRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setAvatarRequestDescriptor = $convert.base64Decode(
    'ChBTZXRBdmF0YXJSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbh'
    'IdCgphdmF0YXJfdXJsGAIgASgJUglhdmF0YXJVcmw=');

@$core.Deprecated('Use refreshSessionRequestDescriptor instead')
const RefreshSessionRequest$json = {
  '1': 'RefreshSessionRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `RefreshSessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List refreshSessionRequestDescriptor = $convert.base64Decode(
    'ChVSZWZyZXNoU2Vzc2lvblJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2Vu');

@$core.Deprecated('Use inspectSessionRequestDescriptor instead')
const InspectSessionRequest$json = {
  '1': 'InspectSessionRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `InspectSessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List inspectSessionRequestDescriptor = $convert.base64Decode(
    'ChVJbnNwZWN0U2Vzc2lvblJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2Vu');

@$core.Deprecated('Use inspectSessionResponseDescriptor instead')
const InspectSessionResponse$json = {
  '1': 'InspectSessionResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_id', '3': 3, '4': 1, '5': 9, '10': 'deviceId'},
  ],
};

/// Descriptor for `InspectSessionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List inspectSessionResponseDescriptor = $convert.base64Decode(
    'ChZJbnNwZWN0U2Vzc2lvblJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi'
    '5TdGF0dXNSBnN0YXR1cxIXCgd1c2VyX2lkGAIgASgDUgZ1c2VySWQSGwoJZGV2aWNlX2lkGAMg'
    'ASgJUghkZXZpY2VJZA==');

@$core.Deprecated('Use activeSessionDevicesRequestDescriptor instead')
const ActiveSessionDevicesRequest$json = {
  '1': 'ActiveSessionDevicesRequest',
  '2': [
    {'1': 'device_ids', '3': 1, '4': 3, '5': 9, '10': 'deviceIds'},
  ],
};

/// Descriptor for `ActiveSessionDevicesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List activeSessionDevicesRequestDescriptor =
    $convert.base64Decode(
        'ChtBY3RpdmVTZXNzaW9uRGV2aWNlc1JlcXVlc3QSHQoKZGV2aWNlX2lkcxgBIAMoCVIJZGV2aW'
        'NlSWRz');

@$core.Deprecated('Use activeSessionDevicesResponseDescriptor instead')
const ActiveSessionDevicesResponse$json = {
  '1': 'ActiveSessionDevicesResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'device_ids', '3': 2, '4': 3, '5': 9, '10': 'deviceIds'},
  ],
};

/// Descriptor for `ActiveSessionDevicesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List activeSessionDevicesResponseDescriptor =
    $convert.base64Decode(
        'ChxBY3RpdmVTZXNzaW9uRGV2aWNlc1Jlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLm'
        'NvbW1vbi5TdGF0dXNSBnN0YXR1cxIdCgpkZXZpY2VfaWRzGAIgAygJUglkZXZpY2VJZHM=');

@$core.Deprecated('Use deviceRoutesRequestDescriptor instead')
const DeviceRoutesRequest$json = {
  '1': 'DeviceRoutesRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'after_device_id', '3': 2, '4': 1, '5': 9, '10': 'afterDeviceId'},
  ],
};

/// Descriptor for `DeviceRoutesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceRoutesRequestDescriptor = $convert.base64Decode(
    'ChNEZXZpY2VSb3V0ZXNSZXF1ZXN0EhcKB3VzZXJfaWQYASABKANSBnVzZXJJZBImCg9hZnRlcl'
    '9kZXZpY2VfaWQYAiABKAlSDWFmdGVyRGV2aWNlSWQ=');

@$core.Deprecated('Use deviceRouteDescriptor instead')
const DeviceRoute$json = {
  '1': 'DeviceRoute',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'node_id', '3': 2, '4': 1, '5': 9, '10': 'nodeId'},
    {'1': 'connection_id', '3': 3, '4': 1, '5': 9, '10': 'connectionId'},
    {'1': 'presence_version', '3': 4, '4': 1, '5': 3, '10': 'presenceVersion'},
  ],
};

/// Descriptor for `DeviceRoute`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceRouteDescriptor = $convert.base64Decode(
    'CgtEZXZpY2VSb3V0ZRIbCglkZXZpY2VfaWQYASABKAlSCGRldmljZUlkEhcKB25vZGVfaWQYAi'
    'ABKAlSBm5vZGVJZBIjCg1jb25uZWN0aW9uX2lkGAMgASgJUgxjb25uZWN0aW9uSWQSKQoQcHJl'
    'c2VuY2VfdmVyc2lvbhgEIAEoA1IPcHJlc2VuY2VWZXJzaW9u');

@$core.Deprecated('Use deviceRoutesResponseDescriptor instead')
const DeviceRoutesResponse$json = {
  '1': 'DeviceRoutesResponse',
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
      '1': 'routes',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.user.DeviceRoute',
      '10': 'routes'
    },
    {
      '1': 'next_after_device_id',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'nextAfterDeviceId'
    },
    {'1': 'needs_refresh', '3': 4, '4': 1, '5': 8, '10': 'needsRefresh'},
  ],
};

/// Descriptor for `DeviceRoutesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceRoutesResponseDescriptor = $convert.base64Decode(
    'ChREZXZpY2VSb3V0ZXNSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3'
    'RhdHVzUgZzdGF0dXMSLwoGcm91dGVzGAIgAygLMhcuYWlyaW0udXNlci5EZXZpY2VSb3V0ZVIG'
    'cm91dGVzEi8KFG5leHRfYWZ0ZXJfZGV2aWNlX2lkGAMgASgJUhFuZXh0QWZ0ZXJEZXZpY2VJZB'
    'IjCg1uZWVkc19yZWZyZXNoGAQgASgIUgxuZWVkc1JlZnJlc2g=');

@$core.Deprecated('Use conversationPreferencesDescriptor instead')
const ConversationPreferences$json = {
  '1': 'ConversationPreferences',
  '2': [
    {'1': 'pinned', '3': 1, '4': 1, '5': 8, '10': 'pinned'},
    {'1': 'muted', '3': 2, '4': 1, '5': 8, '10': 'muted'},
    {'1': 'hidden', '3': 3, '4': 1, '5': 8, '10': 'hidden'},
    {'1': 'blocked', '3': 4, '4': 1, '5': 8, '10': 'blocked'},
    {
      '1': 'share_read_receipts',
      '3': 5,
      '4': 1,
      '5': 8,
      '10': 'shareReadReceipts'
    },
  ],
};

/// Descriptor for `ConversationPreferences`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationPreferencesDescriptor = $convert.base64Decode(
    'ChdDb252ZXJzYXRpb25QcmVmZXJlbmNlcxIWCgZwaW5uZWQYASABKAhSBnBpbm5lZBIUCgVtdX'
    'RlZBgCIAEoCFIFbXV0ZWQSFgoGaGlkZGVuGAMgASgIUgZoaWRkZW4SGAoHYmxvY2tlZBgEIAEo'
    'CFIHYmxvY2tlZBIuChNzaGFyZV9yZWFkX3JlY2VpcHRzGAUgASgIUhFzaGFyZVJlYWRSZWNlaX'
    'B0cw==');

@$core.Deprecated('Use getConversationPreferencesRequestDescriptor instead')
const GetConversationPreferencesRequest$json = {
  '1': 'GetConversationPreferencesRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `GetConversationPreferencesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getConversationPreferencesRequestDescriptor =
    $convert.base64Decode(
        'CiFHZXRDb252ZXJzYXRpb25QcmVmZXJlbmNlc1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIA'
        'EoCVIMc2Vzc2lvblRva2VuEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIZCghncm91cF9pZBgD'
        'IAEoCVIHZ3JvdXBJZA==');

@$core.Deprecated('Use setConversationPreferencesRequestDescriptor instead')
const SetConversationPreferencesRequest$json = {
  '1': 'SetConversationPreferencesRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'pinned', '3': 3, '4': 1, '5': 8, '9': 0, '10': 'pinned', '17': true},
    {'1': 'muted', '3': 4, '4': 1, '5': 8, '9': 1, '10': 'muted', '17': true},
    {'1': 'hidden', '3': 5, '4': 1, '5': 8, '9': 2, '10': 'hidden', '17': true},
    {
      '1': 'blocked',
      '3': 6,
      '4': 1,
      '5': 8,
      '9': 3,
      '10': 'blocked',
      '17': true
    },
    {
      '1': 'share_read_receipts',
      '3': 7,
      '4': 1,
      '5': 8,
      '9': 4,
      '10': 'shareReadReceipts',
      '17': true
    },
    {'1': 'group_id', '3': 8, '4': 1, '5': 9, '10': 'groupId'},
  ],
  '8': [
    {'1': '_pinned'},
    {'1': '_muted'},
    {'1': '_hidden'},
    {'1': '_blocked'},
    {'1': '_share_read_receipts'},
  ],
};

/// Descriptor for `SetConversationPreferencesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setConversationPreferencesRequestDescriptor = $convert.base64Decode(
    'CiFTZXRDb252ZXJzYXRpb25QcmVmZXJlbmNlc1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIA'
    'EoCVIMc2Vzc2lvblRva2VuEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIbCgZwaW5uZWQYAyAB'
    'KAhIAFIGcGlubmVkiAEBEhkKBW11dGVkGAQgASgISAFSBW11dGVkiAEBEhsKBmhpZGRlbhgFIA'
    'EoCEgCUgZoaWRkZW6IAQESHQoHYmxvY2tlZBgGIAEoCEgDUgdibG9ja2VkiAEBEjMKE3NoYXJl'
    'X3JlYWRfcmVjZWlwdHMYByABKAhIBFIRc2hhcmVSZWFkUmVjZWlwdHOIAQESGQoIZ3JvdXBfaW'
    'QYCCABKAlSB2dyb3VwSWRCCQoHX3Bpbm5lZEIICgZfbXV0ZWRCCQoHX2hpZGRlbkIKCghfYmxv'
    'Y2tlZEIWChRfc2hhcmVfcmVhZF9yZWNlaXB0cw==');

@$core.Deprecated('Use preferencesResponseDescriptor instead')
const PreferencesResponse$json = {
  '1': 'PreferencesResponse',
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
      '1': 'preferences',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.ConversationPreferences',
      '10': 'preferences'
    },
  ],
};

/// Descriptor for `PreferencesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List preferencesResponseDescriptor = $convert.base64Decode(
    'ChNQcmVmZXJlbmNlc1Jlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdG'
    'F0dXNSBnN0YXR1cxJFCgtwcmVmZXJlbmNlcxgCIAEoCzIjLmFpcmltLnVzZXIuQ29udmVyc2F0'
    'aW9uUHJlZmVyZW5jZXNSC3ByZWZlcmVuY2Vz');

@$core.Deprecated('Use chatPolicyRequestDescriptor instead')
const ChatPolicyRequest$json = {
  '1': 'ChatPolicyRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
  ],
};

/// Descriptor for `ChatPolicyRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatPolicyRequestDescriptor = $convert.base64Decode(
    'ChFDaGF0UG9saWN5UmVxdWVzdBIXCgd1c2VyX2lkGAEgASgDUgZ1c2VySWQSFwoHcGVlcl9pZB'
    'gCIAEoA1IGcGVlcklk');

@$core.Deprecated('Use chatPolicyResponseDescriptor instead')
const ChatPolicyResponse$json = {
  '1': 'ChatPolicyResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'blocked', '3': 2, '4': 1, '5': 8, '10': 'blocked'},
    {
      '1': 'share_read_receipts',
      '3': 3,
      '4': 1,
      '5': 8,
      '10': 'shareReadReceipts'
    },
    {'1': 'block_version', '3': 4, '4': 1, '5': 3, '10': 'blockVersion'},
  ],
};

/// Descriptor for `ChatPolicyResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatPolicyResponseDescriptor = $convert.base64Decode(
    'ChJDaGF0UG9saWN5UmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEhgKB2Jsb2NrZWQYAiABKAhSB2Jsb2NrZWQSLgoTc2hhcmVfcmVhZF9yZWNl'
    'aXB0cxgDIAEoCFIRc2hhcmVSZWFkUmVjZWlwdHMSIwoNYmxvY2tfdmVyc2lvbhgEIAEoA1IMYm'
    'xvY2tWZXJzaW9u');

@$core.Deprecated('Use managedUserDescriptor instead')
const ManagedUser$json = {
  '1': 'ManagedUser',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 9, '10': 'account'},
    {
      '1': 'profile',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.Profile',
      '10': 'profile'
    },
    {'1': 'disabled', '3': 3, '4': 1, '5': 8, '10': 'disabled'},
  ],
};

/// Descriptor for `ManagedUser`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List managedUserDescriptor = $convert.base64Decode(
    'CgtNYW5hZ2VkVXNlchIYCgdhY2NvdW50GAEgASgJUgdhY2NvdW50Ei0KB3Byb2ZpbGUYAiABKA'
    'syEy5haXJpbS51c2VyLlByb2ZpbGVSB3Byb2ZpbGUSGgoIZGlzYWJsZWQYAyABKAhSCGRpc2Fi'
    'bGVk');

@$core.Deprecated('Use adminGetUserRequestDescriptor instead')
const AdminGetUserRequest$json = {
  '1': 'AdminGetUserRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
  ],
};

/// Descriptor for `AdminGetUserRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminGetUserRequestDescriptor =
    $convert.base64Decode(
        'ChNBZG1pbkdldFVzZXJSZXF1ZXN0EhcKB3VzZXJfaWQYASABKANSBnVzZXJJZA==');

@$core.Deprecated('Use adminListUsersRequestDescriptor instead')
const AdminListUsersRequest$json = {
  '1': 'AdminListUsersRequest',
  '2': [
    {'1': 'after_id', '3': 1, '4': 1, '5': 3, '10': 'afterId'},
    {'1': 'limit', '3': 2, '4': 1, '5': 13, '10': 'limit'},
    {'1': 'account', '3': 3, '4': 1, '5': 9, '10': 'account'},
  ],
};

/// Descriptor for `AdminListUsersRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminListUsersRequestDescriptor = $convert.base64Decode(
    'ChVBZG1pbkxpc3RVc2Vyc1JlcXVlc3QSGQoIYWZ0ZXJfaWQYASABKANSB2FmdGVySWQSFAoFbG'
    'ltaXQYAiABKA1SBWxpbWl0EhgKB2FjY291bnQYAyABKAlSB2FjY291bnQ=');

@$core.Deprecated('Use adminUpdateUserRequestDescriptor instead')
const AdminUpdateUserRequest$json = {
  '1': 'AdminUpdateUserRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'disabled',
      '3': 3,
      '4': 1,
      '5': 8,
      '9': 1,
      '10': 'disabled',
      '17': true
    },
    {'1': 'revoke_sessions', '3': 4, '4': 1, '5': 8, '10': 'revokeSessions'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_disabled'},
  ],
};

/// Descriptor for `AdminUpdateUserRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminUpdateUserRequestDescriptor = $convert.base64Decode(
    'ChZBZG1pblVwZGF0ZVVzZXJSZXF1ZXN0EhcKB3VzZXJfaWQYASABKANSBnVzZXJJZBIXCgRuYW'
    '1lGAIgASgJSABSBG5hbWWIAQESHwoIZGlzYWJsZWQYAyABKAhIAVIIZGlzYWJsZWSIAQESJwoP'
    'cmV2b2tlX3Nlc3Npb25zGAQgASgIUg5yZXZva2VTZXNzaW9uc0IHCgVfbmFtZUILCglfZGlzYW'
    'JsZWQ=');

@$core.Deprecated('Use adminUserResponseDescriptor instead')
const AdminUserResponse$json = {
  '1': 'AdminUserResponse',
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
      '1': 'user',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.ManagedUser',
      '10': 'user'
    },
  ],
};

/// Descriptor for `AdminUserResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminUserResponseDescriptor = $convert.base64Decode(
    'ChFBZG1pblVzZXJSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdH'
    'VzUgZzdGF0dXMSKwoEdXNlchgCIAEoCzIXLmFpcmltLnVzZXIuTWFuYWdlZFVzZXJSBHVzZXI=');

@$core.Deprecated('Use adminUsersResponseDescriptor instead')
const AdminUsersResponse$json = {
  '1': 'AdminUsersResponse',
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
      '1': 'users',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.user.ManagedUser',
      '10': 'users'
    },
    {'1': 'next_after_id', '3': 3, '4': 1, '5': 3, '10': 'nextAfterId'},
  ],
};

/// Descriptor for `AdminUsersResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminUsersResponseDescriptor = $convert.base64Decode(
    'ChJBZG1pblVzZXJzUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEi0KBXVzZXJzGAIgAygLMhcuYWlyaW0udXNlci5NYW5hZ2VkVXNlclIFdXNl'
    'cnMSIgoNbmV4dF9hZnRlcl9pZBgDIAEoA1ILbmV4dEFmdGVySWQ=');

@$core.Deprecated('Use listBlockedUsersRequestDescriptor instead')
const ListBlockedUsersRequest$json = {
  '1': 'ListBlockedUsersRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'after_peer_id', '3': 2, '4': 1, '5': 3, '10': 'afterPeerId'},
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListBlockedUsersRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listBlockedUsersRequestDescriptor = $convert.base64Decode(
    'ChdMaXN0QmxvY2tlZFVzZXJzUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW'
    '9uVG9rZW4SIgoNYWZ0ZXJfcGVlcl9pZBgCIAEoA1ILYWZ0ZXJQZWVySWQSFAoFbGltaXQYAyAB'
    'KA1SBWxpbWl0');

@$core.Deprecated('Use blockedUsersResponseDescriptor instead')
const BlockedUsersResponse$json = {
  '1': 'BlockedUsersResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'user_ids', '3': 2, '4': 3, '5': 3, '10': 'userIds'},
    {'1': 'next_peer_id', '3': 3, '4': 1, '5': 3, '10': 'nextPeerId'},
  ],
};

/// Descriptor for `BlockedUsersResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List blockedUsersResponseDescriptor = $convert.base64Decode(
    'ChRCbG9ja2VkVXNlcnNSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3'
    'RhdHVzUgZzdGF0dXMSGQoIdXNlcl9pZHMYAiADKANSB3VzZXJJZHMSIAoMbmV4dF9wZWVyX2lk'
    'GAMgASgDUgpuZXh0UGVlcklk');

@$core.Deprecated('Use invitationCodeDescriptor instead')
const InvitationCode$json = {
  '1': 'InvitationCode',
  '2': [
    {'1': 'code', '3': 1, '4': 1, '5': 9, '10': 'code'},
    {'1': 'created_at', '3': 2, '4': 1, '5': 3, '10': 'createdAt'},
    {
      '1': 'created_by_admin_id',
      '3': 3,
      '4': 1,
      '5': 3,
      '10': 'createdByAdminId'
    },
    {'1': 'disabled', '3': 4, '4': 1, '5': 8, '10': 'disabled'},
    {'1': 'used_by_user_id', '3': 5, '4': 1, '5': 3, '10': 'usedByUserId'},
    {'1': 'used_at', '3': 6, '4': 1, '5': 3, '10': 'usedAt'},
    {'1': 'disabled_at', '3': 7, '4': 1, '5': 3, '10': 'disabledAt'},
  ],
};

/// Descriptor for `InvitationCode`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invitationCodeDescriptor = $convert.base64Decode(
    'Cg5JbnZpdGF0aW9uQ29kZRISCgRjb2RlGAEgASgJUgRjb2RlEh0KCmNyZWF0ZWRfYXQYAiABKA'
    'NSCWNyZWF0ZWRBdBItChNjcmVhdGVkX2J5X2FkbWluX2lkGAMgASgDUhBjcmVhdGVkQnlBZG1p'
    'bklkEhoKCGRpc2FibGVkGAQgASgIUghkaXNhYmxlZBIlCg91c2VkX2J5X3VzZXJfaWQYBSABKA'
    'NSDHVzZWRCeVVzZXJJZBIXCgd1c2VkX2F0GAYgASgDUgZ1c2VkQXQSHwoLZGlzYWJsZWRfYXQY'
    'ByABKANSCmRpc2FibGVkQXQ=');

@$core.Deprecated('Use adminGenerateInvitationCodesRequestDescriptor instead')
const AdminGenerateInvitationCodesRequest$json = {
  '1': 'AdminGenerateInvitationCodesRequest',
  '2': [
    {'1': 'count', '3': 1, '4': 1, '5': 13, '10': 'count'},
    {
      '1': 'created_by_admin_id',
      '3': 2,
      '4': 1,
      '5': 3,
      '10': 'createdByAdminId'
    },
  ],
};

/// Descriptor for `AdminGenerateInvitationCodesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminGenerateInvitationCodesRequestDescriptor =
    $convert.base64Decode(
        'CiNBZG1pbkdlbmVyYXRlSW52aXRhdGlvbkNvZGVzUmVxdWVzdBIUCgVjb3VudBgBIAEoDVIFY2'
        '91bnQSLQoTY3JlYXRlZF9ieV9hZG1pbl9pZBgCIAEoA1IQY3JlYXRlZEJ5QWRtaW5JZA==');

@$core.Deprecated('Use adminListInvitationCodesRequestDescriptor instead')
const AdminListInvitationCodesRequest$json = {
  '1': 'AdminListInvitationCodesRequest',
  '2': [
    {'1': 'after_code', '3': 1, '4': 1, '5': 9, '10': 'afterCode'},
    {'1': 'limit', '3': 2, '4': 1, '5': 13, '10': 'limit'},
    {'1': 'state', '3': 3, '4': 1, '5': 9, '10': 'state'},
    {'1': 'code', '3': 4, '4': 1, '5': 9, '10': 'code'},
  ],
};

/// Descriptor for `AdminListInvitationCodesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminListInvitationCodesRequestDescriptor =
    $convert.base64Decode(
        'Ch9BZG1pbkxpc3RJbnZpdGF0aW9uQ29kZXNSZXF1ZXN0Eh0KCmFmdGVyX2NvZGUYASABKAlSCW'
        'FmdGVyQ29kZRIUCgVsaW1pdBgCIAEoDVIFbGltaXQSFAoFc3RhdGUYAyABKAlSBXN0YXRlEhIK'
        'BGNvZGUYBCABKAlSBGNvZGU=');

@$core.Deprecated('Use adminDisableInvitationCodeRequestDescriptor instead')
const AdminDisableInvitationCodeRequest$json = {
  '1': 'AdminDisableInvitationCodeRequest',
  '2': [
    {'1': 'code', '3': 1, '4': 1, '5': 9, '10': 'code'},
  ],
};

/// Descriptor for `AdminDisableInvitationCodeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminDisableInvitationCodeRequestDescriptor =
    $convert.base64Decode(
        'CiFBZG1pbkRpc2FibGVJbnZpdGF0aW9uQ29kZVJlcXVlc3QSEgoEY29kZRgBIAEoCVIEY29kZQ'
        '==');

@$core.Deprecated('Use invitationCodesResponseDescriptor instead')
const InvitationCodesResponse$json = {
  '1': 'InvitationCodesResponse',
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
      '1': 'invitations',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.user.InvitationCode',
      '10': 'invitations'
    },
    {'1': 'next_after_code', '3': 3, '4': 1, '5': 9, '10': 'nextAfterCode'},
  ],
};

/// Descriptor for `InvitationCodesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invitationCodesResponseDescriptor = $convert.base64Decode(
    'ChdJbnZpdGF0aW9uQ29kZXNSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb2'
    '4uU3RhdHVzUgZzdGF0dXMSPAoLaW52aXRhdGlvbnMYAiADKAsyGi5haXJpbS51c2VyLkludml0'
    'YXRpb25Db2RlUgtpbnZpdGF0aW9ucxImCg9uZXh0X2FmdGVyX2NvZGUYAyABKAlSDW5leHRBZn'
    'RlckNvZGU=');

@$core.Deprecated('Use invitationCodeResponseDescriptor instead')
const InvitationCodeResponse$json = {
  '1': 'InvitationCodeResponse',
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
      '1': 'invitation',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.InvitationCode',
      '10': 'invitation'
    },
  ],
};

/// Descriptor for `InvitationCodeResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invitationCodeResponseDescriptor = $convert.base64Decode(
    'ChZJbnZpdGF0aW9uQ29kZVJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi'
    '5TdGF0dXNSBnN0YXR1cxI6CgppbnZpdGF0aW9uGAIgASgLMhouYWlyaW0udXNlci5JbnZpdGF0'
    'aW9uQ29kZVIKaW52aXRhdGlvbg==');

@$core.Deprecated('Use searchProfilesRequestDescriptor instead')
const SearchProfilesRequest$json = {
  '1': 'SearchProfilesRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'cursor', '3': 3, '4': 1, '5': 9, '10': 'cursor'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `SearchProfilesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List searchProfilesRequestDescriptor = $convert.base64Decode(
    'ChVTZWFyY2hQcm9maWxlc1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2VuEhIKBG5hbWUYAiABKAlSBG5hbWUSFgoGY3Vyc29yGAMgASgJUgZjdXJzb3ISFAoFbGlt'
    'aXQYBCABKA1SBWxpbWl0');

@$core.Deprecated('Use searchProfilesResponseDescriptor instead')
const SearchProfilesResponse$json = {
  '1': 'SearchProfilesResponse',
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
      '1': 'profiles',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.user.Profile',
      '10': 'profiles'
    },
    {'1': 'next_cursor', '3': 3, '4': 1, '5': 9, '10': 'nextCursor'},
  ],
};

/// Descriptor for `SearchProfilesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List searchProfilesResponseDescriptor = $convert.base64Decode(
    'ChZTZWFyY2hQcm9maWxlc1Jlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi'
    '5TdGF0dXNSBnN0YXR1cxIvCghwcm9maWxlcxgCIAMoCzITLmFpcmltLnVzZXIuUHJvZmlsZVII'
    'cHJvZmlsZXMSHwoLbmV4dF9jdXJzb3IYAyABKAlSCm5leHRDdXJzb3I=');

@$core.Deprecated('Use contactQRCodeDescriptor instead')
const ContactQRCode$json = {
  '1': 'ContactQRCode',
  '2': [
    {'1': 'version', '3': 1, '4': 1, '5': 13, '10': 'version'},
    {'1': 'purpose', '3': 2, '4': 1, '5': 9, '10': 'purpose'},
    {'1': 'issuer', '3': 3, '4': 1, '5': 9, '10': 'issuer'},
    {'1': 'user_id', '3': 4, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'generated_at', '3': 5, '4': 1, '5': 3, '10': 'generatedAt'},
    {'1': 'expires_at', '3': 6, '4': 1, '5': 3, '10': 'expiresAt'},
    {'1': 'proof', '3': 7, '4': 1, '5': 12, '10': 'proof'},
  ],
};

/// Descriptor for `ContactQRCode`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List contactQRCodeDescriptor = $convert.base64Decode(
    'Cg1Db250YWN0UVJDb2RlEhgKB3ZlcnNpb24YASABKA1SB3ZlcnNpb24SGAoHcHVycG9zZRgCIA'
    'EoCVIHcHVycG9zZRIWCgZpc3N1ZXIYAyABKAlSBmlzc3VlchIXCgd1c2VyX2lkGAQgASgDUgZ1'
    'c2VySWQSIQoMZ2VuZXJhdGVkX2F0GAUgASgDUgtnZW5lcmF0ZWRBdBIdCgpleHBpcmVzX2F0GA'
    'YgASgDUglleHBpcmVzQXQSFAoFcHJvb2YYByABKAxSBXByb29m');

@$core.Deprecated('Use issueContactQRRequestDescriptor instead')
const IssueContactQRRequest$json = {
  '1': 'IssueContactQRRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'refresh', '3': 2, '4': 1, '5': 8, '10': 'refresh'},
  ],
};

/// Descriptor for `IssueContactQRRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List issueContactQRRequestDescriptor = $convert.base64Decode(
    'ChVJc3N1ZUNvbnRhY3RRUlJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2VuEhgKB3JlZnJlc2gYAiABKAhSB3JlZnJlc2g=');

@$core.Deprecated('Use contactQRResponseDescriptor instead')
const ContactQRResponse$json = {
  '1': 'ContactQRResponse',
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
      '1': 'code',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.ContactQRCode',
      '10': 'code'
    },
  ],
};

/// Descriptor for `ContactQRResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List contactQRResponseDescriptor = $convert.base64Decode(
    'ChFDb250YWN0UVJSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdH'
    'VzUgZzdGF0dXMSLQoEY29kZRgCIAEoCzIZLmFpcmltLnVzZXIuQ29udGFjdFFSQ29kZVIEY29k'
    'ZQ==');

@$core.Deprecated('Use resolveContactQRRequestDescriptor instead')
const ResolveContactQRRequest$json = {
  '1': 'ResolveContactQRRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {
      '1': 'code',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.user.ContactQRCode',
      '10': 'code'
    },
  ],
};

/// Descriptor for `ResolveContactQRRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resolveContactQRRequestDescriptor = $convert.base64Decode(
    'ChdSZXNvbHZlQ29udGFjdFFSUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW'
    '9uVG9rZW4SLQoEY29kZRgCIAEoCzIZLmFpcmltLnVzZXIuQ29udGFjdFFSQ29kZVIEY29kZQ==');

@$core.Deprecated('Use allowedPeersRequestDescriptor instead')
const AllowedPeersRequest$json = {
  '1': 'AllowedPeersRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'peer_ids', '3': 2, '4': 3, '5': 3, '10': 'peerIds'},
  ],
};

/// Descriptor for `AllowedPeersRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List allowedPeersRequestDescriptor = $convert.base64Decode(
    'ChNBbGxvd2VkUGVlcnNSZXF1ZXN0EhcKB3VzZXJfaWQYASABKANSBnVzZXJJZBIZCghwZWVyX2'
    'lkcxgCIAMoA1IHcGVlcklkcw==');

@$core.Deprecated('Use allowedPeersResponseDescriptor instead')
const AllowedPeersResponse$json = {
  '1': 'AllowedPeersResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'peer_ids', '3': 2, '4': 3, '5': 3, '10': 'peerIds'},
    {'1': 'block_versions', '3': 3, '4': 3, '5': 3, '10': 'blockVersions'},
  ],
};

/// Descriptor for `AllowedPeersResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List allowedPeersResponseDescriptor = $convert.base64Decode(
    'ChRBbGxvd2VkUGVlcnNSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3'
    'RhdHVzUgZzdGF0dXMSGQoIcGVlcl9pZHMYAiADKANSB3BlZXJJZHMSJQoOYmxvY2tfdmVyc2lv'
    'bnMYAyADKANSDWJsb2NrVmVyc2lvbnM=');

@$core.Deprecated('Use createBotAccountRequestDescriptor instead')
const CreateBotAccountRequest$json = {
  '1': 'CreateBotAccountRequest',
  '2': [
    {'1': 'bot_id', '3': 1, '4': 1, '5': 9, '10': 'botId'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'avatar_url', '3': 4, '4': 1, '5': 9, '10': 'avatarUrl'},
  ],
};

/// Descriptor for `CreateBotAccountRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createBotAccountRequestDescriptor = $convert.base64Decode(
    'ChdDcmVhdGVCb3RBY2NvdW50UmVxdWVzdBIVCgZib3RfaWQYASABKAlSBWJvdElkEhIKBG5hbW'
    'UYAiABKAlSBG5hbWUSIAoLZGVzY3JpcHRpb24YAyABKAlSC2Rlc2NyaXB0aW9uEh0KCmF2YXRh'
    'cl91cmwYBCABKAlSCWF2YXRhclVybA==');

const $core.Map<$core.String, $core.dynamic> userServiceBase$json = {
  '1': 'user',
  '2': [
    {
      '1': 'CreateBotAccount',
      '2': '.airim.user.CreateBotAccountRequest',
      '3': '.airim.user.ProfileResponse',
      '4': {}
    },
    {
      '1': 'Register',
      '2': '.airim.user.RegisterRequest',
      '3': '.airim.user.AuthResponse',
      '4': {}
    },
    {
      '1': 'Login',
      '2': '.airim.user.LoginRequest',
      '3': '.airim.user.AuthResponse',
      '4': {}
    },
    {
      '1': 'Logout',
      '2': '.airim.user.LogoutRequest',
      '3': '.airim.user.LogoutResponse',
      '4': {}
    },
    {
      '1': 'SearchProfiles',
      '2': '.airim.user.SearchProfilesRequest',
      '3': '.airim.user.SearchProfilesResponse',
      '4': {}
    },
    {
      '1': 'IssueContactQR',
      '2': '.airim.user.IssueContactQRRequest',
      '3': '.airim.user.ContactQRResponse',
      '4': {}
    },
    {
      '1': 'ResolveContactQR',
      '2': '.airim.user.ResolveContactQRRequest',
      '3': '.airim.user.ProfileResponse',
      '4': {}
    },
    {
      '1': 'AllowedPeers',
      '2': '.airim.user.AllowedPeersRequest',
      '3': '.airim.user.AllowedPeersResponse',
      '4': {}
    },
    {
      '1': 'GetProfile',
      '2': '.airim.user.GetProfileRequest',
      '3': '.airim.user.ProfileResponse',
      '4': {}
    },
    {
      '1': 'GetMyProfile',
      '2': '.airim.user.GetMyProfileRequest',
      '3': '.airim.user.MyProfileResponse',
      '4': {}
    },
    {
      '1': 'UpdateProfile',
      '2': '.airim.user.UpdateProfileRequest',
      '3': '.airim.user.ProfileResponse',
      '4': {}
    },
    {
      '1': 'ApplyAvatarUpload',
      '2': '.airim.user.ApplyAvatarUploadRequest',
      '3': '.airim.user.ApplyAvatarUploadResponse',
      '4': {}
    },
    {
      '1': 'SetAvatar',
      '2': '.airim.user.SetAvatarRequest',
      '3': '.airim.user.ProfileResponse',
      '4': {}
    },
    {
      '1': 'InspectSession',
      '2': '.airim.user.InspectSessionRequest',
      '3': '.airim.user.InspectSessionResponse',
      '4': {}
    },
    {
      '1': 'ListActiveSessionDevices',
      '2': '.airim.user.ActiveSessionDevicesRequest',
      '3': '.airim.user.ActiveSessionDevicesResponse',
      '4': {}
    },
    {
      '1': 'HandleDevicePresence',
      '2': '.airim.mq.DeliveryRequest',
      '3': '.airim.mq.DeliveryResponse',
      '4': {}
    },
    {
      '1': 'ListDeviceRoutes',
      '2': '.airim.user.DeviceRoutesRequest',
      '3': '.airim.user.DeviceRoutesResponse',
      '4': {}
    },
    {
      '1': 'RefreshSession',
      '2': '.airim.user.RefreshSessionRequest',
      '3': '.airim.user.AuthResponse',
      '4': {}
    },
    {
      '1': 'GetConversationPreferences',
      '2': '.airim.user.GetConversationPreferencesRequest',
      '3': '.airim.user.PreferencesResponse',
      '4': {}
    },
    {
      '1': 'SetConversationPreferences',
      '2': '.airim.user.SetConversationPreferencesRequest',
      '3': '.airim.user.PreferencesResponse',
      '4': {}
    },
    {
      '1': 'ListBlockedUsers',
      '2': '.airim.user.ListBlockedUsersRequest',
      '3': '.airim.user.BlockedUsersResponse',
      '4': {}
    },
    {
      '1': 'GetChatPolicy',
      '2': '.airim.user.ChatPolicyRequest',
      '3': '.airim.user.ChatPolicyResponse',
      '4': {}
    },
    {
      '1': 'AdminGetUser',
      '2': '.airim.user.AdminGetUserRequest',
      '3': '.airim.user.AdminUserResponse',
      '4': {}
    },
    {
      '1': 'AdminListUsers',
      '2': '.airim.user.AdminListUsersRequest',
      '3': '.airim.user.AdminUsersResponse',
      '4': {}
    },
    {
      '1': 'AdminUpdateUser',
      '2': '.airim.user.AdminUpdateUserRequest',
      '3': '.airim.user.AdminUserResponse',
      '4': {}
    },
    {
      '1': 'AdminGenerateInvitationCodes',
      '2': '.airim.user.AdminGenerateInvitationCodesRequest',
      '3': '.airim.user.InvitationCodesResponse',
      '4': {}
    },
    {
      '1': 'AdminListInvitationCodes',
      '2': '.airim.user.AdminListInvitationCodesRequest',
      '3': '.airim.user.InvitationCodesResponse',
      '4': {}
    },
    {
      '1': 'AdminDisableInvitationCode',
      '2': '.airim.user.AdminDisableInvitationCodeRequest',
      '3': '.airim.user.InvitationCodeResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use userServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    userServiceBase$messageJson = {
  '.airim.user.CreateBotAccountRequest': CreateBotAccountRequest$json,
  '.airim.user.ProfileResponse': ProfileResponse$json,
  '.airim.user.Profile': Profile$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.user.RegisterRequest': RegisterRequest$json,
  '.airim.user.AuthResponse': AuthResponse$json,
  '.airim.user.LoginRequest': LoginRequest$json,
  '.airim.user.LogoutRequest': LogoutRequest$json,
  '.airim.user.LogoutResponse': LogoutResponse$json,
  '.airim.user.SearchProfilesRequest': SearchProfilesRequest$json,
  '.airim.user.SearchProfilesResponse': SearchProfilesResponse$json,
  '.airim.user.IssueContactQRRequest': IssueContactQRRequest$json,
  '.airim.user.ContactQRResponse': ContactQRResponse$json,
  '.airim.user.ContactQRCode': ContactQRCode$json,
  '.airim.user.ResolveContactQRRequest': ResolveContactQRRequest$json,
  '.airim.user.AllowedPeersRequest': AllowedPeersRequest$json,
  '.airim.user.AllowedPeersResponse': AllowedPeersResponse$json,
  '.airim.user.GetProfileRequest': GetProfileRequest$json,
  '.airim.user.GetMyProfileRequest': GetMyProfileRequest$json,
  '.airim.user.MyProfileResponse': MyProfileResponse$json,
  '.airim.user.UpdateProfileRequest': UpdateProfileRequest$json,
  '.airim.user.ApplyAvatarUploadRequest': ApplyAvatarUploadRequest$json,
  '.airim.user.ApplyAvatarUploadResponse': ApplyAvatarUploadResponse$json,
  '.airim.user.SetAvatarRequest': SetAvatarRequest$json,
  '.airim.user.InspectSessionRequest': InspectSessionRequest$json,
  '.airim.user.InspectSessionResponse': InspectSessionResponse$json,
  '.airim.user.ActiveSessionDevicesRequest': ActiveSessionDevicesRequest$json,
  '.airim.user.ActiveSessionDevicesResponse': ActiveSessionDevicesResponse$json,
  '.airim.mq.DeliveryRequest': $1.DeliveryRequest$json,
  '.airim.mq.Message': $1.Message$json,
  '.airim.mq.HeaderKeyValue': $1.HeaderKeyValue$json,
  '.airim.mq.DeliveryResponse': $1.DeliveryResponse$json,
  '.airim.user.DeviceRoutesRequest': DeviceRoutesRequest$json,
  '.airim.user.DeviceRoutesResponse': DeviceRoutesResponse$json,
  '.airim.user.DeviceRoute': DeviceRoute$json,
  '.airim.user.RefreshSessionRequest': RefreshSessionRequest$json,
  '.airim.user.GetConversationPreferencesRequest':
      GetConversationPreferencesRequest$json,
  '.airim.user.PreferencesResponse': PreferencesResponse$json,
  '.airim.user.ConversationPreferences': ConversationPreferences$json,
  '.airim.user.SetConversationPreferencesRequest':
      SetConversationPreferencesRequest$json,
  '.airim.user.ListBlockedUsersRequest': ListBlockedUsersRequest$json,
  '.airim.user.BlockedUsersResponse': BlockedUsersResponse$json,
  '.airim.user.ChatPolicyRequest': ChatPolicyRequest$json,
  '.airim.user.ChatPolicyResponse': ChatPolicyResponse$json,
  '.airim.user.AdminGetUserRequest': AdminGetUserRequest$json,
  '.airim.user.AdminUserResponse': AdminUserResponse$json,
  '.airim.user.ManagedUser': ManagedUser$json,
  '.airim.user.AdminListUsersRequest': AdminListUsersRequest$json,
  '.airim.user.AdminUsersResponse': AdminUsersResponse$json,
  '.airim.user.AdminUpdateUserRequest': AdminUpdateUserRequest$json,
  '.airim.user.AdminGenerateInvitationCodesRequest':
      AdminGenerateInvitationCodesRequest$json,
  '.airim.user.InvitationCodesResponse': InvitationCodesResponse$json,
  '.airim.user.InvitationCode': InvitationCode$json,
  '.airim.user.AdminListInvitationCodesRequest':
      AdminListInvitationCodesRequest$json,
  '.airim.user.AdminDisableInvitationCodeRequest':
      AdminDisableInvitationCodeRequest$json,
  '.airim.user.InvitationCodeResponse': InvitationCodeResponse$json,
};

/// Descriptor for `user`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List userServiceDescriptor = $convert.base64Decode(
    'CgR1c2VyEmQKEENyZWF0ZUJvdEFjY291bnQSIy5haXJpbS51c2VyLkNyZWF0ZUJvdEFjY291bn'
    'RSZXF1ZXN0GhsuYWlyaW0udXNlci5Qcm9maWxlUmVzcG9uc2UiDsrzGAZib3QuZ2/Q8xgBEkcK'
    'CFJlZ2lzdGVyEhsuYWlyaW0udXNlci5SZWdpc3RlclJlcXVlc3QaGC5haXJpbS51c2VyLkF1dG'
    'hSZXNwb25zZSIE0PMYAhJBCgVMb2dpbhIYLmFpcmltLnVzZXIuTG9naW5SZXF1ZXN0GhguYWly'
    'aW0udXNlci5BdXRoUmVzcG9uc2UiBNDzGAISRQoGTG9nb3V0EhkuYWlyaW0udXNlci5Mb2dvdX'
    'RSZXF1ZXN0GhouYWlyaW0udXNlci5Mb2dvdXRSZXNwb25zZSIE0PMYAhJxCg5TZWFyY2hQcm9m'
    'aWxlcxIhLmFpcmltLnVzZXIuU2VhcmNoUHJvZmlsZXNSZXF1ZXN0GiIuYWlyaW0udXNlci5TZW'
    'FyY2hQcm9maWxlc1Jlc3BvbnNlIhjK8xgMZGlzY292ZXJ5Lmdv0PMYAtjzGAoSaAoOSXNzdWVD'
    'b250YWN0UVISIS5haXJpbS51c2VyLklzc3VlQ29udGFjdFFSUmVxdWVzdBodLmFpcmltLnVzZX'
    'IuQ29udGFjdFFSUmVzcG9uc2UiFMrzGAxkaXNjb3ZlcnkuZ2/Q8xgCEmoKEFJlc29sdmVDb250'
    'YWN0UVISIy5haXJpbS51c2VyLlJlc29sdmVDb250YWN0UVJSZXF1ZXN0GhsuYWlyaW0udXNlci'
    '5Qcm9maWxlUmVzcG9uc2UiFMrzGAxkaXNjb3ZlcnkuZ2/Q8xgCEmcKDEFsbG93ZWRQZWVycxIf'
    'LmFpcmltLnVzZXIuQWxsb3dlZFBlZXJzUmVxdWVzdBogLmFpcmltLnVzZXIuQWxsb3dlZFBlZX'
    'JzUmVzcG9uc2UiFMrzGAxkaXNjb3ZlcnkuZ2/Q8xgBEk4KCkdldFByb2ZpbGUSHS5haXJpbS51'
    'c2VyLkdldFByb2ZpbGVSZXF1ZXN0GhsuYWlyaW0udXNlci5Qcm9maWxlUmVzcG9uc2UiBNDzGA'
    'ISVAoMR2V0TXlQcm9maWxlEh8uYWlyaW0udXNlci5HZXRNeVByb2ZpbGVSZXF1ZXN0Gh0uYWly'
    'aW0udXNlci5NeVByb2ZpbGVSZXNwb25zZSIE0PMYAhJUCg1VcGRhdGVQcm9maWxlEiAuYWlyaW'
    '0udXNlci5VcGRhdGVQcm9maWxlUmVxdWVzdBobLmFpcmltLnVzZXIuUHJvZmlsZVJlc3BvbnNl'
    'IgTQ8xgCEmYKEUFwcGx5QXZhdGFyVXBsb2FkEiQuYWlyaW0udXNlci5BcHBseUF2YXRhclVwbG'
    '9hZFJlcXVlc3QaJS5haXJpbS51c2VyLkFwcGx5QXZhdGFyVXBsb2FkUmVzcG9uc2UiBNDzGAIS'
    'TAoJU2V0QXZhdGFyEhwuYWlyaW0udXNlci5TZXRBdmF0YXJSZXF1ZXN0GhsuYWlyaW0udXNlci'
    '5Qcm9maWxlUmVzcG9uc2UiBNDzGAISXQoOSW5zcGVjdFNlc3Npb24SIS5haXJpbS51c2VyLklu'
    'c3BlY3RTZXNzaW9uUmVxdWVzdBoiLmFpcmltLnVzZXIuSW5zcGVjdFNlc3Npb25SZXNwb25zZS'
    'IE0PMYARJzChhMaXN0QWN0aXZlU2Vzc2lvbkRldmljZXMSJy5haXJpbS51c2VyLkFjdGl2ZVNl'
    'c3Npb25EZXZpY2VzUmVxdWVzdBooLmFpcmltLnVzZXIuQWN0aXZlU2Vzc2lvbkRldmljZXNSZX'
    'Nwb25zZSIE0PMYARJiChRIYW5kbGVEZXZpY2VQcmVzZW5jZRIZLmFpcmltLm1xLkRlbGl2ZXJ5'
    'UmVxdWVzdBoaLmFpcmltLm1xLkRlbGl2ZXJ5UmVzcG9uc2UiE8rzGAtwcmVzZW5jZS5nb9DzGA'
    'ESagoQTGlzdERldmljZVJvdXRlcxIfLmFpcmltLnVzZXIuRGV2aWNlUm91dGVzUmVxdWVzdBog'
    'LmFpcmltLnVzZXIuRGV2aWNlUm91dGVzUmVzcG9uc2UiE8rzGAtwcmVzZW5jZS5nb9DzGAESUw'
    'oOUmVmcmVzaFNlc3Npb24SIS5haXJpbS51c2VyLlJlZnJlc2hTZXNzaW9uUmVxdWVzdBoYLmFp'
    'cmltLnVzZXIuQXV0aFJlc3BvbnNlIgTQ8xgCEnIKGkdldENvbnZlcnNhdGlvblByZWZlcmVuY2'
    'VzEi0uYWlyaW0udXNlci5HZXRDb252ZXJzYXRpb25QcmVmZXJlbmNlc1JlcXVlc3QaHy5haXJp'
    'bS51c2VyLlByZWZlcmVuY2VzUmVzcG9uc2UiBNDzGAIScgoaU2V0Q29udmVyc2F0aW9uUHJlZm'
    'VyZW5jZXMSLS5haXJpbS51c2VyLlNldENvbnZlcnNhdGlvblByZWZlcmVuY2VzUmVxdWVzdBof'
    'LmFpcmltLnVzZXIuUHJlZmVyZW5jZXNSZXNwb25zZSIE0PMYAhJfChBMaXN0QmxvY2tlZFVzZX'
    'JzEiMuYWlyaW0udXNlci5MaXN0QmxvY2tlZFVzZXJzUmVxdWVzdBogLmFpcmltLnVzZXIuQmxv'
    'Y2tlZFVzZXJzUmVzcG9uc2UiBNDzGAISVAoNR2V0Q2hhdFBvbGljeRIdLmFpcmltLnVzZXIuQ2'
    'hhdFBvbGljeVJlcXVlc3QaHi5haXJpbS51c2VyLkNoYXRQb2xpY3lSZXNwb25zZSIE0PMYARJU'
    'CgxBZG1pbkdldFVzZXISHy5haXJpbS51c2VyLkFkbWluR2V0VXNlclJlcXVlc3QaHS5haXJpbS'
    '51c2VyLkFkbWluVXNlclJlc3BvbnNlIgTQ8xgBElkKDkFkbWluTGlzdFVzZXJzEiEuYWlyaW0u'
    'dXNlci5BZG1pbkxpc3RVc2Vyc1JlcXVlc3QaHi5haXJpbS51c2VyLkFkbWluVXNlcnNSZXNwb2'
    '5zZSIE0PMYARJaCg9BZG1pblVwZGF0ZVVzZXISIi5haXJpbS51c2VyLkFkbWluVXBkYXRlVXNl'
    'clJlcXVlc3QaHS5haXJpbS51c2VyLkFkbWluVXNlclJlc3BvbnNlIgTQ8xgBEnoKHEFkbWluR2'
    'VuZXJhdGVJbnZpdGF0aW9uQ29kZXMSLy5haXJpbS51c2VyLkFkbWluR2VuZXJhdGVJbnZpdGF0'
    'aW9uQ29kZXNSZXF1ZXN0GiMuYWlyaW0udXNlci5JbnZpdGF0aW9uQ29kZXNSZXNwb25zZSIE0P'
    'MYARJyChhBZG1pbkxpc3RJbnZpdGF0aW9uQ29kZXMSKy5haXJpbS51c2VyLkFkbWluTGlzdElu'
    'dml0YXRpb25Db2Rlc1JlcXVlc3QaIy5haXJpbS51c2VyLkludml0YXRpb25Db2Rlc1Jlc3Bvbn'
    'NlIgTQ8xgBEnUKGkFkbWluRGlzYWJsZUludml0YXRpb25Db2RlEi0uYWlyaW0udXNlci5BZG1p'
    'bkRpc2FibGVJbnZpdGF0aW9uQ29kZVJlcXVlc3QaIi5haXJpbS51c2VyLkludml0YXRpb25Db2'
    'RlUmVzcG9uc2UiBNDzGAEaCODzGAHo8xgC');
