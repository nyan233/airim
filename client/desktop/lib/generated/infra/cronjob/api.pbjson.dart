// This is a generated file - do not edit.
//
// Generated from infra/cronjob/api.proto.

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
    {'1': 'CRONJOB_ERROR_CODE_UNSPECIFIED', '2': 0},
    {'1': 'CRONJOB_INVALID_ARGUMENT', '2': 10000},
    {'1': 'CRONJOB_NOT_FOUND', '2': 10001},
    {'1': 'CRONJOB_VERSION_CONFLICT', '2': 10002},
    {'1': 'CRONJOB_BUSY', '2': 10003},
    {'1': 'CRONJOB_OPERATION_CONFLICT', '2': 10004},
    {'1': 'CRONJOB_FORBIDDEN', '2': 10005},
  ],
};

/// Descriptor for `ErrorCode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List errorCodeDescriptor = $convert.base64Decode(
    'CglFcnJvckNvZGUSIgoeQ1JPTkpPQl9FUlJPUl9DT0RFX1VOU1BFQ0lGSUVEEAASHQoYQ1JPTk'
    'pPQl9JTlZBTElEX0FSR1VNRU5UEJBOEhYKEUNST05KT0JfTk9UX0ZPVU5EEJFOEh0KGENST05K'
    'T0JfVkVSU0lPTl9DT05GTElDVBCSThIRCgxDUk9OSk9CX0JVU1kQk04SHwoaQ1JPTkpPQl9PUE'
    'VSQVRJT05fQ09ORkxJQ1QQlE4SFgoRQ1JPTkpPQl9GT1JCSURERU4QlU4=');

@$core.Deprecated('Use jobTypeDescriptor instead')
const JobType$json = {
  '1': 'JobType',
  '2': [
    {'1': 'job_type', '3': 1, '4': 1, '5': 9, '10': 'jobType'},
    {'1': 'service', '3': 2, '4': 1, '5': 9, '10': 'service'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'max_executors', '3': 4, '4': 1, '5': 5, '10': 'maxExecutors'},
    {'1': 'example_params', '3': 5, '4': 1, '5': 9, '10': 'exampleParams'},
    {'1': 'retry_safe', '3': 6, '4': 1, '5': 8, '10': 'retrySafe'},
  ],
};

/// Descriptor for `JobType`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jobTypeDescriptor = $convert.base64Decode(
    'CgdKb2JUeXBlEhkKCGpvYl90eXBlGAEgASgJUgdqb2JUeXBlEhgKB3NlcnZpY2UYAiABKAlSB3'
    'NlcnZpY2USIAoLZGVzY3JpcHRpb24YAyABKAlSC2Rlc2NyaXB0aW9uEiMKDW1heF9leGVjdXRv'
    'cnMYBCABKAVSDG1heEV4ZWN1dG9ycxIlCg5leGFtcGxlX3BhcmFtcxgFIAEoCVINZXhhbXBsZV'
    'BhcmFtcxIdCgpyZXRyeV9zYWZlGAYgASgIUglyZXRyeVNhZmU=');

@$core.Deprecated('Use jobDescriptor instead')
const Job$json = {
  '1': 'Job',
  '2': [
    {'1': 'job_key', '3': 1, '4': 1, '5': 9, '10': 'jobKey'},
    {'1': 'job_type', '3': 2, '4': 1, '5': 9, '10': 'jobType'},
    {'1': 'cron_expr', '3': 3, '4': 1, '5': 9, '10': 'cronExpr'},
    {'1': 'executor_count', '3': 4, '4': 1, '5': 5, '10': 'executorCount'},
    {'1': 'params', '3': 5, '4': 1, '5': 9, '10': 'params'},
    {'1': 'time_zone', '3': 6, '4': 1, '5': 9, '10': 'timeZone'},
    {'1': 'timeout_seconds', '3': 7, '4': 1, '5': 5, '10': 'timeoutSeconds'},
    {'1': 'enabled', '3': 8, '4': 1, '5': 8, '10': 'enabled'},
    {'1': 'archived', '3': 9, '4': 1, '5': 8, '10': 'archived'},
    {'1': 'version', '3': 10, '4': 1, '5': 3, '10': 'version'},
    {'1': 'next_run_at_ms', '3': 11, '4': 1, '5': 3, '10': 'nextRunAtMs'},
    {'1': 'last_run_id', '3': 12, '4': 1, '5': 9, '10': 'lastRunId'},
    {'1': 'active_run_id', '3': 13, '4': 1, '5': 9, '10': 'activeRunId'},
    {'1': 'updated_by', '3': 14, '4': 1, '5': 3, '10': 'updatedBy'},
    {'1': 'updated_at_ms', '3': 15, '4': 1, '5': 3, '10': 'updatedAtMs'},
    {'1': 'last_run_state', '3': 16, '4': 1, '5': 9, '10': 'lastRunState'},
  ],
};

/// Descriptor for `Job`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jobDescriptor = $convert.base64Decode(
    'CgNKb2ISFwoHam9iX2tleRgBIAEoCVIGam9iS2V5EhkKCGpvYl90eXBlGAIgASgJUgdqb2JUeX'
    'BlEhsKCWNyb25fZXhwchgDIAEoCVIIY3JvbkV4cHISJQoOZXhlY3V0b3JfY291bnQYBCABKAVS'
    'DWV4ZWN1dG9yQ291bnQSFgoGcGFyYW1zGAUgASgJUgZwYXJhbXMSGwoJdGltZV96b25lGAYgAS'
    'gJUgh0aW1lWm9uZRInCg90aW1lb3V0X3NlY29uZHMYByABKAVSDnRpbWVvdXRTZWNvbmRzEhgK'
    'B2VuYWJsZWQYCCABKAhSB2VuYWJsZWQSGgoIYXJjaGl2ZWQYCSABKAhSCGFyY2hpdmVkEhgKB3'
    'ZlcnNpb24YCiABKANSB3ZlcnNpb24SIwoObmV4dF9ydW5fYXRfbXMYCyABKANSC25leHRSdW5B'
    'dE1zEh4KC2xhc3RfcnVuX2lkGAwgASgJUglsYXN0UnVuSWQSIgoNYWN0aXZlX3J1bl9pZBgNIA'
    'EoCVILYWN0aXZlUnVuSWQSHQoKdXBkYXRlZF9ieRgOIAEoA1IJdXBkYXRlZEJ5EiIKDXVwZGF0'
    'ZWRfYXRfbXMYDyABKANSC3VwZGF0ZWRBdE1zEiQKDmxhc3RfcnVuX3N0YXRlGBAgASgJUgxsYX'
    'N0UnVuU3RhdGU=');

@$core.Deprecated('Use attemptDescriptor instead')
const Attempt$json = {
  '1': 'Attempt',
  '2': [
    {'1': 'executor_index', '3': 1, '4': 1, '5': 5, '10': 'executorIndex'},
    {'1': 'attempt', '3': 2, '4': 1, '5': 5, '10': 'attempt'},
    {'1': 'state', '3': 3, '4': 1, '5': 9, '10': 'state'},
    {'1': 'service', '3': 4, '4': 1, '5': 9, '10': 'service'},
    {'1': 'node_id', '3': 5, '4': 1, '5': 9, '10': 'nodeId'},
    {'1': 'term', '3': 6, '4': 1, '5': 3, '10': 'term'},
    {'1': 'dispatched_at_ms', '3': 7, '4': 1, '5': 3, '10': 'dispatchedAtMs'},
    {'1': 'started_at_ms', '3': 8, '4': 1, '5': 3, '10': 'startedAtMs'},
    {'1': 'finished_at_ms', '3': 9, '4': 1, '5': 3, '10': 'finishedAtMs'},
    {'1': 'duration_ms', '3': 10, '4': 1, '5': 3, '10': 'durationMs'},
    {'1': 'result', '3': 11, '4': 1, '5': 9, '10': 'result'},
    {
      '1': 'error',
      '3': 12,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'error'
    },
    {'1': 'request_id', '3': 13, '4': 1, '5': 9, '10': 'requestId'},
  ],
};

/// Descriptor for `Attempt`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List attemptDescriptor = $convert.base64Decode(
    'CgdBdHRlbXB0EiUKDmV4ZWN1dG9yX2luZGV4GAEgASgFUg1leGVjdXRvckluZGV4EhgKB2F0dG'
    'VtcHQYAiABKAVSB2F0dGVtcHQSFAoFc3RhdGUYAyABKAlSBXN0YXRlEhgKB3NlcnZpY2UYBCAB'
    'KAlSB3NlcnZpY2USFwoHbm9kZV9pZBgFIAEoCVIGbm9kZUlkEhIKBHRlcm0YBiABKANSBHRlcm'
    '0SKAoQZGlzcGF0Y2hlZF9hdF9tcxgHIAEoA1IOZGlzcGF0Y2hlZEF0TXMSIgoNc3RhcnRlZF9h'
    'dF9tcxgIIAEoA1ILc3RhcnRlZEF0TXMSJAoOZmluaXNoZWRfYXRfbXMYCSABKANSDGZpbmlzaG'
    'VkQXRNcxIfCgtkdXJhdGlvbl9tcxgKIAEoA1IKZHVyYXRpb25NcxIWCgZyZXN1bHQYCyABKAlS'
    'BnJlc3VsdBIqCgVlcnJvchgMIAEoCzIULmFpcmltLmNvbW1vbi5TdGF0dXNSBWVycm9yEh0KCn'
    'JlcXVlc3RfaWQYDSABKAlSCXJlcXVlc3RJZA==');

@$core.Deprecated('Use runDescriptor instead')
const Run$json = {
  '1': 'Run',
  '2': [
    {'1': 'run_id', '3': 1, '4': 1, '5': 9, '10': 'runId'},
    {
      '1': 'job',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.cronjob.Job',
      '10': 'job'
    },
    {'1': 'trigger', '3': 3, '4': 1, '5': 9, '10': 'trigger'},
    {'1': 'scheduled_at_ms', '3': 4, '4': 1, '5': 3, '10': 'scheduledAtMs'},
    {'1': 'created_at_ms', '3': 5, '4': 1, '5': 3, '10': 'createdAtMs'},
    {'1': 'started_at_ms', '3': 6, '4': 1, '5': 3, '10': 'startedAtMs'},
    {'1': 'finished_at_ms', '3': 7, '4': 1, '5': 3, '10': 'finishedAtMs'},
    {'1': 'duration_ms', '3': 8, '4': 1, '5': 3, '10': 'durationMs'},
    {'1': 'state', '3': 9, '4': 1, '5': 9, '10': 'state'},
    {'1': 'params', '3': 10, '4': 1, '5': 9, '10': 'params'},
    {'1': 'actor_id', '3': 11, '4': 1, '5': 3, '10': 'actorId'},
    {'1': 'operation_id', '3': 12, '4': 1, '5': 9, '10': 'operationId'},
    {'1': 'reason', '3': 13, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'request_id', '3': 14, '4': 1, '5': 9, '10': 'requestId'},
    {'1': 'succeeded', '3': 15, '4': 1, '5': 5, '10': 'succeeded'},
    {'1': 'summary', '3': 16, '4': 1, '5': 9, '10': 'summary'},
    {'1': 'missed_from_ms', '3': 17, '4': 1, '5': 3, '10': 'missedFromMs'},
    {'1': 'missed_count', '3': 18, '4': 1, '5': 3, '10': 'missedCount'},
    {
      '1': 'attempts',
      '3': 19,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.cronjob.Attempt',
      '10': 'attempts'
    },
    {'1': 'resolved_by', '3': 20, '4': 1, '5': 3, '10': 'resolvedBy'},
    {'1': 'resolution', '3': 21, '4': 1, '5': 9, '10': 'resolution'},
    {'1': 'resolved_at_ms', '3': 22, '4': 1, '5': 3, '10': 'resolvedAtMs'},
  ],
};

/// Descriptor for `Run`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runDescriptor = $convert.base64Decode(
    'CgNSdW4SFQoGcnVuX2lkGAEgASgJUgVydW5JZBIqCgNqb2IYAiABKAsyGC5haXJpbS5pbmZyYS'
    '5jcm9uam9iLkpvYlIDam9iEhgKB3RyaWdnZXIYAyABKAlSB3RyaWdnZXISJgoPc2NoZWR1bGVk'
    'X2F0X21zGAQgASgDUg1zY2hlZHVsZWRBdE1zEiIKDWNyZWF0ZWRfYXRfbXMYBSABKANSC2NyZW'
    'F0ZWRBdE1zEiIKDXN0YXJ0ZWRfYXRfbXMYBiABKANSC3N0YXJ0ZWRBdE1zEiQKDmZpbmlzaGVk'
    'X2F0X21zGAcgASgDUgxmaW5pc2hlZEF0TXMSHwoLZHVyYXRpb25fbXMYCCABKANSCmR1cmF0aW'
    '9uTXMSFAoFc3RhdGUYCSABKAlSBXN0YXRlEhYKBnBhcmFtcxgKIAEoCVIGcGFyYW1zEhkKCGFj'
    'dG9yX2lkGAsgASgDUgdhY3RvcklkEiEKDG9wZXJhdGlvbl9pZBgMIAEoCVILb3BlcmF0aW9uSW'
    'QSFgoGcmVhc29uGA0gASgJUgZyZWFzb24SHQoKcmVxdWVzdF9pZBgOIAEoCVIJcmVxdWVzdElk'
    'EhwKCXN1Y2NlZWRlZBgPIAEoBVIJc3VjY2VlZGVkEhgKB3N1bW1hcnkYECABKAlSB3N1bW1hcn'
    'kSJAoObWlzc2VkX2Zyb21fbXMYESABKANSDG1pc3NlZEZyb21NcxIhCgxtaXNzZWRfY291bnQY'
    'EiABKANSC21pc3NlZENvdW50EjgKCGF0dGVtcHRzGBMgAygLMhwuYWlyaW0uaW5mcmEuY3Jvbm'
    'pvYi5BdHRlbXB0UghhdHRlbXB0cxIfCgtyZXNvbHZlZF9ieRgUIAEoA1IKcmVzb2x2ZWRCeRIe'
    'CgpyZXNvbHV0aW9uGBUgASgJUgpyZXNvbHV0aW9uEiQKDnJlc29sdmVkX2F0X21zGBYgASgDUg'
    'xyZXNvbHZlZEF0TXM=');

@$core.Deprecated('Use requestDescriptor instead')
const Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'action', '3': 1, '4': 1, '5': 9, '10': 'action'},
    {'1': 'actor_id', '3': 2, '4': 1, '5': 3, '10': 'actorId'},
    {
      '1': 'job',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.cronjob.Job',
      '10': 'job'
    },
    {'1': 'expected_version', '3': 4, '4': 1, '5': 3, '10': 'expectedVersion'},
    {'1': 'reason', '3': 5, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'job_key', '3': 6, '4': 1, '5': 9, '10': 'jobKey'},
    {'1': 'params', '3': 7, '4': 1, '5': 9, '10': 'params'},
    {'1': 'operation_id', '3': 8, '4': 1, '5': 9, '10': 'operationId'},
    {'1': 'run_id', '3': 9, '4': 1, '5': 9, '10': 'runId'},
    {'1': 'cursor', '3': 10, '4': 1, '5': 9, '10': 'cursor'},
    {'1': 'limit', '3': 11, '4': 1, '5': 13, '10': 'limit'},
    {'1': 'job_type', '3': 12, '4': 1, '5': 9, '10': 'jobType'},
    {'1': 'state', '3': 13, '4': 1, '5': 9, '10': 'state'},
    {'1': 'trigger', '3': 14, '4': 1, '5': 9, '10': 'trigger'},
    {'1': 'from_ms', '3': 15, '4': 1, '5': 3, '10': 'fromMs'},
    {'1': 'to_ms', '3': 16, '4': 1, '5': 3, '10': 'toMs'},
  ],
};

/// Descriptor for `Request`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List requestDescriptor = $convert.base64Decode(
    'CgdSZXF1ZXN0EhYKBmFjdGlvbhgBIAEoCVIGYWN0aW9uEhkKCGFjdG9yX2lkGAIgASgDUgdhY3'
    'RvcklkEioKA2pvYhgDIAEoCzIYLmFpcmltLmluZnJhLmNyb25qb2IuSm9iUgNqb2ISKQoQZXhw'
    'ZWN0ZWRfdmVyc2lvbhgEIAEoA1IPZXhwZWN0ZWRWZXJzaW9uEhYKBnJlYXNvbhgFIAEoCVIGcm'
    'Vhc29uEhcKB2pvYl9rZXkYBiABKAlSBmpvYktleRIWCgZwYXJhbXMYByABKAlSBnBhcmFtcxIh'
    'CgxvcGVyYXRpb25faWQYCCABKAlSC29wZXJhdGlvbklkEhUKBnJ1bl9pZBgJIAEoCVIFcnVuSW'
    'QSFgoGY3Vyc29yGAogASgJUgZjdXJzb3ISFAoFbGltaXQYCyABKA1SBWxpbWl0EhkKCGpvYl90'
    'eXBlGAwgASgJUgdqb2JUeXBlEhQKBXN0YXRlGA0gASgJUgVzdGF0ZRIYCgd0cmlnZ2VyGA4gAS'
    'gJUgd0cmlnZ2VyEhcKB2Zyb21fbXMYDyABKANSBmZyb21NcxITCgV0b19tcxgQIAEoA1IEdG9N'
    'cw==');

@$core.Deprecated('Use responseDescriptor instead')
const Response$json = {
  '1': 'Response',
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
      '1': 'types',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.cronjob.JobType',
      '10': 'types'
    },
    {
      '1': 'jobs',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.cronjob.Job',
      '10': 'jobs'
    },
    {'1': 'preview_ms', '3': 4, '4': 3, '5': 3, '10': 'previewMs'},
    {
      '1': 'runs',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.airim.infra.cronjob.Run',
      '10': 'runs'
    },
    {
      '1': 'run',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.cronjob.Run',
      '10': 'run'
    },
    {'1': 'next_cursor', '3': 7, '4': 1, '5': 9, '10': 'nextCursor'},
    {
      '1': 'job',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.airim.infra.cronjob.Job',
      '10': 'job'
    },
  ],
};

/// Descriptor for `Response`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List responseDescriptor = $convert.base64Decode(
    'CghSZXNwb25zZRIsCgZzdGF0dXMYASABKAsyFC5haXJpbS5jb21tb24uU3RhdHVzUgZzdGF0dX'
    'MSMgoFdHlwZXMYAiADKAsyHC5haXJpbS5pbmZyYS5jcm9uam9iLkpvYlR5cGVSBXR5cGVzEiwK'
    'BGpvYnMYAyADKAsyGC5haXJpbS5pbmZyYS5jcm9uam9iLkpvYlIEam9icxIdCgpwcmV2aWV3X2'
    '1zGAQgAygDUglwcmV2aWV3TXMSLAoEcnVucxgFIAMoCzIYLmFpcmltLmluZnJhLmNyb25qb2Iu'
    'UnVuUgRydW5zEioKA3J1bhgGIAEoCzIYLmFpcmltLmluZnJhLmNyb25qb2IuUnVuUgNydW4SHw'
    'oLbmV4dF9jdXJzb3IYByABKAlSCm5leHRDdXJzb3ISKgoDam9iGAggASgLMhguYWlyaW0uaW5m'
    'cmEuY3JvbmpvYi5Kb2JSA2pvYg==');

@$core.Deprecated('Use executeRequestDescriptor instead')
const ExecuteRequest$json = {
  '1': 'ExecuteRequest',
  '2': [
    {'1': 'job_key', '3': 1, '4': 1, '5': 9, '10': 'jobKey'},
    {'1': 'job_type', '3': 2, '4': 1, '5': 9, '10': 'jobType'},
    {'1': 'run_id', '3': 3, '4': 1, '5': 9, '10': 'runId'},
    {'1': 'scheduled_at_ms', '3': 4, '4': 1, '5': 3, '10': 'scheduledAtMs'},
    {'1': 'params', '3': 5, '4': 1, '5': 9, '10': 'params'},
    {'1': 'executor_index', '3': 6, '4': 1, '5': 5, '10': 'executorIndex'},
    {'1': 'executor_count', '3': 7, '4': 1, '5': 5, '10': 'executorCount'},
    {'1': 'attempt', '3': 8, '4': 1, '5': 5, '10': 'attempt'},
    {'1': 'deadline_ms', '3': 9, '4': 1, '5': 3, '10': 'deadlineMs'},
  ],
};

/// Descriptor for `ExecuteRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List executeRequestDescriptor = $convert.base64Decode(
    'Cg5FeGVjdXRlUmVxdWVzdBIXCgdqb2Jfa2V5GAEgASgJUgZqb2JLZXkSGQoIam9iX3R5cGUYAi'
    'ABKAlSB2pvYlR5cGUSFQoGcnVuX2lkGAMgASgJUgVydW5JZBImCg9zY2hlZHVsZWRfYXRfbXMY'
    'BCABKANSDXNjaGVkdWxlZEF0TXMSFgoGcGFyYW1zGAUgASgJUgZwYXJhbXMSJQoOZXhlY3V0b3'
    'JfaW5kZXgYBiABKAVSDWV4ZWN1dG9ySW5kZXgSJQoOZXhlY3V0b3JfY291bnQYByABKAVSDWV4'
    'ZWN1dG9yQ291bnQSGAoHYXR0ZW1wdBgIIAEoBVIHYXR0ZW1wdBIfCgtkZWFkbGluZV9tcxgJIA'
    'EoA1IKZGVhZGxpbmVNcw==');

@$core.Deprecated('Use executeResponseDescriptor instead')
const ExecuteResponse$json = {
  '1': 'ExecuteResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.airim.common.Status',
      '10': 'status'
    },
    {'1': 'result', '3': 2, '4': 1, '5': 9, '10': 'result'},
    {'1': 'started_at_ms', '3': 3, '4': 1, '5': 3, '10': 'startedAtMs'},
    {'1': 'finished_at_ms', '3': 4, '4': 1, '5': 3, '10': 'finishedAtMs'},
  ],
};

/// Descriptor for `ExecuteResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List executeResponseDescriptor = $convert.base64Decode(
    'Cg9FeGVjdXRlUmVzcG9uc2USLAoGc3RhdHVzGAEgASgLMhQuYWlyaW0uY29tbW9uLlN0YXR1c1'
    'IGc3RhdHVzEhYKBnJlc3VsdBgCIAEoCVIGcmVzdWx0EiIKDXN0YXJ0ZWRfYXRfbXMYAyABKANS'
    'C3N0YXJ0ZWRBdE1zEiQKDmZpbmlzaGVkX2F0X21zGAQgASgDUgxmaW5pc2hlZEF0TXM=');

const $core.Map<$core.String, $core.dynamic> cronjobServiceBase$json = {
  '1': 'cronjob',
  '2': [
    {
      '1': 'Manage',
      '2': '.airim.infra.cronjob.Request',
      '3': '.airim.infra.cronjob.Response',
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

@$core.Deprecated('Use cronjobServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    cronjobServiceBase$messageJson = {
  '.airim.infra.cronjob.Request': Request$json,
  '.airim.infra.cronjob.Job': Job$json,
  '.airim.infra.cronjob.Response': Response$json,
  '.airim.common.Status': $0.Status$json,
  '.airim.infra.cronjob.JobType': JobType$json,
  '.airim.infra.cronjob.Run': Run$json,
  '.airim.infra.cronjob.Attempt': Attempt$json,
  '.airim.infra.cronjob.ExecuteRequest': ExecuteRequest$json,
  '.airim.infra.cronjob.ExecuteResponse': ExecuteResponse$json,
};

/// Descriptor for `cronjob`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List cronjobServiceDescriptor = $convert.base64Decode(
    'Cgdjcm9uam9iEksKBk1hbmFnZRIcLmFpcmltLmluZnJhLmNyb25qb2IuUmVxdWVzdBodLmFpcm'
    'ltLmluZnJhLmNyb25qb2IuUmVzcG9uc2UiBNDzGAEScAoORXhlY3V0ZUNyb25Kb2ISIy5haXJp'
    'bS5pbmZyYS5jcm9uam9iLkV4ZWN1dGVSZXF1ZXN0GiQuYWlyaW0uaW5mcmEuY3JvbmpvYi5FeG'
    'VjdXRlUmVzcG9uc2UiE8rzGAtleGVjdXRvci5nb9DzGAEaCODzGAHo8xgB');
