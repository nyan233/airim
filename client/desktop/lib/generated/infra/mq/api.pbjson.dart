// This is a generated file - do not edit.
//
// Generated from infra/mq/api.proto.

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

import '../../common/error.pbjson.dart' as $0;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'MQ_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'MQ_INVALID_ARGUMENT', '2': 10000},
    {'1': 'MQ_NOT_FOUND', '2': 10001},
    {'1': 'MQ_VERSION_CONFLICT', '2': 10002},
    {'1': 'MQ_BUSY', '2': 10003},
    {'1': 'MQ_PAUSED', '2': 10004},
    {'1': 'MQ_CAPACITY_EXCEEDED', '2': 10005},
    {'1': 'MQ_ORDER_CONFLICT', '2': 10006},
    {'1': 'MQ_HISTORY_LOST', '2': 10007},
    {'1': 'MQ_PERMISSION_DENIED', '2': 10008},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['MQ_SUCCESS', 'MQ_SYSTEM_ERROR'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSHQoZTVFfRVJST1JfQ09ERV9VTlNQRUNJRklFRBAAEhgKE01RX0lOVkFMSU'
    'RfQVJHVU1FTlQQkE4SEQoMTVFfTk9UX0ZPVU5EEJFOEhgKE01RX1ZFUlNJT05fQ09ORkxJQ1QQ'
    'kk4SDAoHTVFfQlVTWRCTThIOCglNUV9QQVVTRUQQlE4SGQoUTVFfQ0FQQUNJVFlfRVhDRUVERU'
    'QQlU4SFgoRTVFfT1JERVJfQ09ORkxJQ1QQlk4SFAoPTVFfSElTVE9SWV9MT1NUEJdOEhkKFE1R'
    'X1BFUk1JU1NJT05fREVOSUVEEJhOIhYI////////////ARD///////////8BKgpNUV9TVUNDRV'
    'NTKg9NUV9TWVNURU1fRVJST1I=');

@$core.Deprecated('Use deliveryModeDescriptor instead')
const DeliveryMode$json = {
  '1': 'DeliveryMode',
  '2': [
    {'1': 'DELIVERY_MODE_UNSPECIFIED', '2': 0},
    {'1': 'ORDERED', '2': 1},
    {'1': 'CONCURRENT', '2': 2},
  ],
};

/// Descriptor for `DeliveryMode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deliveryModeDescriptor = $convert.base64Decode(
    'CgxEZWxpdmVyeU1vZGUSHQoZREVMSVZFUllfTU9ERV9VTlNQRUNJRklFRBAAEgsKB09SREVSRU'
    'QQARIOCgpDT05DVVJSRU5UEAI=');

@$core.Deprecated('Use syncModeDescriptor instead')
const SyncMode$json = {
  '1': 'SyncMode',
  '2': [
    {'1': 'SYNC', '2': 0},
    {'1': 'ASYNC', '2': 1},
  ],
};

/// Descriptor for `SyncMode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List syncModeDescriptor =
    $convert.base64Decode('CghTeW5jTW9kZRIICgRTWU5DEAASCQoFQVNZTkMQAQ==');

@$core.Deprecated('Use deliveryStateDescriptor instead')
const DeliveryState$json = {
  '1': 'DeliveryState',
  '2': [
    {'1': 'PENDING', '2': 0},
    {'1': 'INFLIGHT', '2': 1},
    {'1': 'RETRY', '2': 2},
    {'1': 'BLOCKED', '2': 3},
    {'1': 'COMPLETED', '2': 4},
  ],
};

/// Descriptor for `DeliveryState`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deliveryStateDescriptor = $convert.base64Decode(
    'Cg1EZWxpdmVyeVN0YXRlEgsKB1BFTkRJTkcQABIMCghJTkZMSUdIVBABEgkKBVJFVFJZEAISCw'
    'oHQkxPQ0tFRBADEg0KCUNPTVBMRVRFRBAE');

@$core.Deprecated('Use headerKeyValueDescriptor instead')
const HeaderKeyValue$json = {
  '1': 'HeaderKeyValue',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
};

/// Descriptor for `HeaderKeyValue`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List headerKeyValueDescriptor = $convert.base64Decode(
    'Cg5IZWFkZXJLZXlWYWx1ZRIQCgNrZXkYASABKAlSA2tleRIUCgV2YWx1ZRgCIAEoCVIFdmFsdW'
    'U=');

@$core.Deprecated('Use messageDescriptor instead')
const Message$json = {
  '1': 'Message',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '10': 'eventId'},
    {'1': 'topic', '3': 2, '4': 1, '5': 9, '10': 'topic'},
    {'1': 'partition_key', '3': 3, '4': 1, '5': 9, '10': 'partitionKey'},
    {'1': 'event_type', '3': 4, '4': 1, '5': 9, '10': 'eventType'},
    {'1': 'schema_version', '3': 5, '4': 1, '5': 13, '10': 'schemaVersion'},
    {'1': 'payload', '3': 6, '4': 1, '5': 12, '10': 'payload'},
    {'1': 'created_at_ms', '3': 7, '4': 1, '5': 3, '10': 'createdAtMs'},
    {
      '1': 'headers',
      '3': 8,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.HeaderKeyValue',
      '10': 'headers'
    },
    {'1': 'hash', '3': 9, '4': 1, '5': 4, '10': 'hash'},
  ],
};

/// Descriptor for `Message`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageDescriptor = $convert.base64Decode(
    'CgdNZXNzYWdlEhkKCGV2ZW50X2lkGAEgASgJUgdldmVudElkEhQKBXRvcGljGAIgASgJUgV0b3'
    'BpYxIjCg1wYXJ0aXRpb25fa2V5GAMgASgJUgxwYXJ0aXRpb25LZXkSHQoKZXZlbnRfdHlwZRgE'
    'IAEoCVIJZXZlbnRUeXBlEiUKDnNjaGVtYV92ZXJzaW9uGAUgASgNUg1zY2hlbWFWZXJzaW9uEh'
    'gKB3BheWxvYWQYBiABKAxSB3BheWxvYWQSIgoNY3JlYXRlZF9hdF9tcxgHIAEoA1ILY3JlYXRl'
    'ZEF0TXMSMgoHaGVhZGVycxgIIAMoCzIYLmFpcmltLm1xLkhlYWRlcktleVZhbHVlUgdoZWFkZX'
    'JzEhIKBGhhc2gYCSABKARSBGhhc2g=');

@$core.Deprecated('Use topicDescriptor instead')
const Topic$json = {
  '1': 'Topic',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'partitions', '3': 2, '4': 1, '5': 13, '10': 'partitions'},
    {
      '1': 'mode',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.airim.mq.DeliveryMode',
      '10': 'mode'
    },
    {
      '1': 'max_inflight_per_partition',
      '3': 4,
      '4': 1,
      '5': 13,
      '10': 'maxInflightPerPartition'
    },
    {'1': 'max_bytes', '3': 5, '4': 1, '5': 4, '10': 'maxBytes'},
    {'1': 'publish_paused', '3': 6, '4': 1, '5': 8, '10': 'publishPaused'},
    {'1': 'version', '3': 7, '4': 1, '5': 4, '10': 'version'},
    {
      '1': 'retention_seconds',
      '3': 8,
      '4': 1,
      '5': 13,
      '9': 0,
      '10': 'retentionSeconds',
      '17': true
    },
    {
      '1': 'sync_mode',
      '3': 9,
      '4': 1,
      '5': 14,
      '6': '.airim.mq.SyncMode',
      '10': 'syncMode'
    },
  ],
  '8': [
    {'1': '_retention_seconds'},
  ],
};

/// Descriptor for `Topic`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List topicDescriptor = $convert.base64Decode(
    'CgVUb3BpYxISCgRuYW1lGAEgASgJUgRuYW1lEh4KCnBhcnRpdGlvbnMYAiABKA1SCnBhcnRpdG'
    'lvbnMSKgoEbW9kZRgDIAEoDjIWLmFpcmltLm1xLkRlbGl2ZXJ5TW9kZVIEbW9kZRI7ChptYXhf'
    'aW5mbGlnaHRfcGVyX3BhcnRpdGlvbhgEIAEoDVIXbWF4SW5mbGlnaHRQZXJQYXJ0aXRpb24SGw'
    'oJbWF4X2J5dGVzGAUgASgEUghtYXhCeXRlcxIlCg5wdWJsaXNoX3BhdXNlZBgGIAEoCFINcHVi'
    'bGlzaFBhdXNlZBIYCgd2ZXJzaW9uGAcgASgEUgd2ZXJzaW9uEjAKEXJldGVudGlvbl9zZWNvbm'
    'RzGAggASgNSABSEHJldGVudGlvblNlY29uZHOIAQESLwoJc3luY19tb2RlGAkgASgOMhIuYWly'
    'aW0ubXEuU3luY01vZGVSCHN5bmNNb2RlQhQKEl9yZXRlbnRpb25fc2Vjb25kcw==');

@$core.Deprecated('Use replayRangeDescriptor instead')
const ReplayRange$json = {
  '1': 'ReplayRange',
  '2': [
    {'1': 'partition', '3': 1, '4': 1, '5': 13, '10': 'partition'},
    {'1': 'start_offset', '3': 2, '4': 1, '5': 4, '10': 'startOffset'},
    {'1': 'end_offset', '3': 3, '4': 1, '5': 4, '10': 'endOffset'},
  ],
};

/// Descriptor for `ReplayRange`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List replayRangeDescriptor = $convert.base64Decode(
    'CgtSZXBsYXlSYW5nZRIcCglwYXJ0aXRpb24YASABKA1SCXBhcnRpdGlvbhIhCgxzdGFydF9vZm'
    'ZzZXQYAiABKARSC3N0YXJ0T2Zmc2V0Eh0KCmVuZF9vZmZzZXQYAyABKARSCWVuZE9mZnNldA==');

@$core.Deprecated('Use subscriptionDescriptor instead')
const Subscription$json = {
  '1': 'Subscription',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'topic', '3': 2, '4': 1, '5': 9, '10': 'topic'},
    {'1': 'target_service', '3': 3, '4': 1, '5': 9, '10': 'targetService'},
    {'1': 'target_method', '3': 4, '4': 1, '5': 9, '10': 'targetMethod'},
    {'1': 'timeout_ms', '3': 5, '4': 1, '5': 13, '10': 'timeoutMs'},
    {
      '1': 'retry_interval_ms',
      '3': 6,
      '4': 1,
      '5': 13,
      '10': 'retryIntervalMs'
    },
    {'1': 'max_attempts', '3': 7, '4': 1, '5': 13, '10': 'maxAttempts'},
    {'1': 'paused', '3': 8, '4': 1, '5': 8, '10': 'paused'},
    {
      '1': 'paused_partitions',
      '3': 9,
      '4': 3,
      '5': 13,
      '10': 'pausedPartitions'
    },
    {'1': 'version', '3': 10, '4': 1, '5': 4, '10': 'version'},
    {
      '1': 'replay_ranges',
      '3': 11,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.ReplayRange',
      '10': 'replayRanges'
    },
    {'1': 'batch_size', '3': 12, '4': 1, '5': 13, '10': 'batchSize'},
    {'1': 'retry_unknown', '3': 13, '4': 1, '5': 8, '10': 'retryUnknown'},
  ],
};

/// Descriptor for `Subscription`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subscriptionDescriptor = $convert.base64Decode(
    'CgxTdWJzY3JpcHRpb24SDgoCaWQYASABKAlSAmlkEhQKBXRvcGljGAIgASgJUgV0b3BpYxIlCg'
    '50YXJnZXRfc2VydmljZRgDIAEoCVINdGFyZ2V0U2VydmljZRIjCg10YXJnZXRfbWV0aG9kGAQg'
    'ASgJUgx0YXJnZXRNZXRob2QSHQoKdGltZW91dF9tcxgFIAEoDVIJdGltZW91dE1zEioKEXJldH'
    'J5X2ludGVydmFsX21zGAYgASgNUg9yZXRyeUludGVydmFsTXMSIQoMbWF4X2F0dGVtcHRzGAcg'
    'ASgNUgttYXhBdHRlbXB0cxIWCgZwYXVzZWQYCCABKAhSBnBhdXNlZBIrChFwYXVzZWRfcGFydG'
    'l0aW9ucxgJIAMoDVIQcGF1c2VkUGFydGl0aW9ucxIYCgd2ZXJzaW9uGAogASgEUgd2ZXJzaW9u'
    'EjoKDXJlcGxheV9yYW5nZXMYCyADKAsyFS5haXJpbS5tcS5SZXBsYXlSYW5nZVIMcmVwbGF5Um'
    'FuZ2VzEh0KCmJhdGNoX3NpemUYDCABKA1SCWJhdGNoU2l6ZRIjCg1yZXRyeV91bmtub3duGA0g'
    'ASgIUgxyZXRyeVVua25vd24=');

@$core.Deprecated('Use locationDescriptor instead')
const Location$json = {
  '1': 'Location',
  '2': [
    {'1': 'topic', '3': 1, '4': 1, '5': 9, '10': 'topic'},
    {'1': 'partition', '3': 2, '4': 1, '5': 13, '10': 'partition'},
    {'1': 'offset', '3': 3, '4': 1, '5': 4, '10': 'offset'},
  ],
};

/// Descriptor for `Location`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List locationDescriptor = $convert.base64Decode(
    'CghMb2NhdGlvbhIUCgV0b3BpYxgBIAEoCVIFdG9waWMSHAoJcGFydGl0aW9uGAIgASgNUglwYX'
    'J0aXRpb24SFgoGb2Zmc2V0GAMgASgEUgZvZmZzZXQ=');

@$core.Deprecated('Use publishRequestDescriptor instead')
const PublishRequest$json = {
  '1': 'PublishRequest',
  '2': [
    {
      '1': 'message',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.mq.Message',
      '10': 'message'
    },
  ],
};

/// Descriptor for `PublishRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishRequestDescriptor = $convert.base64Decode(
    'Cg5QdWJsaXNoUmVxdWVzdBIrCgdtZXNzYWdlGAEgASgLMhEuYWlyaW0ubXEuTWVzc2FnZVIHbW'
    'Vzc2FnZQ==');

@$core.Deprecated('Use publishResponseDescriptor instead')
const PublishResponse$json = {
  '1': 'PublishResponse',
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
      '1': 'location',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.mq.Location',
      '10': 'location'
    },
    {'1': 'duplicate', '3': 3, '4': 1, '5': 8, '10': 'duplicate'},
  ],
};

/// Descriptor for `PublishResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishResponseDescriptor = $convert.base64Decode(
    'Cg9QdWJsaXNoUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1'
    'IGc3RhdHVzEi4KCGxvY2F0aW9uGAIgASgLMhIuYWlyaW0ubXEuTG9jYXRpb25SCGxvY2F0aW9u'
    'EhwKCWR1cGxpY2F0ZRgDIAEoCFIJZHVwbGljYXRl');

@$core.Deprecated('Use publishBatchRequestDescriptor instead')
const PublishBatchRequest$json = {
  '1': 'PublishBatchRequest',
  '2': [
    {
      '1': 'messages',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Message',
      '10': 'messages'
    },
  ],
};

/// Descriptor for `PublishBatchRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishBatchRequestDescriptor = $convert.base64Decode(
    'ChNQdWJsaXNoQmF0Y2hSZXF1ZXN0Ei0KCG1lc3NhZ2VzGAEgAygLMhEuYWlyaW0ubXEuTWVzc2'
    'FnZVIIbWVzc2FnZXM=');

@$core.Deprecated('Use publishBatchResponseDescriptor instead')
const PublishBatchResponse$json = {
  '1': 'PublishBatchResponse',
  '2': [
    {
      '1': 'results',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.PublishResponse',
      '10': 'results'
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

/// Descriptor for `PublishBatchResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishBatchResponseDescriptor = $convert.base64Decode(
    'ChRQdWJsaXNoQmF0Y2hSZXNwb25zZRIzCgdyZXN1bHRzGAEgAygLMhkuYWlyaW0ubXEuUHVibG'
    'lzaFJlc3BvbnNlUgdyZXN1bHRzEiwKBnN0YXR1cxgCIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0'
    'dXNSBnN0YXR1cw==');

@$core.Deprecated('Use deliveryRequestDescriptor instead')
const DeliveryRequest$json = {
  '1': 'DeliveryRequest',
  '2': [
    {
      '1': 'message',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.mq.Message',
      '10': 'message'
    },
    {'1': 'subscription_id', '3': 2, '4': 1, '5': 9, '10': 'subscriptionId'},
    {'1': 'partition', '3': 3, '4': 1, '5': 13, '10': 'partition'},
    {'1': 'offset', '3': 4, '4': 1, '5': 4, '10': 'offset'},
    {'1': 'attempt', '3': 5, '4': 1, '5': 13, '10': 'attempt'},
    {'1': 'owner_epoch', '3': 6, '4': 1, '5': 4, '10': 'ownerEpoch'},
  ],
};

/// Descriptor for `DeliveryRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryRequestDescriptor = $convert.base64Decode(
    'Cg9EZWxpdmVyeVJlcXVlc3QSKwoHbWVzc2FnZRgBIAEoCzIRLmFpcmltLm1xLk1lc3NhZ2VSB2'
    '1lc3NhZ2USJwoPc3Vic2NyaXB0aW9uX2lkGAIgASgJUg5zdWJzY3JpcHRpb25JZBIcCglwYXJ0'
    'aXRpb24YAyABKA1SCXBhcnRpdGlvbhIWCgZvZmZzZXQYBCABKARSBm9mZnNldBIYCgdhdHRlbX'
    'B0GAUgASgNUgdhdHRlbXB0Eh8KC293bmVyX2Vwb2NoGAYgASgEUgpvd25lckVwb2No');

@$core.Deprecated('Use deliveryResponseDescriptor instead')
const DeliveryResponse$json = {
  '1': 'DeliveryResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'retryable', '3': 2, '4': 1, '5': 8, '10': 'retryable'},
  ],
};

/// Descriptor for `DeliveryResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryResponseDescriptor = $convert.base64Decode(
    'ChBEZWxpdmVyeVJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dX'
    'NSBnN0YXR1cxIcCglyZXRyeWFibGUYAiABKAhSCXJldHJ5YWJsZQ==');

@$core.Deprecated('Use deliveryBatchRequestDescriptor instead')
const DeliveryBatchRequest$json = {
  '1': 'DeliveryBatchRequest',
  '2': [
    {
      '1': 'items',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.DeliveryRequest',
      '10': 'items'
    },
  ],
};

/// Descriptor for `DeliveryBatchRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryBatchRequestDescriptor = $convert.base64Decode(
    'ChREZWxpdmVyeUJhdGNoUmVxdWVzdBIvCgVpdGVtcxgBIAMoCzIZLmFpcmltLm1xLkRlbGl2ZX'
    'J5UmVxdWVzdFIFaXRlbXM=');

@$core.Deprecated('Use deliveryBatchResponseDescriptor instead')
const DeliveryBatchResponse$json = {
  '1': 'DeliveryBatchResponse',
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
      '1': 'results',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.DeliveryResponse',
      '10': 'results'
    },
  ],
};

/// Descriptor for `DeliveryBatchResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryBatchResponseDescriptor = $convert.base64Decode(
    'ChVEZWxpdmVyeUJhdGNoUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLl'
    'N0YXR1c1IGc3RhdHVzEjQKB3Jlc3VsdHMYAiADKAsyGi5haXJpbS5tcS5EZWxpdmVyeVJlc3Bv'
    'bnNlUgdyZXN1bHRz');

@$core.Deprecated('Use deliveryDescriptor instead')
const Delivery$json = {
  '1': 'Delivery',
  '2': [
    {
      '1': 'location',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.mq.Location',
      '10': 'location'
    },
    {'1': 'subscription_id', '3': 2, '4': 1, '5': 9, '10': 'subscriptionId'},
    {'1': 'event_id', '3': 3, '4': 1, '5': 9, '10': 'eventId'},
    {
      '1': 'state',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.airim.mq.DeliveryState',
      '10': 'state'
    },
    {'1': 'attempts', '3': 5, '4': 1, '5': 13, '10': 'attempts'},
    {'1': 'next_retry_at_ms', '3': 6, '4': 1, '5': 3, '10': 'nextRetryAtMs'},
    {
      '1': 'last_error',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'lastError'
    },
    {'1': 'owner_epoch', '3': 8, '4': 1, '5': 4, '10': 'ownerEpoch'},
  ],
};

/// Descriptor for `Delivery`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveryDescriptor = $convert.base64Decode(
    'CghEZWxpdmVyeRIuCghsb2NhdGlvbhgBIAEoCzISLmFpcmltLm1xLkxvY2F0aW9uUghsb2NhdG'
    'lvbhInCg9zdWJzY3JpcHRpb25faWQYAiABKAlSDnN1YnNjcmlwdGlvbklkEhkKCGV2ZW50X2lk'
    'GAMgASgJUgdldmVudElkEi0KBXN0YXRlGAQgASgOMhcuYWlyaW0ubXEuRGVsaXZlcnlTdGF0ZV'
    'IFc3RhdGUSGgoIYXR0ZW1wdHMYBSABKA1SCGF0dGVtcHRzEicKEG5leHRfcmV0cnlfYXRfbXMY'
    'BiABKANSDW5leHRSZXRyeUF0TXMSMwoKbGFzdF9lcnJvchgHIAEoCzIULmFpcmltLmNvbW1vbi'
    '5TdGF0dXNSCWxhc3RFcnJvchIfCgtvd25lcl9lcG9jaBgIIAEoBFIKb3duZXJFcG9jaA==');

@$core.Deprecated('Use partitionStatsDescriptor instead')
const PartitionStats$json = {
  '1': 'PartitionStats',
  '2': [
    {'1': 'partition', '3': 1, '4': 1, '5': 13, '10': 'partition'},
    {'1': 'next_offset', '3': 2, '4': 1, '5': 4, '10': 'nextOffset'},
    {
      '1': 'completed_through',
      '3': 3,
      '4': 1,
      '5': 4,
      '10': 'completedThrough'
    },
    {'1': 'has_completed', '3': 4, '4': 1, '5': 8, '10': 'hasCompleted'},
    {'1': 'pending', '3': 5, '4': 1, '5': 4, '10': 'pending'},
    {'1': 'inflight', '3': 6, '4': 1, '5': 4, '10': 'inflight'},
    {'1': 'retry', '3': 7, '4': 1, '5': 4, '10': 'retry'},
    {'1': 'blocked', '3': 8, '4': 1, '5': 4, '10': 'blocked'},
    {
      '1': 'completed_out_of_order',
      '3': 9,
      '4': 1,
      '5': 4,
      '10': 'completedOutOfOrder'
    },
    {
      '1': 'oldest_pending_at_ms',
      '3': 10,
      '4': 1,
      '5': 3,
      '10': 'oldestPendingAtMs'
    },
    {'1': 'subscription_id', '3': 11, '4': 1, '5': 9, '10': 'subscriptionId'},
    {'1': 'base_offset', '3': 12, '4': 1, '5': 4, '10': 'baseOffset'},
  ],
};

/// Descriptor for `PartitionStats`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List partitionStatsDescriptor = $convert.base64Decode(
    'Cg5QYXJ0aXRpb25TdGF0cxIcCglwYXJ0aXRpb24YASABKA1SCXBhcnRpdGlvbhIfCgtuZXh0X2'
    '9mZnNldBgCIAEoBFIKbmV4dE9mZnNldBIrChFjb21wbGV0ZWRfdGhyb3VnaBgDIAEoBFIQY29t'
    'cGxldGVkVGhyb3VnaBIjCg1oYXNfY29tcGxldGVkGAQgASgIUgxoYXNDb21wbGV0ZWQSGAoHcG'
    'VuZGluZxgFIAEoBFIHcGVuZGluZxIaCghpbmZsaWdodBgGIAEoBFIIaW5mbGlnaHQSFAoFcmV0'
    'cnkYByABKARSBXJldHJ5EhgKB2Jsb2NrZWQYCCABKARSB2Jsb2NrZWQSMwoWY29tcGxldGVkX2'
    '91dF9vZl9vcmRlchgJIAEoBFITY29tcGxldGVkT3V0T2ZPcmRlchIvChRvbGRlc3RfcGVuZGlu'
    'Z19hdF9tcxgKIAEoA1IRb2xkZXN0UGVuZGluZ0F0TXMSJwoPc3Vic2NyaXB0aW9uX2lkGAsgAS'
    'gJUg5zdWJzY3JpcHRpb25JZBIfCgtiYXNlX29mZnNldBgMIAEoBFIKYmFzZU9mZnNldA==');

@$core.Deprecated('Use nodeDescriptor instead')
const Node$json = {
  '1': 'Node',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'ready', '3': 2, '4': 1, '5': 8, '10': 'ready'},
    {'1': 'draining', '3': 3, '4': 1, '5': 8, '10': 'draining'},
    {'1': 'applied_version', '3': 4, '4': 1, '5': 4, '10': 'appliedVersion'},
    {'1': 'owner_epoch', '3': 5, '4': 1, '5': 4, '10': 'ownerEpoch'},
    {'1': 'inflight', '3': 6, '4': 1, '5': 4, '10': 'inflight'},
    {'1': 'error', '3': 7, '4': 1, '5': 9, '10': 'error'},
  ],
};

/// Descriptor for `Node`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List nodeDescriptor = $convert.base64Decode(
    'CgROb2RlEg4KAmlkGAEgASgJUgJpZBIUCgVyZWFkeRgCIAEoCFIFcmVhZHkSGgoIZHJhaW5pbm'
    'cYAyABKAhSCGRyYWluaW5nEicKD2FwcGxpZWRfdmVyc2lvbhgEIAEoBFIOYXBwbGllZFZlcnNp'
    'b24SHwoLb3duZXJfZXBvY2gYBSABKARSCm93bmVyRXBvY2gSGgoIaW5mbGlnaHQYBiABKARSCG'
    'luZmxpZ2h0EhQKBWVycm9yGAcgASgJUgVlcnJvcg==');

@$core.Deprecated('Use operationDescriptor instead')
const Operation$json = {
  '1': 'Operation',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'action', '3': 2, '4': 1, '5': 9, '10': 'action'},
    {'1': 'actor', '3': 3, '4': 1, '5': 9, '10': 'actor'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'target', '3': 5, '4': 1, '5': 9, '10': 'target'},
    {'1': 'state', '3': 6, '4': 1, '5': 9, '10': 'state'},
    {'1': 'created_at_ms', '3': 7, '4': 1, '5': 3, '10': 'createdAtMs'},
    {
      '1': 'headers',
      '3': 8,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.HeaderKeyValue',
      '10': 'headers'
    },
    {'1': 'request_hash', '3': 9, '4': 1, '5': 12, '10': 'requestHash'},
    {'1': 'config_version', '3': 10, '4': 1, '5': 4, '10': 'configVersion'},
    {'1': 'partitions', '3': 11, '4': 3, '5': 13, '10': 'partitions'},
  ],
};

/// Descriptor for `Operation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List operationDescriptor = $convert.base64Decode(
    'CglPcGVyYXRpb24SDgoCaWQYASABKAlSAmlkEhYKBmFjdGlvbhgCIAEoCVIGYWN0aW9uEhQKBW'
    'FjdG9yGAMgASgJUgVhY3RvchIWCgZyZWFzb24YBCABKAlSBnJlYXNvbhIWCgZ0YXJnZXQYBSAB'
    'KAlSBnRhcmdldBIUCgVzdGF0ZRgGIAEoCVIFc3RhdGUSIgoNY3JlYXRlZF9hdF9tcxgHIAEoA1'
    'ILY3JlYXRlZEF0TXMSMgoHaGVhZGVycxgIIAMoCzIYLmFpcmltLm1xLkhlYWRlcktleVZhbHVl'
    'UgdoZWFkZXJzEiEKDHJlcXVlc3RfaGFzaBgJIAEoDFILcmVxdWVzdEhhc2gSJQoOY29uZmlnX3'
    'ZlcnNpb24YCiABKARSDWNvbmZpZ1ZlcnNpb24SHgoKcGFydGl0aW9ucxgLIAMoDVIKcGFydGl0'
    'aW9ucw==');

@$core.Deprecated('Use adminRequestDescriptor instead')
const AdminRequest$json = {
  '1': 'AdminRequest',
  '2': [
    {'1': 'topic', '3': 1, '4': 1, '5': 9, '10': 'topic'},
    {'1': 'subscription_id', '3': 2, '4': 1, '5': 9, '10': 'subscriptionId'},
    {
      '1': 'topic_config',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.mq.Topic',
      '10': 'topicConfig'
    },
    {
      '1': 'subscription_config',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.airim.mq.Subscription',
      '10': 'subscriptionConfig'
    },
    {'1': 'expected_version', '3': 5, '4': 1, '5': 4, '10': 'expectedVersion'},
    {'1': 'operation_id', '3': 6, '4': 1, '5': 9, '10': 'operationId'},
    {'1': 'reason', '3': 7, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'partitions', '3': 8, '4': 3, '5': 13, '10': 'partitions'},
    {'1': 'partition', '3': 9, '4': 1, '5': 13, '10': 'partition'},
    {'1': 'offset', '3': 10, '4': 1, '5': 4, '10': 'offset'},
    {'1': 'page_size', '3': 11, '4': 1, '5': 13, '10': 'pageSize'},
    {'1': 'page_token', '3': 12, '4': 1, '5': 9, '10': 'pageToken'},
    {'1': 'node_id', '3': 13, '4': 1, '5': 9, '10': 'nodeId'},
    {
      '1': 'replay_ranges',
      '3': 14,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.ReplayRange',
      '10': 'replayRanges'
    },
    {
      '1': 'replay_subscription_id',
      '3': 15,
      '4': 1,
      '5': 9,
      '10': 'replaySubscriptionId'
    },
  ],
};

/// Descriptor for `AdminRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminRequestDescriptor = $convert.base64Decode(
    'CgxBZG1pblJlcXVlc3QSFAoFdG9waWMYASABKAlSBXRvcGljEicKD3N1YnNjcmlwdGlvbl9pZB'
    'gCIAEoCVIOc3Vic2NyaXB0aW9uSWQSMgoMdG9waWNfY29uZmlnGAMgASgLMg8uYWlyaW0ubXEu'
    'VG9waWNSC3RvcGljQ29uZmlnEkcKE3N1YnNjcmlwdGlvbl9jb25maWcYBCABKAsyFi5haXJpbS'
    '5tcS5TdWJzY3JpcHRpb25SEnN1YnNjcmlwdGlvbkNvbmZpZxIpChBleHBlY3RlZF92ZXJzaW9u'
    'GAUgASgEUg9leHBlY3RlZFZlcnNpb24SIQoMb3BlcmF0aW9uX2lkGAYgASgJUgtvcGVyYXRpb2'
    '5JZBIWCgZyZWFzb24YByABKAlSBnJlYXNvbhIeCgpwYXJ0aXRpb25zGAggAygNUgpwYXJ0aXRp'
    'b25zEhwKCXBhcnRpdGlvbhgJIAEoDVIJcGFydGl0aW9uEhYKBm9mZnNldBgKIAEoBFIGb2Zmc2'
    'V0EhsKCXBhZ2Vfc2l6ZRgLIAEoDVIIcGFnZVNpemUSHQoKcGFnZV90b2tlbhgMIAEoCVIJcGFn'
    'ZVRva2VuEhcKB25vZGVfaWQYDSABKAlSBm5vZGVJZBI6Cg1yZXBsYXlfcmFuZ2VzGA4gAygLMh'
    'UuYWlyaW0ubXEuUmVwbGF5UmFuZ2VSDHJlcGxheVJhbmdlcxI0ChZyZXBsYXlfc3Vic2NyaXB0'
    'aW9uX2lkGA8gASgJUhRyZXBsYXlTdWJzY3JpcHRpb25JZA==');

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
    {
      '1': 'topics',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Topic',
      '10': 'topics'
    },
    {
      '1': 'subscriptions',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Subscription',
      '10': 'subscriptions'
    },
    {
      '1': 'messages',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Message',
      '10': 'messages'
    },
    {
      '1': 'deliveries',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Delivery',
      '10': 'deliveries'
    },
    {
      '1': 'partitions',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.PartitionStats',
      '10': 'partitions'
    },
    {
      '1': 'nodes',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Node',
      '10': 'nodes'
    },
    {
      '1': 'operations',
      '3': 8,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Operation',
      '10': 'operations'
    },
    {'1': 'next_page_token', '3': 9, '4': 1, '5': 9, '10': 'nextPageToken'},
    {'1': 'desired_version', '3': 10, '4': 1, '5': 4, '10': 'desiredVersion'},
    {'1': 'applied_version', '3': 11, '4': 1, '5': 4, '10': 'appliedVersion'},
    {'1': 'stored_bytes', '3': 12, '4': 1, '5': 4, '10': 'storedBytes'},
    {'1': 'collected_at_ms', '3': 13, '4': 1, '5': 3, '10': 'collectedAtMs'},
    {'1': 'complete', '3': 14, '4': 1, '5': 8, '10': 'complete'},
  ],
};

/// Descriptor for `AdminResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminResponseDescriptor = $convert.base64Decode(
    'Cg1BZG1pblJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dXNSBn'
    'N0YXR1cxInCgZ0b3BpY3MYAiADKAsyDy5haXJpbS5tcS5Ub3BpY1IGdG9waWNzEjwKDXN1YnNj'
    'cmlwdGlvbnMYAyADKAsyFi5haXJpbS5tcS5TdWJzY3JpcHRpb25SDXN1YnNjcmlwdGlvbnMSLQ'
    'oIbWVzc2FnZXMYBCADKAsyES5haXJpbS5tcS5NZXNzYWdlUghtZXNzYWdlcxIyCgpkZWxpdmVy'
    'aWVzGAUgAygLMhIuYWlyaW0ubXEuRGVsaXZlcnlSCmRlbGl2ZXJpZXMSOAoKcGFydGl0aW9ucx'
    'gGIAMoCzIYLmFpcmltLm1xLlBhcnRpdGlvblN0YXRzUgpwYXJ0aXRpb25zEiQKBW5vZGVzGAcg'
    'AygLMg4uYWlyaW0ubXEuTm9kZVIFbm9kZXMSMwoKb3BlcmF0aW9ucxgIIAMoCzITLmFpcmltLm'
    '1xLk9wZXJhdGlvblIKb3BlcmF0aW9ucxImCg9uZXh0X3BhZ2VfdG9rZW4YCSABKAlSDW5leHRQ'
    'YWdlVG9rZW4SJwoPZGVzaXJlZF92ZXJzaW9uGAogASgEUg5kZXNpcmVkVmVyc2lvbhInCg9hcH'
    'BsaWVkX3ZlcnNpb24YCyABKARSDmFwcGxpZWRWZXJzaW9uEiEKDHN0b3JlZF9ieXRlcxgMIAEo'
    'BFILc3RvcmVkQnl0ZXMSJgoPY29sbGVjdGVkX2F0X21zGA0gASgDUg1jb2xsZWN0ZWRBdE1zEh'
    'oKCGNvbXBsZXRlGA4gASgIUghjb21wbGV0ZQ==');

@$core.Deprecated('Use catalogDescriptor instead')
const Catalog$json = {
  '1': 'Catalog',
  '2': [
    {
      '1': 'topics',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Topic',
      '10': 'topics'
    },
    {
      '1': 'subscriptions',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Subscription',
      '10': 'subscriptions'
    },
    {
      '1': 'operations',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.Operation',
      '10': 'operations'
    },
  ],
};

/// Descriptor for `Catalog`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List catalogDescriptor = $convert.base64Decode(
    'CgdDYXRhbG9nEicKBnRvcGljcxgBIAMoCzIPLmFpcmltLm1xLlRvcGljUgZ0b3BpY3MSPAoNc3'
    'Vic2NyaXB0aW9ucxgCIAMoCzIWLmFpcmltLm1xLlN1YnNjcmlwdGlvblINc3Vic2NyaXB0aW9u'
    'cxIzCgpvcGVyYXRpb25zGAMgAygLMhMuYWlyaW0ubXEuT3BlcmF0aW9uUgpvcGVyYXRpb25z');

@$core.Deprecated('Use epochRecordDescriptor instead')
const EpochRecord$json = {
  '1': 'EpochRecord',
  '2': [
    {'1': 'owner_epoch', '3': 1, '4': 1, '5': 4, '10': 'ownerEpoch'},
  ],
};

/// Descriptor for `EpochRecord`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List epochRecordDescriptor = $convert.base64Decode(
    'CgtFcG9jaFJlY29yZBIfCgtvd25lcl9lcG9jaBgBIAEoBFIKb3duZXJFcG9jaA==');

@$core.Deprecated('Use publishIndexDescriptor instead')
const PublishIndex$json = {
  '1': 'PublishIndex',
  '2': [
    {'1': 'hash', '3': 1, '4': 1, '5': 12, '10': 'hash'},
    {
      '1': 'location',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.mq.Location',
      '10': 'location'
    },
  ],
};

/// Descriptor for `PublishIndex`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishIndexDescriptor = $convert.base64Decode(
    'CgxQdWJsaXNoSW5kZXgSEgoEaGFzaBgBIAEoDFIEaGFzaBIuCghsb2NhdGlvbhgCIAEoCzISLm'
    'FpcmltLm1xLkxvY2F0aW9uUghsb2NhdGlvbg==');

@$core.Deprecated('Use stateEntryDescriptor instead')
const StateEntry$json = {
  '1': 'StateEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 12, '10': 'value'},
  ],
};

/// Descriptor for `StateEntry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List stateEntryDescriptor = $convert.base64Decode(
    'CgpTdGF0ZUVudHJ5EhAKA2tleRgBIAEoCVIDa2V5EhQKBXZhbHVlGAIgASgMUgV2YWx1ZQ==');

@$core.Deprecated('Use stateBatchDescriptor instead')
const StateBatch$json = {
  '1': 'StateBatch',
  '2': [
    {
      '1': 'updates',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.mq.StateEntry',
      '10': 'updates'
    },
  ],
};

/// Descriptor for `StateBatch`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List stateBatchDescriptor = $convert.base64Decode(
    'CgpTdGF0ZUJhdGNoEi4KB3VwZGF0ZXMYASADKAsyFC5haXJpbS5tcS5TdGF0ZUVudHJ5Ugd1cG'
    'RhdGVz');

const $core.Map<$core.String, $core.dynamic> mqServiceBase$json = {
  '1': 'mq',
  '2': [
    {
      '1': 'Publish',
      '2': '.airim.mq.PublishRequest',
      '3': '.airim.mq.PublishResponse',
      '4': {}
    },
    {
      '1': 'PublishBatch',
      '2': '.airim.mq.PublishBatchRequest',
      '3': '.airim.mq.PublishBatchResponse',
      '4': {}
    },
    {
      '1': 'CreateTopic',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetTopic',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListTopics',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'UpdateTopic',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'DeleteTopic',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'CreateSubscription',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetSubscription',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListSubscriptions',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'UpdateSubscription',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'DeleteSubscription',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetTopicStats',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListPartitions',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetSubscriptionStats',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListDeliveries',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetDelivery',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetMessage',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListMessages',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'PausePublish',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ResumePublish',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'PauseDelivery',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ResumeDelivery',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'RetryDelivery',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'CreateReplay',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetOperation',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListOperations',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListAdminOperations',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'ListNodes',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'GetNodeStatus',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
    {
      '1': 'DrainNode',
      '2': '.airim.mq.AdminRequest',
      '3': '.airim.mq.AdminResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use mqServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    mqServiceBase$messageJson = {
  '.airim.mq.PublishRequest': PublishRequest$json,
  '.airim.mq.Message': Message$json,
  '.airim.mq.HeaderKeyValue': HeaderKeyValue$json,
  '.airim.mq.PublishResponse': PublishResponse$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.mq.Location': Location$json,
  '.airim.mq.PublishBatchRequest': PublishBatchRequest$json,
  '.airim.mq.PublishBatchResponse': PublishBatchResponse$json,
  '.airim.mq.AdminRequest': AdminRequest$json,
  '.airim.mq.Topic': Topic$json,
  '.airim.mq.Subscription': Subscription$json,
  '.airim.mq.ReplayRange': ReplayRange$json,
  '.airim.mq.AdminResponse': AdminResponse$json,
  '.airim.mq.Delivery': Delivery$json,
  '.airim.mq.PartitionStats': PartitionStats$json,
  '.airim.mq.Node': Node$json,
  '.airim.mq.Operation': Operation$json,
};

/// Descriptor for `mq`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List mqServiceDescriptor = $convert.base64Decode(
    'CgJtcRJECgdQdWJsaXNoEhguYWlyaW0ubXEuUHVibGlzaFJlcXVlc3QaGS5haXJpbS5tcS5QdW'
    'JsaXNoUmVzcG9uc2UiBNDzGAESUwoMUHVibGlzaEJhdGNoEh0uYWlyaW0ubXEuUHVibGlzaEJh'
    'dGNoUmVxdWVzdBoeLmFpcmltLm1xLlB1Ymxpc2hCYXRjaFJlc3BvbnNlIgTQ8xgBEkQKC0NyZW'
    'F0ZVRvcGljEhYuYWlyaW0ubXEuQWRtaW5SZXF1ZXN0GhcuYWlyaW0ubXEuQWRtaW5SZXNwb25z'
    'ZSIE0PMYARJBCghHZXRUb3BpYxIWLmFpcmltLm1xLkFkbWluUmVxdWVzdBoXLmFpcmltLm1xLk'
    'FkbWluUmVzcG9uc2UiBNDzGAESQwoKTGlzdFRvcGljcxIWLmFpcmltLm1xLkFkbWluUmVxdWVz'
    'dBoXLmFpcmltLm1xLkFkbWluUmVzcG9uc2UiBNDzGAESRAoLVXBkYXRlVG9waWMSFi5haXJpbS'
    '5tcS5BZG1pblJlcXVlc3QaFy5haXJpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgBEkQKC0RlbGV0'
    'ZVRvcGljEhYuYWlyaW0ubXEuQWRtaW5SZXF1ZXN0GhcuYWlyaW0ubXEuQWRtaW5SZXNwb25zZS'
    'IE0PMYARJLChJDcmVhdGVTdWJzY3JpcHRpb24SFi5haXJpbS5tcS5BZG1pblJlcXVlc3QaFy5h'
    'aXJpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgBEkgKD0dldFN1YnNjcmlwdGlvbhIWLmFpcmltLm'
    '1xLkFkbWluUmVxdWVzdBoXLmFpcmltLm1xLkFkbWluUmVzcG9uc2UiBNDzGAESSgoRTGlzdFN1'
    'YnNjcmlwdGlvbnMSFi5haXJpbS5tcS5BZG1pblJlcXVlc3QaFy5haXJpbS5tcS5BZG1pblJlc3'
    'BvbnNlIgTQ8xgBEksKElVwZGF0ZVN1YnNjcmlwdGlvbhIWLmFpcmltLm1xLkFkbWluUmVxdWVz'
    'dBoXLmFpcmltLm1xLkFkbWluUmVzcG9uc2UiBNDzGAESSwoSRGVsZXRlU3Vic2NyaXB0aW9uEh'
    'YuYWlyaW0ubXEuQWRtaW5SZXF1ZXN0GhcuYWlyaW0ubXEuQWRtaW5SZXNwb25zZSIE0PMYARJG'
    'Cg1HZXRUb3BpY1N0YXRzEhYuYWlyaW0ubXEuQWRtaW5SZXF1ZXN0GhcuYWlyaW0ubXEuQWRtaW'
    '5SZXNwb25zZSIE0PMYARJHCg5MaXN0UGFydGl0aW9ucxIWLmFpcmltLm1xLkFkbWluUmVxdWVz'
    'dBoXLmFpcmltLm1xLkFkbWluUmVzcG9uc2UiBNDzGAESTQoUR2V0U3Vic2NyaXB0aW9uU3RhdH'
    'MSFi5haXJpbS5tcS5BZG1pblJlcXVlc3QaFy5haXJpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgB'
    'EkcKDkxpc3REZWxpdmVyaWVzEhYuYWlyaW0ubXEuQWRtaW5SZXF1ZXN0GhcuYWlyaW0ubXEuQW'
    'RtaW5SZXNwb25zZSIE0PMYARJECgtHZXREZWxpdmVyeRIWLmFpcmltLm1xLkFkbWluUmVxdWVz'
    'dBoXLmFpcmltLm1xLkFkbWluUmVzcG9uc2UiBNDzGAESQwoKR2V0TWVzc2FnZRIWLmFpcmltLm'
    '1xLkFkbWluUmVxdWVzdBoXLmFpcmltLm1xLkFkbWluUmVzcG9uc2UiBNDzGAESRQoMTGlzdE1l'
    'c3NhZ2VzEhYuYWlyaW0ubXEuQWRtaW5SZXF1ZXN0GhcuYWlyaW0ubXEuQWRtaW5SZXNwb25zZS'
    'IE0PMYARJFCgxQYXVzZVB1Ymxpc2gSFi5haXJpbS5tcS5BZG1pblJlcXVlc3QaFy5haXJpbS5t'
    'cS5BZG1pblJlc3BvbnNlIgTQ8xgBEkYKDVJlc3VtZVB1Ymxpc2gSFi5haXJpbS5tcS5BZG1pbl'
    'JlcXVlc3QaFy5haXJpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgBEkYKDVBhdXNlRGVsaXZlcnkS'
    'Fi5haXJpbS5tcS5BZG1pblJlcXVlc3QaFy5haXJpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgBEk'
    'cKDlJlc3VtZURlbGl2ZXJ5EhYuYWlyaW0ubXEuQWRtaW5SZXF1ZXN0GhcuYWlyaW0ubXEuQWRt'
    'aW5SZXNwb25zZSIE0PMYARJGCg1SZXRyeURlbGl2ZXJ5EhYuYWlyaW0ubXEuQWRtaW5SZXF1ZX'
    'N0GhcuYWlyaW0ubXEuQWRtaW5SZXNwb25zZSIE0PMYARJFCgxDcmVhdGVSZXBsYXkSFi5haXJp'
    'bS5tcS5BZG1pblJlcXVlc3QaFy5haXJpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgBEkUKDEdldE'
    '9wZXJhdGlvbhIWLmFpcmltLm1xLkFkbWluUmVxdWVzdBoXLmFpcmltLm1xLkFkbWluUmVzcG9u'
    'c2UiBNDzGAESRwoOTGlzdE9wZXJhdGlvbnMSFi5haXJpbS5tcS5BZG1pblJlcXVlc3QaFy5haX'
    'JpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgBEkwKE0xpc3RBZG1pbk9wZXJhdGlvbnMSFi5haXJp'
    'bS5tcS5BZG1pblJlcXVlc3QaFy5haXJpbS5tcS5BZG1pblJlc3BvbnNlIgTQ8xgBEkIKCUxpc3'
    'ROb2RlcxIWLmFpcmltLm1xLkFkbWluUmVxdWVzdBoXLmFpcmltLm1xLkFkbWluUmVzcG9uc2Ui'
    'BNDzGAESRgoNR2V0Tm9kZVN0YXR1cxIWLmFpcmltLm1xLkFkbWluUmVxdWVzdBoXLmFpcmltLm'
    '1xLkFkbWluUmVzcG9uc2UiBNDzGAESQgoJRHJhaW5Ob2RlEhYuYWlyaW0ubXEuQWRtaW5SZXF1'
    'ZXN0GhcuYWlyaW0ubXEuQWRtaW5SZXNwb25zZSIE0PMYARoE6PMYAQ==');
