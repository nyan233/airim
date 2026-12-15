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

import 'api.pb.dart' as $1;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class mediaServiceBase extends $pb.GeneratedService {
  $async.Future<$1.UploadResponse> uploadAsBot(
      $pb.ServerContext ctx, $1.BotUploadRequest request);
  $async.Future<$1.UploadResponse> beginUpload(
      $pb.ServerContext ctx, $1.BeginUploadRequest request);
  $async.Future<$1.UploadResponse> uploadChunk(
      $pb.ServerContext ctx, $1.UploadChunkRequest request);
  $async.Future<$1.UploadResponse> completeUpload(
      $pb.ServerContext ctx, $1.CompleteUploadRequest request);
  $async.Future<$1.AssetResponse> get(
      $pb.ServerContext ctx, $1.DownloadRequest request);
  $async.Future<$1.ChunkResponse> downloadChunk(
      $pb.ServerContext ctx, $1.DownloadChunkRequest request);
  $async.Future<$1.AssetResponse> checkAttachment(
      $pb.ServerContext ctx, $1.CheckAttachmentRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'UploadAsBot':
        return $1.BotUploadRequest();
      case 'BeginUpload':
        return $1.BeginUploadRequest();
      case 'UploadChunk':
        return $1.UploadChunkRequest();
      case 'CompleteUpload':
        return $1.CompleteUploadRequest();
      case 'Get':
        return $1.DownloadRequest();
      case 'DownloadChunk':
        return $1.DownloadChunkRequest();
      case 'CheckAttachment':
        return $1.CheckAttachmentRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'UploadAsBot':
        return uploadAsBot(ctx, request as $1.BotUploadRequest);
      case 'BeginUpload':
        return beginUpload(ctx, request as $1.BeginUploadRequest);
      case 'UploadChunk':
        return uploadChunk(ctx, request as $1.UploadChunkRequest);
      case 'CompleteUpload':
        return completeUpload(ctx, request as $1.CompleteUploadRequest);
      case 'Get':
        return get(ctx, request as $1.DownloadRequest);
      case 'DownloadChunk':
        return downloadChunk(ctx, request as $1.DownloadChunkRequest);
      case 'CheckAttachment':
        return checkAttachment(ctx, request as $1.CheckAttachmentRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => mediaServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => mediaServiceBase$messageJson;
}
