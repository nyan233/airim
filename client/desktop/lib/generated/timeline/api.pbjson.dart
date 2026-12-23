// This is a generated file - do not edit.
//
// Generated from timeline/api.proto.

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
    {'1': 'TIMELINE_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'TIMELINE_INVALID_ARGUMENT', '2': 10000},
    {'1': 'TIMELINE_POST_UNAVAILABLE', '2': 10001},
    {'1': 'TIMELINE_FORBIDDEN', '2': 10002},
    {'1': 'TIMELINE_IDEMPOTENCY_CONFLICT', '2': 10003},
    {'1': 'TIMELINE_VERSION_CONFLICT', '2': 10004},
    {'1': 'TIMELINE_PUSH_RETRY', '2': 10005},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['TIMELINE_SUCCESS', 'TIMELINE_SYSTEM'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSIwofVElNRUxJTkVfRVJST1JfQ09ERV9VTlNQRUNJRklFRBAAEh4KGVRJTU'
    'VMSU5FX0lOVkFMSURfQVJHVU1FTlQQkE4SHgoZVElNRUxJTkVfUE9TVF9VTkFWQUlMQUJMRRCR'
    'ThIXChJUSU1FTElORV9GT1JCSURERU4Qkk4SIgodVElNRUxJTkVfSURFTVBPVEVOQ1lfQ09ORk'
    'xJQ1QQk04SHgoZVElNRUxJTkVfVkVSU0lPTl9DT05GTElDVBCUThIYChNUSU1FTElORV9QVVNI'
    'X1JFVFJZEJVOIhYI////////////ARD///////////8BKhBUSU1FTElORV9TVUNDRVNTKg9USU'
    '1FTElORV9TWVNURU0=');

@$core.Deprecated('Use visibilityWindowDescriptor instead')
const VisibilityWindow$json = {
  '1': 'VisibilityWindow',
  '2': [
    {'1': 'WINDOW_UNSPECIFIED', '2': 0},
    {'1': 'WINDOW_3_DAYS', '2': 1},
    {'1': 'WINDOW_7_DAYS', '2': 2},
    {'1': 'WINDOW_1_MONTH', '2': 3},
    {'1': 'WINDOW_6_MONTHS', '2': 4},
    {'1': 'WINDOW_ALL', '2': 5},
  ],
};

/// Descriptor for `VisibilityWindow`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List visibilityWindowDescriptor = $convert.base64Decode(
    'ChBWaXNpYmlsaXR5V2luZG93EhYKEldJTkRPV19VTlNQRUNJRklFRBAAEhEKDVdJTkRPV18zX0'
    'RBWVMQARIRCg1XSU5ET1dfN19EQVlTEAISEgoOV0lORE9XXzFfTU9OVEgQAxITCg9XSU5ET1df'
    'Nl9NT05USFMQBBIOCgpXSU5ET1dfQUxMEAU=');

@$core.Deprecated('Use settingsRequestDescriptor instead')
const SettingsRequest$json = {
  '1': 'SettingsRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `SettingsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsRequestDescriptor = $convert.base64Decode(
    'Cg9TZXR0aW5nc1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2Vu');

@$core.Deprecated('Use setSettingsRequestDescriptor instead')
const SetSettingsRequest$json = {
  '1': 'SetSettingsRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {
      '1': 'visibility_window',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.timeline.VisibilityWindow',
      '10': 'visibilityWindow'
    },
    {'1': 'expected_version', '3': 3, '4': 1, '5': 3, '10': 'expectedVersion'},
    {'1': 'request_id', '3': 4, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `SetSettingsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setSettingsRequestDescriptor = $convert.base64Decode(
    'ChJTZXRTZXR0aW5nc1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEk0KEXZpc2liaWxpdHlfd2luZG93GAIgASgOMiAuYWlyaW0udGltZWxpbmUuVmlzaWJpbGl0'
    'eVdpbmRvd1IQdmlzaWJpbGl0eVdpbmRvdxIpChBleHBlY3RlZF92ZXJzaW9uGAMgASgDUg9leH'
    'BlY3RlZFZlcnNpb24SHQoKcmVxdWVzdF9pZBgEIAEoCVIJcmVxdWVzdElk');

@$core.Deprecated('Use settingsResponseDescriptor instead')
const SettingsResponse$json = {
  '1': 'SettingsResponse',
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
      '1': 'visibility_window',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.timeline.VisibilityWindow',
      '10': 'visibilityWindow'
    },
    {'1': 'version', '3': 3, '4': 1, '5': 3, '10': 'version'},
  ],
};

/// Descriptor for `SettingsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsResponseDescriptor = $convert.base64Decode(
    'ChBTZXR0aW5nc1Jlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dX'
    'NSBnN0YXR1cxJNChF2aXNpYmlsaXR5X3dpbmRvdxgCIAEoDjIgLmFpcmltLnRpbWVsaW5lLlZp'
    'c2liaWxpdHlXaW5kb3dSEHZpc2liaWxpdHlXaW5kb3cSGAoHdmVyc2lvbhgDIAEoA1IHdmVyc2'
    'lvbg==');

@$core.Deprecated('Use peerPermissionRequestDescriptor instead')
const PeerPermissionRequest$json = {
  '1': 'PeerPermissionRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
  ],
};

/// Descriptor for `PeerPermissionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List peerPermissionRequestDescriptor = $convert.base64Decode(
    'ChVQZWVyUGVybWlzc2lvblJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2VuEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZA==');

@$core.Deprecated('Use setPeerPermissionRequestDescriptor instead')
const SetPeerPermissionRequest$json = {
  '1': 'SetPeerPermissionRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'allow_view',
      '3': 3,
      '4': 1,
      '5': 8,
      '9': 0,
      '10': 'allowView',
      '17': true
    },
    {'1': 'expected_version', '3': 4, '4': 1, '5': 3, '10': 'expectedVersion'},
    {'1': 'request_id', '3': 5, '4': 1, '5': 9, '10': 'requestId'},
  ],
  '8': [
    {'1': '_allow_view'},
  ],
};

/// Descriptor for `SetPeerPermissionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setPeerPermissionRequestDescriptor = $convert.base64Decode(
    'ChhTZXRQZWVyUGVybWlzc2lvblJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2'
    'lvblRva2VuEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIiCgphbGxvd192aWV3GAMgASgISABS'
    'CWFsbG93Vmlld4gBARIpChBleHBlY3RlZF92ZXJzaW9uGAQgASgDUg9leHBlY3RlZFZlcnNpb2'
    '4SHQoKcmVxdWVzdF9pZBgFIAEoCVIJcmVxdWVzdElkQg0KC19hbGxvd192aWV3');

@$core.Deprecated('Use permissionResponseDescriptor instead')
const PermissionResponse$json = {
  '1': 'PermissionResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'allow_view', '3': 3, '4': 1, '5': 8, '10': 'allowView'},
    {'1': 'version', '3': 4, '4': 1, '5': 3, '10': 'version'},
  ],
};

/// Descriptor for `PermissionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List permissionResponseDescriptor = $convert.base64Decode(
    'ChJQZXJtaXNzaW9uUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIdCgphbGxvd192aWV3GAMgASgI'
    'UglhbGxvd1ZpZXcSGAoHdmVyc2lvbhgEIAEoA1IHdmVyc2lvbg==');

@$core.Deprecated('Use imageTextDescriptor instead')
const ImageText$json = {
  '1': 'ImageText',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
    {'1': 'image_ids', '3': 2, '4': 3, '5': 9, '10': 'imageIds'},
  ],
};

/// Descriptor for `ImageText`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List imageTextDescriptor = $convert.base64Decode(
    'CglJbWFnZVRleHQSEgoEdGV4dBgBIAEoCVIEdGV4dBIbCglpbWFnZV9pZHMYAiADKAlSCGltYW'
    'dlSWRz');

@$core.Deprecated('Use linkDescriptor instead')
const Link$json = {
  '1': 'Link',
  '2': [
    {'1': 'caption', '3': 1, '4': 1, '5': 9, '10': 'caption'},
    {'1': 'url', '3': 2, '4': 1, '5': 9, '10': 'url'},
    {'1': 'title', '3': 3, '4': 1, '5': 9, '10': 'title'},
    {'1': 'description', '3': 4, '4': 1, '5': 9, '10': 'description'},
    {'1': 'logo_png', '3': 5, '4': 1, '5': 12, '10': 'logoPng'},
  ],
};

/// Descriptor for `Link`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List linkDescriptor = $convert.base64Decode(
    'CgRMaW5rEhgKB2NhcHRpb24YASABKAlSB2NhcHRpb24SEAoDdXJsGAIgASgJUgN1cmwSFAoFdG'
    'l0bGUYAyABKAlSBXRpdGxlEiAKC2Rlc2NyaXB0aW9uGAQgASgJUgtkZXNjcmlwdGlvbhIZCghs'
    'b2dvX3BuZxgFIAEoDFIHbG9nb1BuZw==');

@$core.Deprecated('Use videoDescriptor instead')
const Video$json = {
  '1': 'Video',
  '2': [
    {'1': 'caption', '3': 1, '4': 1, '5': 9, '10': 'caption'},
    {'1': 'video_id', '3': 2, '4': 1, '5': 9, '10': 'videoId'},
    {'1': 'cover_id', '3': 3, '4': 1, '5': 9, '10': 'coverId'},
    {'1': 'duration_ms', '3': 4, '4': 1, '5': 3, '10': 'durationMs'},
  ],
};

/// Descriptor for `Video`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List videoDescriptor = $convert.base64Decode(
    'CgVWaWRlbxIYCgdjYXB0aW9uGAEgASgJUgdjYXB0aW9uEhkKCHZpZGVvX2lkGAIgASgJUgd2aW'
    'Rlb0lkEhkKCGNvdmVyX2lkGAMgASgJUgdjb3ZlcklkEh8KC2R1cmF0aW9uX21zGAQgASgDUgpk'
    'dXJhdGlvbk1z');

@$core.Deprecated('Use postContentDescriptor instead')
const PostContent$json = {
  '1': 'PostContent',
  '2': [
    {
      '1': 'image_text',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.timeline.ImageText',
      '9': 0,
      '10': 'imageText'
    },
    {
      '1': 'link',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.timeline.Link',
      '9': 0,
      '10': 'link'
    },
    {
      '1': 'video',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.timeline.Video',
      '9': 0,
      '10': 'video'
    },
  ],
  '8': [
    {'1': 'body'},
  ],
};

/// Descriptor for `PostContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List postContentDescriptor = $convert.base64Decode(
    'CgtQb3N0Q29udGVudBI6CgppbWFnZV90ZXh0GAEgASgLMhkuYWlyaW0udGltZWxpbmUuSW1hZ2'
    'VUZXh0SABSCWltYWdlVGV4dBIqCgRsaW5rGAIgASgLMhQuYWlyaW0udGltZWxpbmUuTGlua0gA'
    'UgRsaW5rEi0KBXZpZGVvGAMgASgLMhUuYWlyaW0udGltZWxpbmUuVmlkZW9IAFIFdmlkZW9CBg'
    'oEYm9keQ==');

@$core.Deprecated('Use postDescriptor instead')
const Post$json = {
  '1': 'Post',
  '2': [
    {'1': 'post_id', '3': 1, '4': 1, '5': 9, '10': 'postId'},
    {'1': 'author_id', '3': 2, '4': 1, '5': 3, '10': 'authorId'},
    {'1': 'published_at_ms', '3': 3, '4': 1, '5': 3, '10': 'publishedAtMs'},
    {'1': 'version', '3': 4, '4': 1, '5': 3, '10': 'version'},
    {
      '1': 'content',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.airim.timeline.PostContent',
      '10': 'content'
    },
    {'1': 'revoked_at_ms', '3': 6, '4': 1, '5': 3, '10': 'revokedAtMs'},
    {'1': 'visible_until_ms', '3': 7, '4': 1, '5': 3, '10': 'visibleUntilMs'},
    {'1': 'liked', '3': 8, '4': 1, '5': 8, '10': 'liked'},
    {'1': 'like_count', '3': 9, '4': 1, '5': 3, '10': 'likeCount'},
    {'1': 'comment_count', '3': 10, '4': 1, '5': 3, '10': 'commentCount'},
  ],
};

/// Descriptor for `Post`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List postDescriptor = $convert.base64Decode(
    'CgRQb3N0EhcKB3Bvc3RfaWQYASABKAlSBnBvc3RJZBIbCglhdXRob3JfaWQYAiABKANSCGF1dG'
    'hvcklkEiYKD3B1Ymxpc2hlZF9hdF9tcxgDIAEoA1INcHVibGlzaGVkQXRNcxIYCgd2ZXJzaW9u'
    'GAQgASgDUgd2ZXJzaW9uEjUKB2NvbnRlbnQYBSABKAsyGy5haXJpbS50aW1lbGluZS5Qb3N0Q2'
    '9udGVudFIHY29udGVudBIiCg1yZXZva2VkX2F0X21zGAYgASgDUgtyZXZva2VkQXRNcxIoChB2'
    'aXNpYmxlX3VudGlsX21zGAcgASgDUg52aXNpYmxlVW50aWxNcxIUCgVsaWtlZBgIIAEoCFIFbG'
    'lrZWQSHQoKbGlrZV9jb3VudBgJIAEoA1IJbGlrZUNvdW50EiMKDWNvbW1lbnRfY291bnQYCiAB'
    'KANSDGNvbW1lbnRDb3VudA==');

@$core.Deprecated('Use publishPostRequestDescriptor instead')
const PublishPostRequest$json = {
  '1': 'PublishPostRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'request_id', '3': 2, '4': 1, '5': 9, '10': 'requestId'},
    {
      '1': 'content',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.timeline.PostContent',
      '10': 'content'
    },
  ],
};

/// Descriptor for `PublishPostRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishPostRequestDescriptor = $convert.base64Decode(
    'ChJQdWJsaXNoUG9zdFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEh0KCnJlcXVlc3RfaWQYAiABKAlSCXJlcXVlc3RJZBI1Cgdjb250ZW50GAMgASgLMhsuYWly'
    'aW0udGltZWxpbmUuUG9zdENvbnRlbnRSB2NvbnRlbnQ=');

@$core.Deprecated('Use revokePostRequestDescriptor instead')
const RevokePostRequest$json = {
  '1': 'RevokePostRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '10': 'postId'},
    {'1': 'request_id', '3': 3, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `RevokePostRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List revokePostRequestDescriptor = $convert.base64Decode(
    'ChFSZXZva2VQb3N0UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW'
    '4SFwoHcG9zdF9pZBgCIAEoCVIGcG9zdElkEh0KCnJlcXVlc3RfaWQYAyABKAlSCXJlcXVlc3RJ'
    'ZA==');

@$core.Deprecated('Use getPostRequestDescriptor instead')
const GetPostRequest$json = {
  '1': 'GetPostRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '10': 'postId'},
  ],
};

/// Descriptor for `GetPostRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getPostRequestDescriptor = $convert.base64Decode(
    'Cg5HZXRQb3N0UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFw'
    'oHcG9zdF9pZBgCIAEoCVIGcG9zdElk');

@$core.Deprecated('Use postResponseDescriptor instead')
const PostResponse$json = {
  '1': 'PostResponse',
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
      '1': 'post',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.timeline.Post',
      '10': 'post'
    },
    {'1': 'server_now_ms', '3': 3, '4': 1, '5': 3, '10': 'serverNowMs'},
  ],
};

/// Descriptor for `PostResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List postResponseDescriptor = $convert.base64Decode(
    'CgxQb3N0UmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEigKBHBvc3QYAiABKAsyFC5haXJpbS50aW1lbGluZS5Qb3N0UgRwb3N0EiIKDXNlcnZl'
    'cl9ub3dfbXMYAyABKANSC3NlcnZlck5vd01z');

@$core.Deprecated('Use listFeedRequestDescriptor instead')
const ListFeedRequest$json = {
  '1': 'ListFeedRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'cursor', '3': 2, '4': 1, '5': 9, '10': 'cursor'},
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListFeedRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listFeedRequestDescriptor = $convert.base64Decode(
    'Cg9MaXN0RmVlZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2VuEh'
    'YKBmN1cnNvchgCIAEoCVIGY3Vyc29yEhQKBWxpbWl0GAMgASgNUgVsaW1pdA==');

@$core.Deprecated('Use listUserPostsRequestDescriptor instead')
const ListUserPostsRequest$json = {
  '1': 'ListUserPostsRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'author_id', '3': 2, '4': 1, '5': 3, '10': 'authorId'},
    {'1': 'cursor', '3': 3, '4': 1, '5': 9, '10': 'cursor'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListUserPostsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listUserPostsRequestDescriptor = $convert.base64Decode(
    'ChRMaXN0VXNlclBvc3RzUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG'
    '9rZW4SGwoJYXV0aG9yX2lkGAIgASgDUghhdXRob3JJZBIWCgZjdXJzb3IYAyABKAlSBmN1cnNv'
    'chIUCgVsaW1pdBgEIAEoDVIFbGltaXQ=');

@$core.Deprecated('Use feedResponseDescriptor instead')
const FeedResponse$json = {
  '1': 'FeedResponse',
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
      '1': 'posts',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.timeline.Post',
      '10': 'posts'
    },
    {'1': 'next_cursor', '3': 3, '4': 1, '5': 9, '10': 'nextCursor'},
    {'1': 'server_now_ms', '3': 4, '4': 1, '5': 3, '10': 'serverNowMs'},
  ],
};

/// Descriptor for `FeedResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List feedResponseDescriptor = $convert.base64Decode(
    'CgxGZWVkUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEioKBXBvc3RzGAIgAygLMhQuYWlyaW0udGltZWxpbmUuUG9zdFIFcG9zdHMSHwoLbmV4'
    'dF9jdXJzb3IYAyABKAlSCm5leHRDdXJzb3ISIgoNc2VydmVyX25vd19tcxgEIAEoA1ILc2Vydm'
    'VyTm93TXM=');

@$core.Deprecated('Use setLikeRequestDescriptor instead')
const SetLikeRequest$json = {
  '1': 'SetLikeRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '10': 'postId'},
    {'1': 'liked', '3': 3, '4': 1, '5': 8, '10': 'liked'},
    {'1': 'request_id', '3': 4, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `SetLikeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setLikeRequestDescriptor = $convert.base64Decode(
    'Cg5TZXRMaWtlUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFw'
    'oHcG9zdF9pZBgCIAEoCVIGcG9zdElkEhQKBWxpa2VkGAMgASgIUgVsaWtlZBIdCgpyZXF1ZXN0'
    'X2lkGAQgASgJUglyZXF1ZXN0SWQ=');

@$core.Deprecated('Use addCommentRequestDescriptor instead')
const AddCommentRequest$json = {
  '1': 'AddCommentRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '10': 'postId'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '10': 'text'},
    {'1': 'request_id', '3': 4, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `AddCommentRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List addCommentRequestDescriptor = $convert.base64Decode(
    'ChFBZGRDb21tZW50UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW'
    '4SFwoHcG9zdF9pZBgCIAEoCVIGcG9zdElkEhIKBHRleHQYAyABKAlSBHRleHQSHQoKcmVxdWVz'
    'dF9pZBgEIAEoCVIJcmVxdWVzdElk');

@$core.Deprecated('Use interactionDescriptor instead')
const Interaction$json = {
  '1': 'Interaction',
  '2': [
    {'1': 'actor_id', '3': 1, '4': 1, '5': 3, '10': 'actorId'},
    {'1': 'created_at_ms', '3': 2, '4': 1, '5': 3, '10': 'createdAtMs'},
    {'1': 'comment_id', '3': 3, '4': 1, '5': 9, '10': 'commentId'},
    {'1': 'text', '3': 4, '4': 1, '5': 9, '10': 'text'},
  ],
};

/// Descriptor for `Interaction`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List interactionDescriptor = $convert.base64Decode(
    'CgtJbnRlcmFjdGlvbhIZCghhY3Rvcl9pZBgBIAEoA1IHYWN0b3JJZBIiCg1jcmVhdGVkX2F0X2'
    '1zGAIgASgDUgtjcmVhdGVkQXRNcxIdCgpjb21tZW50X2lkGAMgASgJUgljb21tZW50SWQSEgoE'
    'dGV4dBgEIAEoCVIEdGV4dA==');

@$core.Deprecated('Use interactionResponseDescriptor instead')
const InteractionResponse$json = {
  '1': 'InteractionResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'liked', '3': 2, '4': 1, '5': 8, '10': 'liked'},
    {
      '1': 'comment',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.timeline.Interaction',
      '10': 'comment'
    },
  ],
};

/// Descriptor for `InteractionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List interactionResponseDescriptor = $convert.base64Decode(
    'ChNJbnRlcmFjdGlvblJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdG'
    'F0dXNSBnN0YXR1cxIUCgVsaWtlZBgCIAEoCFIFbGlrZWQSNQoHY29tbWVudBgDIAEoCzIbLmFp'
    'cmltLnRpbWVsaW5lLkludGVyYWN0aW9uUgdjb21tZW50');

@$core.Deprecated('Use listInteractionsRequestDescriptor instead')
const ListInteractionsRequest$json = {
  '1': 'ListInteractionsRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '10': 'postId'},
    {'1': 'cursor', '3': 3, '4': 1, '5': 9, '10': 'cursor'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListInteractionsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listInteractionsRequestDescriptor = $convert.base64Decode(
    'ChdMaXN0SW50ZXJhY3Rpb25zUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW'
    '9uVG9rZW4SFwoHcG9zdF9pZBgCIAEoCVIGcG9zdElkEhYKBmN1cnNvchgDIAEoCVIGY3Vyc29y'
    'EhQKBWxpbWl0GAQgASgNUgVsaW1pdA==');

@$core.Deprecated('Use interactionsResponseDescriptor instead')
const InteractionsResponse$json = {
  '1': 'InteractionsResponse',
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
      '1': 'items',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.timeline.Interaction',
      '10': 'items'
    },
    {'1': 'next_cursor', '3': 3, '4': 1, '5': 9, '10': 'nextCursor'},
    {'1': 'server_now_ms', '3': 4, '4': 1, '5': 3, '10': 'serverNowMs'},
    {'1': 'visible_until_ms', '3': 5, '4': 1, '5': 3, '10': 'visibleUntilMs'},
  ],
};

/// Descriptor for `InteractionsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List interactionsResponseDescriptor = $convert.base64Decode(
    'ChRJbnRlcmFjdGlvbnNSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3'
    'RhdHVzUgZzdGF0dXMSMQoFaXRlbXMYAiADKAsyGy5haXJpbS50aW1lbGluZS5JbnRlcmFjdGlv'
    'blIFaXRlbXMSHwoLbmV4dF9jdXJzb3IYAyABKAlSCm5leHRDdXJzb3ISIgoNc2VydmVyX25vd1'
    '9tcxgEIAEoA1ILc2VydmVyTm93TXMSKAoQdmlzaWJsZV91bnRpbF9tcxgFIAEoA1IOdmlzaWJs'
    'ZVVudGlsTXM=');

@$core.Deprecated('Use notificationDescriptor instead')
const Notification$json = {
  '1': 'Notification',
  '2': [
    {'1': 'notification_id', '3': 1, '4': 1, '5': 9, '10': 'notificationId'},
    {'1': 'seq', '3': 2, '4': 1, '5': 3, '10': 'seq'},
    {'1': 'post_id', '3': 3, '4': 1, '5': 9, '10': 'postId'},
    {'1': 'actor_id', '3': 4, '4': 1, '5': 3, '10': 'actorId'},
    {'1': 'event_type', '3': 5, '4': 1, '5': 9, '10': 'eventType'},
    {'1': 'created_at_ms', '3': 6, '4': 1, '5': 3, '10': 'createdAtMs'},
    {'1': 'comment_id', '3': 7, '4': 1, '5': 9, '10': 'commentId'},
  ],
};

/// Descriptor for `Notification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List notificationDescriptor = $convert.base64Decode(
    'CgxOb3RpZmljYXRpb24SJwoPbm90aWZpY2F0aW9uX2lkGAEgASgJUg5ub3RpZmljYXRpb25JZB'
    'IQCgNzZXEYAiABKANSA3NlcRIXCgdwb3N0X2lkGAMgASgJUgZwb3N0SWQSGQoIYWN0b3JfaWQY'
    'BCABKANSB2FjdG9ySWQSHQoKZXZlbnRfdHlwZRgFIAEoCVIJZXZlbnRUeXBlEiIKDWNyZWF0ZW'
    'RfYXRfbXMYBiABKANSC2NyZWF0ZWRBdE1zEh0KCmNvbW1lbnRfaWQYByABKAlSCWNvbW1lbnRJ'
    'ZA==');

@$core.Deprecated('Use listNotificationsRequestDescriptor instead')
const ListNotificationsRequest$json = {
  '1': 'ListNotificationsRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'after_seq', '3': 2, '4': 1, '5': 3, '10': 'afterSeq'},
    {'1': 'before_seq', '3': 3, '4': 1, '5': 3, '10': 'beforeSeq'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListNotificationsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listNotificationsRequestDescriptor = $convert.base64Decode(
    'ChhMaXN0Tm90aWZpY2F0aW9uc1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2'
    'lvblRva2VuEhsKCWFmdGVyX3NlcRgCIAEoA1IIYWZ0ZXJTZXESHQoKYmVmb3JlX3NlcRgDIAEo'
    'A1IJYmVmb3JlU2VxEhQKBWxpbWl0GAQgASgNUgVsaW1pdA==');

@$core.Deprecated('Use markNotificationsReadRequestDescriptor instead')
const MarkNotificationsReadRequest$json = {
  '1': 'MarkNotificationsReadRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'through_seq', '3': 2, '4': 1, '5': 3, '10': 'throughSeq'},
    {'1': 'request_id', '3': 3, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `MarkNotificationsReadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List markNotificationsReadRequestDescriptor =
    $convert.base64Decode(
        'ChxNYXJrTm90aWZpY2F0aW9uc1JlYWRSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDH'
        'Nlc3Npb25Ub2tlbhIfCgt0aHJvdWdoX3NlcRgCIAEoA1IKdGhyb3VnaFNlcRIdCgpyZXF1ZXN0'
        'X2lkGAMgASgJUglyZXF1ZXN0SWQ=');

@$core.Deprecated('Use notificationsResponseDescriptor instead')
const NotificationsResponse$json = {
  '1': 'NotificationsResponse',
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
      '1': 'notifications',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.timeline.Notification',
      '10': 'notifications'
    },
    {'1': 'next_seq', '3': 3, '4': 1, '5': 3, '10': 'nextSeq'},
    {'1': 'has_more', '3': 4, '4': 1, '5': 8, '10': 'hasMore'},
    {'1': 'read_through', '3': 5, '4': 1, '5': 3, '10': 'readThrough'},
    {'1': 'unread_count', '3': 6, '4': 1, '5': 3, '10': 'unreadCount'},
    {'1': 'latest_seq', '3': 7, '4': 1, '5': 3, '10': 'latestSeq'},
  ],
};

/// Descriptor for `NotificationsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List notificationsResponseDescriptor = $convert.base64Decode(
    'ChVOb3RpZmljYXRpb25zUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLl'
    'N0YXR1c1IGc3RhdHVzEkIKDW5vdGlmaWNhdGlvbnMYAiADKAsyHC5haXJpbS50aW1lbGluZS5O'
    'b3RpZmljYXRpb25SDW5vdGlmaWNhdGlvbnMSGQoIbmV4dF9zZXEYAyABKANSB25leHRTZXESGQ'
    'oIaGFzX21vcmUYBCABKAhSB2hhc01vcmUSIQoMcmVhZF90aHJvdWdoGAUgASgDUgtyZWFkVGhy'
    'b3VnaBIhCgx1bnJlYWRfY291bnQYBiABKANSC3VucmVhZENvdW50Eh0KCmxhdGVzdF9zZXEYBy'
    'ABKANSCWxhdGVzdFNlcQ==');

@$core.Deprecated('Use checkVisibilityRequestDescriptor instead')
const CheckVisibilityRequest$json = {
  '1': 'CheckVisibilityRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'post_ids', '3': 2, '4': 3, '5': 9, '10': 'postIds'},
    {'1': 'notification_ids', '3': 3, '4': 3, '5': 9, '10': 'notificationIds'},
  ],
};

/// Descriptor for `CheckVisibilityRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List checkVisibilityRequestDescriptor = $convert.base64Decode(
    'ChZDaGVja1Zpc2liaWxpdHlSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb2'
    '5Ub2tlbhIZCghwb3N0X2lkcxgCIAMoCVIHcG9zdElkcxIpChBub3RpZmljYXRpb25faWRzGAMg'
    'AygJUg9ub3RpZmljYXRpb25JZHM=');

@$core.Deprecated('Use visibilityDescriptor instead')
const Visibility$json = {
  '1': 'Visibility',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'visible', '3': 2, '4': 1, '5': 8, '10': 'visible'},
    {'1': 'version', '3': 3, '4': 1, '5': 3, '10': 'version'},
    {'1': 'visible_until_ms', '3': 4, '4': 1, '5': 3, '10': 'visibleUntilMs'},
  ],
};

/// Descriptor for `Visibility`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visibilityDescriptor = $convert.base64Decode(
    'CgpWaXNpYmlsaXR5Eg4KAmlkGAEgASgJUgJpZBIYCgd2aXNpYmxlGAIgASgIUgd2aXNpYmxlEh'
    'gKB3ZlcnNpb24YAyABKANSB3ZlcnNpb24SKAoQdmlzaWJsZV91bnRpbF9tcxgEIAEoA1IOdmlz'
    'aWJsZVVudGlsTXM=');

@$core.Deprecated('Use visibilityResponseDescriptor instead')
const VisibilityResponse$json = {
  '1': 'VisibilityResponse',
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
      '1': 'posts',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.timeline.Visibility',
      '10': 'posts'
    },
    {
      '1': 'notifications',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.timeline.Visibility',
      '10': 'notifications'
    },
    {'1': 'server_now_ms', '3': 4, '4': 1, '5': 3, '10': 'serverNowMs'},
  ],
};

/// Descriptor for `VisibilityResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visibilityResponseDescriptor = $convert.base64Decode(
    'ChJWaXNpYmlsaXR5UmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEjAKBXBvc3RzGAIgAygLMhouYWlyaW0udGltZWxpbmUuVmlzaWJpbGl0eVIF'
    'cG9zdHMSQAoNbm90aWZpY2F0aW9ucxgDIAMoCzIaLmFpcmltLnRpbWVsaW5lLlZpc2liaWxpdH'
    'lSDW5vdGlmaWNhdGlvbnMSIgoNc2VydmVyX25vd19tcxgEIAEoA1ILc2VydmVyTm93TXM=');

@$core.Deprecated('Use authorizeMediaRequestDescriptor instead')
const AuthorizeMediaRequest$json = {
  '1': 'AuthorizeMediaRequest',
  '2': [
    {'1': 'viewer_id', '3': 1, '4': 1, '5': 3, '10': 'viewerId'},
    {'1': 'post_id', '3': 2, '4': 1, '5': 9, '10': 'postId'},
    {'1': 'resource_id', '3': 3, '4': 1, '5': 9, '10': 'resourceId'},
  ],
};

/// Descriptor for `AuthorizeMediaRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authorizeMediaRequestDescriptor = $convert.base64Decode(
    'ChVBdXRob3JpemVNZWRpYVJlcXVlc3QSGwoJdmlld2VyX2lkGAEgASgDUgh2aWV3ZXJJZBIXCg'
    'dwb3N0X2lkGAIgASgJUgZwb3N0SWQSHwoLcmVzb3VyY2VfaWQYAyABKAlSCnJlc291cmNlSWQ=');

@$core.Deprecated('Use authorizeMediaResponseDescriptor instead')
const AuthorizeMediaResponse$json = {
  '1': 'AuthorizeMediaResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'allowed', '3': 2, '4': 1, '5': 8, '10': 'allowed'},
  ],
};

/// Descriptor for `AuthorizeMediaResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authorizeMediaResponseDescriptor =
    $convert.base64Decode(
        'ChZBdXRob3JpemVNZWRpYVJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi'
        '5TdGF0dXNSBnN0YXR1cxIYCgdhbGxvd2VkGAIgASgIUgdhbGxvd2Vk');

@$core.Deprecated('Use notificationHintDescriptor instead')
const NotificationHint$json = {
  '1': 'NotificationHint',
  '2': [
    {'1': 'notification_id', '3': 1, '4': 1, '5': 9, '10': 'notificationId'},
  ],
};

/// Descriptor for `NotificationHint`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List notificationHintDescriptor = $convert.base64Decode(
    'ChBOb3RpZmljYXRpb25IaW50EicKD25vdGlmaWNhdGlvbl9pZBgBIAEoCVIObm90aWZpY2F0aW'
    '9uSWQ=');

const $core.Map<$core.String, $core.dynamic> timelineServiceBase$json = {
  '1': 'timeline',
  '2': [
    {
      '1': 'GetSettings',
      '2': '.airim.timeline.SettingsRequest',
      '3': '.airim.timeline.SettingsResponse',
      '4': {}
    },
    {
      '1': 'SetSettings',
      '2': '.airim.timeline.SetSettingsRequest',
      '3': '.airim.timeline.SettingsResponse',
      '4': {}
    },
    {
      '1': 'GetPeerPermission',
      '2': '.airim.timeline.PeerPermissionRequest',
      '3': '.airim.timeline.PermissionResponse',
      '4': {}
    },
    {
      '1': 'SetPeerPermission',
      '2': '.airim.timeline.SetPeerPermissionRequest',
      '3': '.airim.timeline.PermissionResponse',
      '4': {}
    },
    {
      '1': 'PublishPost',
      '2': '.airim.timeline.PublishPostRequest',
      '3': '.airim.timeline.PostResponse',
      '4': {}
    },
    {
      '1': 'RevokePost',
      '2': '.airim.timeline.RevokePostRequest',
      '3': '.airim.timeline.PostResponse',
      '4': {}
    },
    {
      '1': 'GetPost',
      '2': '.airim.timeline.GetPostRequest',
      '3': '.airim.timeline.PostResponse',
      '4': {}
    },
    {
      '1': 'ListFeed',
      '2': '.airim.timeline.ListFeedRequest',
      '3': '.airim.timeline.FeedResponse',
      '4': {}
    },
    {
      '1': 'ListUserPosts',
      '2': '.airim.timeline.ListUserPostsRequest',
      '3': '.airim.timeline.FeedResponse',
      '4': {}
    },
    {
      '1': 'ListLikes',
      '2': '.airim.timeline.ListInteractionsRequest',
      '3': '.airim.timeline.InteractionsResponse',
      '4': {}
    },
    {
      '1': 'ListComments',
      '2': '.airim.timeline.ListInteractionsRequest',
      '3': '.airim.timeline.InteractionsResponse',
      '4': {}
    },
    {
      '1': 'SetLike',
      '2': '.airim.timeline.SetLikeRequest',
      '3': '.airim.timeline.InteractionResponse',
      '4': {}
    },
    {
      '1': 'AddComment',
      '2': '.airim.timeline.AddCommentRequest',
      '3': '.airim.timeline.InteractionResponse',
      '4': {}
    },
    {
      '1': 'ListNotifications',
      '2': '.airim.timeline.ListNotificationsRequest',
      '3': '.airim.timeline.NotificationsResponse',
      '4': {}
    },
    {
      '1': 'MarkNotificationsRead',
      '2': '.airim.timeline.MarkNotificationsReadRequest',
      '3': '.airim.timeline.NotificationsResponse',
      '4': {}
    },
    {
      '1': 'CheckVisibility',
      '2': '.airim.timeline.CheckVisibilityRequest',
      '3': '.airim.timeline.VisibilityResponse',
      '4': {}
    },
    {
      '1': 'AuthorizeMedia',
      '2': '.airim.timeline.AuthorizeMediaRequest',
      '3': '.airim.timeline.AuthorizeMediaResponse',
      '4': {}
    },
    {
      '1': 'HandleNotification',
      '2': '.airim.mq.DeliveryRequest',
      '3': '.airim.mq.DeliveryResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use timelineServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    timelineServiceBase$messageJson = {
  '.airim.timeline.SettingsRequest': SettingsRequest$json,
  '.airim.timeline.SettingsResponse': SettingsResponse$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.timeline.SetSettingsRequest': SetSettingsRequest$json,
  '.airim.timeline.PeerPermissionRequest': PeerPermissionRequest$json,
  '.airim.timeline.PermissionResponse': PermissionResponse$json,
  '.airim.timeline.SetPeerPermissionRequest': SetPeerPermissionRequest$json,
  '.airim.timeline.PublishPostRequest': PublishPostRequest$json,
  '.airim.timeline.PostContent': PostContent$json,
  '.airim.timeline.ImageText': ImageText$json,
  '.airim.timeline.Link': Link$json,
  '.airim.timeline.Video': Video$json,
  '.airim.timeline.PostResponse': PostResponse$json,
  '.airim.timeline.Post': Post$json,
  '.airim.timeline.RevokePostRequest': RevokePostRequest$json,
  '.airim.timeline.GetPostRequest': GetPostRequest$json,
  '.airim.timeline.ListFeedRequest': ListFeedRequest$json,
  '.airim.timeline.FeedResponse': FeedResponse$json,
  '.airim.timeline.ListUserPostsRequest': ListUserPostsRequest$json,
  '.airim.timeline.ListInteractionsRequest': ListInteractionsRequest$json,
  '.airim.timeline.InteractionsResponse': InteractionsResponse$json,
  '.airim.timeline.Interaction': Interaction$json,
  '.airim.timeline.SetLikeRequest': SetLikeRequest$json,
  '.airim.timeline.InteractionResponse': InteractionResponse$json,
  '.airim.timeline.AddCommentRequest': AddCommentRequest$json,
  '.airim.timeline.ListNotificationsRequest': ListNotificationsRequest$json,
  '.airim.timeline.NotificationsResponse': NotificationsResponse$json,
  '.airim.timeline.Notification': Notification$json,
  '.airim.timeline.MarkNotificationsReadRequest':
      MarkNotificationsReadRequest$json,
  '.airim.timeline.CheckVisibilityRequest': CheckVisibilityRequest$json,
  '.airim.timeline.VisibilityResponse': VisibilityResponse$json,
  '.airim.timeline.Visibility': Visibility$json,
  '.airim.timeline.AuthorizeMediaRequest': AuthorizeMediaRequest$json,
  '.airim.timeline.AuthorizeMediaResponse': AuthorizeMediaResponse$json,
  '.airim.mq.DeliveryRequest': $1.DeliveryRequest$json,
  '.airim.mq.Message': $1.Message$json,
  '.airim.mq.HeaderKeyValue': $1.HeaderKeyValue$json,
  '.airim.mq.DeliveryResponse': $1.DeliveryResponse$json,
};

/// Descriptor for `timeline`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List timelineServiceDescriptor = $convert.base64Decode(
    'Cgh0aW1lbGluZRJWCgtHZXRTZXR0aW5ncxIfLmFpcmltLnRpbWVsaW5lLlNldHRpbmdzUmVxdW'
    'VzdBogLmFpcmltLnRpbWVsaW5lLlNldHRpbmdzUmVzcG9uc2UiBNDzGAISWQoLU2V0U2V0dGlu'
    'Z3MSIi5haXJpbS50aW1lbGluZS5TZXRTZXR0aW5nc1JlcXVlc3QaIC5haXJpbS50aW1lbGluZS'
    '5TZXR0aW5nc1Jlc3BvbnNlIgTQ8xgCEmQKEUdldFBlZXJQZXJtaXNzaW9uEiUuYWlyaW0udGlt'
    'ZWxpbmUuUGVlclBlcm1pc3Npb25SZXF1ZXN0GiIuYWlyaW0udGltZWxpbmUuUGVybWlzc2lvbl'
    'Jlc3BvbnNlIgTQ8xgCEmcKEVNldFBlZXJQZXJtaXNzaW9uEiguYWlyaW0udGltZWxpbmUuU2V0'
    'UGVlclBlcm1pc3Npb25SZXF1ZXN0GiIuYWlyaW0udGltZWxpbmUuUGVybWlzc2lvblJlc3Bvbn'
    'NlIgTQ8xgCElUKC1B1Ymxpc2hQb3N0EiIuYWlyaW0udGltZWxpbmUuUHVibGlzaFBvc3RSZXF1'
    'ZXN0GhwuYWlyaW0udGltZWxpbmUuUG9zdFJlc3BvbnNlIgTQ8xgCElMKClJldm9rZVBvc3QSIS'
    '5haXJpbS50aW1lbGluZS5SZXZva2VQb3N0UmVxdWVzdBocLmFpcmltLnRpbWVsaW5lLlBvc3RS'
    'ZXNwb25zZSIE0PMYAhJNCgdHZXRQb3N0Eh4uYWlyaW0udGltZWxpbmUuR2V0UG9zdFJlcXVlc3'
    'QaHC5haXJpbS50aW1lbGluZS5Qb3N0UmVzcG9uc2UiBNDzGAISTwoITGlzdEZlZWQSHy5haXJp'
    'bS50aW1lbGluZS5MaXN0RmVlZFJlcXVlc3QaHC5haXJpbS50aW1lbGluZS5GZWVkUmVzcG9uc2'
    'UiBNDzGAISWQoNTGlzdFVzZXJQb3N0cxIkLmFpcmltLnRpbWVsaW5lLkxpc3RVc2VyUG9zdHNS'
    'ZXF1ZXN0GhwuYWlyaW0udGltZWxpbmUuRmVlZFJlc3BvbnNlIgTQ8xgCEmAKCUxpc3RMaWtlcx'
    'InLmFpcmltLnRpbWVsaW5lLkxpc3RJbnRlcmFjdGlvbnNSZXF1ZXN0GiQuYWlyaW0udGltZWxp'
    'bmUuSW50ZXJhY3Rpb25zUmVzcG9uc2UiBNDzGAISYwoMTGlzdENvbW1lbnRzEicuYWlyaW0udG'
    'ltZWxpbmUuTGlzdEludGVyYWN0aW9uc1JlcXVlc3QaJC5haXJpbS50aW1lbGluZS5JbnRlcmFj'
    'dGlvbnNSZXNwb25zZSIE0PMYAhJUCgdTZXRMaWtlEh4uYWlyaW0udGltZWxpbmUuU2V0TGlrZV'
    'JlcXVlc3QaIy5haXJpbS50aW1lbGluZS5JbnRlcmFjdGlvblJlc3BvbnNlIgTQ8xgCEloKCkFk'
    'ZENvbW1lbnQSIS5haXJpbS50aW1lbGluZS5BZGRDb21tZW50UmVxdWVzdBojLmFpcmltLnRpbW'
    'VsaW5lLkludGVyYWN0aW9uUmVzcG9uc2UiBNDzGAISagoRTGlzdE5vdGlmaWNhdGlvbnMSKC5h'
    'aXJpbS50aW1lbGluZS5MaXN0Tm90aWZpY2F0aW9uc1JlcXVlc3QaJS5haXJpbS50aW1lbGluZS'
    '5Ob3RpZmljYXRpb25zUmVzcG9uc2UiBNDzGAIScgoVTWFya05vdGlmaWNhdGlvbnNSZWFkEiwu'
    'YWlyaW0udGltZWxpbmUuTWFya05vdGlmaWNhdGlvbnNSZWFkUmVxdWVzdBolLmFpcmltLnRpbW'
    'VsaW5lLk5vdGlmaWNhdGlvbnNSZXNwb25zZSIE0PMYAhJjCg9DaGVja1Zpc2liaWxpdHkSJi5h'
    'aXJpbS50aW1lbGluZS5DaGVja1Zpc2liaWxpdHlSZXF1ZXN0GiIuYWlyaW0udGltZWxpbmUuVm'
    'lzaWJpbGl0eVJlc3BvbnNlIgTQ8xgCEmUKDkF1dGhvcml6ZU1lZGlhEiUuYWlyaW0udGltZWxp'
    'bmUuQXV0aG9yaXplTWVkaWFSZXF1ZXN0GiYuYWlyaW0udGltZWxpbmUuQXV0aG9yaXplTWVkaW'
    'FSZXNwb25zZSIE0PMYARJgChJIYW5kbGVOb3RpZmljYXRpb24SGS5haXJpbS5tcS5EZWxpdmVy'
    'eVJlcXVlc3QaGi5haXJpbS5tcS5EZWxpdmVyeVJlc3BvbnNlIhPK8xgLZGVsaXZlcnkuZ2/Q8x'
    'gBGgjg8xgB6PMYAg==');
