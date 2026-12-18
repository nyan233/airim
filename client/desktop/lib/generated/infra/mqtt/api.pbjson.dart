// This is a generated file - do not edit.
//
// Generated from infra/mqtt/api.proto.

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
import 'events.pbjson.dart' as $1;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'MQTT_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'MQTT_INVALID_ARGUMENT', '2': 10001},
    {'1': 'MQTT_NOT_FOUND', '2': 10002},
    {'1': 'MQTT_FORBIDDEN', '2': 10003},
    {'1': 'MQTT_DEVICE_INACTIVE', '2': 10004},
    {'1': 'MQTT_AUTH_FAILED', '2': 10005},
    {'1': 'MQTT_REPLAY', '2': 10006},
    {'1': 'MQTT_OFFLINE', '2': 10007},
    {'1': 'MQTT_BUSY', '2': 10008},
    {'1': 'MQTT_VERSION_CONFLICT', '2': 10009},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['MQTT_SUCCESS', 'MQTT_SYSTEM_ERROR'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSHwobTVFUVF9FUlJPUl9DT0RFX1VOU1BFQ0lGSUVEEAASGgoVTVFUVF9JTl'
    'ZBTElEX0FSR1VNRU5UEJFOEhMKDk1RVFRfTk9UX0ZPVU5EEJJOEhMKDk1RVFRfRk9SQklEREVO'
    'EJNOEhkKFE1RVFRfREVWSUNFX0lOQUNUSVZFEJROEhUKEE1RVFRfQVVUSF9GQUlMRUQQlU4SEA'
    'oLTVFUVF9SRVBMQVkQlk4SEQoMTVFUVF9PRkZMSU5FEJdOEg4KCU1RVFRfQlVTWRCYThIaChVN'
    'UVRUX1ZFUlNJT05fQ09ORkxJQ1QQmU4iFgj///////////8BEP///////////wEqDE1RVFRfU1'
    'VDQ0VTUyoRTVFUVF9TWVNURU1fRVJST1I=');

@$core.Deprecated('Use deviceStatusDescriptor instead')
const DeviceStatus$json = {
  '1': 'DeviceStatus',
  '2': [
    {'1': 'DEVICE_UNSPECIFIED', '2': 0},
    {'1': 'DEVICE_ACTIVE', '2': 1},
    {'1': 'DEVICE_REVOKED', '2': 2},
    {'1': 'DEVICE_UNREGISTERED', '2': 3},
  ],
};

/// Descriptor for `DeviceStatus`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deviceStatusDescriptor = $convert.base64Decode(
    'CgxEZXZpY2VTdGF0dXMSFgoSREVWSUNFX1VOU1BFQ0lGSUVEEAASEQoNREVWSUNFX0FDVElWRR'
    'ABEhIKDkRFVklDRV9SRVZPS0VEEAISFwoTREVWSUNFX1VOUkVHSVNURVJFRBAD');

@$core.Deprecated('Use deviceDescriptor instead')
const Device$json = {
  '1': 'Device',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 3, '10': 'userId'},
    {
      '1': 'status',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.airim.infra.mqtt.DeviceStatus',
      '10': 'status'
    },
    {'1': 'key_version', '3': 4, '4': 1, '5': 3, '10': 'keyVersion'},
    {'1': 'online', '3': 5, '4': 1, '5': 8, '10': 'online'},
    {'1': 'connection_id', '3': 6, '4': 1, '5': 9, '10': 'connectionId'},
    {'1': 'node_id', '3': 7, '4': 1, '5': 9, '10': 'nodeId'},
    {'1': 'presence_version', '3': 8, '4': 1, '5': 3, '10': 'presenceVersion'},
    {'1': 'created_at_ms', '3': 9, '4': 1, '5': 3, '10': 'createdAtMs'},
    {'1': 'updated_at_ms', '3': 10, '4': 1, '5': 3, '10': 'updatedAtMs'},
    {'1': 'last_seen_at_ms', '3': 11, '4': 1, '5': 3, '10': 'lastSeenAtMs'},
  ],
};

/// Descriptor for `Device`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceDescriptor = $convert.base64Decode(
    'CgZEZXZpY2USGwoJZGV2aWNlX2lkGAEgASgJUghkZXZpY2VJZBIXCgd1c2VyX2lkGAIgASgDUg'
    'Z1c2VySWQSNgoGc3RhdHVzGAMgASgOMh4uYWlyaW0uaW5mcmEubXF0dC5EZXZpY2VTdGF0dXNS'
    'BnN0YXR1cxIfCgtrZXlfdmVyc2lvbhgEIAEoA1IKa2V5VmVyc2lvbhIWCgZvbmxpbmUYBSABKA'
    'hSBm9ubGluZRIjCg1jb25uZWN0aW9uX2lkGAYgASgJUgxjb25uZWN0aW9uSWQSFwoHbm9kZV9p'
    'ZBgHIAEoCVIGbm9kZUlkEikKEHByZXNlbmNlX3ZlcnNpb24YCCABKANSD3ByZXNlbmNlVmVyc2'
    'lvbhIiCg1jcmVhdGVkX2F0X21zGAkgASgDUgtjcmVhdGVkQXRNcxIiCg11cGRhdGVkX2F0X21z'
    'GAogASgDUgt1cGRhdGVkQXRNcxIlCg9sYXN0X3NlZW5fYXRfbXMYCyABKANSDGxhc3RTZWVuQX'
    'RNcw==');

@$core.Deprecated('Use registerRequestDescriptor instead')
const RegisterRequest$json = {
  '1': 'RegisterRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'registration_id', '3': 2, '4': 1, '5': 9, '10': 'registrationId'},
  ],
};

/// Descriptor for `RegisterRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List registerRequestDescriptor = $convert.base64Decode(
    'Cg9SZWdpc3RlclJlcXVlc3QSFwoHdXNlcl9pZBgBIAEoA1IGdXNlcklkEicKD3JlZ2lzdHJhdG'
    'lvbl9pZBgCIAEoCVIOcmVnaXN0cmF0aW9uSWQ=');

@$core.Deprecated('Use registerResponseDescriptor instead')
const RegisterResponse$json = {
  '1': 'RegisterResponse',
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
      '1': 'device',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.mqtt.Device',
      '10': 'device'
    },
    {'1': 'device_key', '3': 3, '4': 1, '5': 9, '10': 'deviceKey'},
    {'1': 'topic', '3': 4, '4': 1, '5': 9, '10': 'topic'},
  ],
};

/// Descriptor for `RegisterResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List registerResponseDescriptor = $convert.base64Decode(
    'ChBSZWdpc3RlclJlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dX'
    'NSBnN0YXR1cxIwCgZkZXZpY2UYAiABKAsyGC5haXJpbS5pbmZyYS5tcXR0LkRldmljZVIGZGV2'
    'aWNlEh0KCmRldmljZV9rZXkYAyABKAlSCWRldmljZUtleRIUCgV0b3BpYxgEIAEoCVIFdG9waW'
    'M=');

@$core.Deprecated('Use deviceRequestDescriptor instead')
const DeviceRequest$json = {
  '1': 'DeviceRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_id', '3': 2, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'connection_id', '3': 3, '4': 1, '5': 9, '10': 'connectionId'},
  ],
};

/// Descriptor for `DeviceRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceRequestDescriptor = $convert.base64Decode(
    'Cg1EZXZpY2VSZXF1ZXN0EhcKB3VzZXJfaWQYASABKANSBnVzZXJJZBIbCglkZXZpY2VfaWQYAi'
    'ABKAlSCGRldmljZUlkEiMKDWNvbm5lY3Rpb25faWQYAyABKAlSDGNvbm5lY3Rpb25JZA==');

@$core.Deprecated('Use deviceResponseDescriptor instead')
const DeviceResponse$json = {
  '1': 'DeviceResponse',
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
      '1': 'device',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.mqtt.Device',
      '10': 'device'
    },
  ],
};

/// Descriptor for `DeviceResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deviceResponseDescriptor = $convert.base64Decode(
    'Cg5EZXZpY2VSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUg'
    'ZzdGF0dXMSMAoGZGV2aWNlGAIgASgLMhguYWlyaW0uaW5mcmEubXF0dC5EZXZpY2VSBmRldmlj'
    'ZQ==');

@$core.Deprecated('Use listDevicesRequestDescriptor instead')
const ListDevicesRequest$json = {
  '1': 'ListDevicesRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'after_device_id', '3': 2, '4': 1, '5': 9, '10': 'afterDeviceId'},
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
    {'1': 'refresh', '3': 4, '4': 1, '5': 8, '10': 'refresh'},
    {'1': 'online', '3': 5, '4': 1, '5': 8, '9': 0, '10': 'online', '17': true},
  ],
  '8': [
    {'1': '_online'},
  ],
};

/// Descriptor for `ListDevicesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listDevicesRequestDescriptor = $convert.base64Decode(
    'ChJMaXN0RGV2aWNlc1JlcXVlc3QSFwoHdXNlcl9pZBgBIAEoA1IGdXNlcklkEiYKD2FmdGVyX2'
    'RldmljZV9pZBgCIAEoCVINYWZ0ZXJEZXZpY2VJZBIUCgVsaW1pdBgDIAEoDVIFbGltaXQSGAoH'
    'cmVmcmVzaBgEIAEoCFIHcmVmcmVzaBIbCgZvbmxpbmUYBSABKAhIAFIGb25saW5liAEBQgkKB1'
    '9vbmxpbmU=');

@$core.Deprecated('Use listDevicesResponseDescriptor instead')
const ListDevicesResponse$json = {
  '1': 'ListDevicesResponse',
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
      '1': 'devices',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.mqtt.Device',
      '10': 'devices'
    },
    {
      '1': 'next_after_device_id',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'nextAfterDeviceId'
    },
  ],
};

/// Descriptor for `ListDevicesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listDevicesResponseDescriptor = $convert.base64Decode(
    'ChNMaXN0RGV2aWNlc1Jlc3BvbnNlEiwKBnN0YXR1cxgBIAEoCzIULmFpcmltLmNvbW1vbi5TdG'
    'F0dXNSBnN0YXR1cxIyCgdkZXZpY2VzGAIgAygLMhguYWlyaW0uaW5mcmEubXF0dC5EZXZpY2VS'
    'B2RldmljZXMSLwoUbmV4dF9hZnRlcl9kZXZpY2VfaWQYAyABKAlSEW5leHRBZnRlckRldmljZU'
    'lk');

@$core.Deprecated('Use batchListDevicesRequestDescriptor instead')
const BatchListDevicesRequest$json = {
  '1': 'BatchListDevicesRequest',
  '2': [
    {'1': 'user_ids', '3': 1, '4': 3, '5': 3, '10': 'userIds'},
    {'1': 'online', '3': 2, '4': 1, '5': 8, '9': 0, '10': 'online', '17': true},
    {'1': 'refresh', '3': 3, '4': 1, '5': 8, '10': 'refresh'},
    {'1': 'limit', '3': 4, '4': 1, '5': 13, '10': 'limit'},
    {
      '1': 'after_device_ids',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.mqtt.BatchListDevicesRequest.AfterDeviceIdsEntry',
      '10': 'afterDeviceIds'
    },
  ],
  '3': [BatchListDevicesRequest_AfterDeviceIdsEntry$json],
  '8': [
    {'1': '_online'},
  ],
};

@$core.Deprecated('Use batchListDevicesRequestDescriptor instead')
const BatchListDevicesRequest_AfterDeviceIdsEntry$json = {
  '1': 'AfterDeviceIdsEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 3, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `BatchListDevicesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List batchListDevicesRequestDescriptor = $convert.base64Decode(
    'ChdCYXRjaExpc3REZXZpY2VzUmVxdWVzdBIZCgh1c2VyX2lkcxgBIAMoA1IHdXNlcklkcxIbCg'
    'ZvbmxpbmUYAiABKAhIAFIGb25saW5liAEBEhgKB3JlZnJlc2gYAyABKAhSB3JlZnJlc2gSFAoF'
    'bGltaXQYBCABKA1SBWxpbWl0EmcKEGFmdGVyX2RldmljZV9pZHMYBSADKAsyPS5haXJpbS5pbm'
    'ZyYS5tcXR0LkJhdGNoTGlzdERldmljZXNSZXF1ZXN0LkFmdGVyRGV2aWNlSWRzRW50cnlSDmFm'
    'dGVyRGV2aWNlSWRzGkEKE0FmdGVyRGV2aWNlSWRzRW50cnkSEAoDa2V5GAEgASgDUgNrZXkSFA'
    'oFdmFsdWUYAiABKAlSBXZhbHVlOgI4AUIJCgdfb25saW5l');

@$core.Deprecated('Use devicePageDescriptor instead')
const DevicePage$json = {
  '1': 'DevicePage',
  '2': [
    {
      '1': 'devices',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.mqtt.Device',
      '10': 'devices'
    },
    {
      '1': 'next_after_device_id',
      '3': 2,
      '4': 1,
      '5': 9,
      '10': 'nextAfterDeviceId'
    },
  ],
};

/// Descriptor for `DevicePage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List devicePageDescriptor = $convert.base64Decode(
    'CgpEZXZpY2VQYWdlEjIKB2RldmljZXMYASADKAsyGC5haXJpbS5pbmZyYS5tcXR0LkRldmljZV'
    'IHZGV2aWNlcxIvChRuZXh0X2FmdGVyX2RldmljZV9pZBgCIAEoCVIRbmV4dEFmdGVyRGV2aWNl'
    'SWQ=');

@$core.Deprecated('Use batchListDevicesResponseDescriptor instead')
const BatchListDevicesResponse$json = {
  '1': 'BatchListDevicesResponse',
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
      '6': '.airim.infra.mqtt.BatchListDevicesResponse.UsersEntry',
      '10': 'users'
    },
  ],
  '3': [BatchListDevicesResponse_UsersEntry$json],
};

@$core.Deprecated('Use batchListDevicesResponseDescriptor instead')
const BatchListDevicesResponse_UsersEntry$json = {
  '1': 'UsersEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 3, '10': 'key'},
    {
      '1': 'value',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.mqtt.DevicePage',
      '10': 'value'
    },
  ],
  '7': {'7': true},
};

/// Descriptor for `BatchListDevicesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List batchListDevicesResponseDescriptor = $convert.base64Decode(
    'ChhCYXRjaExpc3REZXZpY2VzUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW'
    '9uLlN0YXR1c1IGc3RhdHVzEksKBXVzZXJzGAIgAygLMjUuYWlyaW0uaW5mcmEubXF0dC5CYXRj'
    'aExpc3REZXZpY2VzUmVzcG9uc2UuVXNlcnNFbnRyeVIFdXNlcnMaVgoKVXNlcnNFbnRyeRIQCg'
    'NrZXkYASABKANSA2tleRIyCgV2YWx1ZRgCIAEoCzIcLmFpcmltLmluZnJhLm1xdHQuRGV2aWNl'
    'UGFnZVIFdmFsdWU6AjgB');

@$core.Deprecated('Use notificationDescriptor instead')
const Notification$json = {
  '1': 'Notification',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '10': 'eventId'},
    {'1': 'event_type', '3': 2, '4': 1, '5': 9, '10': 'eventType'},
    {'1': 'schema_version', '3': 3, '4': 1, '5': 13, '10': 'schemaVersion'},
    {'1': 'payload', '3': 4, '4': 1, '5': 12, '10': 'payload'},
    {'1': 'created_at_ms', '3': 5, '4': 1, '5': 3, '10': 'createdAtMs'},
  ],
};

/// Descriptor for `Notification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List notificationDescriptor = $convert.base64Decode(
    'CgxOb3RpZmljYXRpb24SGQoIZXZlbnRfaWQYASABKAlSB2V2ZW50SWQSHQoKZXZlbnRfdHlwZR'
    'gCIAEoCVIJZXZlbnRUeXBlEiUKDnNjaGVtYV92ZXJzaW9uGAMgASgNUg1zY2hlbWFWZXJzaW9u'
    'EhgKB3BheWxvYWQYBCABKAxSB3BheWxvYWQSIgoNY3JlYXRlZF9hdF9tcxgFIAEoA1ILY3JlYX'
    'RlZEF0TXM=');

@$core.Deprecated('Use publishTargetDescriptor instead')
const PublishTarget$json = {
  '1': 'PublishTarget',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '10': 'deviceId'},
    {'1': 'connection_id', '3': 2, '4': 1, '5': 9, '10': 'connectionId'},
  ],
};

/// Descriptor for `PublishTarget`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishTargetDescriptor = $convert.base64Decode(
    'Cg1QdWJsaXNoVGFyZ2V0EhsKCWRldmljZV9pZBgBIAEoCVIIZGV2aWNlSWQSIwoNY29ubmVjdG'
    'lvbl9pZBgCIAEoCVIMY29ubmVjdGlvbklk');

@$core.Deprecated('Use publishRequestDescriptor instead')
const PublishRequest$json = {
  '1': 'PublishRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 3, '10': 'userId'},
    {'1': 'device_ids', '3': 2, '4': 3, '5': 9, '10': 'deviceIds'},
    {
      '1': 'notification',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.mqtt.Notification',
      '10': 'notification'
    },
    {
      '1': 'targets',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.mqtt.PublishTarget',
      '10': 'targets'
    },
  ],
};

/// Descriptor for `PublishRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishRequestDescriptor = $convert.base64Decode(
    'Cg5QdWJsaXNoUmVxdWVzdBIXCgd1c2VyX2lkGAEgASgDUgZ1c2VySWQSHQoKZGV2aWNlX2lkcx'
    'gCIAMoCVIJZGV2aWNlSWRzEkIKDG5vdGlmaWNhdGlvbhgDIAEoCzIeLmFpcmltLmluZnJhLm1x'
    'dHQuTm90aWZpY2F0aW9uUgxub3RpZmljYXRpb24SOQoHdGFyZ2V0cxgEIAMoCzIfLmFpcmltLm'
    'luZnJhLm1xdHQuUHVibGlzaFRhcmdldFIHdGFyZ2V0cw==');

@$core.Deprecated('Use publishResultDescriptor instead')
const PublishResult$json = {
  '1': 'PublishResult',
  '2': [
    {'1': 'device_id', '3': 1, '4': 1, '5': 9, '10': 'deviceId'},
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

/// Descriptor for `PublishResult`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishResultDescriptor = $convert.base64Decode(
    'Cg1QdWJsaXNoUmVzdWx0EhsKCWRldmljZV9pZBgBIAEoCVIIZGV2aWNlSWQSLAoGc3RhdHVzGA'
    'IgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1IGc3RhdHVz');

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
      '1': 'results',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.mqtt.PublishResult',
      '10': 'results'
    },
  ],
};

/// Descriptor for `PublishResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List publishResponseDescriptor = $convert.base64Decode(
    'Cg9QdWJsaXNoUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1'
    'IGc3RhdHVzEjkKB3Jlc3VsdHMYAiADKAsyHy5haXJpbS5pbmZyYS5tcXR0LlB1Ymxpc2hSZXN1'
    'bHRSB3Jlc3VsdHM=');

@$core.Deprecated('Use batchPublishRequestDescriptor instead')
const BatchPublishRequest$json = {
  '1': 'BatchPublishRequest',
  '2': [
    {'1': 'node_id', '3': 1, '4': 1, '5': 9, '10': 'nodeId'},
    {
      '1': 'items',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.mqtt.PublishRequest',
      '10': 'items'
    },
  ],
};

/// Descriptor for `BatchPublishRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List batchPublishRequestDescriptor = $convert.base64Decode(
    'ChNCYXRjaFB1Ymxpc2hSZXF1ZXN0EhcKB25vZGVfaWQYASABKAlSBm5vZGVJZBI2CgVpdGVtcx'
    'gCIAMoCzIgLmFpcmltLmluZnJhLm1xdHQuUHVibGlzaFJlcXVlc3RSBWl0ZW1z');

@$core.Deprecated('Use batchPublishResponseDescriptor instead')
const BatchPublishResponse$json = {
  '1': 'BatchPublishResponse',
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
      '6': '.airim.infra.mqtt.PublishResponse',
      '10': 'items'
    },
  ],
};

/// Descriptor for `BatchPublishResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List batchPublishResponseDescriptor = $convert.base64Decode(
    'ChRCYXRjaFB1Ymxpc2hSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3'
    'RhdHVzUgZzdGF0dXMSNwoFaXRlbXMYAiADKAsyIS5haXJpbS5pbmZyYS5tcXR0LlB1Ymxpc2hS'
    'ZXNwb25zZVIFaXRlbXM=');

@$core.Deprecated('Use nodeStatusRequestDescriptor instead')
const NodeStatusRequest$json = {
  '1': 'NodeStatusRequest',
};

/// Descriptor for `NodeStatusRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List nodeStatusRequestDescriptor =
    $convert.base64Decode('ChFOb2RlU3RhdHVzUmVxdWVzdA==');

@$core.Deprecated('Use nodeStatusResponseDescriptor instead')
const NodeStatusResponse$json = {
  '1': 'NodeStatusResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'ready', '3': 2, '4': 1, '5': 8, '10': 'ready'},
    {'1': 'node_id', '3': 3, '4': 1, '5': 9, '10': 'nodeId'},
    {'1': 'online_devices', '3': 4, '4': 1, '5': 4, '10': 'onlineDevices'},
  ],
  '9': [
    {'1': 5, '2': 6},
    {'1': 6, '2': 7},
  ],
  '10': ['presence_topic', 'presence_partitions'],
};

/// Descriptor for `NodeStatusResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List nodeStatusResponseDescriptor = $convert.base64Decode(
    'ChJOb2RlU3RhdHVzUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YX'
    'R1c1IGc3RhdHVzEhQKBXJlYWR5GAIgASgIUgVyZWFkeRIXCgdub2RlX2lkGAMgASgJUgZub2Rl'
    'SWQSJQoOb25saW5lX2RldmljZXMYBCABKARSDW9ubGluZURldmljZXNKBAgFEAZKBAgGEAdSDn'
    'ByZXNlbmNlX3RvcGljUhNwcmVzZW5jZV9wYXJ0aXRpb25z');

const $core.Map<$core.String, $core.dynamic> mqttServiceBase$json = {
  '1': 'mqtt',
  '2': [
    {
      '1': 'Register',
      '2': '.airim.infra.mqtt.RegisterRequest',
      '3': '.airim.infra.mqtt.RegisterResponse',
      '4': {}
    },
    {
      '1': 'Unregister',
      '2': '.airim.infra.mqtt.DeviceRequest',
      '3': '.airim.infra.mqtt.DeviceResponse',
      '4': {}
    },
    {
      '1': 'RevokeDevice',
      '2': '.airim.infra.mqtt.DeviceRequest',
      '3': '.airim.infra.mqtt.DeviceResponse',
      '4': {}
    },
    {
      '1': 'DisconnectDevice',
      '2': '.airim.infra.mqtt.DeviceRequest',
      '3': '.airim.infra.mqtt.DeviceResponse',
      '4': {}
    },
    {
      '1': 'CloseConnection',
      '2': '.airim.infra.mqtt.ConnectionRef',
      '3': '.airim.infra.mqtt.DeviceResponse',
      '4': {}
    },
    {
      '1': 'ListDevices',
      '2': '.airim.infra.mqtt.ListDevicesRequest',
      '3': '.airim.infra.mqtt.ListDevicesResponse',
      '4': {}
    },
    {
      '1': 'BatchListDevices',
      '2': '.airim.infra.mqtt.BatchListDevicesRequest',
      '3': '.airim.infra.mqtt.BatchListDevicesResponse',
      '4': {}
    },
    {
      '1': 'BatchPublish',
      '2': '.airim.infra.mqtt.BatchPublishRequest',
      '3': '.airim.infra.mqtt.BatchPublishResponse',
      '4': {}
    },
    {
      '1': 'Publish',
      '2': '.airim.infra.mqtt.PublishRequest',
      '3': '.airim.infra.mqtt.PublishResponse',
      '4': {}
    },
    {
      '1': 'GetNodeStatus',
      '2': '.airim.infra.mqtt.NodeStatusRequest',
      '3': '.airim.infra.mqtt.NodeStatusResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use mqttServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    mqttServiceBase$messageJson = {
  '.airim.infra.mqtt.RegisterRequest': RegisterRequest$json,
  '.airim.infra.mqtt.RegisterResponse': RegisterResponse$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.infra.mqtt.Device': Device$json,
  '.airim.infra.mqtt.DeviceRequest': DeviceRequest$json,
  '.airim.infra.mqtt.DeviceResponse': DeviceResponse$json,
  '.airim.infra.mqtt.ConnectionRef': $1.ConnectionRef$json,
  '.airim.infra.mqtt.ListDevicesRequest': ListDevicesRequest$json,
  '.airim.infra.mqtt.ListDevicesResponse': ListDevicesResponse$json,
  '.airim.infra.mqtt.BatchListDevicesRequest': BatchListDevicesRequest$json,
  '.airim.infra.mqtt.BatchListDevicesRequest.AfterDeviceIdsEntry':
      BatchListDevicesRequest_AfterDeviceIdsEntry$json,
  '.airim.infra.mqtt.BatchListDevicesResponse': BatchListDevicesResponse$json,
  '.airim.infra.mqtt.BatchListDevicesResponse.UsersEntry':
      BatchListDevicesResponse_UsersEntry$json,
  '.airim.infra.mqtt.DevicePage': DevicePage$json,
  '.airim.infra.mqtt.BatchPublishRequest': BatchPublishRequest$json,
  '.airim.infra.mqtt.PublishRequest': PublishRequest$json,
  '.airim.infra.mqtt.Notification': Notification$json,
  '.airim.infra.mqtt.PublishTarget': PublishTarget$json,
  '.airim.infra.mqtt.BatchPublishResponse': BatchPublishResponse$json,
  '.airim.infra.mqtt.PublishResponse': PublishResponse$json,
  '.airim.infra.mqtt.PublishResult': PublishResult$json,
  '.airim.infra.mqtt.NodeStatusRequest': NodeStatusRequest$json,
  '.airim.infra.mqtt.NodeStatusResponse': NodeStatusResponse$json,
};

/// Descriptor for `mqtt`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List mqttServiceDescriptor = $convert.base64Decode(
    'CgRtcXR0ElcKCFJlZ2lzdGVyEiEuYWlyaW0uaW5mcmEubXF0dC5SZWdpc3RlclJlcXVlc3QaIi'
    '5haXJpbS5pbmZyYS5tcXR0LlJlZ2lzdGVyUmVzcG9uc2UiBNDzGAESVQoKVW5yZWdpc3RlchIf'
    'LmFpcmltLmluZnJhLm1xdHQuRGV2aWNlUmVxdWVzdBogLmFpcmltLmluZnJhLm1xdHQuRGV2aW'
    'NlUmVzcG9uc2UiBNDzGAESVwoMUmV2b2tlRGV2aWNlEh8uYWlyaW0uaW5mcmEubXF0dC5EZXZp'
    'Y2VSZXF1ZXN0GiAuYWlyaW0uaW5mcmEubXF0dC5EZXZpY2VSZXNwb25zZSIE0PMYARJbChBEaX'
    'Njb25uZWN0RGV2aWNlEh8uYWlyaW0uaW5mcmEubXF0dC5EZXZpY2VSZXF1ZXN0GiAuYWlyaW0u'
    'aW5mcmEubXF0dC5EZXZpY2VSZXNwb25zZSIE0PMYARJsCg9DbG9zZUNvbm5lY3Rpb24SHy5haX'
    'JpbS5pbmZyYS5tcXR0LkNvbm5lY3Rpb25SZWYaIC5haXJpbS5pbmZyYS5tcXR0LkRldmljZVJl'
    'c3BvbnNlIhbK8xgOY29ubmVjdGlvbnMuZ2/Q8xgBEmAKC0xpc3REZXZpY2VzEiQuYWlyaW0uaW'
    '5mcmEubXF0dC5MaXN0RGV2aWNlc1JlcXVlc3QaJS5haXJpbS5pbmZyYS5tcXR0Lkxpc3REZXZp'
    'Y2VzUmVzcG9uc2UiBNDzGAESewoQQmF0Y2hMaXN0RGV2aWNlcxIpLmFpcmltLmluZnJhLm1xdH'
    'QuQmF0Y2hMaXN0RGV2aWNlc1JlcXVlc3QaKi5haXJpbS5pbmZyYS5tcXR0LkJhdGNoTGlzdERl'
    'dmljZXNSZXNwb25zZSIQyvMYCGJhdGNoLmdv0PMYARJvCgxCYXRjaFB1Ymxpc2gSJS5haXJpbS'
    '5pbmZyYS5tcXR0LkJhdGNoUHVibGlzaFJlcXVlc3QaJi5haXJpbS5pbmZyYS5tcXR0LkJhdGNo'
    'UHVibGlzaFJlc3BvbnNlIhDK8xgIYmF0Y2guZ2/Q8xgBElQKB1B1Ymxpc2gSIC5haXJpbS5pbm'
    'ZyYS5tcXR0LlB1Ymxpc2hSZXF1ZXN0GiEuYWlyaW0uaW5mcmEubXF0dC5QdWJsaXNoUmVzcG9u'
    'c2UiBNDzGAESYAoNR2V0Tm9kZVN0YXR1cxIjLmFpcmltLmluZnJhLm1xdHQuTm9kZVN0YXR1c1'
    'JlcXVlc3QaJC5haXJpbS5pbmZyYS5tcXR0Lk5vZGVTdGF0dXNSZXNwb25zZSIE0PMYARoE6PMY'
    'AQ==');
