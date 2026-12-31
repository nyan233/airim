part of 'chat_model.dart';

typedef ChatRow = ({msg.Entry entry, FailedSend? failure, Outgoing? outgoing});

enum SendStage {
  queued,
  preparing,
  uploading,
  verifying,
  sending,
  waiting,
  failed,
}

/// One visible row per click. Only the sealed protocol request (PendingSend)
/// belongs in a durable core snapshot. File handles and drafts stay in memory.
class Outgoing {
  final ConversationState target;
  final msg.Entry entry;
  final bool private;
  final ChatFile? file, cover;
  final ValueNotifier<double?> progress = ValueNotifier(null);
  final Future<void> Function(Outgoing)? action;
  PendingSend? rejectedRequest;
  final String token;
  Int64 anchor;
  SendStage stage;
  Object? error;
  UploadTask? upload, thumbnail;
  SentImage? image;
  bool holdsUploadSlot = false;
  bool cancelled = false;
  bool running = false;

  Outgoing(
    this.target,
    this.entry,
    this.token,
    this.anchor,
    this.stage, {
    this.private = false,
    this.file,
    this.cover,
    this.action,
  });

  String get id => entry.clientMsgId;
  String get key => conversationKey(target.peerId, target.groupId);
  bool get canCancel =>
      file != null &&
      switch (stage) {
        SendStage.queued ||
        SendStage.preparing ||
        SendStage.uploading ||
        SendStage.verifying => true,
        _ => false,
      };
}

class ChatOutbox {
  final ChatModel _model;
  ChatOutbox(this._model);
  final _jobs = <(String, String), Outgoing>{};
  Iterable<Outgoing> get items => _jobs.values;
  final _waiting = <Outgoing>[];
  int _active = 0;
  final _images = Expando<SentImage>();
  SentImage? takeImage(msg.Entry confirmed) {
    final image = _images[confirmed];
    _images[confirmed] = null;
    if (image == null ||
        confirmed.revokedAtMs != Int64.ZERO ||
        !_model.media.cache.canWrite(CacheKind.image, image.revision)) {
      return null;
    }
    return image;
  }

  int revision = 0;
  String? latestChat;

  bool _current(Outgoing j) =>
      !_model.disposed &&
      _model.loggedIn &&
      _model.state.session.sessionToken == j.token &&
      identical(_jobs[(j.key, j.id)], j);
  void _check(Outgoing j) {
    if (!_current(j)) throw ClientIssue.accountSwitched;
    if (j.cancelled) throw ClientIssue.uploadCancelled;
  }

  void enqueue(
    ConversationState chat,
    msg.Entry preview,
    Future<void> Function(Outgoing) send, {
    ChatFile? file,
    ChatFile? cover,
    bool private = false,
    bool Function(Object error)? restore,
  }) {
    if (!_model.loggedIn || _model.disposed) return;
    final target = ConversationState(
      peerId: chat.peerId,
      groupId: chat.groupId,
    );
    preview.senderId = _model.myId;
    preview.sentAtMs = Int64(DateTime.now().millisecondsSinceEpoch);
    final job = Outgoing(
      target,
      preview,
      _model.state.session.sessionToken,
      _model.paged
          ? Int64(_model._windows!.summaries[_keyOf(chat)]?.last ?? 0)
          : chat.messages.lastOrNull?.msgId ?? Int64.ZERO,
      file == null ? SendStage.sending : SendStage.queued,
      action: send,
      private: private,
      file: file,
      cover: cover,
    );
    if (_jobs.containsKey((job.key, job.id))) return;
    _jobs[(job.key, job.id)] = job;
    _model._cachedDirectory = null;
    latestChat = job.key;
    revision++;
    _model._notify();
    if (file == null) {
      unawaited(_run(job, restore: restore));
    } else {
      _waiting.add(job);
      _drain();
    }
  }

  void _drain() {
    while (_active < 3 && _waiting.isNotEmpty) {
      final job = _waiting.removeAt(0);
      if (!_current(job)) continue;
      _active++;
      job.holdsUploadSlot = true;
      unawaited(_run(job).whenComplete(() => _releaseUpload(job)));
    }
  }

  void _releaseUpload(Outgoing job) {
    if (!job.holdsUploadSlot) return;
    job.holdsUploadSlot = false;
    _active--;
    _drain();
  }

  void sendFile(
    ConversationState chat,
    ChatFile file, {
    ChatFile? cover,
    Set<String>? devices,
  }) {
    Set<String>? recipients = devices == null ? null : {...devices};
    Map<String, Int64>? versions;
    final revision = _model.media.cache.version(CacheKind.image);
    enqueue(
      chat,
      msg.Entry(
        clientMsgId: newMessageId(),
        kind: file.kind,
        content: msg.MessageContent(
          media: msg.MediaContent(filename: file.filename),
        ),
      ),
      (job) async {
        stage(job, SendStage.preparing);
        final media = _model.media;
        final selection = recipients;
        if (selection != null) {
          final list = await _model.privacy.recipientsFor(
            _model.state,
            job.target.peerId,
            selection,
          );
          recipients = {for (final device in list) device.deviceId};
          versions ??= {
            for (final device in list) device.deviceId: device.version,
          };
        } else if (job.target.groupId.isEmpty) {
          await _model.ensureRegularUpload(job.target);
        }
        _check(job);
        job.upload ??= await file.prepare(media, encrypted: job.private);
        _check(job);
        if (cover != null) {
          job.thumbnail ??= await cover.prepare(
            media,
            encrypted: false,
            cover: true,
          );
        }
        _check(job);
        final coverSize = cover?.size ?? 0;
        final total = file.size + coverSize;
        Future<Attachment> transfer(
          UploadTask task,
          int offset, {
          String coverId = '',
        }) async {
          stage(job, SendStage.uploading);
          return media.uploadChat(
            task,
            (fraction) {
              if (_current(job) && !job.cancelled) {
                job.progress.value = (offset + fraction * task.size) / total;
              }
            },
            () {
              stage(job, SendStage.verifying);
              job.progress.value = null;
            },
            coverId: coverId,
          );
        }

        String coverId = '';
        if (job.thumbnail != null) {
          final result = await transfer(job.thumbnail!, 0);
          coverId = result.resourceId;
        }
        final attachment = await transfer(
          job.upload!,
          coverSize,
          coverId: coverId,
        );
        _check(job);
        job.image ??= await media.retainImage(job.upload!, revision);
        stage(job, SendStage.sending);
        _releaseUpload(job);
        await _model.sendAttachment(
          job.target,
          attachment,
          job.id,
          recipients,
          expectedVersions: versions,
        );
      },
      file: file,
      cover: cover,
      private: devices != null,
    );
  }

  void stage(Outgoing job, SendStage value) {
    _check(job);
    job.stage = value;
    _model._notify();
  }

  Future<void> _run(Outgoing job, {bool Function(Object)? restore}) async {
    job.running = true;
    try {
      _check(job);
      final original = job.rejectedRequest;
      if (original == null) {
        await job.action!(job);
      } else {
        await _model.submit(
          msg.SendRequest(
            sessionToken: job.token,
            peerId: original.peerId,
            groupId: original.groupId,
            clientMsgId: original.clientMsgId,
            kind: original.kind,
            content: original.content,
          ),
          retrying: true,
        );
      }
      _remove(job);
    } catch (e) {
      if (!_current(job)) return;
      // A transport error can still leave a durable request owned by Sync.
      if (job.stage == SendStage.sending) {
        try {
          await _model.refresh();
        } catch (_) {}
        if (!_current(job)) return;
        if (_model.state.pendingSends.any((p) => _matches(job, p))) {
          job.stage = SendStage.waiting;
          return;
        }
        if (restore?.call(e) ?? false) {
          if (recipientRejected(e)) _dropPrivateRequest(job);
          _remove(job);
          _model.reportError(e);
          return;
        }
      }
      job.error = job.cancelled ? ClientIssue.uploadCancelled : e;
      job.stage = SendStage.failed;
    } finally {
      job.running = false;
      _model._notify();
    }
  }

  bool _matches(Outgoing j, PendingSend p) =>
      j.target.peerId == p.peerId &&
      j.target.groupId == p.groupId &&
      j.id == p.clientMsgId;

  // A replay can be definitively rejected after the original caller timed
  // out. Retain the exact payload even for requests restored after restart.
  void rejected(PendingSend request, CoreException error) {
    final key = conversationKey(request.peerId, request.groupId);
    final job = _jobs[(key, request.clientMsgId)];
    if (job == null || !_current(job) || job.stage != SendStage.waiting) return;
    job.rejectedRequest = request;
    job.error = error;
    job.stage = SendStage.failed;
    _model._notify();
  }

  void retry(Outgoing job) {
    if (!_current(job) || job.running || job.stage != SendStage.failed) return;
    if (job.action == null && job.rejectedRequest == null) return;
    job.cancelled = false;
    job.error = null;
    job.progress.value = null;
    if (job.file != null && job.rejectedRequest == null) {
      stage(job, SendStage.queued);
      _waiting.add(job);
      _drain();
    } else {
      stage(job, SendStage.sending);
      unawaited(_run(job));
    }
  }

  void cancel(Outgoing job) {
    if (!_current(job) || !job.canCancel) return;
    job.cancelled = true;
    for (final task in [job.upload, job.thumbnail].nonNulls) {
      unawaited(_model.media.cancelUpload(task));
    }
    if (_waiting.remove(job)) {
      job.error = ClientIssue.uploadCancelled;
      job.stage = SendStage.failed;
    }
    _model._notify();
  }

  void discard(Outgoing job) {
    if (job.stage != SendStage.failed || job.running) return;
    _dropPrivateRequest(job);
    _remove(job);
    _model._notify();
  }

  void _dropPrivateRequest(Outgoing job) {
    if (!job.private || !_current(job)) return;
    unawaited(
      _model.run(() => _model.privacy.forgetSeal(job.target.peerId, job.id)),
    );
  }

  void _remove(Outgoing job) {
    if (!identical(_jobs[(job.key, job.id)], job)) return;
    _jobs.remove((job.key, job.id));
    _model._cachedDirectory = null;
    _waiting.remove(job);
    job.progress.dispose();
  }

  void reset() {
    for (final j in items.toList()) {
      cancel(j);
      _remove(j);
    }
    _waiting.clear();
    latestChat = null;
  }

  void forgetGroup(String id) {
    for (final job in items.where((j) => j.target.groupId == id).toList()) {
      cancel(job);
      _remove(job);
    }
  }

  Future<void> reconcile() async {
    final state = _model.state;
    final token = state.session.sessionToken;
    final pages = _model._windows;
    bool stale() => _model.disposed || !identical(_model.state, state);
    for (final job in items.toList()) {
      if (job.token != token) {
        _remove(job);
        continue;
      }
      final c = _model.headerFor(job.key);
      final shown = pages?.window;
      var confirmed = (shown != null && _keyOf(shown) == job.key ? shown : c)
          ?.messages
          .where((m) => m.senderId == _model.myId && m.clientMsgId == job.id)
          .firstOrNull;
      if (pages != null &&
          c != null &&
          confirmed == null &&
          job.id.isNotEmpty) {
        final reply = await pages.host.read(
          pages.owner,
          StoreRequest(
            operation: StoreOperation.STORE_ECHO,
            chat: _targetOf(c),
            clientMsgId: job.id,
          ),
        );
        if (stale()) return;
        confirmed = reply.entries.firstOrNull;
      }
      if (confirmed != null) {
        if (job.image != null && confirmed.revokedAtMs == Int64.ZERO) {
          _images[confirmed] = job.image;
        }
        // Later local rows cannot move above an earlier confirmed send.
        for (final next in items.skipWhile((j) => j != job).skip(1)) {
          if (next.key == job.key && next.anchor < confirmed.msgId) {
            next.anchor = confirmed.msgId;
          }
        }
        _remove(job);
      } else if (_model.failedSends.any((f) => _matches(job, f.send))) {
        _remove(job);
      } else if (job.stage == SendStage.waiting &&
          !state.pendingSends.any((p) => _matches(job, p))) {
        _remove(job);
      }
    }
    for (var p in state.pendingSends) {
      final key = conversationKey(p.peerId, p.groupId);
      if (pages != null) {
        if (_jobs.containsKey((key, p.clientMsgId))) continue;
        final reply = await pages.host.read(
          pages.owner,
          StoreRequest(
            operation: StoreOperation.STORE_PENDING,
            chat: StoreChat(peerId: p.peerId, groupId: p.groupId),
            clientMsgId: p.clientMsgId,
          ),
        );
        if (stale()) return;
        if (!reply.hasPending()) continue;
        p = reply.pending;
      }
      final c = _model.headerFor(key);
      if (c != null &&
          c.messages.any(
            (m) => m.senderId == _model.myId && m.clientMsgId == p.clientMsgId,
          )) {
        continue;
      }
      _model._cachedDirectory = null;
      _jobs.putIfAbsent(
        (key, p.clientMsgId),
        () => Outgoing(
          ConversationState(peerId: p.peerId, groupId: p.groupId),
          msg.Entry(
            senderId: _model.myId,
            clientMsgId: p.clientMsgId,
            kind: p.kind,
            content: p.content,
            sentAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
          ),
          token,
          pages != null
              ? Int64(pages.summaries[key]?.last ?? 0)
              : c?.messages.lastOrNull?.msgId ?? Int64.ZERO,
          SendStage.waiting,
          private: p.kind == msg.Kind.KIND_ENCRYPTED,
        ),
      );
    }
  }
}
