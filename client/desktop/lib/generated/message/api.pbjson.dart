// This is a generated file - do not edit.
//
// Generated from message/api.proto.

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
import '../infra/cronjob/api.pbjson.dart' as $2;
import '../infra/mq/api.pbjson.dart' as $1;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'MESSAGE_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'MESSAGE_INVALID_ARGUMENT', '2': 10000},
    {'1': 'MESSAGE_NOT_FOUND', '2': 10001},
    {'1': 'MESSAGE_FORBIDDEN', '2': 10002},
    {'1': 'MESSAGE_IDEMPOTENCY_CONFLICT', '2': 10003},
    {'1': 'MESSAGE_REVOKE_EXPIRED', '2': 10004},
    {'1': 'MESSAGE_DEVICE_REQUIRED', '2': 10005},
    {'1': 'MESSAGE_STREAM_CLOSED', '2': 10006},
    {'1': 'MESSAGE_BLOCK_CONFLICT', '2': 10007},
    {'1': 'MESSAGE_PUSH_RETRY', '2': 10008},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['MESSAGE_SUCCESS', 'MESSAGE_SYSTEM'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSIgoeTUVTU0FHRV9FUlJPUl9DT0RFX1VOU1BFQ0lGSUVEEAASHQoYTUVTU0'
    'FHRV9JTlZBTElEX0FSR1VNRU5UEJBOEhYKEU1FU1NBR0VfTk9UX0ZPVU5EEJFOEhYKEU1FU1NB'
    'R0VfRk9SQklEREVOEJJOEiEKHE1FU1NBR0VfSURFTVBPVEVOQ1lfQ09ORkxJQ1QQk04SGwoWTU'
    'VTU0FHRV9SRVZPS0VfRVhQSVJFRBCUThIcChdNRVNTQUdFX0RFVklDRV9SRVFVSVJFRBCVThIa'
    'ChVNRVNTQUdFX1NUUkVBTV9DTE9TRUQQlk4SGwoWTUVTU0FHRV9CTE9DS19DT05GTElDVBCXTh'
    'IXChJNRVNTQUdFX1BVU0hfUkVUUlkQmE4iFgj///////////8BEP///////////wEqD01FU1NB'
    'R0VfU1VDQ0VTUyoOTUVTU0FHRV9TWVNURU0=');

@$core.Deprecated('Use kindDescriptor instead')
const Kind$json = {
  '1': 'Kind',
  '2': [
    {'1': 'KIND_UNSPECIFIED', '2': 0},
    {'1': 'KIND_TEXT', '2': 1},
    {'1': 'KIND_RICH_TEXT', '2': 2},
    {'1': 'KIND_IMAGE', '2': 3},
    {'1': 'KIND_AUDIO', '2': 4},
    {'1': 'KIND_VIDEO', '2': 5},
    {'1': 'KIND_FILE', '2': 6},
    {'1': 'KIND_LINK', '2': 7},
    {'1': 'KIND_ENCRYPTED', '2': 8},
    {'1': 'KIND_CONTACT_CARD', '2': 9},
    {'1': 'KIND_MULTI_BLOCK', '2': 10},
    {'1': 'KIND_CALL', '2': 11},
  ],
};

/// Descriptor for `Kind`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List kindDescriptor = $convert.base64Decode(
    'CgRLaW5kEhQKEEtJTkRfVU5TUEVDSUZJRUQQABINCglLSU5EX1RFWFQQARISCg5LSU5EX1JJQ0'
    'hfVEVYVBACEg4KCktJTkRfSU1BR0UQAxIOCgpLSU5EX0FVRElPEAQSDgoKS0lORF9WSURFTxAF'
    'Eg0KCUtJTkRfRklMRRAGEg0KCUtJTkRfTElOSxAHEhIKDktJTkRfRU5DUllQVEVEEAgSFQoRS0'
    'lORF9DT05UQUNUX0NBUkQQCRIUChBLSU5EX01VTFRJX0JMT0NLEAoSDQoJS0lORF9DQUxMEAs=');

@$core.Deprecated('Use textContentDescriptor instead')
const TextContent$json = {
  '1': 'TextContent',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
  ],
};

/// Descriptor for `TextContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List textContentDescriptor =
    $convert.base64Decode('CgtUZXh0Q29udGVudBISCgR0ZXh0GAEgASgJUgR0ZXh0');

@$core.Deprecated('Use richTextNodeDescriptor instead')
const RichTextNode$json = {
  '1': 'RichTextNode',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
    {'1': 'mention_user_id', '3': 2, '4': 1, '5': 3, '10': 'mentionUserId'},
  ],
};

/// Descriptor for `RichTextNode`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List richTextNodeDescriptor = $convert.base64Decode(
    'CgxSaWNoVGV4dE5vZGUSEgoEdGV4dBgBIAEoCVIEdGV4dBImCg9tZW50aW9uX3VzZXJfaWQYAi'
    'ABKANSDW1lbnRpb25Vc2VySWQ=');

@$core.Deprecated('Use richTextContentDescriptor instead')
const RichTextContent$json = {
  '1': 'RichTextContent',
  '2': [
    {
      '1': 'nodes',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.message.RichTextNode',
      '10': 'nodes'
    },
  ],
};

/// Descriptor for `RichTextContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List richTextContentDescriptor = $convert.base64Decode(
    'Cg9SaWNoVGV4dENvbnRlbnQSMQoFbm9kZXMYASADKAsyGy5haXJpbS5tZXNzYWdlLlJpY2hUZX'
    'h0Tm9kZVIFbm9kZXM=');

@$core.Deprecated('Use mediaContentDescriptor instead')
const MediaContent$json = {
  '1': 'MediaContent',
  '2': [
    {'1': 'resource_id', '3': 1, '4': 1, '5': 9, '10': 'resourceId'},
    {'1': 'caption', '3': 2, '4': 1, '5': 9, '10': 'caption'},
  ],
};

/// Descriptor for `MediaContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mediaContentDescriptor = $convert.base64Decode(
    'CgxNZWRpYUNvbnRlbnQSHwoLcmVzb3VyY2VfaWQYASABKAlSCnJlc291cmNlSWQSGAoHY2FwdG'
    'lvbhgCIAEoCVIHY2FwdGlvbg==');

@$core.Deprecated('Use linkContentDescriptor instead')
const LinkContent$json = {
  '1': 'LinkContent',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'logo_png', '3': 4, '4': 1, '5': 12, '10': 'logoPng'},
  ],
};

/// Descriptor for `LinkContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List linkContentDescriptor = $convert.base64Decode(
    'CgtMaW5rQ29udGVudBIQCgN1cmwYASABKAlSA3VybBIUCgV0aXRsZRgCIAEoCVIFdGl0bGUSIA'
    'oLZGVzY3JpcHRpb24YAyABKAlSC2Rlc2NyaXB0aW9uEhkKCGxvZ29fcG5nGAQgASgMUgdsb2dv'
    'UG5n');

@$core.Deprecated('Use encryptedContentDescriptor instead')
const EncryptedContent$json = {
  '1': 'EncryptedContent',
  '2': [
    {'1': 'protocol', '3': 1, '4': 1, '5': 9, '10': 'protocol'},
    {
      '1': 'envelopes',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.DeviceEnvelope',
      '10': 'envelopes'
    },
    {'1': 'resource_ids', '3': 3, '4': 3, '5': 9, '10': 'resourceIds'},
  ],
};

/// Descriptor for `EncryptedContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List encryptedContentDescriptor = $convert.base64Decode(
    'ChBFbmNyeXB0ZWRDb250ZW50EhoKCHByb3RvY29sGAEgASgJUghwcm90b2NvbBI7CgllbnZlbG'
    '9wZXMYAiADKAsyHS5haXJpbS5tZXNzYWdlLkRldmljZUVudmVsb3BlUgllbnZlbG9wZXMSIQoM'
    'cmVzb3VyY2VfaWRzGAMgAygJUgtyZXNvdXJjZUlkcw==');

@$core.Deprecated('Use deviceEnvelopeDescriptor instead')
const DeviceEnvelope$json = {
  '1': 'DeviceEnvelope',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'ciphertext', '3': 2, '4': 1, '5': 12, '10': 'ciphertext'},
    {'1': 'bundle_version', '3': 3, '4': 1, '5': 3, '10': 'bundleVersion'},
  ],
};

/// Descriptor for `DeviceEnvelope`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceEnvelopeDescriptor = $convert.base64Decode(
    'Cg5EZXZpY2VFbnZlbG9wZRIbCglkZXZpY2VfaWQYASABKAlSCGRldmljZUlkEh4KCmNpcGhlcn'
    'RleHQYAiABKAxSCmNpcGhlcnRleHQSJQoOYnVuZGxlX3ZlcnNpb24YAyABKANSDWJ1bmRsZVZl'
    'cnNpb24=');

@$core.Deprecated('Use contactCardContentDescriptor instead')
const ContactCardContent$json = {
  '1': 'ContactCardContent',
  '2': [
    {'1': 'contact_id', '3': 1, '4': 1, '5': 3, '10': 'contactId'},
    {'1': 'user_avatar', '3': 2, '4': 1, '5': 9, '10': 'userAvatar'},
    {'1': 'user_name', '3': 3, '4': 1, '5': 9, '10': 'userName'},
    {'1': 'user_sign', '3': 4, '4': 1, '5': 9, '10': 'userSign'},
  ],
};

/// Descriptor for `ContactCardContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List contactCardContentDescriptor = $convert.base64Decode(
    'ChJDb250YWN0Q2FyZENvbnRlbnQSHQoKY29udGFjdF9pZBgBIAEoA1IJY29udGFjdElkEh8KC3'
    'VzZXJfYXZhdGFyGAIgASgJUgp1c2VyQXZhdGFyEhsKCXVzZXJfbmFtZRgDIAEoCVIIdXNlck5h'
    'bWUSGwoJdXNlcl9zaWduGAQgASgJUgh1c2VyU2lnbg==');

@$core.Deprecated('Use callContentDescriptor instead')
const CallContent$json = {
  '1': 'CallContent',
  '2': [
    {'1': 'call_id', '3': 1, '4': 1, '5': 9, '10': 'callId'},
    {'1': 'video', '3': 2, '4': 1, '5': 8, '10': 'video'},
    {'1': 'result', '3': 3, '4': 1, '5': 9, '10': 'result'},
    {'1': 'duration_ms', '3': 4, '4': 1, '5': 3, '10': 'durationMs'},
  ],
};

/// Descriptor for `CallContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List callContentDescriptor = $convert.base64Decode(
    'CgtDYWxsQ29udGVudBIXCgdjYWxsX2lkGAEgASgJUgZjYWxsSWQSFAoFdmlkZW8YAiABKAhSBX'
    'ZpZGVvEhYKBnJlc3VsdBgDIAEoCVIGcmVzdWx0Eh8KC2R1cmF0aW9uX21zGAQgASgDUgpkdXJh'
    'dGlvbk1z');

@$core.Deprecated('Use recordCallRequestDescriptor instead')
const RecordCallRequest$json = {
  '1': 'RecordCallRequest',
  '2': [
    {'1': 'caller_id', '3': 1, '4': 1, '5': 3, '10': 'callerId'},
    {'1': 'callee_id', '3': 2, '4': 1, '5': 3, '10': 'calleeId'},
    {
      '1': 'call',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.message.CallContent',
      '10': 'call'
    },
  ],
};

/// Descriptor for `RecordCallRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List recordCallRequestDescriptor = $convert.base64Decode(
    'ChFSZWNvcmRDYWxsUmVxdWVzdBIbCgljYWxsZXJfaWQYASABKANSCGNhbGxlcklkEhsKCWNhbG'
    'xlZV9pZBgCIAEoA1IIY2FsbGVlSWQSLgoEY2FsbBgDIAEoCzIaLmFpcmltLm1lc3NhZ2UuQ2Fs'
    'bENvbnRlbnRSBGNhbGw=');

@$core.Deprecated('Use messageContentDescriptor instead')
const MessageContent$json = {
  '1': 'MessageContent',
  '2': [
    {
      '1': 'text',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.message.TextContent',
      '9': 0,
      '10': 'text'
    },
    {
      '1': 'rich_text',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.message.RichTextContent',
      '9': 0,
      '10': 'richText'
    },
    {
      '1': 'media',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.message.MediaContent',
      '9': 0,
      '10': 'media'
    },
    {
      '1': 'link',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.airim.message.LinkContent',
      '9': 0,
      '10': 'link'
    },
    {
      '1': 'encrypted',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.airim.message.EncryptedContent',
      '9': 0,
      '10': 'encrypted'
    },
    {
      '1': 'contact_card',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.airim.message.ContactCardContent',
      '9': 0,
      '10': 'contactCard'
    },
    {
      '1': 'call',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.airim.message.CallContent',
      '9': 0,
      '10': 'call'
    },
  ],
  '8': [
    {'1': 'body'},
  ],
};

/// Descriptor for `MessageContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageContentDescriptor = $convert.base64Decode(
    'Cg5NZXNzYWdlQ29udGVudBIwCgR0ZXh0GAEgASgLMhouYWlyaW0ubWVzc2FnZS5UZXh0Q29udG'
    'VudEgAUgR0ZXh0Ej0KCXJpY2hfdGV4dBgCIAEoCzIeLmFpcmltLm1lc3NhZ2UuUmljaFRleHRD'
    'b250ZW50SABSCHJpY2hUZXh0EjMKBW1lZGlhGAMgASgLMhsuYWlyaW0ubWVzc2FnZS5NZWRpYU'
    'NvbnRlbnRIAFIFbWVkaWESMAoEbGluaxgEIAEoCzIaLmFpcmltLm1lc3NhZ2UuTGlua0NvbnRl'
    'bnRIAFIEbGluaxI/CgllbmNyeXB0ZWQYBSABKAsyHy5haXJpbS5tZXNzYWdlLkVuY3J5cHRlZE'
    'NvbnRlbnRIAFIJZW5jcnlwdGVkEkYKDGNvbnRhY3RfY2FyZBgGIAEoCzIhLmFpcmltLm1lc3Nh'
    'Z2UuQ29udGFjdENhcmRDb250ZW50SABSC2NvbnRhY3RDYXJkEjAKBGNhbGwYByABKAsyGi5haX'
    'JpbS5tZXNzYWdlLkNhbGxDb250ZW50SABSBGNhbGxCBgoEYm9keQ==');

@$core.Deprecated('Use entryDescriptor instead')
const Entry$json = {
  '1': 'Entry',
  '2': [
    {'1': 'msg_id', '3': 1, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'sender_id', '3': 2, '4': 1, '5': 3, '10': 'senderId'},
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
    {'1': 'sent_at_ms', '3': 6, '4': 1, '5': 3, '10': 'sentAtMs'},
    {'1': 'revoked_at_ms', '3': 7, '4': 1, '5': 3, '10': 'revokedAtMs'},
    {'1': 'last_block_id', '3': 8, '4': 1, '5': 3, '10': 'lastBlockId'},
  ],
};

/// Descriptor for `Entry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List entryDescriptor = $convert.base64Decode(
    'CgVFbnRyeRIVCgZtc2dfaWQYASABKANSBW1zZ0lkEhsKCXNlbmRlcl9pZBgCIAEoA1IIc2VuZG'
    'VySWQSIgoNY2xpZW50X21zZ19pZBgDIAEoCVILY2xpZW50TXNnSWQSJwoEa2luZBgEIAEoDjIT'
    'LmFpcmltLm1lc3NhZ2UuS2luZFIEa2luZBI3Cgdjb250ZW50GAUgASgLMh0uYWlyaW0ubWVzc2'
    'FnZS5NZXNzYWdlQ29udGVudFIHY29udGVudBIcCgpzZW50X2F0X21zGAYgASgDUghzZW50QXRN'
    'cxIiCg1yZXZva2VkX2F0X21zGAcgASgDUgtyZXZva2VkQXRNcxIiCg1sYXN0X2Jsb2NrX2lkGA'
    'ggASgDUgtsYXN0QmxvY2tJZA==');

@$core.Deprecated('Use sendRequestDescriptor instead')
const SendRequest$json = {
  '1': 'SendRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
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
    {'1': 'group_id', '3': 6, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `SendRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sendRequestDescriptor = $convert.base64Decode(
    'CgtTZW5kUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFwoHcG'
    'Vlcl9pZBgCIAEoA1IGcGVlcklkEiIKDWNsaWVudF9tc2dfaWQYAyABKAlSC2NsaWVudE1zZ0lk'
    'EicKBGtpbmQYBCABKA4yEy5haXJpbS5tZXNzYWdlLktpbmRSBGtpbmQSNwoHY29udGVudBgFIA'
    'EoCzIdLmFpcmltLm1lc3NhZ2UuTWVzc2FnZUNvbnRlbnRSB2NvbnRlbnQSGQoIZ3JvdXBfaWQY'
    'BiABKAlSB2dyb3VwSWQ=');

@$core.Deprecated('Use messageRequestDescriptor instead')
const MessageRequest$json = {
  '1': 'MessageRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'msg_id', '3': 3, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'group_id', '3': 4, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `MessageRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageRequestDescriptor = $convert.base64Decode(
    'Cg5NZXNzYWdlUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFw'
    'oHcGVlcl9pZBgCIAEoA1IGcGVlcklkEhUKBm1zZ19pZBgDIAEoA1IFbXNnSWQSGQoIZ3JvdXBf'
    'aWQYBCABKAlSB2dyb3VwSWQ=');

@$core.Deprecated('Use conversationRequestDescriptor instead')
const ConversationRequest$json = {
  '1': 'ConversationRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `ConversationRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationRequestDescriptor = $convert.base64Decode(
    'ChNDb252ZXJzYXRpb25SZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2'
    'tlbhIXCgdwZWVyX2lkGAIgASgDUgZwZWVySWQSGQoIZ3JvdXBfaWQYAyABKAlSB2dyb3VwSWQ=');

@$core.Deprecated('Use messageResponseDescriptor instead')
const MessageResponse$json = {
  '1': 'MessageResponse',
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
      '1': 'message',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.message.Entry',
      '10': 'message'
    },
  ],
};

/// Descriptor for `MessageResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageResponseDescriptor = $convert.base64Decode(
    'Cg9NZXNzYWdlUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1'
    'IGc3RhdHVzEi4KB21lc3NhZ2UYAiABKAsyFC5haXJpbS5tZXNzYWdlLkVudHJ5UgdtZXNzYWdl');

@$core.Deprecated('Use syncRequestDescriptor instead')
const SyncRequest$json = {
  '1': 'SyncRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'after', '3': 3, '4': 1, '5': 3, '9': 0, '10': 'after', '17': true},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
    {'1': 'group_id', '3': 5, '4': 1, '5': 9, '10': 'groupId'},
  ],
  '8': [
    {'1': '_after'},
  ],
};

/// Descriptor for `SyncRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List syncRequestDescriptor = $convert.base64Decode(
    'CgtTeW5jUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFwoHcG'
    'Vlcl9pZBgCIAEoA1IGcGVlcklkEhkKBWFmdGVyGAMgASgDSABSBWFmdGVyiAEBEhQKBWxpbWl0'
    'GAQgASgNUgVsaW1pdBIZCghncm91cF9pZBgFIAEoCVIHZ3JvdXBJZEIICgZfYWZ0ZXI=');

@$core.Deprecated('Use historyRequestDescriptor instead')
const HistoryRequest$json = {
  '1': 'HistoryRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'before_msg_id', '3': 3, '4': 1, '5': 3, '10': 'beforeMsgId'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
    {'1': 'group_id', '3': 5, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `HistoryRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List historyRequestDescriptor = $convert.base64Decode(
    'Cg5IaXN0b3J5UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SFw'
    'oHcGVlcl9pZBgCIAEoA1IGcGVlcklkEiIKDWJlZm9yZV9tc2dfaWQYAyABKANSC2JlZm9yZU1z'
    'Z0lkEhQKBWxpbWl0GAQgASgNUgVsaW1pdBIZCghncm91cF9pZBgFIAEoCVIHZ3JvdXBJZA==');

@$core.Deprecated('Use pageResponseDescriptor instead')
const PageResponse$json = {
  '1': 'PageResponse',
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
      '1': 'messages',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.Entry',
      '10': 'messages'
    },
    {'1': 'cursor', '3': 3, '4': 1, '5': 3, '10': 'cursor'},
    {'1': 'has_more', '3': 4, '4': 1, '5': 8, '10': 'hasMore'},
  ],
};

/// Descriptor for `PageResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pageResponseDescriptor = $convert.base64Decode(
    'CgxQYWdlUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEjAKCG1lc3NhZ2VzGAIgAygLMhQuYWlyaW0ubWVzc2FnZS5FbnRyeVIIbWVzc2FnZXMS'
    'FgoGY3Vyc29yGAMgASgDUgZjdXJzb3ISGQoIaGFzX21vcmUYBCABKAhSB2hhc01vcmU=');

@$core.Deprecated('Use syncPositionDescriptor instead')
const SyncPosition$json = {
  '1': 'SyncPosition',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'after', '3': 2, '4': 1, '5': 3, '10': 'after'},
    {'1': 'confirm_after', '3': 3, '4': 1, '5': 8, '10': 'confirmAfter'},
  ],
};

/// Descriptor for `SyncPosition`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List syncPositionDescriptor = $convert.base64Decode(
    'CgxTeW5jUG9zaXRpb24SFwoHcGVlcl9pZBgBIAEoA1IGcGVlcklkEhQKBWFmdGVyGAIgASgDUg'
    'VhZnRlchIjCg1jb25maXJtX2FmdGVyGAMgASgIUgxjb25maXJtQWZ0ZXI=');

@$core.Deprecated('Use batchSyncRequestDescriptor instead')
const BatchSyncRequest$json = {
  '1': 'BatchSyncRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {
      '1': 'positions',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.SyncPosition',
      '10': 'positions'
    },
  ],
};

/// Descriptor for `BatchSyncRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List batchSyncRequestDescriptor = $convert.base64Decode(
    'ChBCYXRjaFN5bmNSZXF1ZXN0EiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbh'
    'I5Cglwb3NpdGlvbnMYAiADKAsyGy5haXJpbS5tZXNzYWdlLlN5bmNQb3NpdGlvblIJcG9zaXRp'
    'b25z');

@$core.Deprecated('Use peerPageDescriptor instead')
const PeerPage$json = {
  '1': 'PeerPage',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'page',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.message.PageResponse',
      '10': 'page'
    },
  ],
};

/// Descriptor for `PeerPage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List peerPageDescriptor = $convert.base64Decode(
    'CghQZWVyUGFnZRIXCgdwZWVyX2lkGAEgASgDUgZwZWVySWQSLwoEcGFnZRgCIAEoCzIbLmFpcm'
    'ltLm1lc3NhZ2UuUGFnZVJlc3BvbnNlUgRwYWdl');

@$core.Deprecated('Use batchSyncResponseDescriptor instead')
const BatchSyncResponse$json = {
  '1': 'BatchSyncResponse',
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
      '1': 'pages',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.PeerPage',
      '10': 'pages'
    },
  ],
};

/// Descriptor for `BatchSyncResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List batchSyncResponseDescriptor = $convert.base64Decode(
    'ChFCYXRjaFN5bmNSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdH'
    'VzUgZzdGF0dXMSLQoFcGFnZXMYAiADKAsyFy5haXJpbS5tZXNzYWdlLlBlZXJQYWdlUgVwYWdl'
    'cw==');

@$core.Deprecated('Use confirmSyncRequestDescriptor instead')
const ConfirmSyncRequest$json = {
  '1': 'ConfirmSyncRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'synced_through', '3': 3, '4': 1, '5': 3, '10': 'syncedThrough'},
    {'1': 'group_id', '3': 4, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `ConfirmSyncRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List confirmSyncRequestDescriptor = $convert.base64Decode(
    'ChJDb25maXJtU3luY1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIlCg5zeW5jZWRfdGhyb3VnaBgDIAEoA1INc3lu'
    'Y2VkVGhyb3VnaBIZCghncm91cF9pZBgEIAEoCVIHZ3JvdXBJZA==');

@$core.Deprecated('Use cursorResponseDescriptor instead')
const CursorResponse$json = {
  '1': 'CursorResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'synced_through', '3': 2, '4': 1, '5': 3, '10': 'syncedThrough'},
  ],
};

/// Descriptor for `CursorResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cursorResponseDescriptor = $convert.base64Decode(
    'Cg5DdXJzb3JSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXMSJQoOc3luY2VkX3Rocm91Z2gYAiABKANSDXN5bmNlZFRocm91Z2g=');

@$core.Deprecated('Use checkStatusRequestDescriptor instead')
const CheckStatusRequest$json = {
  '1': 'CheckStatusRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'msg_ids', '3': 3, '4': 3, '5': 3, '10': 'msgIds'},
    {'1': 'group_id', '3': 4, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `CheckStatusRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List checkStatusRequestDescriptor = $convert.base64Decode(
    'ChJDaGVja1N0YXR1c1JlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2'
    'VuEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIXCgdtc2dfaWRzGAMgAygDUgZtc2dJZHMSGQoI'
    'Z3JvdXBfaWQYBCABKAlSB2dyb3VwSWQ=');

@$core.Deprecated('Use entryStatusDescriptor instead')
const EntryStatus$json = {
  '1': 'EntryStatus',
  '2': [
    {'1': 'msg_id', '3': 1, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'revoked_at_ms', '3': 2, '4': 1, '5': 3, '10': 'revokedAtMs'},
  ],
};

/// Descriptor for `EntryStatus`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List entryStatusDescriptor = $convert.base64Decode(
    'CgtFbnRyeVN0YXR1cxIVCgZtc2dfaWQYASABKANSBW1zZ0lkEiIKDXJldm9rZWRfYXRfbXMYAi'
    'ABKANSC3Jldm9rZWRBdE1z');

@$core.Deprecated('Use statusResponseDescriptor instead')
const StatusResponse$json = {
  '1': 'StatusResponse',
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
      '1': 'messages',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.EntryStatus',
      '10': 'messages'
    },
    {'1': 'checked_at_ms', '3': 3, '4': 1, '5': 3, '10': 'checkedAtMs'},
  ],
};

/// Descriptor for `StatusResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statusResponseDescriptor = $convert.base64Decode(
    'Cg5TdGF0dXNSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXMSNgoIbWVzc2FnZXMYAiADKAsyGi5haXJpbS5tZXNzYWdlLkVudHJ5U3RhdHVzUght'
    'ZXNzYWdlcxIiCg1jaGVja2VkX2F0X21zGAMgASgDUgtjaGVja2VkQXRNcw==');

@$core.Deprecated('Use readRangeDescriptor instead')
const ReadRange$json = {
  '1': 'ReadRange',
  '2': [
    {'1': 'first', '3': 1, '4': 1, '5': 3, '10': 'first'},
    {'1': 'last', '3': 2, '4': 1, '5': 3, '10': 'last'},
  ],
};

/// Descriptor for `ReadRange`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List readRangeDescriptor = $convert.base64Decode(
    'CglSZWFkUmFuZ2USFAoFZmlyc3QYASABKANSBWZpcnN0EhIKBGxhc3QYAiABKANSBGxhc3Q=');

@$core.Deprecated('Use markReadRequestDescriptor instead')
const MarkReadRequest$json = {
  '1': 'MarkReadRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {
      '1': 'ranges',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.message.ReadRange',
      '10': 'ranges'
    },
    {'1': 'read_through', '3': 4, '4': 1, '5': 3, '10': 'readThrough'},
    {'1': 'group_id', '3': 5, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `MarkReadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List markReadRequestDescriptor = $convert.base64Decode(
    'Cg9NYXJrUmVhZFJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvblRva2VuEh'
    'cKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIwCgZyYW5nZXMYAyADKAsyGC5haXJpbS5tZXNzYWdl'
    'LlJlYWRSYW5nZVIGcmFuZ2VzEiEKDHJlYWRfdGhyb3VnaBgEIAEoA1ILcmVhZFRocm91Z2gSGQ'
    'oIZ3JvdXBfaWQYBSABKAlSB2dyb3VwSWQ=');

@$core.Deprecated('Use readStateDescriptor instead')
const ReadState$json = {
  '1': 'ReadState',
  '2': [
    {'1': 'read_through', '3': 1, '4': 1, '5': 3, '10': 'readThrough'},
    {
      '1': 'extra',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.ReadRange',
      '10': 'extra'
    },
  ],
};

/// Descriptor for `ReadState`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List readStateDescriptor = $convert.base64Decode(
    'CglSZWFkU3RhdGUSIQoMcmVhZF90aHJvdWdoGAEgASgDUgtyZWFkVGhyb3VnaBIuCgVleHRyYR'
    'gCIAMoCzIYLmFpcmltLm1lc3NhZ2UuUmVhZFJhbmdlUgVleHRyYQ==');

@$core.Deprecated('Use readResponseDescriptor instead')
const ReadResponse$json = {
  '1': 'ReadResponse',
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
      '1': 'own',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.message.ReadState',
      '10': 'own'
    },
    {
      '1': 'peer',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.message.ReadState',
      '10': 'peer'
    },
  ],
};

/// Descriptor for `ReadResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List readResponseDescriptor = $convert.base64Decode(
    'CgxSZWFkUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEioKA293bhgCIAEoCzIYLmFpcmltLm1lc3NhZ2UuUmVhZFN0YXRlUgNvd24SLAoEcGVl'
    'chgDIAEoCzIYLmFpcmltLm1lc3NhZ2UuUmVhZFN0YXRlUgRwZWVy');

@$core.Deprecated('Use listRequestDescriptor instead')
const ListRequest$json = {
  '1': 'ListRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {
      '1': 'after_conversation_id',
      '3': 2,
      '4': 1,
      '5': 3,
      '10': 'afterConversationId'
    },
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listRequestDescriptor = $convert.base64Decode(
    'CgtMaXN0UmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW4SMgoVYW'
    'Z0ZXJfY29udmVyc2F0aW9uX2lkGAIgASgDUhNhZnRlckNvbnZlcnNhdGlvbklkEhQKBWxpbWl0'
    'GAMgASgNUgVsaW1pdA==');

@$core.Deprecated('Use conversationDescriptor instead')
const Conversation$json = {
  '1': 'Conversation',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 3, '10': 'id'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'latest_msg_id', '3': 3, '4': 1, '5': 3, '10': 'latestMsgId'},
    {'1': 'synced_through', '3': 4, '4': 1, '5': 3, '10': 'syncedThrough'},
    {
      '1': 'own_read',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.airim.message.ReadState',
      '10': 'ownRead'
    },
    {'1': 'group_id', '3': 6, '4': 1, '5': 9, '10': 'groupId'},
  ],
};

/// Descriptor for `Conversation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationDescriptor = $convert.base64Decode(
    'CgxDb252ZXJzYXRpb24SDgoCaWQYASABKANSAmlkEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZB'
    'IiCg1sYXRlc3RfbXNnX2lkGAMgASgDUgtsYXRlc3RNc2dJZBIlCg5zeW5jZWRfdGhyb3VnaBgE'
    'IAEoA1INc3luY2VkVGhyb3VnaBIzCghvd25fcmVhZBgFIAEoCzIYLmFpcmltLm1lc3NhZ2UuUm'
    'VhZFN0YXRlUgdvd25SZWFkEhkKCGdyb3VwX2lkGAYgASgJUgdncm91cElk');

@$core.Deprecated('Use listResponseDescriptor instead')
const ListResponse$json = {
  '1': 'ListResponse',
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
      '1': 'conversations',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.Conversation',
      '10': 'conversations'
    },
    {
      '1': 'next_conversation_id',
      '3': 3,
      '4': 1,
      '5': 3,
      '10': 'nextConversationId'
    },
  ],
};

/// Descriptor for `ListResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listResponseDescriptor = $convert.base64Decode(
    'CgxMaXN0UmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3'
    'RhdHVzEkEKDWNvbnZlcnNhdGlvbnMYAiADKAsyGy5haXJpbS5tZXNzYWdlLkNvbnZlcnNhdGlv'
    'blINY29udmVyc2F0aW9ucxIwChRuZXh0X2NvbnZlcnNhdGlvbl9pZBgDIAEoA1ISbmV4dENvbn'
    'ZlcnNhdGlvbklk');

@$core.Deprecated('Use conversationUpdateDescriptor instead')
const ConversationUpdate$json = {
  '1': 'ConversationUpdate',
  '2': [
    {'1': 'conversation_id', '3': 1, '4': 1, '5': 3, '10': 'conversationId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'last_msg_id', '3': 3, '4': 1, '5': 3, '10': 'lastMsgId'},
  ],
};

/// Descriptor for `ConversationUpdate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationUpdateDescriptor = $convert.base64Decode(
    'ChJDb252ZXJzYXRpb25VcGRhdGUSJwoPY29udmVyc2F0aW9uX2lkGAEgASgDUg5jb252ZXJzYX'
    'Rpb25JZBIXCgdwZWVyX2lkGAIgASgDUgZwZWVySWQSHgoLbGFzdF9tc2dfaWQYAyABKANSCWxh'
    'c3RNc2dJZA==');

@$core.Deprecated('Use notificationHintDescriptor instead')
const NotificationHint$json = {
  '1': 'NotificationHint',
  '2': [
    {'1': 'peer_id', '3': 1, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'msg_id', '3': 2, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {
      '1': 'block_id',
      '3': 4,
      '4': 1,
      '5': 3,
      '9': 0,
      '10': 'blockId',
      '17': true
    },
    {
      '1': 'updates',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.airim.message.ConversationUpdate',
      '10': 'updates'
    },
    {'1': 'exclude_device_id', '3': 6, '4': 1, '5': 9, '10': 'excludeDeviceId'},
  ],
  '8': [
    {'1': '_block_id'},
  ],
};

/// Descriptor for `NotificationHint`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List notificationHintDescriptor = $convert.base64Decode(
    'ChBOb3RpZmljYXRpb25IaW50EhcKB3BlZXJfaWQYASABKANSBnBlZXJJZBIVCgZtc2dfaWQYAi'
    'ABKANSBW1zZ0lkEhkKCGdyb3VwX2lkGAMgASgJUgdncm91cElkEh4KCGJsb2NrX2lkGAQgASgD'
    'SABSB2Jsb2NrSWSIAQESOwoHdXBkYXRlcxgFIAMoCzIhLmFpcmltLm1lc3NhZ2UuQ29udmVyc2'
    'F0aW9uVXBkYXRlUgd1cGRhdGVzEioKEWV4Y2x1ZGVfZGV2aWNlX2lkGAYgASgJUg9leGNsdWRl'
    'RGV2aWNlSWRCCwoJX2Jsb2NrX2lk');

@$core.Deprecated('Use listGroupConversationsRequestDescriptor instead')
const ListGroupConversationsRequest$json = {
  '1': 'ListGroupConversationsRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'after_group_id', '3': 2, '4': 1, '5': 9, '10': 'afterGroupId'},
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ListGroupConversationsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listGroupConversationsRequestDescriptor =
    $convert.base64Decode(
        'Ch1MaXN0R3JvdXBDb252ZXJzYXRpb25zUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUg'
        'xzZXNzaW9uVG9rZW4SJAoOYWZ0ZXJfZ3JvdXBfaWQYAiABKAlSDGFmdGVyR3JvdXBJZBIUCgVs'
        'aW1pdBgDIAEoDVIFbGltaXQ=');

@$core.Deprecated('Use listGroupConversationsResponseDescriptor instead')
const ListGroupConversationsResponse$json = {
  '1': 'ListGroupConversationsResponse',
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
      '1': 'conversations',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.Conversation',
      '10': 'conversations'
    },
    {'1': 'next_group_id', '3': 3, '4': 1, '5': 9, '10': 'nextGroupId'},
  ],
};

/// Descriptor for `ListGroupConversationsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listGroupConversationsResponseDescriptor =
    $convert.base64Decode(
        'Ch5MaXN0R3JvdXBDb252ZXJzYXRpb25zUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW'
        '0uY29tbW9uLlN0YXR1c1IGc3RhdHVzEkEKDWNvbnZlcnNhdGlvbnMYAiADKAsyGy5haXJpbS5t'
        'ZXNzYWdlLkNvbnZlcnNhdGlvblINY29udmVyc2F0aW9ucxIiCg1uZXh0X2dyb3VwX2lkGAMgAS'
        'gJUgtuZXh0R3JvdXBJZA==');

@$core.Deprecated('Use authorizeMediaRequestDescriptor instead')
const AuthorizeMediaRequest$json = {
  '1': 'AuthorizeMediaRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'msg_id', '3': 4, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'resource_id', '3': 5, '4': 1, '5': 9, '10': 'resourceId'},
  ],
};

/// Descriptor for `AuthorizeMediaRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authorizeMediaRequestDescriptor = $convert.base64Decode(
    'ChVBdXRob3JpemVNZWRpYVJlcXVlc3QSIwoNc2Vzc2lvbl90b2tlbhgBIAEoCVIMc2Vzc2lvbl'
    'Rva2VuEhcKB3BlZXJfaWQYAiABKANSBnBlZXJJZBIZCghncm91cF9pZBgDIAEoCVIHZ3JvdXBJ'
    'ZBIVCgZtc2dfaWQYBCABKANSBW1zZ0lkEh8KC3Jlc291cmNlX2lkGAUgASgJUgpyZXNvdXJjZU'
    'lk');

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

@$core.Deprecated('Use botSendRequestDescriptor instead')
const BotSendRequest$json = {
  '1': 'BotSendRequest',
  '2': [
    {'1': 'bot_user_id', '3': 1, '4': 1, '5': 3, '10': 'botUserId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'client_msg_id', '3': 4, '4': 1, '5': 9, '10': 'clientMsgId'},
    {
      '1': 'kind',
      '3': 5,
      '4': 1,
      '5': 14,
      '6': '.airim.message.Kind',
      '10': 'kind'
    },
    {
      '1': 'content',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.airim.message.MessageContent',
      '10': 'content'
    },
    {'1': 'multi_block', '3': 7, '4': 1, '5': 8, '10': 'multiBlock'},
    {'1': 'installation_id', '3': 8, '4': 1, '5': 9, '10': 'installationId'},
    {'1': 'initiator_id', '3': 9, '4': 1, '5': 3, '10': 'initiatorId'},
  ],
};

/// Descriptor for `BotSendRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List botSendRequestDescriptor = $convert.base64Decode(
    'Cg5Cb3RTZW5kUmVxdWVzdBIeCgtib3RfdXNlcl9pZBgBIAEoA1IJYm90VXNlcklkEhcKB3BlZX'
    'JfaWQYAiABKANSBnBlZXJJZBIZCghncm91cF9pZBgDIAEoCVIHZ3JvdXBJZBIiCg1jbGllbnRf'
    'bXNnX2lkGAQgASgJUgtjbGllbnRNc2dJZBInCgRraW5kGAUgASgOMhMuYWlyaW0ubWVzc2FnZS'
    '5LaW5kUgRraW5kEjcKB2NvbnRlbnQYBiABKAsyHS5haXJpbS5tZXNzYWdlLk1lc3NhZ2VDb250'
    'ZW50Ugdjb250ZW50Eh8KC211bHRpX2Jsb2NrGAcgASgIUgptdWx0aUJsb2NrEicKD2luc3RhbG'
    'xhdGlvbl9pZBgIIAEoCVIOaW5zdGFsbGF0aW9uSWQSIQoMaW5pdGlhdG9yX2lkGAkgASgDUgtp'
    'bml0aWF0b3JJZA==');

@$core.Deprecated('Use streamRefDescriptor instead')
const StreamRef$json = {
  '1': 'StreamRef',
  '2': [
    {'1': 'bot_user_id', '3': 1, '4': 1, '5': 3, '10': 'botUserId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'msg_id', '3': 4, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'installation_id', '3': 5, '4': 1, '5': 9, '10': 'installationId'},
  ],
};

/// Descriptor for `StreamRef`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamRefDescriptor = $convert.base64Decode(
    'CglTdHJlYW1SZWYSHgoLYm90X3VzZXJfaWQYASABKANSCWJvdFVzZXJJZBIXCgdwZWVyX2lkGA'
    'IgASgDUgZwZWVySWQSGQoIZ3JvdXBfaWQYAyABKAlSB2dyb3VwSWQSFQoGbXNnX2lkGAQgASgD'
    'UgVtc2dJZBInCg9pbnN0YWxsYXRpb25faWQYBSABKAlSDmluc3RhbGxhdGlvbklk');

@$core.Deprecated('Use appendBlockRequestDescriptor instead')
const AppendBlockRequest$json = {
  '1': 'AppendBlockRequest',
  '2': [
    {
      '1': 'stream',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.message.StreamRef',
      '10': 'stream'
    },
    {'1': 'client_block_id', '3': 2, '4': 1, '5': 9, '10': 'clientBlockId'},
    {
      '1': 'expected_last_block_id',
      '3': 3,
      '4': 1,
      '5': 3,
      '10': 'expectedLastBlockId'
    },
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
  ],
};

/// Descriptor for `AppendBlockRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List appendBlockRequestDescriptor = $convert.base64Decode(
    'ChJBcHBlbmRCbG9ja1JlcXVlc3QSMAoGc3RyZWFtGAEgASgLMhguYWlyaW0ubWVzc2FnZS5TdH'
    'JlYW1SZWZSBnN0cmVhbRImCg9jbGllbnRfYmxvY2tfaWQYAiABKAlSDWNsaWVudEJsb2NrSWQS'
    'MwoWZXhwZWN0ZWRfbGFzdF9ibG9ja19pZBgDIAEoA1ITZXhwZWN0ZWRMYXN0QmxvY2tJZBInCg'
    'RraW5kGAQgASgOMhMuYWlyaW0ubWVzc2FnZS5LaW5kUgRraW5kEjcKB2NvbnRlbnQYBSABKAsy'
    'HS5haXJpbS5tZXNzYWdlLk1lc3NhZ2VDb250ZW50Ugdjb250ZW50');

@$core.Deprecated('Use finishStreamRequestDescriptor instead')
const FinishStreamRequest$json = {
  '1': 'FinishStreamRequest',
  '2': [
    {
      '1': 'stream',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.message.StreamRef',
      '10': 'stream'
    },
    {'1': 'normal', '3': 2, '4': 1, '5': 8, '10': 'normal'},
  ],
};

/// Descriptor for `FinishStreamRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List finishStreamRequestDescriptor = $convert.base64Decode(
    'ChNGaW5pc2hTdHJlYW1SZXF1ZXN0EjAKBnN0cmVhbRgBIAEoCzIYLmFpcmltLm1lc3NhZ2UuU3'
    'RyZWFtUmVmUgZzdHJlYW0SFgoGbm9ybWFsGAIgASgIUgZub3JtYWw=');

@$core.Deprecated('Use blockResponseDescriptor instead')
const BlockResponse$json = {
  '1': 'BlockResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'block_id', '3': 2, '4': 1, '5': 3, '10': 'blockId'},
  ],
};

/// Descriptor for `BlockResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List blockResponseDescriptor = $convert.base64Decode(
    'Cg1CbG9ja1Jlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dXNSBn'
    'N0YXR1cxIZCghibG9ja19pZBgCIAEoA1IHYmxvY2tJZA==');

@$core.Deprecated('Use listBlocksRequestDescriptor instead')
const ListBlocksRequest$json = {
  '1': 'ListBlocksRequest',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'msg_id', '3': 4, '4': 1, '5': 3, '10': 'msgId'},
    {
      '1': 'after_block_id',
      '3': 5,
      '4': 1,
      '5': 3,
      '9': 0,
      '10': 'afterBlockId',
      '17': true
    },
    {'1': 'limit', '3': 6, '4': 1, '5': 13, '10': 'limit'},
  ],
  '8': [
    {'1': '_after_block_id'},
  ],
};

/// Descriptor for `ListBlocksRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listBlocksRequestDescriptor = $convert.base64Decode(
    'ChFMaXN0QmxvY2tzUmVxdWVzdBIjCg1zZXNzaW9uX3Rva2VuGAEgASgJUgxzZXNzaW9uVG9rZW'
    '4SFwoHcGVlcl9pZBgCIAEoA1IGcGVlcklkEhkKCGdyb3VwX2lkGAMgASgJUgdncm91cElkEhUK'
    'Bm1zZ19pZBgEIAEoA1IFbXNnSWQSKQoOYWZ0ZXJfYmxvY2tfaWQYBSABKANIAFIMYWZ0ZXJCbG'
    '9ja0lkiAEBEhQKBWxpbWl0GAYgASgNUgVsaW1pdEIRCg9fYWZ0ZXJfYmxvY2tfaWQ=');

@$core.Deprecated('Use blockDescriptor instead')
const Block$json = {
  '1': 'Block',
  '2': [
    {'1': 'msg_id', '3': 1, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'block_id', '3': 2, '4': 1, '5': 3, '10': 'blockId'},
    {'1': 'type', '3': 3, '4': 1, '5': 9, '10': 'type'},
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
  ],
};

/// Descriptor for `Block`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List blockDescriptor = $convert.base64Decode(
    'CgVCbG9jaxIVCgZtc2dfaWQYASABKANSBW1zZ0lkEhkKCGJsb2NrX2lkGAIgASgDUgdibG9ja0'
    'lkEhIKBHR5cGUYAyABKAlSBHR5cGUSJwoEa2luZBgEIAEoDjITLmFpcmltLm1lc3NhZ2UuS2lu'
    'ZFIEa2luZBI3Cgdjb250ZW50GAUgASgLMh0uYWlyaW0ubWVzc2FnZS5NZXNzYWdlQ29udGVudF'
    'IHY29udGVudA==');

@$core.Deprecated('Use blocksResponseDescriptor instead')
const BlocksResponse$json = {
  '1': 'BlocksResponse',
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
      '1': 'blocks',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.message.Block',
      '10': 'blocks'
    },
    {'1': 'has_more', '3': 3, '4': 1, '5': 8, '10': 'hasMore'},
    {'1': 'last_block_id', '3': 4, '4': 1, '5': 3, '10': 'lastBlockId'},
  ],
};

/// Descriptor for `BlocksResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List blocksResponseDescriptor = $convert.base64Decode(
    'Cg5CbG9ja3NSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXMSLAoGYmxvY2tzGAIgAygLMhQuYWlyaW0ubWVzc2FnZS5CbG9ja1IGYmxvY2tzEhkK'
    'CGhhc19tb3JlGAMgASgIUgdoYXNNb3JlEiIKDWxhc3RfYmxvY2tfaWQYBCABKANSC2xhc3RCbG'
    '9ja0lk');

@$core.Deprecated('Use botEventDescriptor instead')
const BotEvent$json = {
  '1': 'BotEvent',
  '2': [
    {'1': 'sender_id', '3': 1, '4': 1, '5': 3, '10': 'senderId'},
    {'1': 'peer_id', '3': 2, '4': 1, '5': 3, '10': 'peerId'},
    {'1': 'group_id', '3': 3, '4': 1, '5': 9, '10': 'groupId'},
    {'1': 'msg_id', '3': 4, '4': 1, '5': 3, '10': 'msgId'},
    {'1': 'bot_user_id', '3': 5, '4': 1, '5': 3, '10': 'botUserId'},
    {'1': 'sent_at_ms', '3': 6, '4': 1, '5': 3, '10': 'sentAtMs'},
  ],
};

/// Descriptor for `BotEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List botEventDescriptor = $convert.base64Decode(
    'CghCb3RFdmVudBIbCglzZW5kZXJfaWQYASABKANSCHNlbmRlcklkEhcKB3BlZXJfaWQYAiABKA'
    'NSBnBlZXJJZBIZCghncm91cF9pZBgDIAEoCVIHZ3JvdXBJZBIVCgZtc2dfaWQYBCABKANSBW1z'
    'Z0lkEh4KC2JvdF91c2VyX2lkGAUgASgDUglib3RVc2VySWQSHAoKc2VudF9hdF9tcxgGIAEoA1'
    'IIc2VudEF0TXM=');

@$core.Deprecated('Use boundaryResponseDescriptor instead')
const BoundaryResponse$json = {
  '1': 'BoundaryResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'latest_msg_id', '3': 2, '4': 1, '5': 3, '10': 'latestMsgId'},
  ],
};

/// Descriptor for `BoundaryResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List boundaryResponseDescriptor = $convert.base64Decode(
    'ChBCb3VuZGFyeVJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dX'
    'NSBnN0YXR1cxIiCg1sYXRlc3RfbXNnX2lkGAIgASgDUgtsYXRlc3RNc2dJZA==');

const $core.Map<$core.String, $core.dynamic> messageServiceBase$json = {
  '1': 'message',
  '2': [
    {
      '1': 'RecordCall',
      '2': '.airim.message.RecordCallRequest',
      '3': '.airim.message.MessageResponse',
      '4': {}
    },
    {
      '1': 'SendAsBot',
      '2': '.airim.message.BotSendRequest',
      '3': '.airim.message.MessageResponse',
      '4': {}
    },
    {
      '1': 'AppendBlock',
      '2': '.airim.message.AppendBlockRequest',
      '3': '.airim.message.BlockResponse',
      '4': {}
    },
    {
      '1': 'FinishStream',
      '2': '.airim.message.FinishStreamRequest',
      '3': '.airim.message.BlockResponse',
      '4': {}
    },
    {
      '1': 'ListBlocks',
      '2': '.airim.message.ListBlocksRequest',
      '3': '.airim.message.BlocksResponse',
      '4': {}
    },
    {
      '1': 'CancelStream',
      '2': '.airim.message.MessageRequest',
      '3': '.airim.message.BlockResponse',
      '4': {}
    },
    {
      '1': 'GetBotVisibleMessage',
      '2': '.airim.message.BotEvent',
      '3': '.airim.message.MessageResponse',
      '4': {}
    },
    {
      '1': 'GetConversationBoundary',
      '2': '.airim.message.BotEvent',
      '3': '.airim.message.BoundaryResponse',
      '4': {}
    },
    {
      '1': 'Send',
      '2': '.airim.message.SendRequest',
      '3': '.airim.message.MessageResponse',
      '4': {}
    },
    {
      '1': 'Revoke',
      '2': '.airim.message.MessageRequest',
      '3': '.airim.message.MessageResponse',
      '4': {}
    },
    {
      '1': 'Sync',
      '2': '.airim.message.SyncRequest',
      '3': '.airim.message.PageResponse',
      '4': {}
    },
    {
      '1': 'BatchSync',
      '2': '.airim.message.BatchSyncRequest',
      '3': '.airim.message.BatchSyncResponse',
      '4': {}
    },
    {
      '1': 'HandlePrivatePush',
      '2': '.airim.mq.DeliveryBatchRequest',
      '3': '.airim.mq.DeliveryBatchResponse',
      '4': {}
    },
    {
      '1': 'HandleGroupPush',
      '2': '.airim.mq.DeliveryBatchRequest',
      '3': '.airim.mq.DeliveryBatchResponse',
      '4': {}
    },
    {
      '1': 'History',
      '2': '.airim.message.HistoryRequest',
      '3': '.airim.message.PageResponse',
      '4': {}
    },
    {
      '1': 'ConfirmSync',
      '2': '.airim.message.ConfirmSyncRequest',
      '3': '.airim.message.CursorResponse',
      '4': {}
    },
    {
      '1': 'CheckStatus',
      '2': '.airim.message.CheckStatusRequest',
      '3': '.airim.message.StatusResponse',
      '4': {}
    },
    {
      '1': 'MarkRead',
      '2': '.airim.message.MarkReadRequest',
      '3': '.airim.message.ReadResponse',
      '4': {}
    },
    {
      '1': 'GetReadState',
      '2': '.airim.message.ConversationRequest',
      '3': '.airim.message.ReadResponse',
      '4': {}
    },
    {
      '1': 'ListConversations',
      '2': '.airim.message.ListRequest',
      '3': '.airim.message.ListResponse',
      '4': {}
    },
    {
      '1': 'ListGroupConversations',
      '2': '.airim.message.ListGroupConversationsRequest',
      '3': '.airim.message.ListGroupConversationsResponse',
      '4': {}
    },
    {
      '1': 'AuthorizeMedia',
      '2': '.airim.message.AuthorizeMediaRequest',
      '3': '.airim.message.AuthorizeMediaResponse',
      '4': {}
    },
    {
      '1': 'ExecuteCronJob',
      '2': '.airim.infra.cronjob.ExecuteRequest',
      '3': '.airim.infra.cronjob.ExecuteResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use messageServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    messageServiceBase$messageJson = {
  '.airim.message.RecordCallRequest': RecordCallRequest$json,
  '.airim.message.CallContent': CallContent$json,
  '.airim.message.MessageResponse': MessageResponse$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.message.Entry': Entry$json,
  '.airim.message.MessageContent': MessageContent$json,
  '.airim.message.TextContent': TextContent$json,
  '.airim.message.RichTextContent': RichTextContent$json,
  '.airim.message.RichTextNode': RichTextNode$json,
  '.airim.message.MediaContent': MediaContent$json,
  '.airim.message.LinkContent': LinkContent$json,
  '.airim.message.EncryptedContent': EncryptedContent$json,
  '.airim.message.DeviceEnvelope': DeviceEnvelope$json,
  '.airim.message.ContactCardContent': ContactCardContent$json,
  '.airim.message.BotSendRequest': BotSendRequest$json,
  '.airim.message.AppendBlockRequest': AppendBlockRequest$json,
  '.airim.message.StreamRef': StreamRef$json,
  '.airim.message.BlockResponse': BlockResponse$json,
  '.airim.message.FinishStreamRequest': FinishStreamRequest$json,
  '.airim.message.ListBlocksRequest': ListBlocksRequest$json,
  '.airim.message.BlocksResponse': BlocksResponse$json,
  '.airim.message.Block': Block$json,
  '.airim.message.MessageRequest': MessageRequest$json,
  '.airim.message.BotEvent': BotEvent$json,
  '.airim.message.BoundaryResponse': BoundaryResponse$json,
  '.airim.message.SendRequest': SendRequest$json,
  '.airim.message.SyncRequest': SyncRequest$json,
  '.airim.message.PageResponse': PageResponse$json,
  '.airim.message.BatchSyncRequest': BatchSyncRequest$json,
  '.airim.message.SyncPosition': SyncPosition$json,
  '.airim.message.BatchSyncResponse': BatchSyncResponse$json,
  '.airim.message.PeerPage': PeerPage$json,
  '.airim.mq.DeliveryBatchRequest': $1.DeliveryBatchRequest$json,
  '.airim.mq.DeliveryRequest': $1.DeliveryRequest$json,
  '.airim.mq.Message': $1.Message$json,
  '.airim.mq.HeaderKeyValue': $1.HeaderKeyValue$json,
  '.airim.mq.DeliveryBatchResponse': $1.DeliveryBatchResponse$json,
  '.airim.mq.DeliveryResponse': $1.DeliveryResponse$json,
  '.airim.message.HistoryRequest': HistoryRequest$json,
  '.airim.message.ConfirmSyncRequest': ConfirmSyncRequest$json,
  '.airim.message.CursorResponse': CursorResponse$json,
  '.airim.message.CheckStatusRequest': CheckStatusRequest$json,
  '.airim.message.StatusResponse': StatusResponse$json,
  '.airim.message.EntryStatus': EntryStatus$json,
  '.airim.message.MarkReadRequest': MarkReadRequest$json,
  '.airim.message.ReadRange': ReadRange$json,
  '.airim.message.ReadResponse': ReadResponse$json,
  '.airim.message.ReadState': ReadState$json,
  '.airim.message.ConversationRequest': ConversationRequest$json,
  '.airim.message.ListRequest': ListRequest$json,
  '.airim.message.ListResponse': ListResponse$json,
  '.airim.message.Conversation': Conversation$json,
  '.airim.message.ListGroupConversationsRequest':
      ListGroupConversationsRequest$json,
  '.airim.message.ListGroupConversationsResponse':
      ListGroupConversationsResponse$json,
  '.airim.message.AuthorizeMediaRequest': AuthorizeMediaRequest$json,
  '.airim.message.AuthorizeMediaResponse': AuthorizeMediaResponse$json,
  '.airim.infra.cronjob.ExecuteRequest': $2.ExecuteRequest$json,
  '.airim.infra.cronjob.ExecuteResponse': $2.ExecuteResponse$json,
};

/// Descriptor for `message`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List messageServiceDescriptor = $convert.base64Decode(
    'CgdtZXNzYWdlEl8KClJlY29yZENhbGwSIC5haXJpbS5tZXNzYWdlLlJlY29yZENhbGxSZXF1ZX'
    'N0Gh4uYWlyaW0ubWVzc2FnZS5NZXNzYWdlUmVzcG9uc2UiD8rzGAdjYWxsLmdv0PMYARJdCglT'
    'ZW5kQXNCb3QSHS5haXJpbS5tZXNzYWdlLkJvdFNlbmRSZXF1ZXN0Gh4uYWlyaW0ubWVzc2FnZS'
    '5NZXNzYWdlUmVzcG9uc2UiEcrzGAlibG9ja3MuZ2/Q8xgBEmEKC0FwcGVuZEJsb2NrEiEuYWly'
    'aW0ubWVzc2FnZS5BcHBlbmRCbG9ja1JlcXVlc3QaHC5haXJpbS5tZXNzYWdlLkJsb2NrUmVzcG'
    '9uc2UiEcrzGAlibG9ja3MuZ2/Q8xgBEmMKDEZpbmlzaFN0cmVhbRIiLmFpcmltLm1lc3NhZ2Uu'
    'RmluaXNoU3RyZWFtUmVxdWVzdBocLmFpcmltLm1lc3NhZ2UuQmxvY2tSZXNwb25zZSIRyvMYCW'
    'Jsb2Nrcy5nb9DzGAESYAoKTGlzdEJsb2NrcxIgLmFpcmltLm1lc3NhZ2UuTGlzdEJsb2Nrc1Jl'
    'cXVlc3QaHS5haXJpbS5tZXNzYWdlLkJsb2Nrc1Jlc3BvbnNlIhHK8xgJYmxvY2tzLmdv0PMYAh'
    'JeCgxDYW5jZWxTdHJlYW0SHS5haXJpbS5tZXNzYWdlLk1lc3NhZ2VSZXF1ZXN0GhwuYWlyaW0u'
    'bWVzc2FnZS5CbG9ja1Jlc3BvbnNlIhHK8xgJYmxvY2tzLmdv0PMYAhJiChRHZXRCb3RWaXNpYm'
    'xlTWVzc2FnZRIXLmFpcmltLm1lc3NhZ2UuQm90RXZlbnQaHi5haXJpbS5tZXNzYWdlLk1lc3Nh'
    'Z2VSZXNwb25zZSIRyvMYCWJsb2Nrcy5nb9DzGAESZgoXR2V0Q29udmVyc2F0aW9uQm91bmRhcn'
    'kSFy5haXJpbS5tZXNzYWdlLkJvdEV2ZW50Gh8uYWlyaW0ubWVzc2FnZS5Cb3VuZGFyeVJlc3Bv'
    'bnNlIhHK8xgJYmxvY2tzLmdv0PMYARJICgRTZW5kEhouYWlyaW0ubWVzc2FnZS5TZW5kUmVxdW'
    'VzdBoeLmFpcmltLm1lc3NhZ2UuTWVzc2FnZVJlc3BvbnNlIgTQ8xgCEk0KBlJldm9rZRIdLmFp'
    'cmltLm1lc3NhZ2UuTWVzc2FnZVJlcXVlc3QaHi5haXJpbS5tZXNzYWdlLk1lc3NhZ2VSZXNwb2'
    '5zZSIE0PMYAhJFCgRTeW5jEhouYWlyaW0ubWVzc2FnZS5TeW5jUmVxdWVzdBobLmFpcmltLm1l'
    'c3NhZ2UuUGFnZVJlc3BvbnNlIgTQ8xgCEl8KCUJhdGNoU3luYxIfLmFpcmltLm1lc3NhZ2UuQm'
    'F0Y2hTeW5jUmVxdWVzdBogLmFpcmltLm1lc3NhZ2UuQmF0Y2hTeW5jUmVzcG9uc2UiD8rzGAdz'
    'eW5jLmdv0PMYAhJnChFIYW5kbGVQcml2YXRlUHVzaBIeLmFpcmltLm1xLkRlbGl2ZXJ5QmF0Y2'
    'hSZXF1ZXN0Gh8uYWlyaW0ubXEuRGVsaXZlcnlCYXRjaFJlc3BvbnNlIhHK8xgJZGlyZWN0Lmdv'
    '0PMYARJpCg9IYW5kbGVHcm91cFB1c2gSHi5haXJpbS5tcS5EZWxpdmVyeUJhdGNoUmVxdWVzdB'
    'ofLmFpcmltLm1xLkRlbGl2ZXJ5QmF0Y2hSZXNwb25zZSIVyvMYDWdyb3VwX3B1c2guZ2/Q8xgB'
    'EksKB0hpc3RvcnkSHS5haXJpbS5tZXNzYWdlLkhpc3RvcnlSZXF1ZXN0GhsuYWlyaW0ubWVzc2'
    'FnZS5QYWdlUmVzcG9uc2UiBNDzGAISVQoLQ29uZmlybVN5bmMSIS5haXJpbS5tZXNzYWdlLkNv'
    'bmZpcm1TeW5jUmVxdWVzdBodLmFpcmltLm1lc3NhZ2UuQ3Vyc29yUmVzcG9uc2UiBNDzGAISVQ'
    'oLQ2hlY2tTdGF0dXMSIS5haXJpbS5tZXNzYWdlLkNoZWNrU3RhdHVzUmVxdWVzdBodLmFpcmlt'
    'Lm1lc3NhZ2UuU3RhdHVzUmVzcG9uc2UiBNDzGAISTQoITWFya1JlYWQSHi5haXJpbS5tZXNzYW'
    'dlLk1hcmtSZWFkUmVxdWVzdBobLmFpcmltLm1lc3NhZ2UuUmVhZFJlc3BvbnNlIgTQ8xgCElUK'
    'DEdldFJlYWRTdGF0ZRIiLmFpcmltLm1lc3NhZ2UuQ29udmVyc2F0aW9uUmVxdWVzdBobLmFpcm'
    'ltLm1lc3NhZ2UuUmVhZFJlc3BvbnNlIgTQ8xgCElIKEUxpc3RDb252ZXJzYXRpb25zEhouYWly'
    'aW0ubWVzc2FnZS5MaXN0UmVxdWVzdBobLmFpcmltLm1lc3NhZ2UuTGlzdFJlc3BvbnNlIgTQ8x'
    'gCEnsKFkxpc3RHcm91cENvbnZlcnNhdGlvbnMSLC5haXJpbS5tZXNzYWdlLkxpc3RHcm91cENv'
    'bnZlcnNhdGlvbnNSZXF1ZXN0Gi0uYWlyaW0ubWVzc2FnZS5MaXN0R3JvdXBDb252ZXJzYXRpb2'
    '5zUmVzcG9uc2UiBNDzGAISYwoOQXV0aG9yaXplTWVkaWESJC5haXJpbS5tZXNzYWdlLkF1dGhv'
    'cml6ZU1lZGlhUmVxdWVzdBolLmFpcmltLm1lc3NhZ2UuQXV0aG9yaXplTWVkaWFSZXNwb25zZS'
    'IE0PMYARJzCg5FeGVjdXRlQ3JvbkpvYhIjLmFpcmltLmluZnJhLmNyb25qb2IuRXhlY3V0ZVJl'
    'cXVlc3QaJC5haXJpbS5pbmZyYS5jcm9uam9iLkV4ZWN1dGVSZXNwb25zZSIWyvMYDm1haW50ZW'
    '5hbmNlLmdv0PMYARoN4PMYAejzGALw8xj0Aw==');
