import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:fixnum/fixnum.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import '../generated/call/api.pb.dart';
import '../generated/group/api.pb.dart' as group;
import '../generated/client/desktop_ipc.pb.dart';
import 'call_settings.dart';
import 'desktop_core.dart';
import 'media_transfers.dart' show newMessageId;
import 'native_core.dart';

enum VoiceIssue {
  unavailable,
  full,
  busy,
  ended,
  mic,
  denied,
  reconnecting,
  disabled,
}

VoiceIssue voiceIssue(Object e) {
  if (e is CoreException && e.source == 'call') {
    if (e.code == ErrorCode.CALL_ROOM_FULL.value) return VoiceIssue.full;
    if (e.code == ErrorCode.CALL_BUSY.value) return VoiceIssue.busy;
    if (e.code == ErrorCode.CALL_FORBIDDEN.value) return VoiceIssue.denied;
    if (e.code == ErrorCode.CALL_VOICE_DISABLED.value) {
      return VoiceIssue.disabled;
    }
    if (e.code == ErrorCode.CALL_NOT_FOUND.value) return VoiceIssue.ended;
  }
  return VoiceIssue.unavailable;
}

/// One owner per account, independent of which conversation is visible.
/// Desktop chat consumes only a summary. Media lives in the call renderer.
class GroupVoiceController extends ChangeNotifier {
  GroupVoiceController(this.core, this.settings, {this.friends}) {
    if (remote) {
      _host = (core as DesktopCore).calls.listen((v) {
        if (_closed) return;
        remoteGroup = v.action == DesktopCall_Action.GROUP_VOICE
            ? v.groupId
            : '';
        remoteId = remoteGroup.isEmpty ? '' : v.callId;
        pending = false;
        _notify();
      });
    }
  }
  final ClientCore core;
  final CallSettings settings;
  final Future<List<group.Member>> Function(String)? friends;
  bool get callWindow => core is DesktopCore && (core as DesktopCore).isCall;

  // Presentation preferences and sent requests live for one call, including
  // while the panel is collapsed or the user is reading another conversation.
  bool? listMode;
  bool picking = false;
  final reminded = <Int64>{};
  Object? _bar;
  String inlineGroup = '';
  void showBar(Object bar, String? id) {
    if (id == null && !identical(_bar, bar)) return;
    _bar = id == null ? null : bar;
    if (inlineGroup == (id ?? '')) return;
    inlineGroup = id ?? '';
    if (busy) _notify();
  }

  void setListMode(bool list) {
    listMode = list;
    _notify();
  }

  void showPicker(bool open) {
    picking = open && active?.canRemind == true;
    _notify();
  }

  Future<List<group.Member>> candidates() async {
    if (active?.canRemind != true) return [];
    if (!callWindow) return friends!(groupId);
    final bytes = await core.invoke('local/GroupVoiceFriends', _action());
    return group.MembersResponse.fromBuffer(bytes).members;
  }

  Future<Map<Int64, String>> photos(String gid, List<Int64> ids) async {
    if (ids.isEmpty) return {};
    final bytes = callWindow
        ? await core.invoke('local/GroupVoiceMembers', _action())
        : await core.invoke(
            'group/LookupMembers',
            group.LookupRequest(groupId: gid, userIds: ids),
          );
    final members = group.MembersResponse.fromBuffer(bytes).members;
    return {for (final m in members) m.userId: m.avatarUrl};
  }

  StreamSubscription<DesktopCall>? _host;
  bool get remote => core is DesktopCore && !(core as DesktopCore).isCall;
  String remoteGroup = '', remoteId = '';
  bool pending = false,
      mini = false,
      connected = false,
      recovering = false,
      busyMic = false,
      mic = false,
      speaker = false,
      leaving = false;
  bool _closed = false, _syncing = false;
  int _epoch = 0, _inviteVersion = 0;
  String _token = '', _request = '';
  Int64 me = Int64.ZERO;
  lk.Room? _media;
  Timer? _tick, _inviteTimer, _launch;
  DateTime? _lastSync;
  GroupVoiceResponse? active, invitation;
  VoiceIssue? issue;
  Set<String> speaking = {};
  String get groupId => active?.room.groupId ?? remoteGroup;
  String get callId => active?.room.callId ?? remoteId;
  bool get coveringChat => active != null && !mini;
  bool get busy => pending || groupId.isNotEmpty || leaving;
  bool get mobile => Platform.isAndroid || Platform.isIOS;
  void _notify() {
    if (!_closed) notifyListeners();
  }

  void bind(Int64 owner, String token) {
    if (owner == me && token == _token) return;
    if (me != owner || token.isEmpty) {
      unawaited(leave());
      remoteGroup = '';
      remoteId = '';
      invitation = null;
    }
    me = owner;
    _token = token;
  }

  Future<GroupVoiceResponse> _rpc(String method, GroupVoiceRequest q) async {
    final bytes = await core.invoke('call/$method', q);
    return GroupVoiceResponse.fromBuffer(bytes);
  }

  Future<GroupVoiceResponse> preview(String id) =>
      _rpc('GetGroupVoice', GroupVoiceRequest(groupId: id));
  GroupVoiceRequest _action({bool? publish, Int64? target}) =>
      GroupVoiceRequest(
        groupId: groupId,
        callId: callId,
        requestId: _request,
        mic: publish,
        targetId: target,
      );
  Future<void> remind(Int64 target) async {
    final result = await _rpc('RemindGroupVoice', _action(target: target));
    if (active != null && result.room.callId == callId) {
      reminded.add(target);
      if (result.room.version >= active!.room.version) active = result;
      _notify();
    }
  }

  Future<void> hint(
    List<int> bytes,
    bool Function(String) allow,
    Future<List<Int64>> Function() blocks,
  ) async {
    final owner = me;
    if (busy || _closed || bytes.length != 34) return;
    try {
      final id = utf8.decode(bytes);
      if (invitation?.room.groupId == id) {
        invitation = null;
        _inviteTimer?.cancel();
        _notify();
      }
      final version = ++_inviteVersion;
      if (!allow(id)) return;
      final r = await preview(id);
      if (version != _inviteVersion ||
          !r.hasRoom() ||
          r.reminderUntilMs == Int64.ZERO) {
        return;
      }
      final blocked = (await blocks()).toSet();
      if (r.room.members.any((m) => blocked.contains(m.userId))) return;
      final left =
          r.reminderUntilMs.toInt() - DateTime.now().millisecondsSinceEpoch;
      if (_closed ||
          owner != me ||
          version != _inviteVersion ||
          busy ||
          !allow(id) ||
          !r.hasRoom() ||
          left <= 0) {
        return;
      }
      invitation = r;
      _notify();
      _inviteTimer?.cancel();
      _inviteTimer = Timer(Duration(milliseconds: left.clamp(1, 30000)), () {
        invitation = null;
        _notify();
      });
    } catch (_) {}
  }

  Future<void> dismiss() async {
    final v = invitation;
    ++_inviteVersion;
    invitation = null;
    _notify();
    if (v == null) return;
    try {
      await _rpc(
        'DismissGroupVoice',
        GroupVoiceRequest(groupId: v.room.groupId, callId: v.room.callId),
      );
    } catch (_) {}
  }

  void collapse(bool value) {
    mini = value;
    _notify();
  }

  void clearIssue() {
    issue = null;
    _notify();
  }

  Future<void> restore({bool invite = false}) async {
    if (remote) {
      await (core as DesktopCore).call(
        DesktopCall(
          action: DesktopCall_Action.RETURN,
          state: invite ? 'voice-invite' : '',
          groupId: groupId,
          callId: callId,
        ),
      );
    } else {
      collapse(false);
    }
  }

  Future<void> join(String gid, String id) async {
    if (busy || _closed) return;
    ++_inviteVersion;
    invitation = null;
    issue = null;
    pending = true;
    _notify();
    final epoch = ++_epoch;
    try {
      if (remote) {
        await (core as DesktopCore).call(
          DesktopCall(
            action: DesktopCall_Action.GROUP_VOICE,
            groupId: gid,
            callId: id,
          ),
        );
        _launch?.cancel();
        _launch = Timer(const Duration(seconds: 12), () {
          if (pending && epoch == _epoch) {
            pending = false;
            issue = VoiceIssue.unavailable;
            _notify();
          }
        });
        return;
      }
      final request = newMessageId();
      final op = id.isEmpty ? 'StartGroupVoice' : 'JoinGroupVoice';
      final q = GroupVoiceRequest(groupId: gid, callId: id, requestId: request);
      final r = await _rpc(op, q);
      if (epoch != _epoch || _closed) {
        if (r.hasRoom() && !_closed) {
          q.callId = r.room.callId;
          await _rpc('LeaveGroupVoice', q);
        }
        return;
      }
      _request = request;
      await _connect(r, epoch);
    } catch (e) {
      if (epoch == _epoch) {
        await leave();
        issue = voiceIssue(e);
        _notify();
      }
    }
  }

  Future<void> grant(DesktopCall g) async {
    if (core is! DesktopCore ||
        remote ||
        g.action != DesktopCall_Action.GROUP_VOICE) {
      throw StateError('Invalid voice grant');
    }
    final r = GroupVoiceResponse.fromBuffer(g.snapshot);
    if (r.room.groupId != g.groupId || r.room.callId != g.callId) {
      throw StateError('Stale voice grant');
    }
    me = g.owner;
    pending = true;
    await _connect(r, ++_epoch);
  }

  Future<void> _connect(GroupVoiceResponse r, int epoch) async {
    if (!r.hasRoom() || r.accessToken.isEmpty || !r.url.startsWith('wss://')) {
      throw StateError('Missing voice grant');
    }
    final url = r.url, token = r.accessToken;
    r.clearAccessToken();
    r.clearUrl();
    active = r;
    mini = false;
    _notify();
    await settings.initializeWebRtc();
    if (epoch != _epoch) return;
    final room = lk.Room(
      roomOptions: const lk.RoomOptions(
        defaultAudioPublishOptions: lk.AudioPublishOptions(
          encoding: lk.AudioEncoding.presetSpeech,
          red: false,
        ),
      ),
    );
    _media = room;
    room.createListener()
      ..on<lk.ActiveSpeakersChangedEvent>((e) {
        if (epoch == _epoch) {
          speaking = e.speakers.map((p) => p.identity).toSet();
          _notify();
        }
      })
      ..on<lk.RoomReconnectingEvent>((_) {
        if (epoch == _epoch) {
          recovering = true;
          _notify();
        }
      })
      ..on<lk.RoomResumingEvent>((_) {
        if (epoch == _epoch) {
          recovering = true;
          _notify();
        }
      })
      ..on<lk.RoomReconnectedEvent>((_) {
        if (epoch == _epoch) {
          recovering = false;
          unawaited(_sync());
          _notify();
        }
      })
      ..on<lk.RoomDisconnectedEvent>((_) {
        if (epoch == _epoch && connected) {
          unawaited(leave(reason: VoiceIssue.ended));
        }
      });
    await room.connect(url, token).timeout(const Duration(seconds: 18));
    if (epoch != _epoch) {
      await room.disconnect();
      return;
    }
    connected = true;
    pending = false;
    _lastSync = DateTime.now();
    _tick = Timer.periodic(
      const Duration(seconds: 4),
      (_) => unawaited(_sync()),
    );
    _notify();
    unawaited(_sync());
  }

  Future<void> _sync() async {
    if (_syncing || active == null || leaving || busyMic) return;
    final epoch = _epoch;
    _syncing = true;
    try {
      final r = await _rpc('SyncGroupVoice', _action());
      if (epoch != _epoch || r.room.callId != callId) return;
      _lastSync = DateTime.now();
      if (!busyMic && r.room.version >= active!.room.version) {
        active = r;
        if (mic &&
            (!r.canSpeak ||
                !r.room.members.any((m) => m.userId == me && m.mic))) {
          mic = false;
          await _media?.localParticipant?.setMicrophoneEnabled(false);
        }
      }
      if (issue == VoiceIssue.reconnecting) issue = null;
    } catch (e) {
      if (epoch != _epoch) return;
      if (voiceIssue(e) != VoiceIssue.unavailable ||
          DateTime.now().difference(_lastSync!).inSeconds >= 24) {
        await leave(reason: VoiceIssue.ended);
      } else {
        issue = VoiceIssue.reconnecting;
      }
    } finally {
      _syncing = false;
      _notify();
    }
  }

  Future<void> toggleMic() async {
    final local = _media?.localParticipant;
    if (local == null ||
        busyMic ||
        !connected ||
        leaving ||
        (!mic && active?.canSpeak != true)) {
      return;
    }
    final epoch = _epoch;
    final enable = !mic;
    busyMic = true;
    issue = null;
    _notify();
    try {
      if (!enable) {
        mic = false;
        await local.setMicrophoneEnabled(false);
      }
      if (epoch != _epoch) return;
      final r = await _rpc('SetGroupVoiceMic', _action(publish: enable));
      if (epoch != _epoch) return;
      active = r;
      if (enable) {
        // Twirp completion and the permission event use separate transports.
        for (
          int i = 0;
          i < 60 && !local.permissions.canPublish && epoch == _epoch;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        if (epoch != _epoch) return;
        if (!local.permissions.canPublish ||
            await local.setMicrophoneEnabled(true) == null) {
          throw StateError('Mic unavailable');
        }
        if (epoch != _epoch) {
          await local.setMicrophoneEnabled(false);
          return;
        }
        mic = true;
      }
    } catch (e) {
      if (epoch == _epoch) {
        mic = false;
        issue = voiceIssue(e) == VoiceIssue.denied
            ? VoiceIssue.denied
            : VoiceIssue.mic;
        try {
          await local.setMicrophoneEnabled(false);
        } catch (_) {}
        if (epoch == _epoch) {
          try {
            await _rpc('SetGroupVoiceMic', _action(publish: false));
          } catch (_) {}
        }
      }
    } finally {
      busyMic = false;
      _notify();
    }
  }

  Future<void> toggleSpeaker() async {
    try {
      await lk.AudioManager.instance.setSpeakerOutputPreferred(!speaker);
      speaker = !speaker;
    } catch (_) {
      issue = VoiceIssue.unavailable;
    }
    _notify();
  }

  Future<void> leave({bool end = false, VoiceIssue? reason}) async {
    if (leaving) return;
    leaving = true;
    if (end && active != null) {
      try {
        await _rpc('EndGroupVoice', _action());
      } catch (e) {
        leaving = false;
        issue = voiceIssue(e);
        _notify();
        return;
      }
    }
    ++_epoch;
    final room = _media;
    final request = active != null && !end ? _action() : null;
    _media = null;
    _tick?.cancel();
    _launch?.cancel();
    active = null;
    listMode = null;
    picking = false;
    reminded.clear();
    connected = false;
    mic = false;
    pending = false;
    mini = false;
    recovering = false;
    issue = reason;
    speaking = {};
    _notify();
    final release = request == null
        ? null
        : _rpc(
            'LeaveGroupVoice',
            request,
          ).then<void>((_) {}).catchError((Object _) {});
    try {
      await room?.disconnect();
    } catch (_) {}
    try {
      await room?.dispose();
    } catch (_) {}
    if (speaker) {
      try {
        await lk.AudioManager.instance.setSpeakerOutputPreferred(false);
      } catch (_) {}
      speaker = false;
    }
    await release;
    leaving = false;
    _notify();
  }

  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    _inviteTimer?.cancel();
    _launch?.cancel();
    unawaited(_host?.cancel());
    unawaited(leave());
    super.dispose();
  }
}
