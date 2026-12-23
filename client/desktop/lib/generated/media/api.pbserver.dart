// This is a generated file - do not edit.
//
// Generated from media/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import '../infra/cronjob/api.pb.dart' as $2;
import '../infra/mq/api.pb.dart' as $1;
import 'api.pb.dart' as $3;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class mediaServiceBase extends $pb.GeneratedService {
  $async.Future<$3.UploadResponse> uploadAsBot(
      $pb.ServerContext ctx, $3.BotUploadRequest request);
  $async.Future<$3.UploadResponse> preUpload(
      $pb.ServerContext ctx, $3.BeginUploadRequest request);
  $async.Future<$1.DeliveryResponse> handleStorage(
      $pb.ServerContext ctx, $1.DeliveryRequest request);
  $async.Future<$3.AssetResponse> inspectFile(
      $pb.ServerContext ctx, $3.InspectFileRequest request);
  $async.Future<$3.UploadResponse> beginUpload(
      $pb.ServerContext ctx, $3.BeginUploadRequest request);
  $async.Future<$3.UploadResponse> uploadChunk(
      $pb.ServerContext ctx, $3.UploadChunkRequest request);
  $async.Future<$3.UploadResponse> completeUpload(
      $pb.ServerContext ctx, $3.CompleteUploadRequest request);
  $async.Future<$3.AssetResponse> get(
      $pb.ServerContext ctx, $3.DownloadRequest request);
  $async.Future<$3.ChunkResponse> downloadChunk(
      $pb.ServerContext ctx, $3.DownloadChunkRequest request);
  $async.Future<$3.AssetResponse> checkAttachment(
      $pb.ServerContext ctx, $3.CheckAttachmentRequest request);
  $async.Future<$2.ExecuteResponse> executeCronJob(
      $pb.ServerContext ctx, $2.ExecuteRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'UploadAsBot':
        return $3.BotUploadRequest();
      case 'PreUpload':
        return $3.BeginUploadRequest();
      case 'HandleStorage':
        return $1.DeliveryRequest();
      case 'InspectFile':
        return $3.InspectFileRequest();
      case 'BeginUpload':
        return $3.BeginUploadRequest();
      case 'UploadChunk':
        return $3.UploadChunkRequest();
      case 'CompleteUpload':
        return $3.CompleteUploadRequest();
      case 'Get':
        return $3.DownloadRequest();
      case 'DownloadChunk':
        return $3.DownloadChunkRequest();
      case 'CheckAttachment':
        return $3.CheckAttachmentRequest();
      case 'ExecuteCronJob':
        return $2.ExecuteRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'UploadAsBot':
        return uploadAsBot(ctx, request as $3.BotUploadRequest);
      case 'PreUpload':
        return preUpload(ctx, request as $3.BeginUploadRequest);
      case 'HandleStorage':
        return handleStorage(ctx, request as $1.DeliveryRequest);
      case 'InspectFile':
        return inspectFile(ctx, request as $3.InspectFileRequest);
      case 'BeginUpload':
        return beginUpload(ctx, request as $3.BeginUploadRequest);
      case 'UploadChunk':
        return uploadChunk(ctx, request as $3.UploadChunkRequest);
      case 'CompleteUpload':
        return completeUpload(ctx, request as $3.CompleteUploadRequest);
      case 'Get':
        return get(ctx, request as $3.DownloadRequest);
      case 'DownloadChunk':
        return downloadChunk(ctx, request as $3.DownloadChunkRequest);
      case 'CheckAttachment':
        return checkAttachment(ctx, request as $3.CheckAttachmentRequest);
      case 'ExecuteCronJob':
        return executeCronJob(ctx, request as $2.ExecuteRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => mediaServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => mediaServiceBase$messageJson;
}
