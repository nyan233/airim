// This is a generated file - do not edit.
//
// Generated from infra/gateway/api.proto.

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

import '../../options/method.pbjson.dart' as $0;

@$core.Deprecated('Use errorCodeDescriptor instead')
const ErrorCode$json = {
  '1': 'ErrorCode',
  '2': [
    {'1': 'GATEWAY_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'GATEWAY_INVALID_ARGUMENT', '2': 10001},
    {'1': 'GATEWAY_NOT_FOUND', '2': 10002},
    {'1': 'GATEWAY_CONFLICT', '2': 10003},
    {'1': 'GATEWAY_RATE_LIMITED', '2': 10004},
    {'1': 'GATEWAY_LIMITER_UNAVAILABLE', '2': 10005},
    {'1': 'GATEWAY_PERMISSION_DENIED', '2': 10006},
    {'1': 'GATEWAY_UNAUTHENTICATED', '2': 10007},
  ],
  '4': [
    {'1': -1, '2': -1},
  ],
  '5': ['GATEWAY_SUCCESS', 'GATEWAY_SYSTEM'],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSIgoeR0FURVdBWV9FUlJPUl9DT0RFX1VOU1BFQ0lGSUVEEAASHQoYR0FURV'
    'dBWV9JTlZBTElEX0FSR1VNRU5UEJFOEhYKEUdBVEVXQVlfTk9UX0ZPVU5EEJJOEhUKEEdBVEVX'
    'QVlfQ09ORkxJQ1QQk04SGQoUR0FURVdBWV9SQVRFX0xJTUlURUQQlE4SIAobR0FURVdBWV9MSU'
    '1JVEVSX1VOQVZBSUxBQkxFEJVOEh4KGUdBVEVXQVlfUEVSTUlTU0lPTl9ERU5JRUQQlk4SHAoX'
    'R0FURVdBWV9VTkFVVEhFTlRJQ0FURUQQl04iFgj///////////8BEP///////////wEqD0dBVE'
    'VXQVlfU1VDQ0VTUyoOR0FURVdBWV9TWVNURU0=');

@$core.Deprecated('Use statusDescriptor instead')
const Status$json = {
  '1': 'Status',
  '2': [
    {'1': 'code', '3': 1, '4': 1, '5': 5, '10': 'code'},
    {'1': 'message', '3': 2, '4': 1, '5': 9, '10': 'message'},
    {'1': 'source', '3': 3, '4': 1, '5': 9, '10': 'source'},
  ],
};

/// Descriptor for `Status`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statusDescriptor = $convert.base64Decode(
    'CgZTdGF0dXMSEgoEY29kZRgBIAEoBVIEY29kZRIYCgdtZXNzYWdlGAIgASgJUgdtZXNzYWdlEh'
    'YKBnNvdXJjZRgDIAEoCVIGc291cmNl');

@$core.Deprecated('Use registerServiceRequestDescriptor instead')
const RegisterServiceRequest$json = {
  '1': 'RegisterServiceRequest',
  '2': [
    {
      '1': 'metadata',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.ServiceMetadata',
      '10': 'metadata'
    },
    {'1': 'node_id', '3': 2, '4': 1, '5': 9, '10': 'nodeId'},
  ],
};

/// Descriptor for `RegisterServiceRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List registerServiceRequestDescriptor =
    $convert.base64Decode(
        'ChZSZWdpc3RlclNlcnZpY2VSZXF1ZXN0EjIKCG1ldGFkYXRhGAEgASgLMhYuYWlyaW0uU2Vydm'
        'ljZU1ldGFkYXRhUghtZXRhZGF0YRIXCgdub2RlX2lkGAIgASgJUgZub2RlSWQ=');

@$core.Deprecated('Use registerServiceResponseDescriptor instead')
const RegisterServiceResponse$json = {
  '1': 'RegisterServiceResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.gateway.Status',
      '10': 'status'
    },
  ],
};

/// Descriptor for `RegisterServiceResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List registerServiceResponseDescriptor =
    $convert.base64Decode(
        'ChdSZWdpc3RlclNlcnZpY2VSZXNwb25zZRItCgZzdGF0dXMYASABKAsyFS5haXJpbS5nYXRld2'
        'F5LlN0YXR1c1IGc3RhdHVz');

@$core.Deprecated('Use listRoutesRequestDescriptor instead')
const ListRoutesRequest$json = {
  '1': 'ListRoutesRequest',
  '2': [
    {'1': 'after_route', '3': 1, '4': 1, '5': 9, '10': 'afterRoute'},
    {'1': 'limit', '3': 2, '4': 1, '5': 13, '10': 'limit'},
    {'1': 'service', '3': 3, '4': 1, '5': 9, '10': 'service'},
    {'1': 'method', '3': 4, '4': 1, '5': 9, '10': 'method'},
  ],
};

/// Descriptor for `ListRoutesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listRoutesRequestDescriptor = $convert.base64Decode(
    'ChFMaXN0Um91dGVzUmVxdWVzdBIfCgthZnRlcl9yb3V0ZRgBIAEoCVIKYWZ0ZXJSb3V0ZRIUCg'
    'VsaW1pdBgCIAEoDVIFbGltaXQSGAoHc2VydmljZRgDIAEoCVIHc2VydmljZRIWCgZtZXRob2QY'
    'BCABKAlSBm1ldGhvZA==');

@$core.Deprecated('Use listRoutesResponseDescriptor instead')
const ListRoutesResponse$json = {
  '1': 'ListRoutesResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.gateway.Status',
      '10': 'status'
    },
    {
      '1': 'routes',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.gateway.Route',
      '10': 'routes'
    },
    {'1': 'next_route', '3': 3, '4': 1, '5': 9, '10': 'nextRoute'},
  ],
};

/// Descriptor for `ListRoutesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listRoutesResponseDescriptor = $convert.base64Decode(
    'ChJMaXN0Um91dGVzUmVzcG9uc2USLQoGc3RhdHVzGAEgASgLMhUuYWlyaW0uZ2F0ZXdheS5TdG'
    'F0dXNSBnN0YXR1cxIsCgZyb3V0ZXMYAiADKAsyFC5haXJpbS5nYXRld2F5LlJvdXRlUgZyb3V0'
    'ZXMSHQoKbmV4dF9yb3V0ZRgDIAEoCVIJbmV4dFJvdXRl');

@$core.Deprecated('Use routeRequestDescriptor instead')
const RouteRequest$json = {
  '1': 'RouteRequest',
  '2': [
    {'1': 'route', '3': 1, '4': 1, '5': 9, '10': 'route'},
  ],
};

/// Descriptor for `RouteRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List routeRequestDescriptor =
    $convert.base64Decode('CgxSb3V0ZVJlcXVlc3QSFAoFcm91dGUYASABKAlSBXJvdXRl');

@$core.Deprecated('Use routeResponseDescriptor instead')
const RouteResponse$json = {
  '1': 'RouteResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.gateway.Status',
      '10': 'status'
    },
    {
      '1': 'route',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.gateway.Route',
      '10': 'route'
    },
  ],
};

/// Descriptor for `RouteResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List routeResponseDescriptor = $convert.base64Decode(
    'Cg1Sb3V0ZVJlc3BvbnNlEi0KBnN0YXR1cxgBIAEoCzIVLmFpcmltLmdhdGV3YXkuU3RhdHVzUg'
    'ZzdGF0dXMSKgoFcm91dGUYAiABKAsyFC5haXJpbS5nYXRld2F5LlJvdXRlUgVyb3V0ZQ==');

@$core.Deprecated('Use rateLimitDescriptor instead')
const RateLimit$json = {
  '1': 'RateLimit',
  '2': [
    {'1': 'rate_per_second', '3': 1, '4': 1, '5': 13, '10': 'ratePerSecond'},
    {'1': 'burst', '3': 2, '4': 1, '5': 13, '10': 'burst'},
  ],
};

/// Descriptor for `RateLimit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rateLimitDescriptor = $convert.base64Decode(
    'CglSYXRlTGltaXQSJgoPcmF0ZV9wZXJfc2Vjb25kGAEgASgNUg1yYXRlUGVyU2Vjb25kEhQKBW'
    'J1cnN0GAIgASgNUgVidXJzdA==');

@$core.Deprecated('Use routeDescriptor instead')
const Route$json = {
  '1': 'Route',
  '2': [
    {'1': 'route', '3': 1, '4': 1, '5': 9, '10': 'route'},
    {
      '1': 'kind',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.airim.ServiceKind',
      '10': 'kind'
    },
    {
      '1': 'visibility',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.airim.MethodVisibility',
      '10': 'visibility'
    },
    {
      '1': 'default_limit',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.airim.gateway.RateLimit',
      '10': 'defaultLimit'
    },
    {
      '1': 'effective_limit',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.airim.gateway.RateLimit',
      '10': 'effectiveLimit'
    },
    {'1': 'overridden', '3': 6, '4': 1, '5': 8, '10': 'overridden'},
    {'1': 'version', '3': 7, '4': 1, '5': 4, '10': 'version'},
    {'1': 'allow_anonymous', '3': 8, '4': 1, '5': 8, '10': 'allowAnonymous'},
  ],
};

/// Descriptor for `Route`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List routeDescriptor = $convert.base64Decode(
    'CgVSb3V0ZRIUCgVyb3V0ZRgBIAEoCVIFcm91dGUSJgoEa2luZBgCIAEoDjISLmFpcmltLlNlcn'
    'ZpY2VLaW5kUgRraW5kEjcKCnZpc2liaWxpdHkYAyABKA4yFy5haXJpbS5NZXRob2RWaXNpYmls'
    'aXR5Ugp2aXNpYmlsaXR5Ej0KDWRlZmF1bHRfbGltaXQYBCABKAsyGC5haXJpbS5nYXRld2F5Ll'
    'JhdGVMaW1pdFIMZGVmYXVsdExpbWl0EkEKD2VmZmVjdGl2ZV9saW1pdBgFIAEoCzIYLmFpcmlt'
    'LmdhdGV3YXkuUmF0ZUxpbWl0Ug5lZmZlY3RpdmVMaW1pdBIeCgpvdmVycmlkZGVuGAYgASgIUg'
    'pvdmVycmlkZGVuEhgKB3ZlcnNpb24YByABKARSB3ZlcnNpb24SJwoPYWxsb3dfYW5vbnltb3Vz'
    'GAggASgIUg5hbGxvd0Fub255bW91cw==');

@$core.Deprecated('Use updateRateLimitRequestDescriptor instead')
const UpdateRateLimitRequest$json = {
  '1': 'UpdateRateLimitRequest',
  '2': [
    {'1': 'route', '3': 1, '4': 1, '5': 9, '10': 'route'},
    {
      '1': 'limit',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.gateway.RateLimit',
      '10': 'limit'
    },
    {'1': 'version', '3': 3, '4': 1, '5': 4, '10': 'version'},
  ],
};

/// Descriptor for `UpdateRateLimitRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateRateLimitRequestDescriptor = $convert.base64Decode(
    'ChZVcGRhdGVSYXRlTGltaXRSZXF1ZXN0EhQKBXJvdXRlGAEgASgJUgVyb3V0ZRIuCgVsaW1pdB'
    'gCIAEoCzIYLmFpcmltLmdhdGV3YXkuUmF0ZUxpbWl0UgVsaW1pdBIYCgd2ZXJzaW9uGAMgASgE'
    'Ugd2ZXJzaW9u');

@$core.Deprecated('Use resetRateLimitRequestDescriptor instead')
const ResetRateLimitRequest$json = {
  '1': 'ResetRateLimitRequest',
  '2': [
    {'1': 'route', '3': 1, '4': 1, '5': 9, '10': 'route'},
    {'1': 'version', '3': 2, '4': 1, '5': 4, '10': 'version'},
  ],
};

/// Descriptor for `ResetRateLimitRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resetRateLimitRequestDescriptor = $convert.base64Decode(
    'ChVSZXNldFJhdGVMaW1pdFJlcXVlc3QSFAoFcm91dGUYASABKAlSBXJvdXRlEhgKB3ZlcnNpb2'
    '4YAiABKARSB3ZlcnNpb24=');

const $core.Map<$core.String, $core.dynamic> gatewayServiceBase$json = {
  '1': 'gateway',
  '2': [
    {
      '1': 'RegisterService',
      '2': '.airim.gateway.RegisterServiceRequest',
      '3': '.airim.gateway.RegisterServiceResponse',
      '4': {}
    },
    {
      '1': 'ListRoutes',
      '2': '.airim.gateway.ListRoutesRequest',
      '3': '.airim.gateway.ListRoutesResponse',
      '4': {}
    },
    {
      '1': 'GetRateLimit',
      '2': '.airim.gateway.RouteRequest',
      '3': '.airim.gateway.RouteResponse',
      '4': {}
    },
    {
      '1': 'UpdateRateLimit',
      '2': '.airim.gateway.UpdateRateLimitRequest',
      '3': '.airim.gateway.RouteResponse',
      '4': {}
    },
    {
      '1': 'ResetRateLimit',
      '2': '.airim.gateway.ResetRateLimitRequest',
      '3': '.airim.gateway.RouteResponse',
      '4': {}
    },
  ],
  '3': {},
};

@$core.Deprecated('Use gatewayServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    gatewayServiceBase$messageJson = {
  '.airim.gateway.RegisterServiceRequest': RegisterServiceRequest$json,
  '.airim.ServiceMetadata': $0.ServiceMetadata$json,
  '.airim.MethodMetadata': $0.MethodMetadata$json,
  '.airim.gateway.RegisterServiceResponse': RegisterServiceResponse$json,
  '.airim.gateway.Status': Status$json,
  '.airim.gateway.ListRoutesRequest': ListRoutesRequest$json,
  '.airim.gateway.ListRoutesResponse': ListRoutesResponse$json,
  '.airim.gateway.Route': Route$json,
  '.airim.gateway.RateLimit': RateLimit$json,
  '.airim.gateway.RouteRequest': RouteRequest$json,
  '.airim.gateway.RouteResponse': RouteResponse$json,
  '.airim.gateway.UpdateRateLimitRequest': UpdateRateLimitRequest$json,
  '.airim.gateway.ResetRateLimitRequest': ResetRateLimitRequest$json,
};

/// Descriptor for `gateway`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List gatewayServiceDescriptor = $convert.base64Decode(
    'CgdnYXRld2F5EmYKD1JlZ2lzdGVyU2VydmljZRIlLmFpcmltLmdhdGV3YXkuUmVnaXN0ZXJTZX'
    'J2aWNlUmVxdWVzdBomLmFpcmltLmdhdGV3YXkuUmVnaXN0ZXJTZXJ2aWNlUmVzcG9uc2UiBNDz'
    'GAESVwoKTGlzdFJvdXRlcxIgLmFpcmltLmdhdGV3YXkuTGlzdFJvdXRlc1JlcXVlc3QaIS5haX'
    'JpbS5nYXRld2F5Lkxpc3RSb3V0ZXNSZXNwb25zZSIE0PMYARJPCgxHZXRSYXRlTGltaXQSGy5h'
    'aXJpbS5nYXRld2F5LlJvdXRlUmVxdWVzdBocLmFpcmltLmdhdGV3YXkuUm91dGVSZXNwb25zZS'
    'IE0PMYARJcCg9VcGRhdGVSYXRlTGltaXQSJS5haXJpbS5nYXRld2F5LlVwZGF0ZVJhdGVMaW1p'
    'dFJlcXVlc3QaHC5haXJpbS5nYXRld2F5LlJvdXRlUmVzcG9uc2UiBNDzGAESWgoOUmVzZXRSYX'
    'RlTGltaXQSJC5haXJpbS5nYXRld2F5LlJlc2V0UmF0ZUxpbWl0UmVxdWVzdBocLmFpcmltLmdh'
    'dGV3YXkuUm91dGVSZXNwb25zZSIE0PMYARoI4PMYAejzGAE=');
