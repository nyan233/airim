import 'dart:async';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';

import '../generated/client/runtime.pb.dart';
import '../generated/media/api.pb.dart' as media;
import '../generated/timeline/api.pb.dart' as pb;
import '../l10n/generated/app_localizations.dart';
import 'chat_model.dart';
import 'native_core.dart';

/// A page belongs to one runtime session, including requests issued after
/// returning from the system picker. Never switch a pending action to another user.
class TimelineApi {
  final ChatModel model;
  final String _token;
  final Int64 owner;
  TimelineApi(this.model)
    : _token = model.state.session.sessionToken,
      owner = model.myId;

  bool get current =>
      !model.disposed &&
      model.loggedIn &&
      model.myId == owner &&
      model.state.session.sessionToken == _token;
  bool get active => current && model.inForeground;
  int get revision => model.timelineRevision.value;

  String name(Int64 user, AppLocalizations l10n) => user == owner
      ? model.myName
      : model.title(ConversationState(peerId: user), l10n);
  String? avatar(Int64 user) => user == owner
      ? model.state.session.profile.avatarUrl
      : model.profiles['$user']?.avatarUrl;

  Future<T> call<T>(
    String method,
    GeneratedMessage input,
    T Function(List<int>) decode,
  ) async {
    if (!active) throw const TimelineCancelled();
    final result = await model.call('timeline/$method', input, decode);
    if (!current) throw const TimelineCancelled();
    return result;
  }

  Future<pb.FeedResponse> page(Int64? author, String cursor) => author == null
      ? call(
          'ListFeed',
          pb.ListFeedRequest(cursor: cursor),
          pb.FeedResponse.fromBuffer,
        )
      : call(
          'ListUserPosts',
          pb.ListUserPostsRequest(authorId: author, cursor: cursor),
          pb.FeedResponse.fromBuffer,
        );

  Future<pb.PostResponse> post(String id) => call(
    'GetPost',
    pb.GetPostRequest(postId: id),
    pb.PostResponse.fromBuffer,
  );

  Future<pb.InteractionsResponse> interactions(
    String id,
    bool likes,
    String cursor,
  ) => call(
    likes ? 'ListLikes' : 'ListComments',
    pb.ListInteractionsRequest(postId: id, cursor: cursor),
    pb.InteractionsResponse.fromBuffer,
  );

  Future<pb.NotificationsResponse> inbox(Int64 before) => call(
    'ListNotifications',
    pb.ListNotificationsRequest(beforeSeq: before),
    pb.NotificationsResponse.fromBuffer,
  );

  /// Null means an unrestricted lifetime. Fail closed on missing or expired results.
  Future<Duration?> remainingVisibility(String id) async {
    final elapsed = Stopwatch()..start();
    final result = await call(
      'CheckVisibility',
      pb.CheckVisibilityRequest(postIds: [id]),
      pb.VisibilityResponse.fromBuffer,
    );
    if (result.posts.length != 1 ||
        result.posts.first.id != id ||
        !result.posts.first.visible) {
      throw StateError('该动态已不可见');
    }
    final until = result.posts.first.visibleUntilMs;
    if (until.isZero) return null;
    final remaining =
        Duration(milliseconds: (until - result.serverNowMs).toInt()) -
        elapsed.elapsed;
    if (result.serverNowMs <= Int64.ZERO || remaining <= Duration.zero) {
      throw StateError('该动态已不可见');
    }
    return remaining;
  }

  // No shared chat cache or resource-only lookup. Every block is bound to
  // the post and is reauthorized by media, including the author's own media.
  Future<Uint8List> download(
    String postId,
    String resourceId,
    bool Function() mounted,
  ) async {
    final generation = revision;
    void check() {
      if (!mounted() || !active || revision != generation) {
        throw const TimelineCancelled();
      }
    }

    check();
    final ref = media.DownloadRequest(postId: postId, resourceId: resourceId);
    final asset = (await model.call(
      'media/Get',
      ref,
      media.AssetResponse.fromBuffer,
    )).asset;
    check();
    final size = asset.size.toInt(), block = asset.chunkSize.toInt();
    if (asset.resourceId != resourceId ||
        size < 1 ||
        size > 100 * 1024 * 1024 ||
        block <= 0) {
      throw const FormatException('无效的媒体信息');
    }
    final bytes = Uint8List(size);
    for (var offset = 0; offset < size; offset += block) {
      final chunk = await model.call(
        'media/DownloadChunk',
        media.DownloadChunkRequest(
          resource: ref,
          index: Int64(offset ~/ block),
        ),
        media.ChunkResponse.fromBuffer,
      );
      check();
      if (chunk.data.length != (size - offset).clamp(0, block)) {
        throw const FormatException('文件不完整');
      }
      bytes.setRange(offset, offset + chunk.data.length, chunk.data);
    }
    return bytes;
  }
}

class TimelineCancelled implements Exception {
  const TimelineCancelled();
}

bool unavailable(Object e) =>
    e is CoreException &&
    e.source == 'timeline' &&
    e.code == pb.ErrorCode.TIMELINE_POST_UNAVAILABLE.value;

bool rejected(Object e) => e is CoreException && e.code > 0;

String timelineError(Object e) {
  if (e is TimelineCancelled) return '页面状态已变化，请重试';
  if (e is CoreException && e.source == 'timeline') {
    return switch (pb.ErrorCode.valueOf(e.code)) {
      pb.ErrorCode.TIMELINE_POST_UNAVAILABLE => '该动态已不可见',
      pb.ErrorCode.TIMELINE_FORBIDDEN => '当前无法进行此操作',
      pb.ErrorCode.TIMELINE_VERSION_CONFLICT => '设置已在其他设备修改，请重新加载后确认',
      pb.ErrorCode.TIMELINE_INVALID_ARGUMENT => '内容格式不正确，请检查后重试',
      pb.ErrorCode.TIMELINE_IDEMPOTENCY_CONFLICT => '请求内容已改变，请重新确认',
      _ => '朋友圈暂时不可用，请重试',
    };
  }
  if (e is CoreException && e.source == 'media') return '媒体不可用，请检查文件和访问权限';
  if (e is StateError) return e.message;
  return '暂时无法连接，请稍后重试';
}
