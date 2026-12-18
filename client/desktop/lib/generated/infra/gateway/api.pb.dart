// This is a generated file - do not edit.
//
// Generated from infra/gateway/api.proto.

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

import '../../options/method.pb.dart' as $0;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

/// Keep the gateway's original field numbers. Code follows airim.common.Status.
class Status extends $pb.GeneratedMessage {
  factory Status({
    $core.int? code,
    $core.String? message,
    $core.String? source,
  }) {
    final result = Status._();
    if (code != null) result.code = code;
    if (message != null) result.message = message;
    if (source != null) result.source = source;
    return result;
  }

  Status._();

  factory Status.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Status()..mergeFromBuffer(data, registry);
  factory Status.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Status()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Status',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: Status.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'code')
    ..aOS(2, _omitFieldNames ? '' : 'message')
    ..aOS(3, _omitFieldNames ? '' : 'source')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Status clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Status copyWith(void Function(Status) updates) =>
      super.copyWith((message) => updates(message as Status)) as Status;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Status() / Status.new instead')
  static Status create() => Status._();
  static $pb.GeneratedMessage $_createMessage() => Status._();
  @$core.override
  Status createEmptyInstance() => Status._();
  @$core.pragma('dart2js:noInline')
  static Status getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Status>(Status.$_createMessage);
  static Status? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get code => $_getIZ(0);
  @$pb.TagNumber(1)
  set code($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearCode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get message => $_getSZ(1);
  @$pb.TagNumber(2)
  set message($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get source => $_getSZ(2);
  @$pb.TagNumber(3)
  set source($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSource() => $_has(2);
  @$pb.TagNumber(3)
  void clearSource() => $_clearField(3);
}

class RegisterServiceRequest extends $pb.GeneratedMessage {
  factory RegisterServiceRequest({
    $0.ServiceMetadata? metadata,
    $core.String? nodeId,
  }) {
    final result = RegisterServiceRequest._();
    if (metadata != null) result.metadata = metadata;
    if (nodeId != null) result.nodeId = nodeId;
    return result;
  }

  RegisterServiceRequest._();

  factory RegisterServiceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterServiceRequest()..mergeFromBuffer(data, registry);
  factory RegisterServiceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterServiceRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegisterServiceRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: RegisterServiceRequest.$_createMessage)
    ..aOM<$0.ServiceMetadata>(1, _omitFieldNames ? '' : 'metadata',
        subBuilder: $0.ServiceMetadata.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'nodeId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterServiceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterServiceRequest copyWith(
          void Function(RegisterServiceRequest) updates) =>
      super.copyWith((message) => updates(message as RegisterServiceRequest))
          as RegisterServiceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RegisterServiceRequest() / RegisterServiceRequest.new instead')
  static RegisterServiceRequest create() => RegisterServiceRequest._();
  static $pb.GeneratedMessage $_createMessage() => RegisterServiceRequest._();
  @$core.override
  RegisterServiceRequest createEmptyInstance() => RegisterServiceRequest._();
  @$core.pragma('dart2js:noInline')
  static RegisterServiceRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RegisterServiceRequest>(
          RegisterServiceRequest.$_createMessage);
  static RegisterServiceRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $0.ServiceMetadata get metadata => $_getN(0);
  @$pb.TagNumber(1)
  set metadata($0.ServiceMetadata value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasMetadata() => $_has(0);
  @$pb.TagNumber(1)
  void clearMetadata() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.ServiceMetadata ensureMetadata() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get nodeId => $_getSZ(1);
  @$pb.TagNumber(2)
  set nodeId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNodeId() => $_has(1);
  @$pb.TagNumber(2)
  void clearNodeId() => $_clearField(2);
}

class RegisterServiceResponse extends $pb.GeneratedMessage {
  factory RegisterServiceResponse({
    Status? status,
  }) {
    final result = RegisterServiceResponse._();
    if (status != null) result.status = status;
    return result;
  }

  RegisterServiceResponse._();

  factory RegisterServiceResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterServiceResponse()..mergeFromBuffer(data, registry);
  factory RegisterServiceResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegisterServiceResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegisterServiceResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: RegisterServiceResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterServiceResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegisterServiceResponse copyWith(
          void Function(RegisterServiceResponse) updates) =>
      super.copyWith((message) => updates(message as RegisterServiceResponse))
          as RegisterServiceResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RegisterServiceResponse() / RegisterServiceResponse.new instead')
  static RegisterServiceResponse create() => RegisterServiceResponse._();
  static $pb.GeneratedMessage $_createMessage() => RegisterServiceResponse._();
  @$core.override
  RegisterServiceResponse createEmptyInstance() => RegisterServiceResponse._();
  @$core.pragma('dart2js:noInline')
  static RegisterServiceResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RegisterServiceResponse>(
          RegisterServiceResponse.$_createMessage);
  static RegisterServiceResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);
}

class ListRoutesRequest extends $pb.GeneratedMessage {
  factory ListRoutesRequest({
    $core.String? afterRoute,
    $core.int? limit,
    $core.String? service,
    $core.String? method,
  }) {
    final result = ListRoutesRequest._();
    if (afterRoute != null) result.afterRoute = afterRoute;
    if (limit != null) result.limit = limit;
    if (service != null) result.service = service;
    if (method != null) result.method = method;
    return result;
  }

  ListRoutesRequest._();

  factory ListRoutesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRoutesRequest()..mergeFromBuffer(data, registry);
  factory ListRoutesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRoutesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListRoutesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: ListRoutesRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'afterRoute')
    ..aI(2, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..aOS(3, _omitFieldNames ? '' : 'service')
    ..aOS(4, _omitFieldNames ? '' : 'method')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRoutesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRoutesRequest copyWith(void Function(ListRoutesRequest) updates) =>
      super.copyWith((message) => updates(message as ListRoutesRequest))
          as ListRoutesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListRoutesRequest() / ListRoutesRequest.new instead')
  static ListRoutesRequest create() => ListRoutesRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListRoutesRequest._();
  @$core.override
  ListRoutesRequest createEmptyInstance() => ListRoutesRequest._();
  @$core.pragma('dart2js:noInline')
  static ListRoutesRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListRoutesRequest>(
          ListRoutesRequest.$_createMessage);
  static ListRoutesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get afterRoute => $_getSZ(0);
  @$pb.TagNumber(1)
  set afterRoute($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAfterRoute() => $_has(0);
  @$pb.TagNumber(1)
  void clearAfterRoute() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get limit => $_getIZ(1);
  @$pb.TagNumber(2)
  set limit($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get service => $_getSZ(2);
  @$pb.TagNumber(3)
  set service($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasService() => $_has(2);
  @$pb.TagNumber(3)
  void clearService() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get method => $_getSZ(3);
  @$pb.TagNumber(4)
  set method($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMethod() => $_has(3);
  @$pb.TagNumber(4)
  void clearMethod() => $_clearField(4);
}

class ListRoutesResponse extends $pb.GeneratedMessage {
  factory ListRoutesResponse({
    Status? status,
    $core.Iterable<Route>? routes,
    $core.String? nextRoute,
  }) {
    final result = ListRoutesResponse._();
    if (status != null) result.status = status;
    if (routes != null) result.routes.addAll(routes);
    if (nextRoute != null) result.nextRoute = nextRoute;
    return result;
  }

  ListRoutesResponse._();

  factory ListRoutesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRoutesResponse()..mergeFromBuffer(data, registry);
  factory ListRoutesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListRoutesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListRoutesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: ListRoutesResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..pPM<Route>(2, _omitFieldNames ? '' : 'routes',
        subBuilder: Route.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'nextRoute')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRoutesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListRoutesResponse copyWith(void Function(ListRoutesResponse) updates) =>
      super.copyWith((message) => updates(message as ListRoutesResponse))
          as ListRoutesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListRoutesResponse() / ListRoutesResponse.new instead')
  static ListRoutesResponse create() => ListRoutesResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListRoutesResponse._();
  @$core.override
  ListRoutesResponse createEmptyInstance() => ListRoutesResponse._();
  @$core.pragma('dart2js:noInline')
  static ListRoutesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListRoutesResponse>(
          ListRoutesResponse.$_createMessage);
  static ListRoutesResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Route> get routes => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get nextRoute => $_getSZ(2);
  @$pb.TagNumber(3)
  set nextRoute($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextRoute() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextRoute() => $_clearField(3);
}

class RouteRequest extends $pb.GeneratedMessage {
  factory RouteRequest({
    $core.String? route,
  }) {
    final result = RouteRequest._();
    if (route != null) result.route = route;
    return result;
  }

  RouteRequest._();

  factory RouteRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteRequest()..mergeFromBuffer(data, registry);
  factory RouteRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: RouteRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'route')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteRequest copyWith(void Function(RouteRequest) updates) =>
      super.copyWith((message) => updates(message as RouteRequest))
          as RouteRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RouteRequest() / RouteRequest.new instead')
  static RouteRequest create() => RouteRequest._();
  static $pb.GeneratedMessage $_createMessage() => RouteRequest._();
  @$core.override
  RouteRequest createEmptyInstance() => RouteRequest._();
  @$core.pragma('dart2js:noInline')
  static RouteRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RouteRequest>(
          RouteRequest.$_createMessage);
  static RouteRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get route => $_getSZ(0);
  @$pb.TagNumber(1)
  set route($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRoute() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoute() => $_clearField(1);
}

class RouteResponse extends $pb.GeneratedMessage {
  factory RouteResponse({
    Status? status,
    Route? route,
  }) {
    final result = RouteResponse._();
    if (status != null) result.status = status;
    if (route != null) result.route = route;
    return result;
  }

  RouteResponse._();

  factory RouteResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteResponse()..mergeFromBuffer(data, registry);
  factory RouteResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: RouteResponse.$_createMessage)
    ..aOM<Status>(1, _omitFieldNames ? '' : 'status',
        subBuilder: Status.$_createMessage)
    ..aOM<Route>(2, _omitFieldNames ? '' : 'route',
        subBuilder: Route.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteResponse copyWith(void Function(RouteResponse) updates) =>
      super.copyWith((message) => updates(message as RouteResponse))
          as RouteResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RouteResponse() / RouteResponse.new instead')
  static RouteResponse create() => RouteResponse._();
  static $pb.GeneratedMessage $_createMessage() => RouteResponse._();
  @$core.override
  RouteResponse createEmptyInstance() => RouteResponse._();
  @$core.pragma('dart2js:noInline')
  static RouteResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RouteResponse>(
          RouteResponse.$_createMessage);
  static RouteResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Status get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(Status value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);
  @$pb.TagNumber(1)
  Status ensureStatus() => $_ensure(0);

  @$pb.TagNumber(2)
  Route get route => $_getN(1);
  @$pb.TagNumber(2)
  set route(Route value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasRoute() => $_has(1);
  @$pb.TagNumber(2)
  void clearRoute() => $_clearField(2);
  @$pb.TagNumber(2)
  Route ensureRoute() => $_ensure(1);
}

class RateLimit extends $pb.GeneratedMessage {
  factory RateLimit({
    $core.int? ratePerSecond,
    $core.int? burst,
  }) {
    final result = RateLimit._();
    if (ratePerSecond != null) result.ratePerSecond = ratePerSecond;
    if (burst != null) result.burst = burst;
    return result;
  }

  RateLimit._();

  factory RateLimit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RateLimit()..mergeFromBuffer(data, registry);
  factory RateLimit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RateLimit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RateLimit',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: RateLimit.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'ratePerSecond',
        fieldType: $pb.PbFieldType.OU3)
    ..aI(2, _omitFieldNames ? '' : 'burst', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RateLimit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RateLimit copyWith(void Function(RateLimit) updates) =>
      super.copyWith((message) => updates(message as RateLimit)) as RateLimit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RateLimit() / RateLimit.new instead')
  static RateLimit create() => RateLimit._();
  static $pb.GeneratedMessage $_createMessage() => RateLimit._();
  @$core.override
  RateLimit createEmptyInstance() => RateLimit._();
  @$core.pragma('dart2js:noInline')
  static RateLimit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RateLimit>(RateLimit.$_createMessage);
  static RateLimit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get ratePerSecond => $_getIZ(0);
  @$pb.TagNumber(1)
  set ratePerSecond($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRatePerSecond() => $_has(0);
  @$pb.TagNumber(1)
  void clearRatePerSecond() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get burst => $_getIZ(1);
  @$pb.TagNumber(2)
  set burst($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBurst() => $_has(1);
  @$pb.TagNumber(2)
  void clearBurst() => $_clearField(2);
}

class Route extends $pb.GeneratedMessage {
  factory Route({
    $core.String? route,
    $0.ServiceKind? kind,
    $0.MethodVisibility? visibility,
    RateLimit? defaultLimit,
    RateLimit? effectiveLimit,
    $core.bool? overridden,
    $fixnum.Int64? version,
    $core.bool? allowAnonymous,
  }) {
    final result = Route._();
    if (route != null) result.route = route;
    if (kind != null) result.kind = kind;
    if (visibility != null) result.visibility = visibility;
    if (defaultLimit != null) result.defaultLimit = defaultLimit;
    if (effectiveLimit != null) result.effectiveLimit = effectiveLimit;
    if (overridden != null) result.overridden = overridden;
    if (version != null) result.version = version;
    if (allowAnonymous != null) result.allowAnonymous = allowAnonymous;
    return result;
  }

  Route._();

  factory Route.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Route()..mergeFromBuffer(data, registry);
  factory Route.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Route()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Route',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: Route.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'route')
    ..aE<$0.ServiceKind>(2, _omitFieldNames ? '' : 'kind',
        enumValues: $0.ServiceKind.values)
    ..aE<$0.MethodVisibility>(3, _omitFieldNames ? '' : 'visibility',
        enumValues: $0.MethodVisibility.values)
    ..aOM<RateLimit>(4, _omitFieldNames ? '' : 'defaultLimit',
        subBuilder: RateLimit.$_createMessage)
    ..aOM<RateLimit>(5, _omitFieldNames ? '' : 'effectiveLimit',
        subBuilder: RateLimit.$_createMessage)
    ..aOB(6, _omitFieldNames ? '' : 'overridden')
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(8, _omitFieldNames ? '' : 'allowAnonymous')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Route clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Route copyWith(void Function(Route) updates) =>
      super.copyWith((message) => updates(message as Route)) as Route;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Route() / Route.new instead')
  static Route create() => Route._();
  static $pb.GeneratedMessage $_createMessage() => Route._();
  @$core.override
  Route createEmptyInstance() => Route._();
  @$core.pragma('dart2js:noInline')
  static Route getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Route>(Route.$_createMessage);
  static Route? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get route => $_getSZ(0);
  @$pb.TagNumber(1)
  set route($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRoute() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoute() => $_clearField(1);

  @$pb.TagNumber(2)
  $0.ServiceKind get kind => $_getN(1);
  @$pb.TagNumber(2)
  set kind($0.ServiceKind value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $0.MethodVisibility get visibility => $_getN(2);
  @$pb.TagNumber(3)
  set visibility($0.MethodVisibility value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasVisibility() => $_has(2);
  @$pb.TagNumber(3)
  void clearVisibility() => $_clearField(3);

  @$pb.TagNumber(4)
  RateLimit get defaultLimit => $_getN(3);
  @$pb.TagNumber(4)
  set defaultLimit(RateLimit value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasDefaultLimit() => $_has(3);
  @$pb.TagNumber(4)
  void clearDefaultLimit() => $_clearField(4);
  @$pb.TagNumber(4)
  RateLimit ensureDefaultLimit() => $_ensure(3);

  @$pb.TagNumber(5)
  RateLimit get effectiveLimit => $_getN(4);
  @$pb.TagNumber(5)
  set effectiveLimit(RateLimit value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasEffectiveLimit() => $_has(4);
  @$pb.TagNumber(5)
  void clearEffectiveLimit() => $_clearField(5);
  @$pb.TagNumber(5)
  RateLimit ensureEffectiveLimit() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.bool get overridden => $_getBF(5);
  @$pb.TagNumber(6)
  set overridden($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasOverridden() => $_has(5);
  @$pb.TagNumber(6)
  void clearOverridden() => $_clearField(6);

  /// Pass this value when updating or resetting the limit.
  @$pb.TagNumber(7)
  $fixnum.Int64 get version => $_getI64(6);
  @$pb.TagNumber(7)
  set version($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get allowAnonymous => $_getBF(7);
  @$pb.TagNumber(8)
  set allowAnonymous($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasAllowAnonymous() => $_has(7);
  @$pb.TagNumber(8)
  void clearAllowAnonymous() => $_clearField(8);
}

class UpdateRateLimitRequest extends $pb.GeneratedMessage {
  factory UpdateRateLimitRequest({
    $core.String? route,
    RateLimit? limit,
    $fixnum.Int64? version,
  }) {
    final result = UpdateRateLimitRequest._();
    if (route != null) result.route = route;
    if (limit != null) result.limit = limit;
    if (version != null) result.version = version;
    return result;
  }

  UpdateRateLimitRequest._();

  factory UpdateRateLimitRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateRateLimitRequest()..mergeFromBuffer(data, registry);
  factory UpdateRateLimitRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateRateLimitRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateRateLimitRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: UpdateRateLimitRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'route')
    ..aOM<RateLimit>(2, _omitFieldNames ? '' : 'limit',
        subBuilder: RateLimit.$_createMessage)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateRateLimitRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateRateLimitRequest copyWith(
          void Function(UpdateRateLimitRequest) updates) =>
      super.copyWith((message) => updates(message as UpdateRateLimitRequest))
          as UpdateRateLimitRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateRateLimitRequest() / UpdateRateLimitRequest.new instead')
  static UpdateRateLimitRequest create() => UpdateRateLimitRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpdateRateLimitRequest._();
  @$core.override
  UpdateRateLimitRequest createEmptyInstance() => UpdateRateLimitRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateRateLimitRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateRateLimitRequest>(
          UpdateRateLimitRequest.$_createMessage);
  static UpdateRateLimitRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get route => $_getSZ(0);
  @$pb.TagNumber(1)
  set route($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRoute() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoute() => $_clearField(1);

  @$pb.TagNumber(2)
  RateLimit get limit => $_getN(1);
  @$pb.TagNumber(2)
  set limit(RateLimit value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);
  @$pb.TagNumber(2)
  RateLimit ensureLimit() => $_ensure(1);

  @$pb.TagNumber(3)
  $fixnum.Int64 get version => $_getI64(2);
  @$pb.TagNumber(3)
  set version($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearVersion() => $_clearField(3);
}

class ResetRateLimitRequest extends $pb.GeneratedMessage {
  factory ResetRateLimitRequest({
    $core.String? route,
    $fixnum.Int64? version,
  }) {
    final result = ResetRateLimitRequest._();
    if (route != null) result.route = route;
    if (version != null) result.version = version;
    return result;
  }

  ResetRateLimitRequest._();

  factory ResetRateLimitRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResetRateLimitRequest()..mergeFromBuffer(data, registry);
  factory ResetRateLimitRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResetRateLimitRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResetRateLimitRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.gateway'),
      createEmptyInstance: ResetRateLimitRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'route')
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResetRateLimitRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResetRateLimitRequest copyWith(
          void Function(ResetRateLimitRequest) updates) =>
      super.copyWith((message) => updates(message as ResetRateLimitRequest))
          as ResetRateLimitRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ResetRateLimitRequest() / ResetRateLimitRequest.new instead')
  static ResetRateLimitRequest create() => ResetRateLimitRequest._();
  static $pb.GeneratedMessage $_createMessage() => ResetRateLimitRequest._();
  @$core.override
  ResetRateLimitRequest createEmptyInstance() => ResetRateLimitRequest._();
  @$core.pragma('dart2js:noInline')
  static ResetRateLimitRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ResetRateLimitRequest>(
          ResetRateLimitRequest.$_createMessage);
  static ResetRateLimitRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get route => $_getSZ(0);
  @$pb.TagNumber(1)
  set route($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRoute() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoute() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get version => $_getI64(1);
  @$pb.TagNumber(2)
  set version($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearVersion() => $_clearField(2);
}

class gatewayApi {
  final $pb.RpcClient _client;

  gatewayApi(this._client);

  $async.Future<RegisterServiceResponse> registerService(
          $pb.ClientContext? ctx, RegisterServiceRequest request) =>
      _client.invoke<RegisterServiceResponse>(ctx, 'gateway', 'RegisterService',
          request, RegisterServiceResponse());
  $async.Future<ListRoutesResponse> listRoutes(
          $pb.ClientContext? ctx, ListRoutesRequest request) =>
      _client.invoke<ListRoutesResponse>(
          ctx, 'gateway', 'ListRoutes', request, ListRoutesResponse());
  $async.Future<RouteResponse> getRateLimit(
          $pb.ClientContext? ctx, RouteRequest request) =>
      _client.invoke<RouteResponse>(
          ctx, 'gateway', 'GetRateLimit', request, RouteResponse());
  $async.Future<RouteResponse> updateRateLimit(
          $pb.ClientContext? ctx, UpdateRateLimitRequest request) =>
      _client.invoke<RouteResponse>(
          ctx, 'gateway', 'UpdateRateLimit', request, RouteResponse());
  $async.Future<RouteResponse> resetRateLimit(
          $pb.ClientContext? ctx, ResetRateLimitRequest request) =>
      _client.invoke<RouteResponse>(
          ctx, 'gateway', 'ResetRateLimit', request, RouteResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
