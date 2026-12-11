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

import 'api.pb.dart' as $0;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class mediaServiceBase extends $pb.GeneratedService {
  $async.Future<$0.UploadResponse> beginUpload(
      $pb.ServerContext ctx, $0.BeginUploadRequest request);
  $async.Future<$0.UploadResponse> uploadChunk(
      $pb.ServerContext ctx, $0.UploadChunkRequest request);
  $async.Future<$0.UploadResponse> completeUpload(
      $pb.ServerContext ctx, $0.CompleteUploadRequest request);
  $async.Future<$0.AssetResponse> get(
      $pb.ServerContext ctx, $0.DownloadRequest request);
  $async.Future<$0.ChunkResponse> downloadChunk(
      $pb.ServerContext ctx, $0.DownloadChunkRequest request);
  $async.Future<$0.AssetResponse> checkAttachment(
      $pb.ServerContext ctx, $0.CheckAttachmentRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'BeginUpload':
        return $0.BeginUploadRequest();
      case 'UploadChunk':
        return $0.UploadChunkRequest();
      case 'CompleteUpload':
        return $0.CompleteUploadRequest();
      case 'Get':
        return $0.DownloadRequest();
      case 'DownloadChunk':
        return $0.DownloadChunkRequest();
      case 'CheckAttachment':
        return $0.CheckAttachmentRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'BeginUpload':
        return beginUpload(ctx, request as $0.BeginUploadRequest);
      case 'UploadChunk':
        return uploadChunk(ctx, request as $0.UploadChunkRequest);
      case 'CompleteUpload':
        return completeUpload(ctx, request as $0.CompleteUploadRequest);
      case 'Get':
        return get(ctx, request as $0.DownloadRequest);
      case 'DownloadChunk':
        return downloadChunk(ctx, request as $0.DownloadChunkRequest);
      case 'CheckAttachment':
        return checkAttachment(ctx, request as $0.CheckAttachmentRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => mediaServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => mediaServiceBase$messageJson;
}
