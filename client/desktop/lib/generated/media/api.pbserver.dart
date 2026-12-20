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

import '../infra/mq/api.pb.dart' as $1;
import 'api.pb.dart' as $2;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class mediaServiceBase extends $pb.GeneratedService {
  $async.Future<$2.UploadResponse> uploadAsBot(
      $pb.ServerContext ctx, $2.BotUploadRequest request);
  $async.Future<$2.UploadResponse> preUpload(
      $pb.ServerContext ctx, $2.BeginUploadRequest request);
  $async.Future<$1.DeliveryResponse> handleStorage(
      $pb.ServerContext ctx, $1.DeliveryRequest request);
  $async.Future<$2.AssetResponse> inspectFile(
      $pb.ServerContext ctx, $2.InspectFileRequest request);
  $async.Future<$2.UploadResponse> beginUpload(
      $pb.ServerContext ctx, $2.BeginUploadRequest request);
  $async.Future<$2.UploadResponse> uploadChunk(
      $pb.ServerContext ctx, $2.UploadChunkRequest request);
  $async.Future<$2.UploadResponse> completeUpload(
      $pb.ServerContext ctx, $2.CompleteUploadRequest request);
  $async.Future<$2.AssetResponse> get(
      $pb.ServerContext ctx, $2.DownloadRequest request);
  $async.Future<$2.ChunkResponse> downloadChunk(
      $pb.ServerContext ctx, $2.DownloadChunkRequest request);
  $async.Future<$2.AssetResponse> checkAttachment(
      $pb.ServerContext ctx, $2.CheckAttachmentRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'UploadAsBot':
        return $2.BotUploadRequest();
      case 'PreUpload':
        return $2.BeginUploadRequest();
      case 'HandleStorage':
        return $1.DeliveryRequest();
      case 'InspectFile':
        return $2.InspectFileRequest();
      case 'BeginUpload':
        return $2.BeginUploadRequest();
      case 'UploadChunk':
        return $2.UploadChunkRequest();
      case 'CompleteUpload':
        return $2.CompleteUploadRequest();
      case 'Get':
        return $2.DownloadRequest();
      case 'DownloadChunk':
        return $2.DownloadChunkRequest();
      case 'CheckAttachment':
        return $2.CheckAttachmentRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'UploadAsBot':
        return uploadAsBot(ctx, request as $2.BotUploadRequest);
      case 'PreUpload':
        return preUpload(ctx, request as $2.BeginUploadRequest);
      case 'HandleStorage':
        return handleStorage(ctx, request as $1.DeliveryRequest);
      case 'InspectFile':
        return inspectFile(ctx, request as $2.InspectFileRequest);
      case 'BeginUpload':
        return beginUpload(ctx, request as $2.BeginUploadRequest);
      case 'UploadChunk':
        return uploadChunk(ctx, request as $2.UploadChunkRequest);
      case 'CompleteUpload':
        return completeUpload(ctx, request as $2.CompleteUploadRequest);
      case 'Get':
        return get(ctx, request as $2.DownloadRequest);
      case 'DownloadChunk':
        return downloadChunk(ctx, request as $2.DownloadChunkRequest);
      case 'CheckAttachment':
        return checkAttachment(ctx, request as $2.CheckAttachmentRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => mediaServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => mediaServiceBase$messageJson;
}
