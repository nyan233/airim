// This is a generated file - do not edit.
//
// Generated from bot/api.proto.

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
import '../infra/mq/api.pbjson.dart' as $3;
import '../media/api.pbjson.dart' as $1;
import '../message/api.pbjson.dart' as $2;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'BOT_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'BOT_INVALID_ARGUMENT', '2': 10000},
    {'1': 'BOT_UNAUTHENTICATED', '2': 10001},
    {'1': 'BOT_FORBIDDEN', '2': 10002},
    {'1': 'BOT_NOT_FOUND', '2': 10003},
    {'1': 'BOT_CONFLICT', '2': 10004},
    {'1': 'BOT_INVITATION_UNAVAILABLE', '2': 10005},
    {'1': 'BOT_UNAVAILABLE', '2': 10006},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['BOT_SUCCESS', 'BOT_SYSTEM'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSHgoaQk9UX0VSUk9SX0NPREVfVU5TUEVDSUZJRUQQABIZChRCT1RfSU5WQU'
    'xJRF9BUkdVTUVOVBCQThIYChNCT1RfVU5BVVRIRU5USUNBVEVEEJFOEhIKDUJPVF9GT1JCSURE'
    'RU4Qkk4SEgoNQk9UX05PVF9GT1VORBCTThIRCgxCT1RfQ09ORkxJQ1QQlE4SHwoaQk9UX0lOVk'
    'lUQVRJT05fVU5BVkFJTEFCTEUQlU4SFAoPQk9UX1VOQVZBSUxBQkxFEJZOIhYI////////////'
    'ARD///////////8BKgtCT1RfU1VDQ0VTUyoKQk9UX1NZU1RFTQ==');

@$core.Deprecated('Use receiveModeDescriptor instead')
const ReceiveMode$json = {
  '1': 'ReceiveMode',
  '2': [
    {'1': 'DEFAULT', '2': 0},
    {'1': 'NONE', '2': 1},
    {'1': 'MENTION', '2': 2},
    {'1': 'ALL', '2': 3},
  ],
};

/// Descriptor for `ReceiveMode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List receiveModeDescriptor = $convert.base64Decode(
    'CgtSZWNlaXZlTW9kZRILCgdERUZBVUxUEAASCAoETk9ORRABEgsKB01FTlRJT04QAhIHCgNBTE'
    'wQAw==');

@$core.Deprecated('Use adminRequestDescriptor instead')
const AdminRequest$json = {
  '1': 'AdminRequest',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 9, '10': 'account'},
    {'1': 'password', '3': 2, '4': 1, '5': 9, '10': 'password'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'merchant_id', '3': 4, '4': 1, '5': 3, '10': 'merchantId'},
    {'1': 'bot_id', '3': 5, '4': 1, '5': 9, '10': 'botId'},
    {'1': 'disabled', '3': 6, '4': 1, '5': 8, '10': 'disabled'},
    {'1': 'event_id', '3': 7, '4': 1, '5': 9, '10': 'eventId'},
  ],
};

/// Descriptor for `AdminRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminRequestDescriptor = $convert.base64Decode(
    'CgxBZG1pblJlcXVlc3QSGAoHYWNjb3VudBgBIAEoCVIHYWNjb3VudBIaCghwYXNzd29yZBgCIA'
    'EoCVIIcGFzc3dvcmQSEgoEbmFtZRgDIAEoCVIEbmFtZRIfCgttZXJjaGFudF9pZBgEIAEoA1IK'
    'bWVyY2hhbnRJZBIVCgZib3RfaWQYBSABKAlSBWJvdElkEhoKCGRpc2FibGVkGAYgASgIUghkaX'
    'NhYmxlZBIZCghldmVudF9pZBgHIAEoCVIHZXZlbnRJZA==');

@$core.Deprecated('Use adminResponseDescriptor instead')
const AdminResponse$json = {
  '1': 'AdminResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'merchant_id', '3': 2, '4': 1, '5': 3, '10': 'merchantId'},
  ],
};

/// Descriptor for `AdminResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminResponseDescriptor = $convert.base64Decode(
    'Cg1BZG1pblJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dXNSBn'
    'N0YXR1cxIfCgttZXJjaGFudF9pZBgCIAEoA1IKbWVyY2hhbnRJZA==');

@$core.Deprecated('Use sessionRequestDescriptor instead')
const SessionRequest$json = {
  '1': 'SessionRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
  ],
};

/// Descriptor for `SessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sessionRequestDescriptor = $convert.base64Decode(
    'Cg5TZXNzaW9uUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4=');

@$core.Deprecated('Use merchantLoginRequestDescriptor instead')
const MerchantLoginRequest$json = {
  '1': 'MerchantLoginRequest',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 9, '10': 'account'},
    {'1': 'password', '3': 2, '4': 1, '5': 9, '10': 'password'},
  ],
};

/// Descriptor for `MerchantLoginRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List merchantLoginRequestDescriptor = $convert.base64Decode(
    'ChRNZXJjaGFudExvZ2luUmVxdWVzdBIYCgdhY2NvdW50GAEgASgJUgdhY2NvdW50EhoKCHBhc3'
    'N3b3JkGAIgASgJUghwYXNzd29yZA==');

@$core.Deprecated('Use credentialResponseDescriptor instead')
const CredentialResponse$json = {
  '1': 'CredentialResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'session_token', '3': 2, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'id', '3': 3, '4': 1, '5': 3, '10': 'id'},
  ],
};

/// Descriptor for `CredentialResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List credentialResponseDescriptor = $convert.base64Decode(
    'ChJDcmVkZW50aWFsUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEiMKDXNlc3Npb25fdG9rZW4YAiABKAlSDHNlc3Npb25Ub2tlbhIOCgJpZBgD'
    'IAEoA1ICaWQ=');

@$core.Deprecated('Use botDescriptor instead')
const Bot$json = {
  '1': 'Bot',
  '2': [
    {'1': 'bot_id', '3': 1, '4': 1, '5': 9, '10': 'botId'},
    {'1': 'username', '3': 2, '4': 1, '5': 9, '10': 'username'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 4, '4': 1, '5': 9, '10': 'description'},
    {'1': 'merchant', '3': 5, '4': 1, '5': 9, '10': 'merchant'},
    {'1': 'avatar_url', '3': 6, '4': 1, '5': 9, '10': 'avatarUrl'},
    {'1': 'listed', '3': 7, '4': 1, '5': 8, '10': 'listed'},
    {'1': 'disabled', '3': 8, '4': 1, '5': 8, '10': 'disabled'},
    {'1': 'can_read_all', '3': 9, '4': 1, '5': 8, '10': 'canReadAll'},
    {'1': 'can_send_message', '3': 10, '4': 1, '5': 8, '10': 'canSendMessage'},
    {'1': 'category', '3': 11, '4': 1, '5': 9, '10': 'category'},
  ],
};

/// Descriptor for `Bot`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List botDescriptor = $convert.base64Decode(
    'CgNCb3QSFQoGYm90X2lkGAEgASgJUgVib3RJZBIaCgh1c2VybmFtZRgCIAEoCVIIdXNlcm5hbW'
    'USEgoEbmFtZRgDIAEoCVIEbmFtZRIgCgtkZXNjcmlwdGlvbhgEIAEoCVILZGVzY3JpcHRpb24S'
    'GgoIbWVyY2hhbnQYBSABKAlSCG1lcmNoYW50Eh0KCmF2YXRhcl91cmwYBiABKAlSCWF2YXRhcl'
    'VybBIWCgZsaXN0ZWQYByABKAhSBmxpc3RlZBIaCghkaXNhYmxlZBgIIAEoCFIIZGlzYWJsZWQS'
    'IAoMY2FuX3JlYWRfYWxsGAkgASgIUgpjYW5SZWFkQWxsEigKEGNhbl9zZW5kX21lc3NhZ2UYCi'
    'ABKAhSDmNhblNlbmRNZXNzYWdlEhoKCGNhdGVnb3J5GAsgASgJUghjYXRlZ29yeQ==');

@$core.Deprecated('Use createBotRequestDescriptor instead')
const CreateBotRequest$json = {
  '1': 'CreateBotRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'username', '3': 2, '4': 1, '5': 9, '10': 'username'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 4, '4': 1, '5': 9, '10': 'description'},
    {'1': 'avatar_url', '3': 5, '4': 1, '5': 9, '10': 'avatarUrl'},
    {'1': 'webhook_url', '3': 6, '4': 1, '5': 9, '10': 'webhookUrl'},
    {'1': 'can_read_all', '3': 7, '4': 1, '5': 8, '10': 'canReadAll'},
    {'1': 'can_send_message', '3': 8, '4': 1, '5': 8, '10': 'canSendMessage'},
    {'1': 'category', '3': 9, '4': 1, '5': 9, '10': 'category'},
  ],
};

/// Descriptor for `CreateBotRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createBotRequestDescriptor = $convert.base64Decode(
    'ChBDcmVhdGVCb3RSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbh'
    'IaCgh1c2VybmFtZRgCIAEoCVIIdXNlcm5hbWUSEgoEbmFtZRgDIAEoCVIEbmFtZRIgCgtkZXNj'
    'cmlwdGlvbhgEIAEoCVILZGVzY3JpcHRpb24SHQoKYXZhdGFyX3VybBgFIAEoCVIJYXZhdGFyVX'
    'JsEh8KC3dlYmhvb2tfdXJsGAYgASgJUgp3ZWJob29rVXJsEiAKDGNhbl9yZWFkX2FsbBgHIAEo'
    'CFIKY2FuUmVhZEFsbBIoChBjYW5fc2VuZF9tZXNzYWdlGAggASgIUg5jYW5TZW5kTWVzc2FnZR'
    'IaCghjYXRlZ29yeRgJIAEoCVIIY2F0ZWdvcnk=');

@$core.Deprecated('Use updateBotRequestDescriptor instead')
const UpdateBotRequest$json = {
  '1': 'UpdateBotRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '10': 'botId'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 4, '4': 1, '5': 9, '10': 'description'},
    {'1': 'avatar_url', '3': 5, '4': 1, '5': 9, '10': 'avatarUrl'},
    {'1': 'category', '3': 6, '4': 1, '5': 9, '10': 'category'},
  ],
};

/// Descriptor for `UpdateBotRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateBotRequestDescriptor = $convert.base64Decode(
    'ChBVcGRhdGVCb3RSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbh'
    'IVCgZib3RfaWQYAiABKAlSBWJvdElkEhIKBG5hbWUYAyABKAlSBG5hbWUSIAoLZGVzY3JpcHRp'
    'b24YBCABKAlSC2Rlc2NyaXB0aW9uEh0KCmF2YXRhcl91cmwYBSABKAlSCWF2YXRhclVybBIaCg'
    'hjYXRlZ29yeRgGIAEoCVIIY2F0ZWdvcnk=');

@$core.Deprecated('Use manageRequestDescriptor instead')
const ManageRequest$json = {
  '1': 'ManageRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '10': 'botId'},
  ],
};

/// Descriptor for `ManageRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List manageRequestDescriptor = $convert.base64Decode(
    'Cg1NYW5hZ2VSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIVCg'
    'Zib3RfaWQYAiABKAlSBWJvdElk');

@$core.Deprecated('Use listingRequestDescriptor instead')
const ListingRequest$json = {
  '1': 'ListingRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '10': 'botId'},
    {'1': 'listed', '3': 3, '4': 1, '5': 8, '10': 'listed'},
    {'1': 'disabled', '3': 4, '4': 1, '5': 8, '10': 'disabled'},
    {
      '1': 'webhook_url',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'webhookUrl',
      '17': true
    },
  ],
  '8': [
    {'1': '_webhook_url'},
  ],
};

/// Descriptor for `ListingRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listingRequestDescriptor = $convert.base64Decode(
    'Cg5MaXN0aW5nUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFQ'
    'oGYm90X2lkGAIgASgJUgVib3RJZBIWCgZsaXN0ZWQYAyABKAhSBmxpc3RlZBIaCghkaXNhYmxl'
    'ZBgEIAEoCFIIZGlzYWJsZWQSJAoLd2ViaG9va191cmwYBSABKAlIAFIKd2ViaG9va1VybIgBAU'
    'IOCgxfd2ViaG9va191cmw=');

@$core.Deprecated('Use marketRequestDescriptor instead')
const MarketRequest$json = {
  '1': 'MarketRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'query', '3': 2, '4': 1, '5': 9, '10': 'query'},
    {'1': 'category', '3': 3, '4': 1, '5': 9, '10': 'category'},
  ],
};

/// Descriptor for `MarketRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List marketRequestDescriptor = $convert.base64Decode(
    'Cg1NYXJrZXRSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIUCg'
    'VxdWVyeRgCIAEoCVIFcXVlcnkSGgoIY2F0ZWdvcnkYAyABKAlSCGNhdGVnb3J5');

@$core.Deprecated('Use botResponseDescriptor instead')
const BotResponse$json = {
  '1': 'BotResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'bot', '3': 2, '4': 1, '5': 11, '6': '.airim.bot.Bot', '10': 'bot'},
    {'1': 'token', '3': 3, '4': 1, '5': 9, '10': 'token'},
    {'1': 'webhook_secret', '3': 4, '4': 1, '5': 9, '10': 'webhookSecret'},
  ],
};

/// Descriptor for `BotResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List botResponseDescriptor = $convert.base64Decode(
    'CgtCb3RSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUgZzdG'
    'F0dXMSIAoDYm90GAIgASgLMg4uYWlyaW0uYm90LkJvdFIDYm90EhQKBXRva2VuGAMgASgJUgV0'
    'b2tlbhIlCg53ZWJob29rX3NlY3JldBgEIAEoCVINd2ViaG9va1NlY3JldA==');

@$core.Deprecated('Use botsResponseDescriptor instead')
const BotsResponse$json = {
  '1': 'BotsResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'bots', '3': 2, '4': 3, '5': 11, '6': '.airim.bot.Bot', '10': 'bots'},
  ],
};

/// Descriptor for `BotsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List botsResponseDescriptor = $convert.base64Decode(
    'CgxCb3RzUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEiIKBGJvdHMYAiADKAsyDi5haXJpbS5ib3QuQm90UgRib3Rz');

@$core.Deprecated('Use inviteRequestDescriptor instead')
const InviteRequest$json = {
  '1': 'InviteRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '10': 'botId'},
    {'1': 'invitation_code', '3': 3, '4': 1, '5': 9, '10': 'invitationCode'},
    {'1': 'max_uses', '3': 4, '4': 1, '5': 3, '10': 'maxUses'},
    {'1': 'expires_at_ms', '3': 5, '4': 1, '5': 3, '10': 'expiresAtMs'},
    {'1': 'scope', '3': 6, '4': 1, '5': 9, '10': 'scope'},
  ],
};

/// Descriptor for `InviteRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List inviteRequestDescriptor = $convert.base64Decode(
    'Cg1JbnZpdGVSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIVCg'
    'Zib3RfaWQYAiABKAlSBWJvdElkEicKD2ludml0YXRpb25fY29kZRgDIAEoCVIOaW52aXRhdGlv'
    'bkNvZGUSGQoIbWF4X3VzZXMYBCABKANSB21heFVzZXMSIgoNZXhwaXJlc19hdF9tcxgFIAEoA1'
    'ILZXhwaXJlc0F0TXMSFAoFc2NvcGUYBiABKAlSBXNjb3Bl');

@$core.Deprecated('Use invitationResponseDescriptor instead')
const InvitationResponse$json = {
  '1': 'InvitationResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'invitation_code', '3': 2, '4': 1, '5': 9, '10': 'invitationCode'},
  ],
};

/// Descriptor for `InvitationResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invitationResponseDescriptor = $convert.base64Decode(
    'ChJJbnZpdGF0aW9uUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEicKD2ludml0YXRpb25fY29kZRgCIAEoCVIOaW52aXRhdGlvbkNvZGU=');

@$core.Deprecated('Use installRequestDescriptor instead')
const InstallRequest$json = {
  '1': 'InstallRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'bot_id', '3': 2, '4': 1, '5': 9, '10': 'botId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'invitation_code', '3': 4, '4': 1, '5': 9, '10': 'invitationCode'},
    {
      '1': 'receive_mode',
      '3': 5,
      '4': 1,
      '5': 14,
      '6': '.airim.bot.ReceiveMode',
      '10': 'receiveMode'
    },
    {'1': 'can_send_message', '3': 6, '4': 1, '5': 8, '10': 'canSendMessage'},
    {'1': 'request_id', '3': 7, '4': 1, '5': 9, '10': 'requestId'},
    {'1': 'installation_id', '3': 8, '4': 1, '5': 9, '10': 'installationId'},
  ],
};

/// Descriptor for `InstallRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List installRequestDescriptor = $convert.base64Decode(
    'Cg5JbnN0YWxsUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFQ'
    'oGYm90X2lkGAIgASgJUgVib3RJZBIZCghncm91cF9pZBgDIAEoCVIHZ3JvdXBJZBInCg9pbnZp'
    'dGF0aW9uX2NvZGUYBCABKAlSDmludml0YXRpb25Db2RlEjkKDHJlY2VpdmVfbW9kZRgFIAEoDj'
    'IWLmFpcmltLmJvdC5SZWNlaXZlTW9kZVILcmVjZWl2ZU1vZGUSKAoQY2FuX3NlbmRfbWVzc2Fn'
    'ZRgGIAEoCFIOY2FuU2VuZE1lc3NhZ2USHQoKcmVxdWVzdF9pZBgHIAEoCVIJcmVxdWVzdElkEi'
    'cKD2luc3RhbGxhdGlvbl9pZBgIIAEoCVIOaW5zdGFsbGF0aW9uSWQ=');

@$core.Deprecated('Use installationDescriptor instead')
const Installation$json = {
  '1': 'Installation',
  '2': [
    {'1': 'installation_id', '3': 1, '4': 1, '5': 9, '10': 'installationId'},
    {'1': 'bot', '3': 2, '4': 1, '5': 11, '6': '.airim.bot.Bot', '10': 'bot'},
    {'1': 'peer_id', '3': 3, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 4, '4': 1, '5': 9, '10': 'groupId'},
    {
      '1': 'receive_mode',
      '3': 5,
      '4': 1,
      '5': 14,
      '6': '.airim.bot.ReceiveMode',
      '10': 'receiveMode'
    },
    {'1': 'can_send_message', '3': 6, '4': 1, '5': 8, '10': 'canSendMessage'},
    {'1': 'conversation_id', '3': 7, '4': 1, '5': 9, '10': 'conversationId'},
    {
      '1': 'conversation_type',
      '3': 8,
      '4': 1,
      '5': 9,
      '10': 'conversationType'
    },
  ],
};

/// Descriptor for `Installation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List installationDescriptor = $convert.base64Decode(
    'CgxJbnN0YWxsYXRpb24SJwoPaW5zdGFsbGF0aW9uX2lkGAEgASgJUg5pbnN0YWxsYXRpb25JZB'
    'IgCgNib3QYAiABKAsyDi5haXJpbS5ib3QuQm90UgNib3QSFwoHcGVlcl9pZBgDIAEoA1IGcGVl'
    'cklkEhkKCGdyb3VwX2lkGAQgASgJUgdncm91cElkEjkKDHJlY2VpdmVfbW9kZRgFIAEoDjIWLm'
    'FpcmltLmJvdC5SZWNlaXZlTW9kZVILcmVjZWl2ZU1vZGUSKAoQY2FuX3NlbmRfbWVzc2FnZRgG'
    'IAEoCFIOY2FuU2VuZE1lc3NhZ2USJwoPY29udmVyc2F0aW9uX2lkGAcgASgJUg5jb252ZXJzYX'
    'Rpb25JZBIrChFjb252ZXJzYXRpb25fdHlwZRgIIAEoCVIQY29udmVyc2F0aW9uVHlwZQ==');

@$core.Deprecated('Use installationResponseDescriptor instead')
const InstallationResponse$json = {
  '1': 'InstallationResponse',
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
      '1': 'installation',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.bot.Installation',
      '10': 'installation'
    },
  ],
};

/// Descriptor for `InstallationResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List installationResponseDescriptor = $convert.base64Decode(
    'ChRJbnN0YWxsYXRpb25SZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3'
    'RhdHVzUgZzdGF0dXMSOwoMaW5zdGFsbGF0aW9uGAIgASgLMhcuYWlyaW0uYm90Lkluc3RhbGxh'
    'dGlvblIMaW5zdGFsbGF0aW9u');

@$core.Deprecated('Use installationsResponseDescriptor instead')
const InstallationsResponse$json = {
  '1': 'InstallationsResponse',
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
      '1': 'installations',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.bot.Installation',
      '10': 'installations'
    },
  ],
};

/// Descriptor for `InstallationsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List installationsResponseDescriptor = $convert.base64Decode(
    'ChVJbnN0YWxsYXRpb25zUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLl'
    'N0YXR1c1IGc3RhdHVzEj0KDWluc3RhbGxhdGlvbnMYAiADKAsyFy5haXJpbS5ib3QuSW5zdGFs'
    'bGF0aW9uUg1pbnN0YWxsYXRpb25z');

@$core.Deprecated('Use uploadResponseDescriptor instead')
const UploadResponse$json = {
  '1': 'UploadResponse',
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
      '1': 'asset',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Asset',
      '10': 'asset'
    },
    {'1': 'next_chunk', '3': 3, '4': 1, '5': 3, '10': 'nextChunk'},
    {'1': 'upload_id', '3': 4, '4': 1, '5': 9, '10': 'uploadId'},
    {'1': 'upload_deadline', '3': 5, '4': 1, '5': 3, '10': 'uploadDeadline'},
    {'1': 'expires_at', '3': 6, '4': 1, '5': 3, '10': 'expiresAt'},
    {'1': 'aes_key', '3': 7, '4': 1, '5': 12, '10': 'aesKey'},
    {
      '1': 'encryption',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.airim.media.Encryption',
      '10': 'encryption'
    },
    {
      '1': 'parts',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.airim.media.UploadPart',
      '10': 'parts'
    },
  ],
};

/// Descriptor for `UploadResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadResponseDescriptor = $convert.base64Decode(
    'Cg5VcGxvYWRSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXMSKAoFYXNzZXQYAiABKAsyEi5haXJpbS5tZWRpYS5Bc3NldFIFYXNzZXQSHQoKbmV4'
    'dF9jaHVuaxgDIAEoA1IJbmV4dENodW5rEhsKCXVwbG9hZF9pZBgEIAEoCVIIdXBsb2FkSWQSJw'
    'oPdXBsb2FkX2RlYWRsaW5lGAUgASgDUg51cGxvYWREZWFkbGluZRIdCgpleHBpcmVzX2F0GAYg'
    'ASgDUglleHBpcmVzQXQSFwoHYWVzX2tleRgHIAEoDFIGYWVzS2V5EjcKCmVuY3J5cHRpb24YCC'
    'ABKAsyFy5haXJpbS5tZWRpYS5FbmNyeXB0aW9uUgplbmNyeXB0aW9uEi0KBXBhcnRzGAkgAygL'
    'MhcuYWlyaW0ubWVkaWEuVXBsb2FkUGFydFIFcGFydHM=');

@$core.Deprecated('Use sendRequestDescriptor instead')
const SendRequest$json = {
  '1': 'SendRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'conversation_id', '3': 2, '4': 1, '5': 9, '10': 'conversationId'},
    {'1': 'client_msg_id', '3': 3, '4': 1, '5': 9, '10': 'clientMsgId'},
    {
      '1': 'kind',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.airim.message.Kind',
      '10': 'kind'
    },
    {
      '1': 'content',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.airim.message.MessageContent',
      '10': 'content'
    },
    {'1': 'reply_token', '3': 6, '4': 1, '5': 9, '10': 'replyToken'},
  ],
};

/// Descriptor for `SendRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sendRequestDescriptor = $convert.base64Decode(
    'CgtTZW5kUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SJwoPY2'
    '9udmVyc2F0aW9uX2lkGAIgASgJUg5jb252ZXJzYXRpb25JZBIiCg1jbGllbnRfbXNnX2lkGAMg'
    'ASgJUgtjbGllbnRNc2dJZBInCgRraW5kGAQgASgOMhMuYWlyaW0ubWVzc2FnZS5LaW5kUgRraW'
    '5kEjcKB2NvbnRlbnQYBSABKAsyHS5haXJpbS5tZXNzYWdlLk1lc3NhZ2VDb250ZW50Ugdjb250'
    'ZW50Eh8KC3JlcGx5X3Rva2VuGAYgASgJUgpyZXBseVRva2Vu');

@$core.Deprecated('Use appendRequestDescriptor instead')
const AppendRequest$json = {
  '1': 'AppendRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'stream_id', '3': 2, '4': 1, '5': 9, '10': 'streamId'},
    {'1': 'client_block_id', '3': 3, '4': 1, '5': 9, '10': 'clientBlockId'},
    {
      '1': 'kind',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.airim.message.Kind',
      '10': 'kind'
    },
    {
      '1': 'content',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.airim.message.MessageContent',
      '10': 'content'
    },
    {'1': 'reply_token', '3': 6, '4': 1, '5': 9, '10': 'replyToken'},
  ],
};

/// Descriptor for `AppendRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List appendRequestDescriptor = $convert.base64Decode(
    'Cg1BcHBlbmRSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIbCg'
    'lzdHJlYW1faWQYAiABKAlSCHN0cmVhbUlkEiYKD2NsaWVudF9ibG9ja19pZBgDIAEoCVINY2xp'
    'ZW50QmxvY2tJZBInCgRraW5kGAQgASgOMhMuYWlyaW0ubWVzc2FnZS5LaW5kUgRraW5kEjcKB2'
    'NvbnRlbnQYBSABKAsyHS5haXJpbS5tZXNzYWdlLk1lc3NhZ2VDb250ZW50Ugdjb250ZW50Eh8K'
    'C3JlcGx5X3Rva2VuGAYgASgJUgpyZXBseVRva2Vu');

@$core.Deprecated('Use finishRequestDescriptor instead')
const FinishRequest$json = {
  '1': 'FinishRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'stream_id', '3': 2, '4': 1, '5': 9, '10': 'streamId'},
    {'1': 'reply_token', '3': 3, '4': 1, '5': 9, '10': 'replyToken'},
  ],
};

/// Descriptor for `FinishRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List finishRequestDescriptor = $convert.base64Decode(
    'Cg1GaW5pc2hSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIbCg'
    'lzdHJlYW1faWQYAiABKAlSCHN0cmVhbUlkEh8KC3JlcGx5X3Rva2VuGAMgASgJUgpyZXBseVRv'
    'a2Vu');

@$core.Deprecated('Use sentResponseDescriptor instead')
const SentResponse$json = {
  '1': 'SentResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'message_id', '3': 2, '4': 1, '5': 9, '10': 'messageId'},
    {'1': 'stream_id', '3': 3, '4': 1, '5': 9, '10': 'streamId'},
  ],
};

/// Descriptor for `SentResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sentResponseDescriptor = $convert.base64Decode(
    'CgxTZW50UmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEh0KCm1lc3NhZ2VfaWQYAiABKAlSCW1lc3NhZ2VJZBIbCglzdHJlYW1faWQYAyABKAlS'
    'CHN0cmVhbUlk');

@$core.Deprecated('Use commandDescriptor instead')
const Command$json = {
  '1': 'Command',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 2, '4': 1, '5': 9, '10': 'description'},
  ],
};

/// Descriptor for `Command`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List commandDescriptor = $convert.base64Decode(
    'CgdDb21tYW5kEhIKBG5hbWUYASABKAlSBG5hbWUSIAoLZGVzY3JpcHRpb24YAiABKAlSC2Rlc2'
    'NyaXB0aW9u');

@$core.Deprecated('Use buttonDescriptor instead')
const Button$json = {
  '1': 'Button',
  '2': [
    {'1': 'title', '3': 1, '4': 1, '5': 9, '10': 'title'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
};

/// Descriptor for `Button`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List buttonDescriptor = $convert.base64Decode(
    'CgZCdXR0b24SFAoFdGl0bGUYASABKAlSBXRpdGxlEhQKBXZhbHVlGAIgASgJUgV2YWx1ZQ==');

@$core.Deprecated('Use menuRequestDescriptor instead')
const MenuRequest$json = {
  '1': 'MenuRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {
      '1': 'commands',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.bot.Command',
      '10': 'commands'
    },
    {
      '1': 'menu',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.bot.Button',
      '10': 'menu'
    },
  ],
};

/// Descriptor for `MenuRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List menuRequestDescriptor = $convert.base64Decode(
    'CgtNZW51UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SLgoIY2'
    '9tbWFuZHMYAiADKAsyEi5haXJpbS5ib3QuQ29tbWFuZFIIY29tbWFuZHMSJQoEbWVudRgDIAMo'
    'CzIRLmFpcmltLmJvdC5CdXR0b25SBG1lbnU=');

@$core.Deprecated('Use interactionRequestDescriptor instead')
const InteractionRequest$json = {
  '1': 'InteractionRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'installation_id', '3': 2, '4': 1, '5': 9, '10': 'installationId'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'arguments', '3': 4, '4': 1, '5': 9, '10': 'arguments'},
    {'1': 'request_id', '3': 5, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `InteractionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List interactionRequestDescriptor = $convert.base64Decode(
    'ChJJbnRlcmFjdGlvblJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEicKD2luc3RhbGxhdGlvbl9pZBgCIAEoCVIOaW5zdGFsbGF0aW9uSWQSEgoEbmFtZRgDIAEo'
    'CVIEbmFtZRIcCglhcmd1bWVudHMYBCABKAlSCWFyZ3VtZW50cxIdCgpyZXF1ZXN0X2lkGAUgAS'
    'gJUglyZXF1ZXN0SWQ=');

@$core.Deprecated('Use menuResponseDescriptor instead')
const MenuResponse$json = {
  '1': 'MenuResponse',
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
      '1': 'commands',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.bot.Command',
      '10': 'commands'
    },
    {
      '1': 'menu',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.bot.Button',
      '10': 'menu'
    },
  ],
};

/// Descriptor for `MenuResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List menuResponseDescriptor = $convert.base64Decode(
    'CgxNZW51UmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEi4KCGNvbW1hbmRzGAIgAygLMhIuYWlyaW0uYm90LkNvbW1hbmRSCGNvbW1hbmRzEiUK'
    'BG1lbnUYAyADKAsyES5haXJpbS5ib3QuQnV0dG9uUgRtZW51');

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
    {'1': 'event_id', '3': 2, '4': 1, '5': 9, '10': 'eventId'},
  ],
};

/// Descriptor for `InteractionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List interactionResponseDescriptor = $convert.base64Decode(
    'ChNJbnRlcmFjdGlvblJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdG'
    'F0dXNSBnN0YXR1cxIZCghldmVudF9pZBgCIAEoCVIHZXZlbnRJZA==');

@$core.Deprecated('Use deliveryDescriptor instead')
const Delivery$json = {
  '1': 'Delivery',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '10': 'eventId'},
    {'1': 'event_type', '3': 2, '4': 1, '5': 9, '10': 'eventType'},
    {'1': 'state', '3': 3, '4': 1, '5': 9, '10': 'state'},
    {'1': 'attempts', '3': 4, '4': 1, '5': 3, '10': 'attempts'},
    {'1': 'event_time_ms', '3': 5, '4': 1, '5': 3, '10': 'eventTimeMs'},
  ],
};

/// Descriptor for `Delivery`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryDescriptor = $convert.base64Decode(
    'CghEZWxpdmVyeRIZCghldmVudF9pZBgBIAEoCVIHZXZlbnRJZBIdCgpldmVudF90eXBlGAIgAS'
    'gJUglldmVudFR5cGUSFAoFc3RhdGUYAyABKAlSBXN0YXRlEhoKCGF0dGVtcHRzGAQgASgDUghh'
    'dHRlbXB0cxIiCg1ldmVudF90aW1lX21zGAUgASgDUgtldmVudFRpbWVNcw==');

@$core.Deprecated('Use deliveriesResponseDescriptor instead')
const DeliveriesResponse$json = {
  '1': 'DeliveriesResponse',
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
      '1': 'deliveries',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.bot.Delivery',
      '10': 'deliveries'
    },
  ],
};

/// Descriptor for `DeliveriesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveriesResponseDescriptor = $convert.base64Decode(
    'ChJEZWxpdmVyaWVzUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEjMKCmRlbGl2ZXJpZXMYAiADKAsyEy5haXJpbS5ib3QuRGVsaXZlcnlSCmRl'
    'bGl2ZXJpZXM=');

@$core.Deprecated('Use publishMessageRequestDescriptor instead')
const PublishMessageRequest$json = {
  '1': 'PublishMessageRequest',
  '2': [
    {
      '1': 'kind',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.airim.bot.PublishMessageRequest.Kind',
      '10': 'kind'
    },
    {
      '1': 'event',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.message.BotEvent',
      '10': 'event'
    },
    {
      '1': 'mentioned_user_ids',
      '3': 3,
      '4': 3,
      '5': 3,
      '10': 'mentionedUserIds'
    },
  ],
  '4': [PublishMessageRequest_Kind$json],
};

@$core.Deprecated('Use publishMessageRequestDescriptor instead')
const PublishMessageRequest_Kind$json = {
  '1': 'Kind',
  '2': [
    {'1': 'UNSPECIFIED', '2': 0},
    {'1': 'NEW', '2': 1},
    {'1': 'REVOKED', '2': 2},
    {'1': 'STREAM_CANCELLED', '2': 3},
  ],
};

/// Descriptor for `PublishMessageRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishMessageRequestDescriptor = $convert.base64Decode(
    'ChVQdWJsaXNoTWVzc2FnZVJlcXVlc3QSOQoEa2luZBgBIAEoDjIlLmFpcmltLmJvdC5QdWJsaX'
    'NoTWVzc2FnZVJlcXVlc3QuS2luZFIEa2luZBItCgVldmVudBgCIAEoCzIXLmFpcmltLm1lc3Nh'
    'Z2UuQm90RXZlbnRSBWV2ZW50EiwKEm1lbnRpb25lZF91c2VyX2lkcxgDIAMoA1IQbWVudGlvbm'
    'VkVXNlcklkcyJDCgRLaW5kEg8KC1VOU1BFQ0lGSUVEEAASBwoDTkVXEAESCwoHUkVWT0tFRBAC'
    'EhQKEFNUUkVBTV9DQU5DRUxMRUQQAw==');

@$core.Deprecated('Use publishMessageResponseDescriptor instead')
const PublishMessageResponse$json = {
  '1': 'PublishMessageResponse',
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

/// Descriptor for `PublishMessageResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishMessageResponseDescriptor =
    $convert.base64Decode(
        'ChZQdWJsaXNoTWVzc2FnZVJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi'
        '5TdGF0dXNSBnN0YXR1cw==');

const $core.Map<$core.String, $core.dynamic> botServiceBase$json = {
  '1': 'bot',
  '2': [
    {
      '1': 'AdminCreateMerchant',
      '2': '.airim.bot.AdminRequest',
      '3': '.airim.bot.AdminResponse',
      '4': {}
    },
    {
      '1': 'AdminSetMerchantStatus',
      '2': '.airim.bot.AdminRequest',
      '3': '.airim.bot.AdminResponse',
      '4': {}
    },
    {
      '1': 'AdminBanBot',
      '2': '.airim.bot.AdminRequest',
      '3': '.airim.bot.AdminResponse',
      '4': {}
    },
    {
      '1': 'AdminListDeliveries',
      '2': '.airim.bot.AdminRequest',
      '3': '.airim.bot.DeliveriesResponse',
      '4': {}
    },
    {
      '1': 'AdminRetryDelivery',
      '2': '.airim.bot.AdminRequest',
      '3': '.airim.bot.DeliveriesResponse',
      '4': {}
    },
    {
      '1': 'MerchantLogin',
      '2': '.airim.bot.MerchantLoginRequest',
      '3': '.airim.bot.CredentialResponse',
      '4': {}
    },
    {
      '1': 'MerchantLogout',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.CredentialResponse',
      '4': {}
    },
    {
      '1': 'InspectCredential',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.CredentialResponse',
      '4': {}
    },
    {
      '1': 'CreateBot',
      '2': '.airim.bot.CreateBotRequest',
      '3': '.airim.bot.BotResponse',
      '4': {}
    },
    {
      '1': 'UpdateBot',
      '2': '.airim.bot.UpdateBotRequest',
      '3': '.airim.bot.BotResponse',
      '4': {}
    },
    {
      '1': 'SetListing',
      '2': '.airim.bot.ListingRequest',
      '3': '.airim.bot.BotResponse',
      '4': {}
    },
    {
      '1': 'RotateToken',
      '2': '.airim.bot.ManageRequest',
      '3': '.airim.bot.BotResponse',
      '4': {}
    },
    {
      '1': 'CreateInvitation',
      '2': '.airim.bot.InviteRequest',
      '3': '.airim.bot.InvitationResponse',
      '4': {}
    },
    {
      '1': 'DisableInvitation',
      '2': '.airim.bot.InviteRequest',
      '3': '.airim.bot.InvitationResponse',
      '4': {}
    },
    {
      '1': 'ListOwnedBots',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.BotsResponse',
      '4': {}
    },
    {
      '1': 'ListMarket',
      '2': '.airim.bot.MarketRequest',
      '3': '.airim.bot.BotsResponse',
      '4': {}
    },
    {
      '1': 'GetBot',
      '2': '.airim.bot.ManageRequest',
      '3': '.airim.bot.BotResponse',
      '4': {}
    },
    {
      '1': 'PreviewInvitation',
      '2': '.airim.bot.InstallRequest',
      '3': '.airim.bot.BotResponse',
      '4': {}
    },
    {
      '1': 'InstallBot',
      '2': '.airim.bot.InstallRequest',
      '3': '.airim.bot.InstallationResponse',
      '4': {}
    },
    {
      '1': 'UpdatePermissions',
      '2': '.airim.bot.InstallRequest',
      '3': '.airim.bot.InstallationResponse',
      '4': {}
    },
    {
      '1': 'RemoveBot',
      '2': '.airim.bot.InstallRequest',
      '3': '.airim.bot.InstallationResponse',
      '4': {}
    },
    {
      '1': 'ListInstallations',
      '2': '.airim.bot.InstallRequest',
      '3': '.airim.bot.InstallationsResponse',
      '4': {}
    },
    {
      '1': 'ListMyInstallations',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.InstallationsResponse',
      '4': {}
    },
    {
      '1': 'BeginUpload',
      '2': '.airim.media.BeginUploadRequest',
      '3': '.airim.bot.UploadResponse',
      '4': {}
    },
    {
      '1': 'CompleteUpload',
      '2': '.airim.media.CompleteUploadRequest',
      '3': '.airim.bot.UploadResponse',
      '4': {}
    },
    {
      '1': 'SendMessage',
      '2': '.airim.bot.SendRequest',
      '3': '.airim.bot.SentResponse',
      '4': {}
    },
    {
      '1': 'StartStream',
      '2': '.airim.bot.SendRequest',
      '3': '.airim.bot.SentResponse',
      '4': {}
    },
    {
      '1': 'AppendStream',
      '2': '.airim.bot.AppendRequest',
      '3': '.airim.bot.SentResponse',
      '4': {}
    },
    {
      '1': 'FinishStream',
      '2': '.airim.bot.FinishRequest',
      '3': '.airim.bot.SentResponse',
      '4': {}
    },
    {
      '1': 'SetCommands',
      '2': '.airim.bot.MenuRequest',
      '3': '.airim.bot.MenuResponse',
      '4': {}
    },
    {
      '1': 'SetMenu',
      '2': '.airim.bot.MenuRequest',
      '3': '.airim.bot.MenuResponse',
      '4': {}
    },
    {
      '1': 'GetCommands',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.MenuResponse',
      '4': {}
    },
    {
      '1': 'GetMenu',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.MenuResponse',
      '4': {}
    },
    {
      '1': 'DeleteCommands',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.MenuResponse',
      '4': {}
    },
    {
      '1': 'DeleteMenu',
      '2': '.airim.bot.SessionRequest',
      '3': '.airim.bot.MenuResponse',
      '4': {}
    },
    {
      '1': 'GetInteractions',
      '2': '.airim.bot.InteractionRequest',
      '3': '.airim.bot.MenuResponse',
      '4': {}
    },
    {
      '1': 'InvokeCommand',
      '2': '.airim.bot.InteractionRequest',
      '3': '.airim.bot.InteractionResponse',
      '4': {}
    },
    {
      '1': 'InvokeCallback',
      '2': '.airim.bot.InteractionRequest',
      '3': '.airim.bot.InteractionResponse',
      '4': {}
    },
    {
      '1': 'ListDeliveries',
      '2': '.airim.bot.ManageRequest',
      '3': '.airim.bot.DeliveriesResponse',
      '4': {}
    },
    {
      '1': 'PublishMessage',
      '2': '.airim.bot.PublishMessageRequest',
      '3': '.airim.bot.PublishMessageResponse',
      '4': {}
    },
    {
      '1': 'HandleWebhook',
      '2': '.airim.mq.DeliveryRequest',
      '3': '.airim.mq.DeliveryResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use botServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    botServiceBase$messageJson = {
  '.airim.bot.AdminRequest': AdminRequest$json,
  '.airim.bot.AdminResponse': AdminResponse$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.bot.DeliveriesResponse': DeliveriesResponse$json,
  '.airim.bot.Delivery': Delivery$json,
  '.airim.bot.MerchantLoginRequest': MerchantLoginRequest$json,
  '.airim.bot.CredentialResponse': CredentialResponse$json,
  '.airim.bot.SessionRequest': SessionRequest$json,
  '.airim.bot.CreateBotRequest': CreateBotRequest$json,
  '.airim.bot.BotResponse': BotResponse$json,
  '.airim.bot.Bot': Bot$json,
  '.airim.bot.UpdateBotRequest': UpdateBotRequest$json,
  '.airim.bot.ListingRequest': ListingRequest$json,
  '.airim.bot.ManageRequest': ManageRequest$json,
  '.airim.bot.InviteRequest': InviteRequest$json,
  '.airim.bot.InvitationResponse': InvitationResponse$json,
  '.airim.bot.BotsResponse': BotsResponse$json,
  '.airim.bot.MarketRequest': MarketRequest$json,
  '.airim.bot.InstallRequest': InstallRequest$json,
  '.airim.bot.InstallationResponse': InstallationResponse$json,
  '.airim.bot.Installation': Installation$json,
  '.airim.bot.InstallationsResponse': InstallationsResponse$json,
  '.airim.media.BeginUploadRequest': $1.BeginUploadRequest$json,
  '.airim.bot.UploadResponse': UploadResponse$json,
  '.airim.media.Asset': $1.Asset$json,
  '.airim.media.Encryption': $1.Encryption$json,
  '.airim.media.UploadPart': $1.UploadPart$json,
  '.airim.media.CompleteUploadRequest': $1.CompleteUploadRequest$json,
  '.airim.bot.SendRequest': SendRequest$json,
  '.airim.message.MessageContent': $2.MessageContent$json,
  '.airim.message.TextContent': $2.TextContent$json,
  '.airim.message.RichTextContent': $2.RichTextContent$json,
  '.airim.message.RichTextNode': $2.RichTextNode$json,
  '.airim.message.MediaContent': $2.MediaContent$json,
  '.airim.message.LinkContent': $2.LinkContent$json,
  '.airim.message.EncryptedContent': $2.EncryptedContent$json,
  '.airim.message.DeviceEnvelope': $2.DeviceEnvelope$json,
  '.airim.message.ContactCardContent': $2.ContactCardContent$json,
  '.airim.message.CallContent': $2.CallContent$json,
  '.airim.bot.SentResponse': SentResponse$json,
  '.airim.bot.AppendRequest': AppendRequest$json,
  '.airim.bot.FinishRequest': FinishRequest$json,
  '.airim.bot.MenuRequest': MenuRequest$json,
  '.airim.bot.Command': Command$json,
  '.airim.bot.Button': Button$json,
  '.airim.bot.MenuResponse': MenuResponse$json,
  '.airim.bot.InteractionRequest': InteractionRequest$json,
  '.airim.bot.InteractionResponse': InteractionResponse$json,
  '.airim.bot.PublishMessageRequest': PublishMessageRequest$json,
  '.airim.message.BotEvent': $2.BotEvent$json,
  '.airim.bot.PublishMessageResponse': PublishMessageResponse$json,
  '.airim.mq.DeliveryRequest': $3.DeliveryRequest$json,
  '.airim.mq.Message': $3.Message$json,
  '.airim.mq.HeaderKeyValue': $3.HeaderKeyValue$json,
  '.airim.mq.DeliveryResponse': $3.DeliveryResponse$json,
};

/// Descriptor for `bot`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List botServiceDescriptor = $convert.base64Decode(
    'CgNib3QSXQoTQWRtaW5DcmVhdGVNZXJjaGFudBIXLmFpcmltLmJvdC5BZG1pblJlcXVlc3QaGC'
    '5haXJpbS5ib3QuQWRtaW5SZXNwb25zZSITyvMYC21lcmNoYW50Lmdv0PMYARJgChZBZG1pblNl'
    'dE1lcmNoYW50U3RhdHVzEhcuYWlyaW0uYm90LkFkbWluUmVxdWVzdBoYLmFpcmltLmJvdC5BZG'
    '1pblJlc3BvbnNlIhPK8xgLbWVyY2hhbnQuZ2/Q8xgBElUKC0FkbWluQmFuQm90EhcuYWlyaW0u'
    'Ym90LkFkbWluUmVxdWVzdBoYLmFpcmltLmJvdC5BZG1pblJlc3BvbnNlIhPK8xgLbWVyY2hhbn'
    'QuZ2/Q8xgBEmIKE0FkbWluTGlzdERlbGl2ZXJpZXMSFy5haXJpbS5ib3QuQWRtaW5SZXF1ZXN0'
    'Gh0uYWlyaW0uYm90LkRlbGl2ZXJpZXNSZXNwb25zZSITyvMYC2RlbGl2ZXJ5Lmdv0PMYARJhCh'
    'JBZG1pblJldHJ5RGVsaXZlcnkSFy5haXJpbS5ib3QuQWRtaW5SZXF1ZXN0Gh0uYWlyaW0uYm90'
    'LkRlbGl2ZXJpZXNSZXNwb25zZSITyvMYC2RlbGl2ZXJ5Lmdv0PMYARJ1Cg1NZXJjaGFudExvZ2'
    'luEh8uYWlyaW0uYm90Lk1lcmNoYW50TG9naW5SZXF1ZXN0Gh0uYWlyaW0uYm90LkNyZWRlbnRp'
    'YWxSZXNwb25zZSIkyvMYC21lcmNoYW50Lmdv0PMYAoL0GAlhbm9ueW1vdXOI9BgBEmsKDk1lcm'
    'NoYW50TG9nb3V0EhkuYWlyaW0uYm90LlNlc3Npb25SZXF1ZXN0Gh0uYWlyaW0uYm90LkNyZWRl'
    'bnRpYWxSZXNwb25zZSIfyvMYC21lcmNoYW50Lmdv0PMYAoL0GAhtZXJjaGFudBJiChFJbnNwZW'
    'N0Q3JlZGVudGlhbBIZLmFpcmltLmJvdC5TZXNzaW9uUmVxdWVzdBodLmFpcmltLmJvdC5DcmVk'
    'ZW50aWFsUmVzcG9uc2UiE8rzGAttZXJjaGFudC5nb9DzGAESYQoJQ3JlYXRlQm90EhsuYWlyaW'
    '0uYm90LkNyZWF0ZUJvdFJlcXVlc3QaFi5haXJpbS5ib3QuQm90UmVzcG9uc2UiH8rzGAttZXJj'
    'aGFudC5nb9DzGAKC9BgIbWVyY2hhbnQSYQoJVXBkYXRlQm90EhsuYWlyaW0uYm90LlVwZGF0ZU'
    'JvdFJlcXVlc3QaFi5haXJpbS5ib3QuQm90UmVzcG9uc2UiH8rzGAttZXJjaGFudC5nb9DzGAKC'
    '9BgIbWVyY2hhbnQSYAoKU2V0TGlzdGluZxIZLmFpcmltLmJvdC5MaXN0aW5nUmVxdWVzdBoWLm'
    'FpcmltLmJvdC5Cb3RSZXNwb25zZSIfyvMYC21lcmNoYW50Lmdv0PMYAoL0GAhtZXJjaGFudBJg'
    'CgtSb3RhdGVUb2tlbhIYLmFpcmltLmJvdC5NYW5hZ2VSZXF1ZXN0GhYuYWlyaW0uYm90LkJvdF'
    'Jlc3BvbnNlIh/K8xgLbWVyY2hhbnQuZ2/Q8xgCgvQYCG1lcmNoYW50EmwKEENyZWF0ZUludml0'
    'YXRpb24SGC5haXJpbS5ib3QuSW52aXRlUmVxdWVzdBodLmFpcmltLmJvdC5JbnZpdGF0aW9uUm'
    'VzcG9uc2UiH8rzGAttZXJjaGFudC5nb9DzGAKC9BgIbWVyY2hhbnQSbQoRRGlzYWJsZUludml0'
    'YXRpb24SGC5haXJpbS5ib3QuSW52aXRlUmVxdWVzdBodLmFpcmltLmJvdC5JbnZpdGF0aW9uUm'
    'VzcG9uc2UiH8rzGAttZXJjaGFudC5nb9DzGAKC9BgIbWVyY2hhbnQSZAoNTGlzdE93bmVkQm90'
    'cxIZLmFpcmltLmJvdC5TZXNzaW9uUmVxdWVzdBoXLmFpcmltLmJvdC5Cb3RzUmVzcG9uc2UiH8'
    'rzGAttZXJjaGFudC5nb9DzGAKC9BgIbWVyY2hhbnQSWQoKTGlzdE1hcmtldBIYLmFpcmltLmJv'
    'dC5NYXJrZXRSZXF1ZXN0GhcuYWlyaW0uYm90LkJvdHNSZXNwb25zZSIYyvMYCmluc3RhbGwuZ2'
    '/Q8xgCgvQYAmltElQKBkdldEJvdBIYLmFpcmltLmJvdC5NYW5hZ2VSZXF1ZXN0GhYuYWlyaW0u'
    'Ym90LkJvdFJlc3BvbnNlIhjK8xgKaW5zdGFsbC5nb9DzGAKC9BgCaW0SYAoRUHJldmlld0ludm'
    'l0YXRpb24SGS5haXJpbS5ib3QuSW5zdGFsbFJlcXVlc3QaFi5haXJpbS5ib3QuQm90UmVzcG9u'
    'c2UiGMrzGAppbnN0YWxsLmdv0PMYAoL0GAJpbRJiCgpJbnN0YWxsQm90EhkuYWlyaW0uYm90Lk'
    'luc3RhbGxSZXF1ZXN0Gh8uYWlyaW0uYm90Lkluc3RhbGxhdGlvblJlc3BvbnNlIhjK8xgKaW5z'
    'dGFsbC5nb9DzGAKC9BgCaW0SaQoRVXBkYXRlUGVybWlzc2lvbnMSGS5haXJpbS5ib3QuSW5zdG'
    'FsbFJlcXVlc3QaHy5haXJpbS5ib3QuSW5zdGFsbGF0aW9uUmVzcG9uc2UiGMrzGAppbnN0YWxs'
    'Lmdv0PMYAoL0GAJpbRJhCglSZW1vdmVCb3QSGS5haXJpbS5ib3QuSW5zdGFsbFJlcXVlc3QaHy'
    '5haXJpbS5ib3QuSW5zdGFsbGF0aW9uUmVzcG9uc2UiGMrzGAppbnN0YWxsLmdv0PMYAoL0GAJp'
    'bRJqChFMaXN0SW5zdGFsbGF0aW9ucxIZLmFpcmltLmJvdC5JbnN0YWxsUmVxdWVzdBogLmFpcm'
    'ltLmJvdC5JbnN0YWxsYXRpb25zUmVzcG9uc2UiGMrzGAppbnN0YWxsLmdv0PMYAoL0GAJpbRJt'
    'ChNMaXN0TXlJbnN0YWxsYXRpb25zEhkuYWlyaW0uYm90LlNlc3Npb25SZXF1ZXN0GiAuYWlyaW'
    '0uYm90Lkluc3RhbGxhdGlvbnNSZXNwb25zZSIZyvMYCmluc3RhbGwuZ2/Q8xgCgvQYA2JvdBJi'
    'CgtCZWdpblVwbG9hZBIfLmFpcmltLm1lZGlhLkJlZ2luVXBsb2FkUmVxdWVzdBoZLmFpcmltLm'
    'JvdC5VcGxvYWRSZXNwb25zZSIXyvMYCG1lZGlhLmdv0PMYAoL0GANib3QSaAoOQ29tcGxldGVV'
    'cGxvYWQSIi5haXJpbS5tZWRpYS5Db21wbGV0ZVVwbG9hZFJlcXVlc3QaGS5haXJpbS5ib3QuVX'
    'Bsb2FkUmVzcG9uc2UiF8rzGAhtZWRpYS5nb9DzGAKC9BgDYm90ElYKC1NlbmRNZXNzYWdlEhYu'
    'YWlyaW0uYm90LlNlbmRSZXF1ZXN0GhcuYWlyaW0uYm90LlNlbnRSZXNwb25zZSIWyvMYB3Nlbm'
    'QuZ2/Q8xgCgvQYA2JvdBJWCgtTdGFydFN0cmVhbRIWLmFpcmltLmJvdC5TZW5kUmVxdWVzdBoX'
    'LmFpcmltLmJvdC5TZW50UmVzcG9uc2UiFsrzGAdzZW5kLmdv0PMYAoL0GANib3QSWQoMQXBwZW'
    '5kU3RyZWFtEhguYWlyaW0uYm90LkFwcGVuZFJlcXVlc3QaFy5haXJpbS5ib3QuU2VudFJlc3Bv'
    'bnNlIhbK8xgHc2VuZC5nb9DzGAKC9BgDYm90ElkKDEZpbmlzaFN0cmVhbRIYLmFpcmltLmJvdC'
    '5GaW5pc2hSZXF1ZXN0GhcuYWlyaW0uYm90LlNlbnRSZXNwb25zZSIWyvMYB3NlbmQuZ2/Q8xgC'
    'gvQYA2JvdBJdCgtTZXRDb21tYW5kcxIWLmFpcmltLmJvdC5NZW51UmVxdWVzdBoXLmFpcmltLm'
    'JvdC5NZW51UmVzcG9uc2UiHcrzGA5pbnRlcmFjdGlvbi5nb9DzGAKC9BgDYm90ElkKB1NldE1l'
    'bnUSFi5haXJpbS5ib3QuTWVudVJlcXVlc3QaFy5haXJpbS5ib3QuTWVudVJlc3BvbnNlIh3K8x'
    'gOaW50ZXJhY3Rpb24uZ2/Q8xgCgvQYA2JvdBJgCgtHZXRDb21tYW5kcxIZLmFpcmltLmJvdC5T'
    'ZXNzaW9uUmVxdWVzdBoXLmFpcmltLmJvdC5NZW51UmVzcG9uc2UiHcrzGA5pbnRlcmFjdGlvbi'
    '5nb9DzGAKC9BgDYm90ElwKB0dldE1lbnUSGS5haXJpbS5ib3QuU2Vzc2lvblJlcXVlc3QaFy5h'
    'aXJpbS5ib3QuTWVudVJlc3BvbnNlIh3K8xgOaW50ZXJhY3Rpb24uZ2/Q8xgCgvQYA2JvdBJjCg'
    '5EZWxldGVDb21tYW5kcxIZLmFpcmltLmJvdC5TZXNzaW9uUmVxdWVzdBoXLmFpcmltLmJvdC5N'
    'ZW51UmVzcG9uc2UiHcrzGA5pbnRlcmFjdGlvbi5nb9DzGAKC9BgDYm90El8KCkRlbGV0ZU1lbn'
    'USGS5haXJpbS5ib3QuU2Vzc2lvblJlcXVlc3QaFy5haXJpbS5ib3QuTWVudVJlc3BvbnNlIh3K'
    '8xgOaW50ZXJhY3Rpb24uZ2/Q8xgCgvQYA2JvdBJnCg9HZXRJbnRlcmFjdGlvbnMSHS5haXJpbS'
    '5ib3QuSW50ZXJhY3Rpb25SZXF1ZXN0GhcuYWlyaW0uYm90Lk1lbnVSZXNwb25zZSIcyvMYDmlu'
    'dGVyYWN0aW9uLmdv0PMYAoL0GAJpbRJsCg1JbnZva2VDb21tYW5kEh0uYWlyaW0uYm90LkludG'
    'VyYWN0aW9uUmVxdWVzdBoeLmFpcmltLmJvdC5JbnRlcmFjdGlvblJlc3BvbnNlIhzK8xgOaW50'
    'ZXJhY3Rpb24uZ2/Q8xgCgvQYAmltEm0KDkludm9rZUNhbGxiYWNrEh0uYWlyaW0uYm90LkludG'
    'VyYWN0aW9uUmVxdWVzdBoeLmFpcmltLmJvdC5JbnRlcmFjdGlvblJlc3BvbnNlIhzK8xgOaW50'
    'ZXJhY3Rpb24uZ2/Q8xgCgvQYAmltEmoKDkxpc3REZWxpdmVyaWVzEhguYWlyaW0uYm90Lk1hbm'
    'FnZVJlcXVlc3QaHS5haXJpbS5ib3QuRGVsaXZlcmllc1Jlc3BvbnNlIh/K8xgLZGVsaXZlcnku'
    'Z2/Q8xgCgvQYCG1lcmNoYW50EmoKDlB1Ymxpc2hNZXNzYWdlEiAuYWlyaW0uYm90LlB1Ymxpc2'
    'hNZXNzYWdlUmVxdWVzdBohLmFpcmltLmJvdC5QdWJsaXNoTWVzc2FnZVJlc3BvbnNlIhPK8xgL'
    'ZGVsaXZlcnkuZ2/Q8xgBEmAKDUhhbmRsZVdlYmhvb2sSGS5haXJpbS5tcS5EZWxpdmVyeVJlcX'
    'Vlc3QaGi5haXJpbS5tcS5EZWxpdmVyeVJlc3BvbnNlIhjK8xgQd2ViaG9va19xdWV1ZS5nb9Dz'
    'GAEaCODzGAHo8xgC');
