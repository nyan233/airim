import 'dart:async';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';

import '../generated/client/runtime.pb.dart';
import '../generated/media/api.pb.dart' as media;
import '../generated/timeline/api.pb.dart' as pb;
import '../l10n/generated/app_localizations.dart';
import 'chat_model.dart';
import 'client_issue.dart';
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
      throw ClientIssue.postUnavailable;
    }
    final until = result.posts.first.visibleUntilMs;
    if (until.isZero) return null;
    final remaining =
        Duration(milliseconds: (until - result.serverNowMs).toInt()) -
        elapsed.elapsed;
    if (result.serverNowMs <= Int64.ZERO || remaining <= Duration.zero) {
      throw ClientIssue.postUnavailable;
    }
    return remaining;
  }

  // Authorize in the post context, even for the author. The core uses the
  // returned file header for ranges. Cancel on account or post changes.
  Future<Uint8List> download(
    String postId,
    String resourceId,
    bool Function() mounted, {
    void Function(double)? onProgress,
  }) async {
    final generation = revision;
    void check() {
      if (!mounted() || !active || revision != generation) {
        throw const TimelineCancelled();
      }
    }

    check();
    final ref = media.DownloadRequest(
      sessionToken: _token,
      postId: postId,
      resourceId: resourceId,
    );
    final asset = (await model.call(
      'media/Get',
      ref,
      media.AssetResponse.fromBuffer,
    )).asset;
    check();
    final size = asset.fileSize.toInt(), block = asset.chunkSize.toInt();
    if (!asset.ready ||
        asset.mode != media.Mode.MODE_SERVER_ENCRYPTED ||
        asset.fileId != resourceId ||
        size < 1 ||
        size > 100 * 1024 * 1024 ||
        block <= 0) {
      throw ClientIssue.invalidMedia;
    }
    final bytes = Uint8List(size);
    for (var offset = 0; offset < size; offset += block) {
      final chunk = await model.call(
        'media/DownloadChunk',
        media.DownloadChunkRequest(
          sessionToken: _token,
          resource: ref,
          index: Int64(offset ~/ block),
        ),
        media.ChunkResponse.fromBuffer,
      );
      check();
      if (chunk.data.length != (size - offset).clamp(0, block)) {
        throw ClientIssue.incompleteFile;
      }
      bytes.setRange(offset, offset + chunk.data.length, chunk.data);
      onProgress?.call((offset + chunk.data.length) / size);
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
