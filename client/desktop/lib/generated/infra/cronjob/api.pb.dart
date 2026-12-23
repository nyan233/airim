// This is a generated file - do not edit.
//
// Generated from infra/cronjob/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../../common/error.pb.dart' as $0;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class JobType extends $pb.GeneratedMessage {
  factory JobType({
    $core.String? jobType,
    $core.String? service,
    $core.String? description,
    $core.int? maxExecutors,
    $core.String? exampleParams,
    $core.bool? retrySafe,
  }) {
    final result = JobType._();
    if (jobType != null) result.jobType = jobType;
    if (service != null) result.service = service;
    if (description != null) result.description = description;
    if (maxExecutors != null) result.maxExecutors = maxExecutors;
    if (exampleParams != null) result.exampleParams = exampleParams;
    if (retrySafe != null) result.retrySafe = retrySafe;
    return result;
  }

  JobType._();

  factory JobType.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      JobType()..mergeFromBuffer(data, registry);
  factory JobType.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      JobType()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'JobType',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: JobType.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'jobType')
    ..aOS(2, _omitFieldNames ? '' : 'service')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..aI(4, _omitFieldNames ? '' : 'maxExecutors')
    ..aOS(5, _omitFieldNames ? '' : 'exampleParams')
    ..aOB(6, _omitFieldNames ? '' : 'retrySafe')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  JobType clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  JobType copyWith(void Function(JobType) updates) =>
      super.copyWith((message) => updates(message as JobType)) as JobType;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use JobType() / JobType.new instead')
  static JobType create() => JobType._();
  static $pb.GeneratedMessage $_createMessage() => JobType._();
  @$core.override
  JobType createEmptyInstance() => JobType._();
  @$core.pragma('dart2js:noInline')
  static JobType getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<JobType>(JobType.$_createMessage);
  static JobType? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get jobType => $_getSZ(0);
  @$pb.TagNumber(1)
  set jobType($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasJobType() => $_has(0);
  @$pb.TagNumber(1)
  void clearJobType() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get service => $_getSZ(1);
  @$pb.TagNumber(2)
  set service($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasService() => $_has(1);
  @$pb.TagNumber(2)
  void clearService() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get maxExecutors => $_getIZ(3);
  @$pb.TagNumber(4)
  set maxExecutors($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMaxExecutors() => $_has(3);
  @$pb.TagNumber(4)
  void clearMaxExecutors() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get exampleParams => $_getSZ(4);
  @$pb.TagNumber(5)
  set exampleParams($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExampleParams() => $_has(4);
  @$pb.TagNumber(5)
  void clearExampleParams() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get retrySafe => $_getBF(5);
  @$pb.TagNumber(6)
  set retrySafe($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRetrySafe() => $_has(5);
  @$pb.TagNumber(6)
  void clearRetrySafe() => $_clearField(6);
}

class Job extends $pb.GeneratedMessage {
  factory Job({
    $core.String? jobKey,
    $core.String? jobType,
    $core.String? cronExpr,
    $core.int? executorCount,
    $core.String? params,
    $core.String? timeZone,
    $core.int? timeoutSeconds,
    $core.bool? enabled,
    $core.bool? archived,
    $fixnum.Int64? version,
    $fixnum.Int64? nextRunAtMs,
    $core.String? lastRunId,
    $core.String? activeRunId,
    $fixnum.Int64? updatedBy,
    $fixnum.Int64? updatedAtMs,
    $core.String? lastRunState,
  }) {
    final result = Job._();
    if (jobKey != null) result.jobKey = jobKey;
    if (jobType != null) result.jobType = jobType;
    if (cronExpr != null) result.cronExpr = cronExpr;
    if (executorCount != null) result.executorCount = executorCount;
    if (params != null) result.params = params;
    if (timeZone != null) result.timeZone = timeZone;
    if (timeoutSeconds != null) result.timeoutSeconds = timeoutSeconds;
    if (enabled != null) result.enabled = enabled;
    if (archived != null) result.archived = archived;
    if (version != null) result.version = version;
    if (nextRunAtMs != null) result.nextRunAtMs = nextRunAtMs;
    if (lastRunId != null) result.lastRunId = lastRunId;
    if (activeRunId != null) result.activeRunId = activeRunId;
    if (updatedBy != null) result.updatedBy = updatedBy;
    if (updatedAtMs != null) result.updatedAtMs = updatedAtMs;
    if (lastRunState != null) result.lastRunState = lastRunState;
    return result;
  }

  Job._();

  factory Job.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Job()..mergeFromBuffer(data, registry);
  factory Job.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Job()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Job',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: Job.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'jobKey')
    ..aOS(2, _omitFieldNames ? '' : 'jobType')
    ..aOS(3, _omitFieldNames ? '' : 'cronExpr')
    ..aI(4, _omitFieldNames ? '' : 'executorCount')
    ..aOS(5, _omitFieldNames ? '' : 'params')
    ..aOS(6, _omitFieldNames ? '' : 'timeZone')
    ..aI(7, _omitFieldNames ? '' : 'timeoutSeconds')
    ..aOB(8, _omitFieldNames ? '' : 'enabled')
    ..aOB(9, _omitFieldNames ? '' : 'archived')
    ..aInt64(10, _omitFieldNames ? '' : 'version')
    ..aInt64(11, _omitFieldNames ? '' : 'nextRunAtMs')
    ..aOS(12, _omitFieldNames ? '' : 'lastRunId')
    ..aOS(13, _omitFieldNames ? '' : 'activeRunId')
    ..aInt64(14, _omitFieldNames ? '' : 'updatedBy')
    ..aInt64(15, _omitFieldNames ? '' : 'updatedAtMs')
    ..aOS(16, _omitFieldNames ? '' : 'lastRunState')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Job clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Job copyWith(void Function(Job) updates) =>
      super.copyWith((message) => updates(message as Job)) as Job;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Job() / Job.new instead')
  static Job create() => Job._();
  static $pb.GeneratedMessage $_createMessage() => Job._();
  @$core.override
  Job createEmptyInstance() => Job._();
  @$core.pragma('dart2js:noInline')
  static Job getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Job>(Job.$_createMessage);
  static Job? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get jobKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set jobKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasJobKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearJobKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get jobType => $_getSZ(1);
  @$pb.TagNumber(2)
  set jobType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasJobType() => $_has(1);
  @$pb.TagNumber(2)
  void clearJobType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get cronExpr => $_getSZ(2);
  @$pb.TagNumber(3)
  set cronExpr($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCronExpr() => $_has(2);
  @$pb.TagNumber(3)
  void clearCronExpr() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get executorCount => $_getIZ(3);
  @$pb.TagNumber(4)
  set executorCount($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasExecutorCount() => $_has(3);
  @$pb.TagNumber(4)
  void clearExecutorCount() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get params => $_getSZ(4);
  @$pb.TagNumber(5)
  set params($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasParams() => $_has(4);
  @$pb.TagNumber(5)
  void clearParams() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get timeZone => $_getSZ(5);
  @$pb.TagNumber(6)
  set timeZone($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTimeZone() => $_has(5);
  @$pb.TagNumber(6)
  void clearTimeZone() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get timeoutSeconds => $_getIZ(6);
  @$pb.TagNumber(7)
  set timeoutSeconds($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasTimeoutSeconds() => $_has(6);
  @$pb.TagNumber(7)
  void clearTimeoutSeconds() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get enabled => $_getBF(7);
  @$pb.TagNumber(8)
  set enabled($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasEnabled() => $_has(7);
  @$pb.TagNumber(8)
  void clearEnabled() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get archived => $_getBF(8);
  @$pb.TagNumber(9)
  set archived($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasArchived() => $_has(8);
  @$pb.TagNumber(9)
  void clearArchived() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get version => $_getI64(9);
  @$pb.TagNumber(10)
  set version($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get nextRunAtMs => $_getI64(10);
  @$pb.TagNumber(11)
  set nextRunAtMs($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasNextRunAtMs() => $_has(10);
  @$pb.TagNumber(11)
  void clearNextRunAtMs() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get lastRunId => $_getSZ(11);
  @$pb.TagNumber(12)
  set lastRunId($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasLastRunId() => $_has(11);
  @$pb.TagNumber(12)
  void clearLastRunId() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get activeRunId => $_getSZ(12);
  @$pb.TagNumber(13)
  set activeRunId($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasActiveRunId() => $_has(12);
  @$pb.TagNumber(13)
  void clearActiveRunId() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get updatedBy => $_getI64(13);
  @$pb.TagNumber(14)
  set updatedBy($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasUpdatedBy() => $_has(13);
  @$pb.TagNumber(14)
  void clearUpdatedBy() => $_clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get updatedAtMs => $_getI64(14);
  @$pb.TagNumber(15)
  set updatedAtMs($fixnum.Int64 value) => $_setInt64(14, value);
  @$pb.TagNumber(15)
  $core.bool hasUpdatedAtMs() => $_has(14);
  @$pb.TagNumber(15)
  void clearUpdatedAtMs() => $_clearField(15);

  @$pb.TagNumber(16)
  $core.String get lastRunState => $_getSZ(15);
  @$pb.TagNumber(16)
  set lastRunState($core.String value) => $_setString(15, value);
  @$pb.TagNumber(16)
  $core.bool hasLastRunState() => $_has(15);
  @$pb.TagNumber(16)
  void clearLastRunState() => $_clearField(16);
}

class Attempt extends $pb.GeneratedMessage {
  factory Attempt({
    $core.int? executorIndex,
    $core.int? attempt,
    $core.String? state,
    $core.String? service,
    $core.String? nodeId,
    $fixnum.Int64? term,
    $fixnum.Int64? dispatchedAtMs,
    $fixnum.Int64? startedAtMs,
    $fixnum.Int64? finishedAtMs,
    $fixnum.Int64? durationMs,
    $core.String? result,
    $0.Status? error,
    $core.String? requestId,
  }) {
    final result$ = Attempt._();
    if (executorIndex != null) result$.executorIndex = executorIndex;
    if (attempt != null) result$.attempt = attempt;
    if (state != null) result$.state = state;
    if (service != null) result$.service = service;
    if (nodeId != null) result$.nodeId = nodeId;
    if (term != null) result$.term = term;
    if (dispatchedAtMs != null) result$.dispatchedAtMs = dispatchedAtMs;
    if (startedAtMs != null) result$.startedAtMs = startedAtMs;
    if (finishedAtMs != null) result$.finishedAtMs = finishedAtMs;
    if (durationMs != null) result$.durationMs = durationMs;
    if (result != null) result$.result = result;
    if (error != null) result$.error = error;
    if (requestId != null) result$.requestId = requestId;
    return result$;
  }

  Attempt._();

  factory Attempt.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Attempt()..mergeFromBuffer(data, registry);
  factory Attempt.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Attempt()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Attempt',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: Attempt.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'executorIndex')
    ..aI(2, _omitFieldNames ? '' : 'attempt')
    ..aOS(3, _omitFieldNames ? '' : 'state')
    ..aOS(4, _omitFieldNames ? '' : 'service')
    ..aOS(5, _omitFieldNames ? '' : 'nodeId')
    ..aInt64(6, _omitFieldNames ? '' : 'term')
    ..aInt64(7, _omitFieldNames ? '' : 'dispatchedAtMs')
    ..aInt64(8, _omitFieldNames ? '' : 'startedAtMs')
    ..aInt64(9, _omitFieldNames ? '' : 'finishedAtMs')
    ..aInt64(10, _omitFieldNames ? '' : 'durationMs')
    ..aOS(11, _omitFieldNames ? '' : 'result')
    ..aOM<$0.Status>(12, _omitFieldNames ? '' : 'error',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(13, _omitFieldNames ? '' : 'requestId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Attempt clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Attempt copyWith(void Function(Attempt) updates) =>
      super.copyWith((message) => updates(message as Attempt)) as Attempt;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Attempt() / Attempt.new instead')
  static Attempt create() => Attempt._();
  static $pb.GeneratedMessage $_createMessage() => Attempt._();
  @$core.override
  Attempt createEmptyInstance() => Attempt._();
  @$core.pragma('dart2js:noInline')
  static Attempt getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Attempt>(Attempt.$_createMessage);
  static Attempt? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get executorIndex => $_getIZ(0);
  @$pb.TagNumber(1)
  set executorIndex($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasExecutorIndex() => $_has(0);
  @$pb.TagNumber(1)
  void clearExecutorIndex() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get attempt => $_getIZ(1);
  @$pb.TagNumber(2)
  set attempt($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAttempt() => $_has(1);
  @$pb.TagNumber(2)
  void clearAttempt() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get state => $_getSZ(2);
  @$pb.TagNumber(3)
  set state($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasState() => $_has(2);
  @$pb.TagNumber(3)
  void clearState() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get service => $_getSZ(3);
  @$pb.TagNumber(4)
  set service($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasService() => $_has(3);
  @$pb.TagNumber(4)
  void clearService() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get nodeId => $_getSZ(4);
  @$pb.TagNumber(5)
  set nodeId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasNodeId() => $_has(4);
  @$pb.TagNumber(5)
  void clearNodeId() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get term => $_getI64(5);
  @$pb.TagNumber(6)
  set term($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTerm() => $_has(5);
  @$pb.TagNumber(6)
  void clearTerm() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get dispatchedAtMs => $_getI64(6);
  @$pb.TagNumber(7)
  set dispatchedAtMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDispatchedAtMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearDispatchedAtMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get startedAtMs => $_getI64(7);
  @$pb.TagNumber(8)
  set startedAtMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasStartedAtMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearStartedAtMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get finishedAtMs => $_getI64(8);
  @$pb.TagNumber(9)
  set finishedAtMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasFinishedAtMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearFinishedAtMs() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get durationMs => $_getI64(9);
  @$pb.TagNumber(10)
  set durationMs($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasDurationMs() => $_has(9);
  @$pb.TagNumber(10)
  void clearDurationMs() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get result => $_getSZ(10);
  @$pb.TagNumber(11)
  set result($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasResult() => $_has(10);
  @$pb.TagNumber(11)
  void clearResult() => $_clearField(11);

  @$pb.TagNumber(12)
  $0.Status get error => $_getN(11);
  @$pb.TagNumber(12)
  set error($0.Status value) => $_setField(12, value);
  @$pb.TagNumber(12)
  $core.bool hasError() => $_has(11);
  @$pb.TagNumber(12)
  void clearError() => $_clearField(12);
  @$pb.TagNumber(12)
  $0.Status ensureError() => $_ensure(11);

  @$pb.TagNumber(13)
  $core.String get requestId => $_getSZ(12);
  @$pb.TagNumber(13)
  set requestId($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasRequestId() => $_has(12);
  @$pb.TagNumber(13)
  void clearRequestId() => $_clearField(13);
}

class Run extends $pb.GeneratedMessage {
  factory Run({
    $core.String? runId,
    Job? job,
    $core.String? trigger,
    $fixnum.Int64? scheduledAtMs,
    $fixnum.Int64? createdAtMs,
    $fixnum.Int64? startedAtMs,
    $fixnum.Int64? finishedAtMs,
    $fixnum.Int64? durationMs,
    $core.String? state,
    $core.String? params,
    $fixnum.Int64? actorId,
    $core.String? operationId,
    $core.String? reason,
    $core.String? requestId,
    $core.int? succeeded,
    $core.String? summary,
    $fixnum.Int64? missedFromMs,
    $fixnum.Int64? missedCount,
    $core.Iterable<Attempt>? attempts,
    $fixnum.Int64? resolvedBy,
    $core.String? resolution,
    $fixnum.Int64? resolvedAtMs,
  }) {
    final result = Run._();
    if (runId != null) result.runId = runId;
    if (job != null) result.job = job;
    if (trigger != null) result.trigger = trigger;
    if (scheduledAtMs != null) result.scheduledAtMs = scheduledAtMs;
    if (createdAtMs != null) result.createdAtMs = createdAtMs;
    if (startedAtMs != null) result.startedAtMs = startedAtMs;
    if (finishedAtMs != null) result.finishedAtMs = finishedAtMs;
    if (durationMs != null) result.durationMs = durationMs;
    if (state != null) result.state = state;
    if (params != null) result.params = params;
    if (actorId != null) result.actorId = actorId;
    if (operationId != null) result.operationId = operationId;
    if (reason != null) result.reason = reason;
    if (requestId != null) result.requestId = requestId;
    if (succeeded != null) result.succeeded = succeeded;
    if (summary != null) result.summary = summary;
    if (missedFromMs != null) result.missedFromMs = missedFromMs;
    if (missedCount != null) result.missedCount = missedCount;
    if (attempts != null) result.attempts.addAll(attempts);
    if (resolvedBy != null) result.resolvedBy = resolvedBy;
    if (resolution != null) result.resolution = resolution;
    if (resolvedAtMs != null) result.resolvedAtMs = resolvedAtMs;
    return result;
  }

  Run._();

  factory Run.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Run()..mergeFromBuffer(data, registry);
  factory Run.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Run()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Run',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: Run.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'runId')
    ..aOM<Job>(2, _omitFieldNames ? '' : 'job', subBuilder: Job.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'trigger')
    ..aInt64(4, _omitFieldNames ? '' : 'scheduledAtMs')
    ..aInt64(5, _omitFieldNames ? '' : 'createdAtMs')
    ..aInt64(6, _omitFieldNames ? '' : 'startedAtMs')
    ..aInt64(7, _omitFieldNames ? '' : 'finishedAtMs')
    ..aInt64(8, _omitFieldNames ? '' : 'durationMs')
    ..aOS(9, _omitFieldNames ? '' : 'state')
    ..aOS(10, _omitFieldNames ? '' : 'params')
    ..aInt64(11, _omitFieldNames ? '' : 'actorId')
    ..aOS(12, _omitFieldNames ? '' : 'operationId')
    ..aOS(13, _omitFieldNames ? '' : 'reason')
    ..aOS(14, _omitFieldNames ? '' : 'requestId')
    ..aI(15, _omitFieldNames ? '' : 'succeeded')
    ..aOS(16, _omitFieldNames ? '' : 'summary')
    ..aInt64(17, _omitFieldNames ? '' : 'missedFromMs')
    ..aInt64(18, _omitFieldNames ? '' : 'missedCount')
    ..pPM<Attempt>(19, _omitFieldNames ? '' : 'attempts',
        subBuilder: Attempt.$_createMessage)
    ..aInt64(20, _omitFieldNames ? '' : 'resolvedBy')
    ..aOS(21, _omitFieldNames ? '' : 'resolution')
    ..aInt64(22, _omitFieldNames ? '' : 'resolvedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Run clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Run copyWith(void Function(Run) updates) =>
      super.copyWith((message) => updates(message as Run)) as Run;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Run() / Run.new instead')
  static Run create() => Run._();
  static $pb.GeneratedMessage $_createMessage() => Run._();
  @$core.override
  Run createEmptyInstance() => Run._();
  @$core.pragma('dart2js:noInline')
  static Run getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Run>(Run.$_createMessage);
  static Run? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get runId => $_getSZ(0);
  @$pb.TagNumber(1)
  set runId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRunId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRunId() => $_clearField(1);

  @$pb.TagNumber(2)
  Job get job => $_getN(1);
  @$pb.TagNumber(2)
  set job(Job value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasJob() => $_has(1);
  @$pb.TagNumber(2)
  void clearJob() => $_clearField(2);
  @$pb.TagNumber(2)
  Job ensureJob() => $_ensure(1);

  @$pb.TagNumber(3)
  $core.String get trigger => $_getSZ(2);
  @$pb.TagNumber(3)
  set trigger($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTrigger() => $_has(2);
  @$pb.TagNumber(3)
  void clearTrigger() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get scheduledAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set scheduledAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasScheduledAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearScheduledAtMs() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get createdAtMs => $_getI64(4);
  @$pb.TagNumber(5)
  set createdAtMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCreatedAtMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearCreatedAtMs() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get startedAtMs => $_getI64(5);
  @$pb.TagNumber(6)
  set startedAtMs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasStartedAtMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearStartedAtMs() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get finishedAtMs => $_getI64(6);
  @$pb.TagNumber(7)
  set finishedAtMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasFinishedAtMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearFinishedAtMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get durationMs => $_getI64(7);
  @$pb.TagNumber(8)
  set durationMs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDurationMs() => $_has(7);
  @$pb.TagNumber(8)
  void clearDurationMs() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get state => $_getSZ(8);
  @$pb.TagNumber(9)
  set state($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasState() => $_has(8);
  @$pb.TagNumber(9)
  void clearState() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get params => $_getSZ(9);
  @$pb.TagNumber(10)
  set params($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasParams() => $_has(9);
  @$pb.TagNumber(10)
  void clearParams() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get actorId => $_getI64(10);
  @$pb.TagNumber(11)
  set actorId($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasActorId() => $_has(10);
  @$pb.TagNumber(11)
  void clearActorId() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get operationId => $_getSZ(11);
  @$pb.TagNumber(12)
  set operationId($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasOperationId() => $_has(11);
  @$pb.TagNumber(12)
  void clearOperationId() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get reason => $_getSZ(12);
  @$pb.TagNumber(13)
  set reason($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasReason() => $_has(12);
  @$pb.TagNumber(13)
  void clearReason() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.String get requestId => $_getSZ(13);
  @$pb.TagNumber(14)
  set requestId($core.String value) => $_setString(13, value);
  @$pb.TagNumber(14)
  $core.bool hasRequestId() => $_has(13);
  @$pb.TagNumber(14)
  void clearRequestId() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.int get succeeded => $_getIZ(14);
  @$pb.TagNumber(15)
  set succeeded($core.int value) => $_setSignedInt32(14, value);
  @$pb.TagNumber(15)
  $core.bool hasSucceeded() => $_has(14);
  @$pb.TagNumber(15)
  void clearSucceeded() => $_clearField(15);

  @$pb.TagNumber(16)
  $core.String get summary => $_getSZ(15);
  @$pb.TagNumber(16)
  set summary($core.String value) => $_setString(15, value);
  @$pb.TagNumber(16)
  $core.bool hasSummary() => $_has(15);
  @$pb.TagNumber(16)
  void clearSummary() => $_clearField(16);

  @$pb.TagNumber(17)
  $fixnum.Int64 get missedFromMs => $_getI64(16);
  @$pb.TagNumber(17)
  set missedFromMs($fixnum.Int64 value) => $_setInt64(16, value);
  @$pb.TagNumber(17)
  $core.bool hasMissedFromMs() => $_has(16);
  @$pb.TagNumber(17)
  void clearMissedFromMs() => $_clearField(17);

  @$pb.TagNumber(18)
  $fixnum.Int64 get missedCount => $_getI64(17);
  @$pb.TagNumber(18)
  set missedCount($fixnum.Int64 value) => $_setInt64(17, value);
  @$pb.TagNumber(18)
  $core.bool hasMissedCount() => $_has(17);
  @$pb.TagNumber(18)
  void clearMissedCount() => $_clearField(18);

  @$pb.TagNumber(19)
  $pb.PbList<Attempt> get attempts => $_getList(18);

  @$pb.TagNumber(20)
  $fixnum.Int64 get resolvedBy => $_getI64(19);
  @$pb.TagNumber(20)
  set resolvedBy($fixnum.Int64 value) => $_setInt64(19, value);
  @$pb.TagNumber(20)
  $core.bool hasResolvedBy() => $_has(19);
  @$pb.TagNumber(20)
  void clearResolvedBy() => $_clearField(20);

  @$pb.TagNumber(21)
  $core.String get resolution => $_getSZ(20);
  @$pb.TagNumber(21)
  set resolution($core.String value) => $_setString(20, value);
  @$pb.TagNumber(21)
  $core.bool hasResolution() => $_has(20);
  @$pb.TagNumber(21)
  void clearResolution() => $_clearField(21);

  @$pb.TagNumber(22)
  $fixnum.Int64 get resolvedAtMs => $_getI64(21);
  @$pb.TagNumber(22)
  set resolvedAtMs($fixnum.Int64 value) => $_setInt64(21, value);
  @$pb.TagNumber(22)
  $core.bool hasResolvedAtMs() => $_has(21);
  @$pb.TagNumber(22)
  void clearResolvedAtMs() => $_clearField(22);
}

/// The admin service supplies actor_id from the authenticated session.
class Request extends $pb.GeneratedMessage {
  factory Request({
    $core.String? action,
    $fixnum.Int64? actorId,
    Job? job,
    $fixnum.Int64? expectedVersion,
    $core.String? reason,
    $core.String? jobKey,
    $core.String? params,
    $core.String? operationId,
    $core.String? runId,
    $core.String? cursor,
    $core.int? limit,
    $core.String? jobType,
    $core.String? state,
    $core.String? trigger,
    $fixnum.Int64? fromMs,
    $fixnum.Int64? toMs,
  }) {
    final result = Request._();
    if (action != null) result.action = action;
    if (actorId != null) result.actorId = actorId;
    if (job != null) result.job = job;
    if (expectedVersion != null) result.expectedVersion = expectedVersion;
    if (reason != null) result.reason = reason;
    if (jobKey != null) result.jobKey = jobKey;
    if (params != null) result.params = params;
    if (operationId != null) result.operationId = operationId;
    if (runId != null) result.runId = runId;
    if (cursor != null) result.cursor = cursor;
    if (limit != null) result.limit = limit;
    if (jobType != null) result.jobType = jobType;
    if (state != null) result.state = state;
    if (trigger != null) result.trigger = trigger;
    if (fromMs != null) result.fromMs = fromMs;
    if (toMs != null) result.toMs = toMs;
    return result;
  }

  Request._();

  factory Request.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Request()..mergeFromBuffer(data, registry);
  factory Request.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Request()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Request',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: Request.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'action')
    ..aInt64(2, _omitFieldNames ? '' : 'actorId')
    ..aOM<Job>(3, _omitFieldNames ? '' : 'job', subBuilder: Job.$_createMessage)
    ..aInt64(4, _omitFieldNames ? '' : 'expectedVersion')
    ..aOS(5, _omitFieldNames ? '' : 'reason')
    ..aOS(6, _omitFieldNames ? '' : 'jobKey')
    ..aOS(7, _omitFieldNames ? '' : 'params')
    ..aOS(8, _omitFieldNames ? '' : 'operationId')
    ..aOS(9, _omitFieldNames ? '' : 'runId')
    ..aOS(10, _omitFieldNames ? '' : 'cursor')
    ..aI(11, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aOS(12, _omitFieldNames ? '' : 'jobType')
    ..aOS(13, _omitFieldNames ? '' : 'state')
    ..aOS(14, _omitFieldNames ? '' : 'trigger')
    ..aInt64(15, _omitFieldNames ? '' : 'fromMs')
    ..aInt64(16, _omitFieldNames ? '' : 'toMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Request clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Request copyWith(void Function(Request) updates) =>
      super.copyWith((message) => updates(message as Request)) as Request;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Request() / Request.new instead')
  static Request create() => Request._();
  static $pb.GeneratedMessage $_createMessage() => Request._();
  @$core.override
  Request createEmptyInstance() => Request._();
  @$core.pragma('dart2js:noInline')
  static Request getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Request>(Request.$_createMessage);
  static Request? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get action => $_getSZ(0);
  @$pb.TagNumber(1)
  set action($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAction() => $_has(0);
  @$pb.TagNumber(1)
  void clearAction() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get actorId => $_getI64(1);
  @$pb.TagNumber(2)
  set actorId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasActorId() => $_has(1);
  @$pb.TagNumber(2)
  void clearActorId() => $_clearField(2);

  @$pb.TagNumber(3)
  Job get job => $_getN(2);
  @$pb.TagNumber(3)
  set job(Job value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasJob() => $_has(2);
  @$pb.TagNumber(3)
  void clearJob() => $_clearField(3);
  @$pb.TagNumber(3)
  Job ensureJob() => $_ensure(2);

  @$pb.TagNumber(4)
  $fixnum.Int64 get expectedVersion => $_getI64(3);
  @$pb.TagNumber(4)
  set expectedVersion($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasExpectedVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearExpectedVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get reason => $_getSZ(4);
  @$pb.TagNumber(5)
  set reason($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasReason() => $_has(4);
  @$pb.TagNumber(5)
  void clearReason() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get jobKey => $_getSZ(5);
  @$pb.TagNumber(6)
  set jobKey($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasJobKey() => $_has(5);
  @$pb.TagNumber(6)
  void clearJobKey() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get params => $_getSZ(6);
  @$pb.TagNumber(7)
  set params($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasParams() => $_has(6);
  @$pb.TagNumber(7)
  void clearParams() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get operationId => $_getSZ(7);
  @$pb.TagNumber(8)
  set operationId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasOperationId() => $_has(7);
  @$pb.TagNumber(8)
  void clearOperationId() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get runId => $_getSZ(8);
  @$pb.TagNumber(9)
  set runId($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRunId() => $_has(8);
  @$pb.TagNumber(9)
  void clearRunId() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get cursor => $_getSZ(9);
  @$pb.TagNumber(10)
  set cursor($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasCursor() => $_has(9);
  @$pb.TagNumber(10)
  void clearCursor() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.int get limit => $_getIZ(10);
  @$pb.TagNumber(11)
  set limit($core.int value) => $_setUnsignedInt32(10, value);
  @$pb.TagNumber(11)
  $core.bool hasLimit() => $_has(10);
  @$pb.TagNumber(11)
  void clearLimit() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get jobType => $_getSZ(11);
  @$pb.TagNumber(12)
  set jobType($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasJobType() => $_has(11);
  @$pb.TagNumber(12)
  void clearJobType() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get state => $_getSZ(12);
  @$pb.TagNumber(13)
  set state($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasState() => $_has(12);
  @$pb.TagNumber(13)
  void clearState() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.String get trigger => $_getSZ(13);
  @$pb.TagNumber(14)
  set trigger($core.String value) => $_setString(13, value);
  @$pb.TagNumber(14)
  $core.bool hasTrigger() => $_has(13);
  @$pb.TagNumber(14)
  void clearTrigger() => $_clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get fromMs => $_getI64(14);
  @$pb.TagNumber(15)
  set fromMs($fixnum.Int64 value) => $_setInt64(14, value);
  @$pb.TagNumber(15)
  $core.bool hasFromMs() => $_has(14);
  @$pb.TagNumber(15)
  void clearFromMs() => $_clearField(15);

  @$pb.TagNumber(16)
  $fixnum.Int64 get toMs => $_getI64(15);
  @$pb.TagNumber(16)
  set toMs($fixnum.Int64 value) => $_setInt64(15, value);
  @$pb.TagNumber(16)
  $core.bool hasToMs() => $_has(15);
  @$pb.TagNumber(16)
  void clearToMs() => $_clearField(16);
}

class Response extends $pb.GeneratedMessage {
  factory Response({
    $0.Status? status,
    $core.Iterable<JobType>? types,
    $core.Iterable<Job>? jobs,
    $core.Iterable<$fixnum.Int64>? previewMs,
    $core.Iterable<Run>? runs,
    Run? run,
    $core.String? nextCursor,
    Job? job,
  }) {
    final result = Response._();
    if (status != null) result.status = status;
    if (types != null) result.types.addAll(types);
    if (jobs != null) result.jobs.addAll(jobs);
    if (previewMs != null) result.previewMs.addAll(previewMs);
    if (runs != null) result.runs.addAll(runs);
    if (run != null) result.run = run;
    if (nextCursor != null) result.nextCursor = nextCursor;
    if (job != null) result.job = job;
    return result;
  }

  Response._();

  factory Response.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Response()..mergeFromBuffer(data, registry);
  factory Response.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Response()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Response',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: Response.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..pPM<JobType>(2, _omitFieldNames ? '' : 'types',
        subBuilder: JobType.$_createMessage)
    ..pPM<Job>(3, _omitFieldNames ? '' : 'jobs',
        subBuilder: Job.$_createMessage)
    ..p<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'previewMs', $pb.PbFieldType.K6)
    ..pPM<Run>(5, _omitFieldNames ? '' : 'runs',
        subBuilder: Run.$_createMessage)
    ..aOM<Run>(6, _omitFieldNames ? '' : 'run', subBuilder: Run.$_createMessage)
    ..aOS(7, _omitFieldNames ? '' : 'nextCursor')
    ..aOM<Job>(8, _omitFieldNames ? '' : 'job', subBuilder: Job.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Response clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Response copyWith(void Function(Response) updates) =>
      super.copyWith((message) => updates(message as Response)) as Response;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Response() / Response.new instead')
  static Response create() => Response._();
  static $pb.GeneratedMessage $_createMessage() => Response._();
  @$core.override
  Response createEmptyInstance() => Response._();
  @$core.pragma('dart2js:noInline')
  static Response getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Response>(Response.$_createMessage);
  static Response? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<JobType> get types => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<Job> get jobs => $_getList(2);

  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get previewMs => $_getList(3);

  @$pb.TagNumber(5)
  $pb.PbList<Run> get runs => $_getList(4);

  @$pb.TagNumber(6)
  Run get run => $_getN(5);
  @$pb.TagNumber(6)
  set run(Run value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasRun() => $_has(5);
  @$pb.TagNumber(6)
  void clearRun() => $_clearField(6);
  @$pb.TagNumber(6)
  Run ensureRun() => $_ensure(5);

  @$pb.TagNumber(7)
  $core.String get nextCursor => $_getSZ(6);
  @$pb.TagNumber(7)
  set nextCursor($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasNextCursor() => $_has(6);
  @$pb.TagNumber(7)
  void clearNextCursor() => $_clearField(7);

  @$pb.TagNumber(8)
  Job get job => $_getN(7);
  @$pb.TagNumber(8)
  set job(Job value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasJob() => $_has(7);
  @$pb.TagNumber(8)
  void clearJob() => $_clearField(8);
  @$pb.TagNumber(8)
  Job ensureJob() => $_ensure(7);
}

class ExecuteRequest extends $pb.GeneratedMessage {
  factory ExecuteRequest({
    $core.String? jobKey,
    $core.String? jobType,
    $core.String? runId,
    $fixnum.Int64? scheduledAtMs,
    $core.String? params,
    $core.int? executorIndex,
    $core.int? executorCount,
    $core.int? attempt,
    $fixnum.Int64? deadlineMs,
  }) {
    final result = ExecuteRequest._();
    if (jobKey != null) result.jobKey = jobKey;
    if (jobType != null) result.jobType = jobType;
    if (runId != null) result.runId = runId;
    if (scheduledAtMs != null) result.scheduledAtMs = scheduledAtMs;
    if (params != null) result.params = params;
    if (executorIndex != null) result.executorIndex = executorIndex;
    if (executorCount != null) result.executorCount = executorCount;
    if (attempt != null) result.attempt = attempt;
    if (deadlineMs != null) result.deadlineMs = deadlineMs;
    return result;
  }

  ExecuteRequest._();

  factory ExecuteRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExecuteRequest()..mergeFromBuffer(data, registry);
  factory ExecuteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExecuteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExecuteRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: ExecuteRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'jobKey')
    ..aOS(2, _omitFieldNames ? '' : 'jobType')
    ..aOS(3, _omitFieldNames ? '' : 'runId')
    ..aInt64(4, _omitFieldNames ? '' : 'scheduledAtMs')
    ..aOS(5, _omitFieldNames ? '' : 'params')
    ..aI(6, _omitFieldNames ? '' : 'executorIndex')
    ..aI(7, _omitFieldNames ? '' : 'executorCount')
    ..aI(8, _omitFieldNames ? '' : 'attempt')
    ..aInt64(9, _omitFieldNames ? '' : 'deadlineMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExecuteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExecuteRequest copyWith(void Function(ExecuteRequest) updates) =>
      super.copyWith((message) => updates(message as ExecuteRequest))
          as ExecuteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExecuteRequest() / ExecuteRequest.new instead')
  static ExecuteRequest create() => ExecuteRequest._();
  static $pb.GeneratedMessage $_createMessage() => ExecuteRequest._();
  @$core.override
  ExecuteRequest createEmptyInstance() => ExecuteRequest._();
  @$core.pragma('dart2js:noInline')
  static ExecuteRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExecuteRequest>(
          ExecuteRequest.$_createMessage);
  static ExecuteRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get jobKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set jobKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasJobKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearJobKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get jobType => $_getSZ(1);
  @$pb.TagNumber(2)
  set jobType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasJobType() => $_has(1);
  @$pb.TagNumber(2)
  void clearJobType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get runId => $_getSZ(2);
  @$pb.TagNumber(3)
  set runId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRunId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRunId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get scheduledAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set scheduledAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasScheduledAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearScheduledAtMs() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get params => $_getSZ(4);
  @$pb.TagNumber(5)
  set params($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasParams() => $_has(4);
  @$pb.TagNumber(5)
  void clearParams() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get executorIndex => $_getIZ(5);
  @$pb.TagNumber(6)
  set executorIndex($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExecutorIndex() => $_has(5);
  @$pb.TagNumber(6)
  void clearExecutorIndex() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get executorCount => $_getIZ(6);
  @$pb.TagNumber(7)
  set executorCount($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasExecutorCount() => $_has(6);
  @$pb.TagNumber(7)
  void clearExecutorCount() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.int get attempt => $_getIZ(7);
  @$pb.TagNumber(8)
  set attempt($core.int value) => $_setSignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasAttempt() => $_has(7);
  @$pb.TagNumber(8)
  void clearAttempt() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get deadlineMs => $_getI64(8);
  @$pb.TagNumber(9)
  set deadlineMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasDeadlineMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearDeadlineMs() => $_clearField(9);
}

class ExecuteResponse extends $pb.GeneratedMessage {
  factory ExecuteResponse({
    $0.Status? status,
    $core.String? result,
    $fixnum.Int64? startedAtMs,
    $fixnum.Int64? finishedAtMs,
  }) {
    final result$ = ExecuteResponse._();
    if (status != null) result$.status = status;
    if (result != null) result$.result = result;
    if (startedAtMs != null) result$.startedAtMs = startedAtMs;
    if (finishedAtMs != null) result$.finishedAtMs = finishedAtMs;
    return result$;
  }

  ExecuteResponse._();

  factory ExecuteResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExecuteResponse()..mergeFromBuffer(data, registry);
  factory ExecuteResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExecuteResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExecuteResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'airim.infra.cronjob'),
      createEmptyInstance: ExecuteResponse.$_createMessage)
    ..aOM<$0.Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: $0.Status.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'result')
    ..aInt64(3, _omitFieldNames ? '' : 'startedAtMs')
    ..aInt64(4, _omitFieldNames ? '' : 'finishedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExecuteResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExecuteResponse copyWith(void Function(ExecuteResponse) updates) =>
      super.copyWith((message) => updates(message as ExecuteResponse))
          as ExecuteResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExecuteResponse() / ExecuteResponse.new instead')
  static ExecuteResponse create() => ExecuteResponse._();
  static $pb.GeneratedMessage $_createMessage() => ExecuteResponse._();
  @$core.override
  ExecuteResponse createEmptyInstance() => ExecuteResponse._();
  @$core.pragma('dart2js:noInline')
  static ExecuteResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExecuteResponse>(
          ExecuteResponse.$_createMessage);
  static ExecuteResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status($0.Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get result => $_getSZ(1);
  @$pb.TagNumber(2)
  set result($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasResult() => $_has(1);
  @$pb.TagNumber(2)
  void clearResult() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get startedAtMs => $_getI64(2);
  @$pb.TagNumber(3)
  set startedAtMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStartedAtMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearStartedAtMs() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get finishedAtMs => $_getI64(3);
  @$pb.TagNumber(4)
  set finishedAtMs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFinishedAtMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearFinishedAtMs() => $_clearField(4);
}

class cronjobApi {
  final $pb.RpcClient _client;

  cronjobApi(this._client);

  $async.Future<Response> manage($pb.ClientContext? ctx, Request request) =>
      _client.invoke<Response>(ctx, 'cronjob', 'Manage', request, Response());

  /// Other services can implement this same internal RPC with these wire types.
  $async.Future<ExecuteResponse> executeCronJob(
          $pb.ClientContext? ctx, ExecuteRequest request) =>
      _client.invoke<ExecuteResponse>(
          ctx, 'cronjob', 'ExecuteCronJob', request, ExecuteResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
