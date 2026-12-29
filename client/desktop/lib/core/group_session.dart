part of 'chat_model.dart';

extension GroupSession on ChatModel {
  String draftKey(String key) {
    if (!key.startsWith('g:')) return key;
    final rev = room(key.substring(2))?.self.joinedRevision ?? Int64.ZERO;
    return rev == Int64.ZERO ? key : '$key:$rev';
  }

  Future<void> _restoreGroupPreferences(
    String token,
    List<group.Group> snapshot,
  ) async {
    for (final g in snapshot) {
      if (disposed || state.session.sessionToken != token) return;
      final key = 'g:${g.groupId}';
      if (preferences.containsKey(key) || !_fetchingGroupPreferences.add(key)) {
        continue;
      }
      try {
        final res = await call(
          'user/GetConversationPreferences',
          user.GetConversationPreferencesRequest(
            sessionToken: token,
            groupId: g.groupId,
          ),
          user.PreferencesResponse.fromBuffer,
        );
        if (disposed || state.session.sessionToken != token) return;
        if (res.hasPreferences() &&
            room(g.groupId)?.self.joinedRevision == g.self.joinedRevision) {
          preferences.putIfAbsent(key, () => res.preferences);
          if (res.preferences.pinned || res.preferences.muted) _notify();
        }
      } catch (_) {
        // Retry missing preferences on the next directory refresh.
      } finally {
        _fetchingGroupPreferences.remove(key);
      }
    }
  }

  group.Group? room(String id) =>
      groups.where((g) => g.groupId == id).firstOrNull;

  Future<group.Group> roomInfo(String id) async {
    final token = state.session.sessionToken;
    final result = await call(
      'group/Get',
      group.GroupRequest(groupId: id),
      group.GroupResponse.fromBuffer,
    );
    _checkSession(token);
    if (!result.hasGroup() || result.group.groupId != id) {
      throw ClientIssue.invalidMetadata;
    }
    return _rememberGroup(result.group);
  }

  group.Group _rememberGroup(group.Group g) {
    final previous = room(g.groupId);
    if (previous != null && previous.revision > g.revision) return previous;
    if (previous != null &&
        previous.self.joinedRevision != g.self.joinedRevision) {
      _forgetRoom(g.groupId);
    }
    if (previous?.avatarFileId != g.avatarFileId) {
      _groupPhotos.remove(previous?.avatarFileId);
    }
    groups = [
      for (final item in groups)
        if (item.groupId != g.groupId) item,
      g,
    ];
    _notify();
    return g;
  }

  Future<group.MembersResponse> findMembers(
    String id,
    String query, {
    Int64? after,
    group.Role? role,
    bool? muted,
  }) async {
    final token = state.session.sessionToken;
    final response = await call(
      'group/SearchMembers',
      group.SearchMembersRequest(
        groupId: id,
        query: query,
        afterUserId: after,
        limit: 20,
        role: role,
        muted: muted,
      ),
      group.MembersResponse.fromBuffer,
    );
    _checkSession(token);
    return response;
  }

  Future<List<group.Member>> lookupMembers(
    String id,
    Iterable<Int64> ids,
  ) async {
    final token = state.session.sessionToken;
    final list = ids.toSet().toList();
    final result = <group.Member>[];
    for (var i = 0; i < list.length; i += 100) {
      final page = await call(
        'group/LookupMembers',
        group.LookupRequest(groupId: id, userIds: list.skip(i).take(100)),
        group.MembersResponse.fromBuffer,
      );
      _checkSession(token);
      result.addAll(page.members);
    }
    return result;
  }

  Future<group.Group> updateRoom(group.UpdateRequest req) async {
    final token = state.session.sessionToken;
    final response = await call(
      'group/Update',
      req,
      group.GroupResponse.fromBuffer,
    );
    _checkSession(token);
    if (!response.hasGroup()) throw ClientIssue.invalidMetadata;
    return _rememberGroup(response.group);
  }

  Future<void> changeRoomMember(
    String route,
    GeneratedMessage request,
    String groupId, {
    bool leaving = false,
  }) async {
    final token = state.session.sessionToken;
    await call(route, request, group.MemberResponse.fromBuffer);
    _checkSession(token);
    if (leaving) {
      selected = null;
      _forgetRoom(groupId);
      groups.removeWhere((g) => g.groupId == groupId);
      await sync();
    } else {
      await roomInfo(groupId);
    }
  }

  void _forgetRoom(String id) {
    outbox.forgetGroup(id);
    final key = 'g:$id';
    _history.remove(key);
    historyMore.remove(key);
    _inviteIds.removeWhere((target, _) => target.$1 == id);
    preferences.remove(key);
    _groupPhotos.remove(room(id)?.avatarFileId);
    failedSends = failedSends.where((f) => f.send.groupId != id).toList();
  }

  Future<void> roomPreference(
    ConversationState c, {
    bool? pinned,
    bool? muted,
  }) async {
    final token = state.session.sessionToken;
    final response = await call(
      'user/SetConversationPreferences',
      user.SetConversationPreferencesRequest(
        groupId: c.groupId,
        pinned: pinned,
        muted: muted,
      ),
      user.PreferencesResponse.fromBuffer,
    );
    _checkSession(token);
    preferences['g:${c.groupId}'] = response.preferences;
    _notify();
  }

  List<msg.Entry> mentionsFor(ConversationState c) {
    if (c.groupId.isEmpty) return const [];
    final info = room(c.groupId);
    final self = info?.hasSelf() == true ? info!.self : null;
    final joined = self?.joinedRevision ?? c.joinedRevision;
    final head = self?.joinedAfterMsgId ?? c.joinedAfterMsgId;
    if (joined <= Int64.ZERO) return const [];
    return c.messages
        .where(
          (e) =>
              e.msgId > head &&
              isUnread(c, e) &&
              e.content.hasRichText() &&
              e.content.richText.mentionRevision >= joined &&
              e.content.richText.nodes.any((n) => n.mentionUserId == myId),
        )
        .toList();
  }

  Future<Uint8List> roomPhoto(String id, String file) {
    return _groupPhotos.putIfAbsent(
      file,
      () => _downloadRoomPhoto(id, file).catchError((Object e) {
        _groupPhotos.remove(file);
        throw e;
      }),
    );
  }

  Future<Uint8List> _downloadRoomPhoto(String id, String file) async {
    final session = state.session.sessionToken;
    final req = media.DownloadRequest(
      sessionToken: session,
      resourceId: file,
      avatarGroupId: id,
    );
    final a = (await call(
      'media/Get',
      req,
      media.AssetResponse.fromBuffer,
    )).asset;
    _checkSession(session);
    if (!a.ready ||
        a.purpose != 'group_avatar' ||
        a.chunkSize <= Int64.ZERO ||
        a.size <= Int64.ZERO ||
        a.size > Int64(5 << 20)) {
      throw ClientIssue.invalidMetadata;
    }
    final data = BytesBuilder(copy: false);
    for (var i = 0; data.length < a.size.toInt(); i++) {
      final b = (await call(
        'media/DownloadChunk',
        media.DownloadChunkRequest(
          resource: req,
          index: Int64(i),
          sessionToken: session,
        ),
        media.ChunkResponse.fromBuffer,
      )).data;
      _checkSession(session);
      if (b.isEmpty || room(id)?.avatarFileId != file) {
        throw ClientIssue.invalidMetadata;
      }
      data.add(b);
    }
    final bytes = data.takeBytes();
    if (bytes.length != a.size.toInt() ||
        sha256.convert(bytes).toString() != a.fileSha256) {
      throw ClientIssue.invalidMetadata;
    }
    return bytes;
  }

  Future<String> uploadRoomPhoto(
    String id,
    Uint8List bytes,
    String requestId,
  ) async {
    final token = state.session.sessionToken;
    final grant = await call(
      'media/PreUpload',
      media.BeginUploadRequest(
        sessionToken: token,
        avatarGroupId: id,
        requestId: requestId,
        purpose: 'group_avatar',
        filename: 'group.png',
        size: Int64(bytes.length),
        mediaType: 'image/png',
        mode: media.Mode.MODE_SERVER_ENCRYPTED,
        fileSha256: sha256.convert(bytes).toString(),
      ),
      media.UploadResponse.fromBuffer,
    );
    _checkSession(token);
    final asset = grant.asset;
    final chunk = asset.chunkSize.toInt();
    if (asset.ready) return asset.resourceId;
    if (chunk <= 0 || asset.size != Int64(bytes.length)) {
      throw ClientIssue.invalidMetadata;
    }
    for (var i = grant.nextChunk.toInt(); i * chunk < bytes.length; i++) {
      final receipt = await call(
        'media/UploadChunk',
        media.UploadChunkRequest(
          sessionToken: token,
          resourceId: asset.resourceId,
          index: Int64(i),
          data: Uint8List.sublistView(
            bytes,
            i * chunk,
            min(bytes.length, (i + 1) * chunk),
          ),
        ),
        media.UploadResponse.fromBuffer,
      );
      _checkSession(token);
      if (receipt.nextChunk != Int64(i + 1)) throw ClientIssue.uploadIncomplete;
    }
    final out = await call(
      'media/CompleteUpload',
      media.CompleteUploadRequest(
        sessionToken: token,
        resourceId: asset.resourceId,
        uploadId: grant.uploadId,
      ),
      media.UploadResponse.fromBuffer,
    );
    _checkSession(token);
    if (!out.asset.ready || out.asset.resourceId != asset.resourceId) {
      throw ClientIssue.uploadIncomplete;
    }
    return asset.resourceId;
  }
}
