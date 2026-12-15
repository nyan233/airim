// This is a generated file - do not edit.
//
// Generated from infra/mq/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'api.pb.dart' as $1;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class mqServiceBase extends $pb.GeneratedService {
  $async.Future<$1.PublishResponse> publish(
      $pb.ServerContext ctx, $1.PublishRequest request);
  $async.Future<$1.PublishBatchResponse> publishBatch(
      $pb.ServerContext ctx, $1.PublishBatchRequest request);
  $async.Future<$1.AdminResponse> createTopic(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getTopic(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listTopics(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> updateTopic(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> deleteTopic(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> createSubscription(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getSubscription(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listSubscriptions(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> updateSubscription(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> deleteSubscription(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getTopicStats(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listPartitions(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getSubscriptionStats(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listDeliveries(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getDelivery(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getMessage(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listMessages(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> pausePublish(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> resumePublish(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> pauseDelivery(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> resumeDelivery(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> retryDelivery(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> createReplay(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getOperation(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listOperations(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listAdminOperations(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> listNodes(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> getNodeStatus(
      $pb.ServerContext ctx, $1.AdminRequest request);
  $async.Future<$1.AdminResponse> drainNode(
      $pb.ServerContext ctx, $1.AdminRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Publish':
        return $1.PublishRequest();
      case 'PublishBatch':
        return $1.PublishBatchRequest();
      case 'CreateTopic':
        return $1.AdminRequest();
      case 'GetTopic':
        return $1.AdminRequest();
      case 'ListTopics':
        return $1.AdminRequest();
      case 'UpdateTopic':
        return $1.AdminRequest();
      case 'DeleteTopic':
        return $1.AdminRequest();
      case 'CreateSubscription':
        return $1.AdminRequest();
      case 'GetSubscription':
        return $1.AdminRequest();
      case 'ListSubscriptions':
        return $1.AdminRequest();
      case 'UpdateSubscription':
        return $1.AdminRequest();
      case 'DeleteSubscription':
        return $1.AdminRequest();
      case 'GetTopicStats':
        return $1.AdminRequest();
      case 'ListPartitions':
        return $1.AdminRequest();
      case 'GetSubscriptionStats':
        return $1.AdminRequest();
      case 'ListDeliveries':
        return $1.AdminRequest();
      case 'GetDelivery':
        return $1.AdminRequest();
      case 'GetMessage':
        return $1.AdminRequest();
      case 'ListMessages':
        return $1.AdminRequest();
      case 'PausePublish':
        return $1.AdminRequest();
      case 'ResumePublish':
        return $1.AdminRequest();
      case 'PauseDelivery':
        return $1.AdminRequest();
      case 'ResumeDelivery':
        return $1.AdminRequest();
      case 'RetryDelivery':
        return $1.AdminRequest();
      case 'CreateReplay':
        return $1.AdminRequest();
      case 'GetOperation':
        return $1.AdminRequest();
      case 'ListOperations':
        return $1.AdminRequest();
      case 'ListAdminOperations':
        return $1.AdminRequest();
      case 'ListNodes':
        return $1.AdminRequest();
      case 'GetNodeStatus':
        return $1.AdminRequest();
      case 'DrainNode':
        return $1.AdminRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Publish':
        return publish(ctx, request as $1.PublishRequest);
      case 'PublishBatch':
        return publishBatch(ctx, request as $1.PublishBatchRequest);
      case 'CreateTopic':
        return createTopic(ctx, request as $1.AdminRequest);
      case 'GetTopic':
        return getTopic(ctx, request as $1.AdminRequest);
      case 'ListTopics':
        return listTopics(ctx, request as $1.AdminRequest);
      case 'UpdateTopic':
        return updateTopic(ctx, request as $1.AdminRequest);
      case 'DeleteTopic':
        return deleteTopic(ctx, request as $1.AdminRequest);
      case 'CreateSubscription':
        return createSubscription(ctx, request as $1.AdminRequest);
      case 'GetSubscription':
        return getSubscription(ctx, request as $1.AdminRequest);
      case 'ListSubscriptions':
        return listSubscriptions(ctx, request as $1.AdminRequest);
      case 'UpdateSubscription':
        return updateSubscription(ctx, request as $1.AdminRequest);
      case 'DeleteSubscription':
        return deleteSubscription(ctx, request as $1.AdminRequest);
      case 'GetTopicStats':
        return getTopicStats(ctx, request as $1.AdminRequest);
      case 'ListPartitions':
        return listPartitions(ctx, request as $1.AdminRequest);
      case 'GetSubscriptionStats':
        return getSubscriptionStats(ctx, request as $1.AdminRequest);
      case 'ListDeliveries':
        return listDeliveries(ctx, request as $1.AdminRequest);
      case 'GetDelivery':
        return getDelivery(ctx, request as $1.AdminRequest);
      case 'GetMessage':
        return getMessage(ctx, request as $1.AdminRequest);
      case 'ListMessages':
        return listMessages(ctx, request as $1.AdminRequest);
      case 'PausePublish':
        return pausePublish(ctx, request as $1.AdminRequest);
      case 'ResumePublish':
        return resumePublish(ctx, request as $1.AdminRequest);
      case 'PauseDelivery':
        return pauseDelivery(ctx, request as $1.AdminRequest);
      case 'ResumeDelivery':
        return resumeDelivery(ctx, request as $1.AdminRequest);
      case 'RetryDelivery':
        return retryDelivery(ctx, request as $1.AdminRequest);
      case 'CreateReplay':
        return createReplay(ctx, request as $1.AdminRequest);
      case 'GetOperation':
        return getOperation(ctx, request as $1.AdminRequest);
      case 'ListOperations':
        return listOperations(ctx, request as $1.AdminRequest);
      case 'ListAdminOperations':
        return listAdminOperations(ctx, request as $1.AdminRequest);
      case 'ListNodes':
        return listNodes(ctx, request as $1.AdminRequest);
      case 'GetNodeStatus':
        return getNodeStatus(ctx, request as $1.AdminRequest);
      case 'DrainNode':
        return drainNode(ctx, request as $1.AdminRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => mqServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => mqServiceBase$messageJson;
}
