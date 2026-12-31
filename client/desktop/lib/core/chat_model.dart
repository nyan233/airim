import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io' show Directory, Platform;
import 'dart:math';
import 'dart:typed_data' show BytesBuilder;
import 'package:crypto/crypto.dart' show sha256;
import '../generated/media/api.pb.dart' as media;

import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:protobuf/protobuf.dart';

import '../generated/client/bindings.pb.dart';
import '../generated/client/protocol.pb.dart' show UploadAvatarRequest;
import '../generated/client/runtime.pb.dart';
import '../generated/client/storage.pb.dart';
import '../storage/state_host.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/google/protobuf/empty.pb.dart';
import '../generated/group/api.pb.dart' as group;
import '../generated/key/api.pb.dart' as keys;
import '../generated/message/api.pb.dart' as msg;
import '../generated/user/api.pb.dart' as user;
import '../l10n/generated/app_localizations.dart';
import 'call_settings.dart';
import 'calls.dart';
import 'group_voice.dart';
import 'desktop_core.dart';
import 'client_issue.dart';
import 'failed_messages.dart';
import 'image_repository.dart';
import 'media_cache.dart';
import 'media_transfers.dart';
import 'native_core.dart';
import 'platform_secret_store.dart';
import 'privacy.dart';
import 'system_notifications.dart';

part 'group_session.dart';
part 'outbox.dart';
part 'chat_pages.dart';
part 'chat_directory.dart';

String conversationKey(Int64 peer, String group) =>
    group.isEmpty ? 'p:$peer' : 'g:$group';

bool recipientRejected(Object error) =>
    error is CoreException &&
    error.source == 'key' &&
    error.code == keys.ErrorCode.KEY_FORBIDDEN.value;

String callDuration(int milliseconds) {
  final seconds = (milliseconds ~/ 1000).clamp(0, 0x7fffffff);
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

String messageText(msg.Entry e, AppLocalizations l10n) {
  if (e.revokedAtMs > Int64.ZERO) return l10n.messageRecalled;
  if (e.content.hasCall()) {
    final c = e.content.call;
    final kind = c.video ? l10n.callVideo : l10n.callAudio;
    final result = switch (c.result) {
      'CANCELLED' => l10n.callCancelled,
      'DECLINED' => l10n.callDeclined,
      'BUSY' => l10n.callBusy,
      'MISSED' => l10n.callMissed,
      'COMPLETED' => callDuration(c.durationMs.toInt()),
      _ => l10n.callConnectionFailed,
    };
    return '$kind · $result';
  }
  if (e.content.hasContactCard()) {
    return l10n.cardPreview(e.content.contactCard.userName);
  }
  if (e.kind == msg.Kind.KIND_MULTI_BLOCK) return l10n.botReply;
  if (e.content.hasText()) return e.content.text.text;
  if (e.content.hasRichText()) {
    return e.content.richText.nodes.map((n) => n.text).join();
  }
  if (e.content.hasLink()) {
    return '${e.content.link.title}\n${e.content.link.url}';
  }
  final label = switch (e.kind) {
    msg.Kind.KIND_IMAGE => l10n.image,
    msg.Kind.KIND_AUDIO => l10n.voice,
    msg.Kind.KIND_VIDEO => l10n.video,
    msg.Kind.KIND_FILE => l10n.file,
    msg.Kind.KIND_ENCRYPTED => l10n.encryptedMessage,
    _ => l10n.message,
  };
  return '[$label]';
}

class ChatModel extends ChangeNotifier {
  final ClientCore core;
  late final _MessageWindows? _windows;
  late final outbox = ChatOutbox(this);
  final SystemNotifications? notifications;
  late final MediaTransfers media;
  ImageRepository? get images =>
      loggedIn && !disposed ? media.cache.images : null;
  late final CallController calls;
  late final GroupVoiceController voice;
  late final PrivacyController privacy;
  Object? privacyProblem;
  final Map<String, user.ConversationPreferences> preferences = {};
  user.ChatDefaults? chatDefaults;
  Timer? _autoTimer;
  bool Function()? hasDraft;
  bool get holdWindow =>
      busy ||
      profileDraft != null ||
      hasDraft?.call() == true ||
      outbox.items.isNotEmpty ||
      media.downloading;
  // Invalidate open pages immediately, without waiting for the debounced chat refresh.
  Object timelineSession = Object();
  // Keep only edited text for the lifetime of this login. It never goes
  // into the runtime session or a public profile until Save succeeds.
  user.UpdateProfileRequest? profileDraft;
  final timelineRevision = ValueNotifier<int>(0);
  RealtimeMode _mode = RealtimeMode.FOREGROUND;
  bool get inForeground => _mode == RealtimeMode.FOREGROUND;
  int get timelineUnread =>
      inForeground ? state.timeline.unreadCount.toInt() : 0;

  void invalidateTimeline() {
    if (!disposed) timelineRevision.value++;
  }

  int get totalUnread => paged
      ? _directory.unread
      : conversations.fold(0, (total, c) => total + unread(c));
  int get unreadChatCount => paged
      ? _directory.unreadChats
      : conversations.where((c) => unread(c) > 0).length;
  bool activeApplication(contact.Contact c) =>
      c.state == contact.State.STATE_PENDING &&
      (c.expiresAtMs == Int64.ZERO ||
          c.expiresAtMs.toInt() > DateTime.now().millisecondsSinceEpoch);
  Greeting? greeting(ConversationState c) {
    if (c.groupId.isNotEmpty) return null;
    for (final g in state.greetings) {
      if (g.peerId == c.peerId) return g;
    }
    return null;
  }

  int get pendingApplications => contacts
      .where((c) => activeApplication(c) && c.requestedBy != myId)
      .length;
  String displayText(ConversationState c, msg.Entry e, AppLocalizations l10n) {
    if (e.revokedAtMs > Int64.ZERO) return l10n.messageRecalled;
    if (e.kind == msg.Kind.KIND_MULTI_BLOCK) {
      final body = StringBuffer();
      for (final b in c.blocks) {
        if (b.msgId != e.msgId) continue;
        if (b.type == 'end') break;
        body.write(
          b.content.hasText()
              ? b.content.text.text
              : messageText(msg.Entry(kind: b.kind, content: b.content), l10n),
        );
      }
      return body.isEmpty ? l10n.generating : body.toString();
    }
    if (e.kind != msg.Kind.KIND_ENCRYPTED) return messageText(e, l10n);
    final key = privacy.cacheKey(c, e);
    if (e.content.encrypted.protocol == 'airim-sealed-media-v1' &&
        privacy.cleartext.containsKey(key)) {
      final payload = privatePayload(c, e);
      return payload?['type'] == 'link'
          ? l10n.privateLink
          : l10n.privateAttachment;
    }
    return privacy.cleartext[key] ??
        switch (privacy.failures[key]) {
          DecryptionFailure.notRecipient => l10n.notRecipient,
          DecryptionFailure.failed => l10n.decryptionFailed,
          null => l10n.decrypting,
        };
  }

  RuntimeState state = RuntimeState();
  List<FailedSend> failedSends = const [];
  List<contact.Contact> contacts = [];
  List<group.Group> groups = [];
  bool _groupsLoaded = false;
  final _fetchingGroupPreferences = <String>{};
  final _inviteIds = <(String, String, int), String>{};
  final Map<String, user.Profile> profiles = {};
  final Map<String, List<msg.Entry>> _history = {};
  final Map<String, bool> historyMore = {};
  final Map<String, String> _groupRequests = {};
  String? selected;
  Object? _error;
  Object? _syncError;
  Object? _connectionError;
  Object? get error => _error ?? _connectionError ?? _syncError;
  bool busy = false;
  bool online = false;
  bool disposed = false;
  Timer? _refreshTimer;
  bool _directoryDirty = false;
  bool _retrySyncOnConnect = false;
  late final StreamSubscription<RuntimeEvent> _events;
  Map<Int64, Int64>? _friendVersions;
  bool _refreshRecipientKeys = false;
  final _pendingNotices = <RuntimeEvent>[];
  Future<void>? _refreshing;
  ChatModel(
    this.core, {
    Future<Directory> Function()? mediaDirectory,
    SecretStore? secretStore,
    CallSettings? callSettings,
    CallController? callController,
    bool? mobile,
    this.notifications,
  }) {
    final native = core;
    final pages = native is PagedCore ? native.pages : null;
    _windows = pages == null
        ? null
        : _MessageWindows(
            this,
            pages,
            mobile ?? (Platform.isAndroid || Platform.isIOS),
          );
    calls = callController ?? CallController(core, settings: callSettings);
    voice = GroupVoiceController(core, calls.settings, friends: groupFriends);
    var covered = false;
    void coverageChanged() {
      final wasCovered = covered;
      covered = calls.current != null || voice.coveringChat;
      if (wasCovered && !covered && loggedIn) _notify();
    }

    calls.addListener(coverageChanged);
    voice.addListener(coverageChanged);
    media = MediaTransfers(
      core,
      () => state,
      mediaDirectory ?? getApplicationSupportDirectory,
      active: () => !disposed,
    );
    privacy = PrivacyController(core, secretStore ?? PlatformSecretStore());
    if (core is! DesktopCore) {
      _autoTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (loggedIn && inForeground) unawaited(sync());
      });
    }
    _events = core.events.listen((event) {
      if (event.kind == EventKind.SEND_FAILED &&
          event.hasSend() &&
          event.hasError()) {
        outbox.rejected(event.send, CoreException.fromStatus(event.error));
      }
      if (event.hasNotification() &&
          event.notification.eventType.startsWith('call.')) {
        if (event.notification.eventType == 'call.group_voice') {
          unawaited(
            voice.hint(
              event.notification.payload,
              (id) =>
                  inForeground &&
                  calls.current == null &&
                  preferences['g:$id']?.muted == false,
              blockedUserIds,
            ),
          );
          return;
        }
        calls.event(event.notification.eventType, event.notification.payload);
        return;
      }
      if (event.kind == EventKind.TIMELINE_CHANGED ||
          event.kind == EventKind.DISCONNECTED) {
        invalidateTimeline();
      }
      if (event.kind == EventKind.CONNECTED) {
        online = true;
        _refreshRecipientKeys = true;
        _connectionError = null;
        _retrySyncOnConnect = _syncError != null;
        calls.networkChanged();
        if (notifications?.endpoint.failed == true) {
          notifications!.endpoint.refresh();
        }
      }
      if (event.kind == EventKind.DISCONNECTED) online = false;
      if (event.kind == EventKind.NOTIFICATION &&
          event.notification.eventType == 'group.profile.changed') {
        try {
          final change = group.Group.fromBuffer(event.notification.payload);
          final previous = room(change.groupId);
          if (previous != null && change.revision > previous.revision) {
            unawaited(
              run(() async {
                await roomInfo(change.groupId);
              }),
            );
          }
        } on InvalidProtocolBufferException {
          // The next directory refresh also reconciles profile versions.
        }
        return;
      }
      if (event.kind == EventKind.NOTIFICATION &&
          event.notification.eventType == 'syspush.test') {
        notifications?.realtime(this, event);
        return;
      }
      if (notifications != null &&
          (event.kind == EventKind.REALTIME_NOTICE ||
              event.kind == EventKind.NOTIFICATION &&
                  event.notification.eventType == 'contact.changed')) {
        _pendingNotices.add(event);
      }
      if (event.kind == EventKind.ERROR) {
        final failure = event.hasError()
            ? CoreException.fromStatus(event.error)
            : StateError(event.detail);
        if (event.failedRoute == 'runtime/Connect') {
          _connectionError = failure;
        } else if (event.failedRoute == 'runtime/HTTP' ||
            event.failedRoute == 'runtime/Sync' ||
            event.failedRoute == 'runtime/RefreshContacts') {
          _syncError = failure;
        } else {
          _error = failure;
        }
      }
      _directoryDirty =
          _directoryDirty ||
          event.kind == EventKind.NOTIFICATION ||
          event.kind == EventKind.CONNECTED;
      _refreshTimer ??= Timer(const Duration(milliseconds: 150), () async {
        _refreshTimer = null;
        final directory = _directoryDirty;
        _directoryDirty = false;
        final notices = _pendingNotices.toList();
        _pendingNotices.clear();
        final session = timelineSession;
        // A reconnect proves MQTT works. Retry any failed HTTP sync in
        // this same refresh batch instead of waiting for the periodic timer.
        final retry = _retrySyncOnConnect && online && loggedIn;
        _retrySyncOnConnect = false;
        if (retry) {
          await sync();
        } else {
          await refreshInBackground(directory: directory);
        }
        if (disposed || session != timelineSession) return;
        for (final notice in notices) {
          notifications?.realtime(this, notice);
        }
      });
      _notify();
    });
  }
  bool get loggedIn =>
      state.hasSession() && state.session.sessionToken.isNotEmpty;
  Int64 get myId => state.session.profile.id;
  String get myName => state.session.profile.name;
  void _notify() {
    if (!disposed) notifyListeners();
  }

  // Only full profiles belong here. Search results and greetings are partial
  // snapshots and must not replace a profile fetched from the account service.
  user.Profile rememberProfile(
    user.Profile profile, {
    bool notify = true,
    ({user.Profile? profile})? requestedWith,
  }) {
    final key = '${profile.id}';
    final previous = profiles[key];
    if (previous != null &&
        (previous.updatedAt > profile.updatedAt ||
            previous.backgroundUpdatedAt > profile.backgroundUpdatedAt ||
            (requestedWith != null &&
                !identical(requestedWith.profile, previous) &&
                previous.updatedAt == profile.updatedAt))) {
      return previous;
    }
    unawaited(images?.confirm(profile));
    if (previous == profile) return previous!;
    profiles[key] = profile;
    if (notify) _notify();
    return profile;
  }

  void dismissError() => reportError(null);

  void reportError(Object? value) {
    _error = value;
    if (value == null) _connectionError = _syncError = null;
    _notify();
  }

  Future<T> call<T>(
    String route,
    GeneratedMessage input,
    T Function(List<int>) decode,
  ) async => decode(await core.invoke(route, input));
  Future<bool> run(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (e) {
      reportError(e);
      return false;
    }
  }

  bool _pendingSnapshot = false;
  bool _pendingDirectory = false;

  Future<void> refresh({bool directory = false}) {
    // A later notification may arrive while the first snapshot is being
    // decoded. Drain it once so the last stream block cannot be missed.
    _pendingSnapshot = true;
    _pendingDirectory |= directory;
    return _refreshing ??= _drainSnapshots().whenComplete(
      () => _refreshing = null,
    );
  }

  Future<void> _drainSnapshots() async {
    while (_pendingSnapshot && !disposed) {
      final directory = _pendingDirectory;
      _pendingDirectory = _pendingSnapshot = false;
      await _load(directory);
      notifications?.snapshot(this, directory: directory);
    }
  }

  Future<void> _snapshot() async {
    final next = await call(
      _windows?.host.incremental == true
          ? 'runtime/Metadata'
          : paged
          ? 'runtime/Header'
          : 'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    final host = core;
    final local =
        host is FailedMessageSource && next.session.sessionToken.isNotEmpty
        ? await (host as FailedMessageSource).failedFor(next)
        : const <FailedSend>[];
    if (disposed) return;
    final changedAccount =
        state.gatewayEndpoint != next.gatewayEndpoint ||
        state.session.deviceId != next.session.deviceId ||
        myId != next.session.profile.id;
    if (changedAccount ||
        state.session.sessionToken != next.session.sessionToken) {
      _windows?.reset();
      if (changedAccount && paged) {
        selected = null;
        historyMore.clear();
        privacy.clear();
      }
      await media.closeCache();
      if (disposed) return;
      if (changedAccount || next.session.sessionToken.isEmpty) profiles.clear();
    }
    final changedSelf =
        changedAccount || state.session.profile != next.session.profile;
    final previousRevision = _windows?.revision ?? -1;
    await _windows?.prepare(next);
    if (disposed) return;
    if (!listEquals(state.greetings, next.greetings) ||
        failedSends.isNotEmpty ||
        local.isNotEmpty) {
      _cachedDirectory = null;
    }
    state = next;
    if (loggedIn) {
      profiles['$myId'] = state.session.profile;
      if (changedSelf) unawaited(images?.confirm(state.session.profile));
    }
    voice.bind(myId, state.session.sessionToken);
    calls.bind(myId, state.session.sessionToken);
    failedSends = local;
    await _windows?.refresh(previousRevision);
    if (!disposed) await outbox.reconcile();
  }

  Future<void> _load(bool directory) async {
    final before = state.session.sessionToken;
    final previousOwner = myId;
    await _snapshot();
    if (previousOwner != myId || !loggedIn) {
      chatDefaults = null;
      preferences.clear();
      _friendVersions = null;
    }
    if (before != state.session.sessionToken) {
      profileDraft = null;
      _connectionError = _syncError = null;
      timelineSession = Object();
      invalidateTimeline();
    }
    // Reopen verified history before network calls can delay startup.
    if (directory && loggedIn) {
      for (final c in paged ? [?_windows?.window] : state.conversations) {
        await privacy.decrypt(state, c, messages(c));
      }
      _notify();
    }
    if (directory && loggedIn) {
      final token = state.session.sessionToken;
      // Use the same versioned relationships and greetings as the Go runtime.
      await core.invoke('runtime/RefreshContacts', Empty());
      await _snapshot();
      if (!loggedIn || disposed) return;
      contacts = [
        ...state.contacts,
        ...state.applications.where(activeApplication),
      ];
      final allGroups = <group.Group>[];
      var afterGroup = '';
      do {
        final page = await call(
          'group/ListMyGroups',
          group.ListMyGroupsRequest(afterGroupId: afterGroup, limit: 100),
          group.GroupsResponse.fromBuffer,
        );
        allGroups.addAll(page.groups);
        afterGroup = page.nextGroupId;
      } while (afterGroup.isNotEmpty);
      _checkSession(token);
      final previous = {for (final item in groups) item.groupId: item};
      final current = {for (final item in allGroups) item.groupId: item};
      for (final g in groups) {
        final next = current[g.groupId];
        if (next == null || g.self.joinedRevision != next.self.joinedRevision) {
          _forgetRoom(g.groupId);
        }
      }
      _groupsLoaded = true;
      groups = [
        for (final g in allGroups)
          if ((previous[g.groupId]?.revision ?? Int64.ZERO) > g.revision)
            previous[g.groupId]!
          else
            g,
      ];
      unawaited(_restoreGroupPreferences(token, List.of(groups)));
      final ids = {
        ...contacts.map((c) => c.peerId),
        ...failedSends
            .where((f) => f.send.groupId.isEmpty)
            .map((f) => f.send.peerId),
        ...state.conversations
            .where((c) => c.groupId.isEmpty)
            .map((c) => c.peerId),
      };
      final recheck = images?.takeRechecks() ?? <int>{};
      ids.addAll(recheck.map(Int64.new));
      for (final id in ids) {
        final current = profiles['$id'];
        if (current == null || recheck.contains(id.toInt())) {
          try {
            final result = await call(
              'user/GetProfile',
              user.GetProfileRequest(userId: id),
              user.ProfileResponse.fromBuffer,
            );
            if (disposed || state.session.sessionToken != token) return;
            if (result.profile.id == id &&
                identical(current, profiles['$id'])) {
              rememberProfile(result.profile, notify: false);
            }
          } catch (_) {
            /* Name lookup must not hide a conversation. */
          }
        }
      }
    }
    if (loggedIn) {
      try {
        await privacy.initialize(state);
        privacyProblem = null;
        if (directory || _friendVersions == null || _refreshRecipientKeys) {
          _warmRecipients();
        }
      } catch (e) {
        privacyProblem = e;
      }
      for (final c in paged ? [?_windows?.window] : state.conversations) {
        await privacy.decrypt(state, c, messages(c));
      }
      for (final f in failedSends) {
        if (f.send.kind != msg.Kind.KIND_ENCRYPTED) continue;
        final chat = ConversationState(
          peerId: f.send.peerId,
          groupId: f.send.groupId,
        );
        await privacy.decrypt(state, chat, [f.forDisplay(myId)]);
      }
      for (final j in outbox.items.toList()) {
        if (j.entry.kind == msg.Kind.KIND_ENCRYPTED) {
          await privacy.decrypt(state, j.target, [j.entry]);
        }
      }
    }
    _notify();
  }

  void _warmRecipients() {
    final previous = _friendVersions;
    final current = <Int64, Int64>{
      for (final c in state.contacts)
        if (c.state == contact.State.STATE_ACCEPTED)
          c.peerId: c.applicationVersion,
    };
    _friendVersions = current;
    if (previous != null) {
      for (final peer in previous.keys) {
        if (!current.containsKey(peer)) {
          unawaited(privacy.forgetDevices(peer).catchError((Object _) {}));
        }
      }
    }
    final active = current.keys
        .where((id) => conversationKey(id, '') == selected)
        .firstOrNull;
    if (_refreshRecipientKeys && active != null) {
      unawaited(privacy.warm(state, active, refresh: true));
    }
    _refreshRecipientKeys = false;
    // Do not issue a key lookup for an entire imported address book.
    final peers = state.contacts
        .where(
          (c) =>
              current.containsKey(c.peerId) &&
              (previous == null
                  ? c.canGreet
                  : previous[c.peerId] != c.applicationVersion),
        )
        .map((c) => c.peerId)
        .take(previous == null ? 8 : current.length)
        .toList();
    if (peers.isEmpty) return;
    final token = state.session.sessionToken;
    unawaited(() async {
      for (final peer in peers) {
        if (disposed || state.session.sessionToken != token) return;
        if (_friendVersions?[peer] == current[peer]) {
          await privacy.warm(state, peer);
        }
      }
    }());
  }

  void _checkSession(String token) {
    if (disposed || token != state.session.sessionToken) {
      throw ClientIssue.accountSwitched;
    }
  }

  Future<void> loadChatDefaults() async {
    final token = state.session.sessionToken;
    final result = await call(
      'user/GetChatDefaults',
      user.GetChatDefaultsRequest(sessionToken: token),
      user.ChatDefaultsResponse.fromBuffer,
    );
    _checkSession(token);
    if (!result.hasDefaults()) throw ClientIssue.invalidMetadata;
    _applyChatDefaults(result.defaults);
  }

  Future<void> setChatDefaults({bool? share, bool? e2ee}) async {
    final token = state.session.sessionToken;
    final result = await call(
      'user/SetChatDefaults',
      user.SetChatDefaultsRequest(
        sessionToken: token,
        shareReadReceipts: share,
        e2ee: e2ee,
      ),
      user.ChatDefaultsResponse.fromBuffer,
    );
    _checkSession(token);
    if (!result.hasDefaults()) throw ClientIssue.invalidMetadata;
    _applyChatDefaults(result.defaults);
    if (share != null) unawaited(sync());
  }

  void _applyChatDefaults(user.ChatDefaults defaults) {
    chatDefaults = defaults;
    for (final entry in preferences.entries) {
      if (!entry.key.startsWith('p:') ||
          profiles[entry.key.substring(2)]?.isBot == true) {
        continue;
      }
      final p = entry.value;
      if (!p.shareReadReceiptsOverridden) {
        p.shareReadReceipts = defaults.shareReadReceipts;
      }
      if (!p.e2eeOverridden) p.e2ee = defaults.e2ee;
    }
    _notify();
  }

  Future<void> loadPreferences(ConversationState c) async {
    final token = state.session.sessionToken;
    final result = await call(
      'user/GetConversationPreferences',
      user.GetConversationPreferencesRequest(
        sessionToken: token,
        peerId: c.peerId,
        groupId: c.groupId,
      ),
      user.PreferencesResponse.fromBuffer,
    );
    _checkSession(token);
    if (!result.hasPreferences()) throw ClientIssue.invalidMetadata;
    _setPreferences(_keyOf(c), result.preferences);
    _notify();
  }

  Future<void> setChatPrivacy(
    ConversationState c, {
    bool? share,
    bool? e2ee,
    bool inheritShare = false,
    bool inheritE2ee = false,
  }) async {
    final token = state.session.sessionToken;
    final result = await call(
      'user/SetConversationPreferences',
      user.SetConversationPreferencesRequest(
        sessionToken: token,
        peerId: c.peerId,
        shareReadReceipts: share,
        e2ee: e2ee,
        inheritShareReadReceipts: inheritShare,
        inheritE2ee: inheritE2ee,
      ),
      user.PreferencesResponse.fromBuffer,
    );
    _checkSession(token);
    if (!result.hasPreferences()) throw ClientIssue.invalidMetadata;
    _setPreferences(_keyOf(c), result.preferences);
    _notify();
    if (share != null || inheritShare) _refreshReceipts(c.peerId);
  }

  void _refreshReceipts(Int64 peer) {
    final pages = _windows;
    if (pages == null || !pages.host.incremental) {
      unawaited(sync());
      return;
    }
    if (pages.header(conversationKey(peer, '')) == null) return;
    final token = state.session.sessionToken;
    unawaited(
      run(() async {
        await core.invoke(
          'message/GetReadState',
          msg.ConversationRequest(sessionToken: token, peerId: peer),
        );
        if (!disposed && token == state.session.sessionToken) await refresh();
      }),
    );
  }

  Future<void> authenticate(
    String account,
    String password,
    String name,
    bool register, {
    String? invitationCode,
  }) async {
    busy = true;
    _error = _connectionError = _syncError = null;
    _notify();
    try {
      await core.invoke(
        register ? 'runtime/Register' : 'runtime/Login',
        RuntimeCredentials(
          account: account,
          password: password,
          name: name,
          invitationCode: register
              ? invitationCode?.trim().toLowerCase()
              : null,
        ),
      );
      await refresh(directory: true);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> logout() async {
    outbox.reset();
    _windows?.reset();
    await notifications?.signOut();
    await voice.leave();
    await calls.leave();
    await core.invoke('runtime/Logout', Empty());
    await media.closeCache(logout: true);
    calls.bind(Int64.ZERO, '');
    _cachedDirectory = null;
    state = RuntimeState();
    profileDraft = null;
    _error = _connectionError = _syncError = null;
    failedSends = const [];
    invalidateTimeline();
    selected = null;
    contacts = [];
    _groupsLoaded = false;
    _fetchingGroupPreferences.clear();
    _inviteIds.clear();
    groups = [];
    profiles.clear();
    privacy.clear();
    chatDefaults = null;
    preferences.clear();
    privacyProblem = null;
    _groupRequests.clear();
    _history.clear();
    historyMore.clear();
    online = false;
    _notify();
  }

  String title(ConversationState c, AppLocalizations l10n) {
    if (c.groupId.isNotEmpty) {
      for (final g in groups) {
        if (g.groupId == c.groupId) return g.name;
      }
      return l10n.groupId(c.groupId);
    }
    for (final p in contacts) {
      if (p.peerId == c.peerId && p.remark.isNotEmpty) return p.remark;
    }
    return profiles['${c.peerId}']?.name ??
        greeting(c)?.name ??
        l10n.userId(c.peerId);
  }

  bool pinned(ConversationState c) =>
      greeting(c)?.pinned ??
      preferences[conversationKey(c.peerId, c.groupId)]?.pinned ??
      false;

  _ChatDirectory? _cachedDirectory;
  _ChatDirectory get _directory {
    if (!paged) return _buildDirectory();
    final value = _cachedDirectory;
    if (value == null ||
        !identical(value.contacts, contacts) ||
        !identical(value.groups, groups)) {
      return _cachedDirectory = _buildDirectory();
    }
    return value;
  }

  List<ConversationState> get conversations => _DirectoryView(_directory);

  _ChatDirectory _buildDirectory() {
    final memberships = {
      for (final g in groups) g.groupId: g.self.joinedRevision,
    };
    final values = {
      for (final c in state.conversations)
        if (c.groupId.isEmpty ||
            (!_groupsLoaded && c.joinedRevision == Int64.ZERO) ||
            (memberships.containsKey(c.groupId) &&
                (memberships[c.groupId] == Int64.ZERO ||
                    memberships[c.groupId] == c.joinedRevision)))
          conversationKey(c.peerId, c.groupId): c,
    };
    for (final p in contacts.where(
      (p) => p.state == contact.State.STATE_ACCEPTED,
    )) {
      values.putIfAbsent(
        conversationKey(p.peerId, ''),
        () => ConversationState(peerId: p.peerId),
      );
    }
    for (final g in state.greetings) {
      values.putIfAbsent(
        conversationKey(g.peerId, ''),
        () => ConversationState(peerId: g.peerId),
      );
    }
    for (final g in groups) {
      values.putIfAbsent(
        'g:${g.groupId}',
        () => ConversationState(
          groupId: g.groupId,
          joinedRevision: g.self.joinedRevision,
        ),
      );
    }
    final failedTimes = <String, Int64>{};
    for (final j in outbox.items) {
      if (j.target.groupId.isNotEmpty &&
          _groupsLoaded &&
          !memberships.containsKey(j.target.groupId)) {
        continue;
      }
      values.putIfAbsent(j.key, () => j.target);
      failedTimes[j.key] = j.entry.sentAtMs;
    }
    for (final f in failedSends) {
      if (f.send.groupId.isNotEmpty &&
          _groupsLoaded &&
          !memberships.containsKey(f.send.groupId)) {
        continue;
      }
      final key = conversationKey(f.send.peerId, f.send.groupId);
      values.putIfAbsent(
        key,
        () => ConversationState(peerId: f.send.peerId, groupId: f.send.groupId),
      );
      if ((failedTimes[key] ?? Int64.ZERO) < f.createdAtMs) {
        failedTimes[key] = f.createdAtMs;
      }
    }
    return _ChatDirectory(this, values, failedTimes);
  }

  ConversationState? get active =>
      selected == null ? null : _directory.find(selected);

  ConversationState? findConversation(String key) => _directory.find(key);

  void _setPreferences(String key, user.ConversationPreferences value) {
    preferences[key] = value;
    _cachedDirectory?.rerank(this, key);
  }

  List<msg.Entry> messages(ConversationState c) {
    final key = conversationKey(c.peerId, c.groupId);
    final history = _history[key];
    // Runtime snapshots normally have strictly increasing server IDs. Keep
    // the merge below for history, duplicates and out-of-order snapshots.
    if (history == null && _ordered(c.messages)) {
      return UnmodifiableListView(c.messages);
    }
    final entries = {
      if (history != null)
        for (final e in history) e.msgId: e,
    };
    for (final e in c.messages) {
      if ((entries[e.msgId]?.revokedAtMs ?? Int64.ZERO) > Int64.ZERO &&
          e.revokedAtMs == Int64.ZERO) {
        continue;
      }
      entries[e.msgId] = e;
    }
    return entries.values.toList()..sort((a, b) => a.msgId.compareTo(b.msgId));
  }

  static bool _ordered(List<msg.Entry> entries) {
    for (var i = 1; i < entries.length; i++) {
      if (entries[i - 1].msgId >= entries[i].msgId) return false;
    }
    return true;
  }

  static ChatRow _confirmed(msg.Entry e) =>
      (entry: e, failure: null, outgoing: null);

  List<ChatRow> chatRows(ConversationState c) {
    final rows = <ChatRow>[];
    final local = outbox.items
        .where(
          (j) => j.target.peerId == c.peerId && j.target.groupId == c.groupId,
        )
        .iterator;
    var hasLocal = local.moveNext();
    void appendLocal() {
      final j = local.current;
      rows.add((entry: j.entry, failure: null, outgoing: j));
      hasLocal = local.moveNext();
    }

    final failed = failedSends.where((f) => f.belongsTo(c)).iterator;
    var more = failed.moveNext();
    final entries = messages(c);
    if (!hasLocal && !more) {
      // ListView and the conversation preview only need a few rows. Mapping a
      // List preserves indexed access without allocating a record per message.
      return UnmodifiableListView(entries.map(_confirmed));
    }
    void appendFailure() {
      final f = failed.current;
      rows.add((entry: f.forDisplay(myId), failure: f, outgoing: null));
      more = failed.moveNext();
    }

    // Preserve server sequence order, including when timestamps tie.
    for (final e in entries) {
      while (hasLocal && local.current.anchor < e.msgId) {
        appendLocal();
      }
      while (more && failed.current.createdAtMs < e.sentAtMs) {
        appendFailure();
      }
      rows.add(_confirmed(e));
    }
    while (more) {
      appendFailure();
    }
    while (hasLocal) {
      appendLocal();
    }
    return rows;
  }

  bool isUnread(ConversationState c, msg.Entry e) =>
      e.senderId != myId &&
      e.revokedAtMs == Int64.ZERO &&
      e.msgId > c.ownRead.readThrough &&
      !c.ownRead.extra.any((r) => e.msgId >= r.first && e.msgId <= r.last);

  int unread(ConversationState c) {
    if (paged) {
      final summary = _windows!.summaries[_keyOf(c)];
      return summary?.joined == c.joinedRevision.toInt() ? summary!.unread : 0;
    }
    var count = 0;
    var previous = Int64.ZERO;
    for (final e in c.messages) {
      if (!isUnread(c, e)) continue;
      if (e.msgId <= previous) {
        return {
          for (final item in c.messages)
            if (isUnread(c, item)) item.msgId,
        }.length;
      }
      previous = e.msgId;
      count++;
    }
    return count;
  }

  Future<void> select(ConversationState c, {bool markAsRead = true}) async {
    final pages = _windows;
    if (pages != null) {
      final target = pages.header(_keyOf(c)) ?? c;
      final anchor = pages.position(target);
      final loading = pages.load(
        target,
        anchor: anchor ?? 0,
        direction: anchor == null ? -1 : 0,
      );
      final ticket = pages.generation;
      await loading;
      if (disposed || ticket != pages.generation) return;
      if (anchor != null &&
          (pages.window == null || _keyOf(pages.window!) != _keyOf(c))) {
        pages.remember(target, null);
        await pages.load(target);
      }
      if (pages.window == null || _keyOf(pages.window!) != _keyOf(c)) return;
      c = pages.window!;
    }
    selected = conversationKey(c.peerId, c.groupId);
    if (c.groupId.isEmpty &&
        privacy.ready &&
        _friendVersions?.containsKey(c.peerId) == true) {
      unawaited(privacy.warm(state, c.peerId, refresh: true));
    }
    _notify();
    if (greeting(c) != null) {
      await core.invoke(
        'runtime/OpenPrivateChat',
        RuntimeContactTarget(ownerId: myId, peerId: c.peerId),
      );
      await refresh();
    }
    if (markAsRead) await markRead(c);
  }

  final _reading = <(Object, String, Int64), Future<void>>{};
  Future<void> markRead(
    ConversationState c, {
    Set<Int64>? visible,
    bool all = false,
    bool Function()? stillVisible,
  }) async {
    if (c.groupId.isNotEmpty && visible == null && !all) return;
    if (calls.current != null || voice.coveringChat) return;
    if (paged && visible == null) {
      final key = (timelineSession, _keyOf(c), c.joinedRevision);
      await _reading.putIfAbsent(
        key,
        () =>
            _windows!.mark(c, all: all, visible: stillVisible).whenComplete(() {
              _reading.remove(key);
            }),
      );
      return;
    }
    final ranges = <msg.ReadRange>[];
    for (final e in c.messages) {
      if (visible != null && !visible.contains(e.msgId)) continue;
      if (e.msgId <= c.ownRead.readThrough ||
          c.ownRead.extra.any((r) => e.msgId >= r.first && e.msgId <= r.last)) {
        continue;
      }
      if (e.kind == msg.Kind.KIND_ENCRYPTED &&
          e.revokedAtMs == Int64.ZERO &&
          (visible == null ||
              !privacy.cleartext.containsKey(privacy.cacheKey(c, e)))) {
        continue;
      }
      if (ranges.isNotEmpty && ranges.last.last + Int64.ONE == e.msgId) {
        ranges.last.last = e.msgId;
      } else {
        ranges.add(msg.ReadRange(first: e.msgId, last: e.msgId));
      }
    }
    if (ranges.isEmpty) return;
    final token = state.session.sessionToken;
    for (var offset = 0; offset < ranges.length; offset += 100) {
      if (calls.current != null ||
          voice.coveringChat ||
          !(stillVisible?.call() ?? true)) {
        return;
      }
      if (paged &&
          (!inForeground ||
              token != state.session.sessionToken ||
              _windows!.header(_keyOf(c))?.joinedRevision !=
                  c.joinedRevision)) {
        return;
      }
      await core.invoke(
        'message/MarkRead',
        msg.MarkReadRequest(
          sessionToken: token,
          peerId: c.peerId,
          groupId: c.groupId,
          ranges: ranges.skip(offset).take(100),
        ),
      );
    }
    if (_windows?.host.incremental != true) {
      await core.invoke('runtime/Sync', Empty());
    }
    await refresh();
  }

  Future<void> send(
    ConversationState c,
    String text,
    String clientMsgId, {
    Set<String>? encryptedDevices,
  }) async {
    final token = state.session.sessionToken;
    final request = encryptedDevices != null
        ? await privacy.seal(
            state,
            c.peerId,
            clientMsgId,
            text,
            encryptedDevices,
          )
        : msg.SendRequest(
            peerId: c.peerId,
            groupId: c.groupId,
            clientMsgId: clientMsgId,
            kind: msg.Kind.KIND_TEXT,
            content: msg.MessageContent(text: msg.TextContent(text: text)),
          );
    _checkSession(token);
    await submit(request..sessionToken = token);
  }

  final _sending = <(Int64, Int64, String, String)>{};
  bool isSending(PendingSend send) =>
      _sending.contains((myId, send.peerId, send.groupId, send.clientMsgId));

  Future<void> retry(FailedSend failure) async {
    if (!loggedIn || !failedSends.any((f) => identical(f, failure))) {
      return;
    }
    final p = failure.send;
    await submit(
      msg.SendRequest(
        sessionToken: state.session.sessionToken,
        peerId: p.peerId,
        groupId: p.groupId,
        clientMsgId: p.clientMsgId,
        kind: p.kind,
        content: p.content,
      ),
      retrying: true,
    );
  }

  Future<void> submit(msg.SendRequest request, {bool retrying = false}) async {
    final token = state.session.sessionToken;
    final id = request.clientMsgId;
    final key = (myId, request.peerId, request.groupId, id);
    if (!_sending.add(key)) return;
    if (retrying) _notify();
    try {
      try {
        await core.invoke(
          retrying ? 'runtime/SendOnce' : 'runtime/Send',
          request,
        );
      } on CoreException catch (error) {
        if (request.kind == msg.Kind.KIND_ENCRYPTED &&
            recipientRejected(error) &&
            token == state.session.sessionToken) {
          await privacy.forgetDevices(request.peerId);
          rethrow;
        }
        if (error.source == 'message' &&
            error.code == msg.ErrorCode.MESSAGE_E2EE_REQUIRED.value &&
            token == state.session.sessionToken) {
          await loadPreferences(ConversationState(peerId: request.peerId));
          rethrow;
        }
        if (!retrying &&
            (error.source != 'message' ||
                error.code != msg.ErrorCode.MESSAGE_FORBIDDEN.value)) {
          rethrow;
        }
        await refresh();
        if (token != state.session.sessionToken) return;
        // Clear the composer only after the host has saved this exact send.
        if (!failedSends.any(
          (f) =>
              f.send.clientMsgId == id &&
              f.send.peerId == request.peerId &&
              f.send.groupId == request.groupId &&
              f.error.source == error.source &&
              f.error.code == error.code,
        )) {
          rethrow;
        }
        return;
      }
      if (token != state.session.sessionToken) return;
      if (request.kind == msg.Kind.KIND_ENCRYPTED) {
        try {
          await privacy.forgetSeal(request.peerId, id);
        } catch (e) {
          privacyProblem = e;
        }
      }
      await refresh();
    } finally {
      _sending.remove(key);
      _notify();
    }
  }

  Map<String, dynamic>? privatePayload(ConversationState c, msg.Entry e) {
    if (e.kind != msg.Kind.KIND_ENCRYPTED ||
        e.content.encrypted.protocol != 'airim-sealed-media-v1') {
      return null;
    }
    final text = privacy.cleartext[privacy.cacheKey(c, e)];
    if (text == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {
      return null;
    }
  }

  // Check the current policy before uploading any unencrypted file bytes.
  Future<void> ensureRegularUpload(ConversationState c) async {
    await loadPreferences(c);
    if (preferences[conversationKey(c.peerId, c.groupId)]!.e2ee) {
      throw CoreException(
        'message',
        msg.ErrorCode.MESSAGE_E2EE_REQUIRED.value,
        '',
      );
    }
  }

  Future<void> sendAttachment(
    ConversationState c,
    Attachment attachment,
    String id,
    Set<String>? devices, {
    Map<String, Int64>? expectedVersions,
  }) async {
    final token = state.session.sessionToken;
    final request = devices == null
        ? msg.SendRequest(
            peerId: c.peerId,
            groupId: c.groupId,
            clientMsgId: id,
            kind: attachment.kind,
            content: msg.MessageContent(
              media: msg.MediaContent(resourceId: attachment.resourceId),
            ),
          )
        : await privacy.seal(
            state,
            c.peerId,
            id,
            jsonEncode(attachment.toJson()),
            devices,
            resourceIds: [attachment.resourceId],
            mediaPayload: true,
            expectedVersions: expectedVersions,
          );
    _checkSession(token);
    await submit(request..sessionToken = token);
  }

  Future<void> sendLink(
    ConversationState c,
    msg.LinkContent link,
    String id,
    Set<String>? devices,
  ) async {
    final token = state.session.sessionToken;
    final privateLink = link.deepCopy();
    if (privateLink.logoPng.length > 1024) privateLink.clearLogoPng();
    final request = devices == null
        ? msg.SendRequest(
            peerId: c.peerId,
            groupId: c.groupId,
            clientMsgId: id,
            kind: msg.Kind.KIND_LINK,
            content: msg.MessageContent(link: link),
          )
        : await privacy.seal(
            state,
            c.peerId,
            id,
            jsonEncode({
              'type': 'link',
              'version': 1,
              'link': base64Encode(privateLink.writeToBuffer()),
            }),
            devices,
            mediaPayload: true,
          );
    _checkSession(token);
    await submit(request..sessionToken = token);
  }

  Future<void>? _syncing;
  int _syncRevision = 0;
  int get syncRevision => _syncRevision;

  Future<void> sync() => _syncing ??= _backgroundRefresh(
    syncMessages: true,
    directory: true,
  ).whenComplete(() => _syncing = null);

  Future<void> refreshInBackground({required bool directory}) =>
      _backgroundRefresh(syncMessages: false, directory: directory);

  Future<void> _backgroundRefresh({
    required bool syncMessages,
    required bool directory,
  }) async {
    final token = state.session.sessionToken;
    final previous = _syncError;
    try {
      if (syncMessages) await core.invoke('runtime/Sync', Empty());
      await refresh(directory: directory);
    } catch (e) {
      if (token == state.session.sessionToken && !disposed) {
        _syncError = e;
        _notify();
      }
      return;
    }
    // A snapshot alone cannot confirm recovery. Keep errors that arrived
    // during this attempt, even if they have the same service and code.
    if (!syncMessages || disposed || token != state.session.sessionToken) {
      return;
    }
    if (identical(previous, _syncError)) _syncError = null;
    _syncRevision++;
    _notify();
  }

  Future<void> history(ConversationState c) async {
    if (paged) {
      await _windows!.load(
        c,
        anchor: c.messages.firstOrNull?.msgId.toInt() ?? 0,
        remote: true,
      );
      return;
    }
    final token = state.session.sessionToken;
    final joined = room(c.groupId)?.self.joinedRevision;
    final current = messages(c);
    final page = await call(
      'message/History',
      msg.HistoryRequest(
        peerId: c.peerId,
        groupId: c.groupId,
        beforeMsgId: current.isEmpty ? Int64.ZERO : current.first.msgId,
        limit: 50,
      ),
      msg.PageResponse.fromBuffer,
    );
    final key = conversationKey(c.peerId, c.groupId);
    _checkSession(token);
    if (joined != room(c.groupId)?.self.joinedRevision) return;
    _history[key] = [...page.messages, ...?_history[key]];
    await privacy.decrypt(state, c, page.messages, history: true);
    _checkSession(token);
    historyMore[key] = page.hasMore;
    _notify();
  }

  Future<void> revoke(ConversationState c, msg.Entry e) async {
    final token = state.session.sessionToken;
    final joined = room(c.groupId)?.self.joinedRevision;
    final result = await call(
      'message/Revoke',
      msg.MessageRequest(peerId: c.peerId, groupId: c.groupId, msgId: e.msgId),
      msg.MessageResponse.fromBuffer,
    );
    final key = conversationKey(c.peerId, c.groupId);
    _checkSession(token);
    if (joined != room(c.groupId)?.self.joinedRevision) return;
    if (!paged) {
      _history[key] = [
        ...?_history[key]?.where((m) => m.msgId != e.msgId),
        result.message,
      ];
    }
    await refresh();
  }

  Future<void> respond(contact.Contact c, bool accept) async {
    await core.invoke(
      'contact/Respond',
      contact.RespondRequest(
        peerId: c.peerId,
        applicationVersion: c.applicationVersion,
        accept: accept,
      ),
    );
    await refresh(directory: true);
  }

  Future<void> createGroup(String name) async {
    final result = await call(
      'group/Create',
      group.CreateRequest(
        name: name,
        requestId: _groupRequests.putIfAbsent(
          name,
          () => List.generate(
            16,
            (_) =>
                Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join(),
        ),
      ),
      group.GroupResponse.fromBuffer,
    );
    await refresh(directory: true);
    _groupRequests.remove(name);
    final key = 'g:${result.group.groupId}';
    final created = conversations.where((c) => _keyOf(c) == key).firstOrNull;
    if (paged && created != null) {
      await select(created, markAsRead: false);
    } else {
      selected = key;
      _notify();
    }
  }

  Future<List<Int64>> groupMemberPreview(String groupId) async {
    final self = myId;
    final page = await call(
      'group/ListMembers',
      group.ListMembersRequest(groupId: groupId, limit: 4),
      group.MembersResponse.fromBuffer,
    );
    return page.members
        .map((m) => m.userId)
        .where((id) => id != self)
        .take(3)
        .toList();
  }

  Future<List<group.Member>> groupFriends(String groupId) {
    final friends = contacts
        .where(
          (c) => c.state == contact.State.STATE_ACCEPTED && c.peerId != myId,
        )
        .map((c) => c.peerId);
    return lookupMembers(groupId, friends);
  }

  Future<Set<Int64>> groupMemberIds(String groupId) async =>
      (await groupFriends(groupId)).map((m) => m.userId).toSet();

  Future<void> invite(
    ConversationState c,
    String id, {
    bool refreshAfter = true,
  }) async {
    final g = room(c.groupId);
    final n = g != null && g.hasNewMemberHistoryLimit()
        ? g.newMemberHistoryLimit
        : 100;
    final key = (c.groupId, id, n);
    await core.invoke(
      'group/AddMember',
      group.MemberRequest(
        groupId: c.groupId,
        userId: Int64.parseInt(id),
        expectedHistoryLimit: n,
        requestId: _inviteIds.putIfAbsent(key, newMessageId),
      ),
    );
    _inviteIds.remove(key);
    if (refreshAfter) await refresh(directory: true);
  }

  Future<user.MyProfileResponse> myProfile() async {
    final token = state.session.sessionToken;
    final result = await call(
      'user/GetMyProfile',
      user.GetMyProfileRequest(),
      user.MyProfileResponse.fromBuffer,
    );
    _checkSession(token);
    await refresh();
    _checkSession(token);
    return result;
  }

  Future<void> updateProfile(
    String name,
    String gender,
    String signature,
    String mood, {
    user.Profile? original,
  }) async {
    final token = state.session.sessionToken;
    final result = await call(
      'user/UpdateProfile',
      user.UpdateProfileRequest(
        name: original?.name == name ? null : name,
        gender: original?.gender == gender ? null : gender,
        signature: original?.signature == signature ? null : signature,
        mood: original?.mood == mood ? null : mood,
      ),
      user.ProfileResponse.fromBuffer,
    );
    _checkSession(token);
    rememberProfile(result.profile, notify: false);
    await refresh();
  }

  Future<void> saveBackground(user.ProfileBackground background) async {
    final token = state.session.sessionToken;
    bool matches(user.Profile p) =>
        p.id == myId &&
        p.hasBackground() &&
        p.background.palette == background.palette &&
        p.background.pattern == background.pattern &&
        p.background.fileId == background.fileId &&
        (background.fileId.isEmpty || p.background.previewUrl.isNotEmpty);
    try {
      final result = await call(
        'user/UpdateProfile',
        user.UpdateProfileRequest(background: background),
        user.ProfileResponse.fromBuffer,
      );
      _checkSession(token);
      if (!matches(result.profile)) throw ClientIssue.invalidMetadata;
      await refresh();
      _checkSession(token);
    } catch (e, stack) {
      _checkSession(token);
      try {
        if (matches((await myProfile()).profile)) return;
      } catch (_) {
        /* Keep the original typed failure. */
      }
      Error.throwWithStackTrace(e, stack);
    }
  }

  Future<void> setRemark(Int64 peer, String remark) async {
    final token = state.session.sessionToken;
    await core.invoke(
      'contact/Update',
      contact.UpdateRequest(peerId: peer, remark: remark),
    );
    _checkSession(token);
    await refresh(directory: true);
  }

  int _avatarUpload = 0;
  Future<void> uploadAvatar(Uint8List data) async {
    final revision = ++_avatarUpload;
    final id = myId;
    final session = timelineSession;
    final result = await call(
      'runtime/UploadAvatar',
      UploadAvatarRequest(data: data),
      user.ProfileResponse.fromBuffer,
    );
    if (disposed ||
        revision != _avatarUpload ||
        myId != id ||
        timelineSession != session) {
      return;
    }
    try {
      await refresh();
    } catch (e) {
      // The upload is complete even if reading the refreshed snapshot fails.
      debugPrint('Failed to refresh after saving avatar: $e');
    }
    if (disposed ||
        revision != _avatarUpload ||
        myId != id ||
        timelineSession != session) {
      return;
    }
    rememberProfile(result.profile, notify: false);
    state.session.profile
      ..updatedAt = result.profile.updatedAt
      ..avatarUrl = result.profile.avatarUrl
      ..avatarFileId = result.profile.avatarFileId;
    _notify();
  }

  Future<List<Int64>> blockedUserIds() async {
    final token = state.session.sessionToken;
    final ids = <Int64>[];
    var after = Int64.ZERO;
    do {
      final page = await call(
        'user/ListBlockedUsers',
        user.ListBlockedUsersRequest(afterPeerId: after, limit: 100),
        user.BlockedUsersResponse.fromBuffer,
      );
      _checkSession(token);
      ids.addAll(page.userIds);
      after = page.nextPeerId;
    } while (after != Int64.ZERO);
    return ids;
  }

  Future<List<Int64>> blockedUsers() async {
    final token = state.session.sessionToken;
    final ids = await blockedUserIds();
    _checkSession(token);
    for (final id in ids) {
      final result = await call(
        'user/GetProfile',
        user.GetProfileRequest(userId: id),
        user.ProfileResponse.fromBuffer,
      );
      _checkSession(token);
      if (result.profile.id == id) rememberProfile(result.profile);
    }
    return ids;
  }

  Future<void> setBlocked(Int64 peer, bool blocked) async {
    final response = await call(
      'user/SetConversationPreferences',
      user.SetConversationPreferencesRequest(peerId: peer, blocked: blocked),
      user.PreferencesResponse.fromBuffer,
    );
    _setPreferences(conversationKey(peer, ''), response.preferences);
    if (paged) _refreshReceipts(peer);
    _notify();
  }

  Future<void> setActive(bool active, {bool suspend = false}) async {
    final mode = active
        ? RealtimeMode.FOREGROUND
        : suspend
        ? RealtimeMode.SUSPENDED
        : RealtimeMode.BACKGROUND;
    // Desktop window and lifecycle callbacks can report the same transition.
    if (_mode == mode) return;
    _mode = mode;
    notifications?.callVisibilityChanged(this);
    if (!active) calls.releaseAlert();
    if (suspend && paged) {
      _windows!.release();
      _notify();
    }
    if (!active) unawaited(images?.flush());
    invalidateTimeline();
    final viewGeneration = _windows?.generation;
    await core.invoke(
      'runtime/SetRealtimeMode',
      RuntimeRealtimeMode(mode: mode),
    );
    if (disposed || _mode != mode) return;
    if (active && loggedIn) {
      if (paged &&
          _windows!.window == null &&
          this.active != null &&
          (core is! DesktopCore || _windows.generation == viewGeneration)) {
        await select(this.active!, markAsRead: false);
      }
      calls.networkChanged();
      unawaited(sync());
    }
  }

  Future<void> shutdown() async {
    outbox.reset();
    privacy.clear();
    disposed = true;
    await notifications?.detachCalls(this);
    _autoTimer?.cancel();
    _refreshTimer?.cancel();
    await media.closeCache();
    await _events.cancel();
    if (core is! DesktopCore) {
      await voice.leave();
      await calls.leave();
    }
    voice.dispose();
    calls.dispose();
    await core.close();
  }

  @override
  void dispose() {
    outbox.reset();
    privacy.clear();
    disposed = true;
    unawaited(notifications?.detachCalls(this));
    _autoTimer?.cancel();
    _refreshTimer?.cancel();
    unawaited(media.closeCache());
    unawaited(_events.cancel());
    voice.dispose();
    calls.dispose();
    timelineRevision.dispose();
    super.dispose();
  }
}
