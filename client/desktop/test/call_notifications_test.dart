import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:airim_desktop/core/call_media.dart';
import 'package:airim_desktop/core/call_settings.dart';
import 'package:airim_desktop/core/calls.dart';
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/notification_content.dart';
import 'package:airim_desktop/core/notification_platform.dart';
import 'package:airim_desktop/core/system_notifications.dart';
import 'package:airim_desktop/generated/call/api.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/infra/mqtt/api.pb.dart' as mqtt;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

class _Core extends FakeCore {
  Call? state;
  Completer<void>? syncGate;
  final actions = <String>[];

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (route == 'user/RegisterPushEndpoint') {
      return user.PushEndpointResponse(bindingRef: 'local').writeToBuffer();
    }
    if (!route.startsWith('call/')) return super.invoke(route, input);
    routes.add(route);
    if (input is ActionRequest) actions.add('$route/${input.callId}');
    if (input is SyncRequest) await syncGate?.future;
    if (route == 'call/Accept') {
      state = _state(Phase.CONNECTING, id: state!.callId, video: state!.video);
    }
    return CallResponse(
      update: state == null ? null : Update(call: state),
    ).writeToBuffer();
  }
}

Call _state(
  Phase phase, {
  String id = 'first',
  bool outgoing = false,
  bool video = false,
  Reason? reason,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return Call(
    callId: id,
    callerId: Int64(outgoing ? 1 : 2),
    calleeId: Int64(outgoing ? 2 : 1),
    phase: phase,
    generation: 1,
    version: Int64(phase.value),
    video: video,
    reason: reason,
    expiresAtMs: Int64(now + 30000),
    connectedAtMs: phase == Phase.CONNECTED ? Int64(now - 42000) : null,
  );
}

class _Host extends NotificationPlatform {
  _Host(super.support);
  @override
  bool get supportsCalls => true;
  @override
  bool get isWindows => !isAndroid;
  @override
  bool isAndroid = false;
  late void Function(String?) tap;
  final history = <Notice>[];
  final silent = <bool>[];
  final shown = <int, CallAlert>{};
  final pictures = <String?>[];
  @override
  Future<void> callPicture(String? target, String? label) async {
    pictures.add(target);
  }

  CallAlert get last => shown.values.single;
  @override
  Future<bool> callVisible(CallAlert n) async => shown.containsKey(n.id);
  @override
  Future<void> initialize(
    AppLocalizations l,
    void Function(String?) open,
  ) async {
    tap = open;
    ready = allowed = true;
  }

  @override
  Future<void> show(
    Notice n,
    String target, {
    bool silent = false,
    Uint8List? avatar,
  }) async {
    history.add(n);
    this.silent.add(silent);
    if (n is CallAlert) shown[n.id] = n;
  }

  @override
  Future<List<ActiveNotification>> active() async => [
    for (final id in shown.keys) ActiveNotification(id: id),
  ];
  @override
  Future<void> clear(Notice n) async => shown.remove(n.id);
  @override
  Future<void> clearAll() async => shown.clear();
  @override
  Future<void> updateCallDuration(CallAlert n) async {
    if (shown.containsKey(n.id)) shown[n.id] = n;
  }
}

class _Media extends WebRtcMedia {
  _Media(super.send, super.connection, super.refresh);
  bool opened = false, closed = false;
  @override
  Future<void> open(
    bool video,
    List<IceServer> servers,
    CallSettings settings,
  ) async {
    opened = true;
  }

  @override
  Future<void> close() async {
    closed = true;
  }

  @override
  Future<void> offer({bool restart = false}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ChatModel model;
  late _Host host;
  late _Core core;
  late SystemNotifications service;
  late Directory dir;
  late int restored;
  late bool proxy;
  _Media? media;
  Completer<Uint8List?>? photo;

  Future<void> drain() async {
    await Future<void>.delayed(Duration.zero);
    await service.callsDelivered;
  }

  void event(Call call, {bool elsewhere = false}) {
    core.state = call;
    core.controller.add(
      RuntimeEvent(
        kind: EventKind.NOTIFICATION,
        notification: mqtt.Notification(
          schemaVersion: 1,
          eventType: call.phase == Phase.ENDED ? 'call.ended' : 'call.invite',
          payload: Update(
            call: call,
            answeredElsewhere: elsewhere,
          ).writeToBuffer(),
        ),
      ),
    );
  }

  Future<CallAlert> incoming({String id = 'first', bool video = false}) async {
    event(_state(Phase.RINGING, id: id, video: video));
    await drain();
    return host.last;
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('airim-calls-');
    restored = 0;
    proxy = false;
    media = null;
    photo = null;
    host = _Host(dir);
    service = SystemNotifications(
      dir,
      platform: host,
      strings: () => defaultStrings,
      restore: () async {
        restored++;
      },
      requiresCallConfirmation: () => proxy,
      banner: (_, _) => fail('Calls must not use the chat banner'),
      avatar: (_) async => photo?.future,
    );
    await service.initialize();
    core = _Core()
      ..snapshot = RuntimeState(
        gatewayEndpoint: 'https://example.invalid',
        session: user.AuthResponse(
          sessionToken: 'test-session',
          deviceId: 'phone',
          profile: user.Profile(id: Int64.ONE),
        ),
      );
    final ctl = CallController(
      core,
      createMedia: (send, connection, refresh) =>
          media = _Media(send, connection, refresh),
    );
    model =
        ChatModel(
            core,
            secretStore: TestSecrets(),
            notifications: service,
            callController: ctl,
          )
          ..state = core.snapshot
          ..contacts = [contact.Contact(peerId: Int64(2), remark: '林夏')];
    ctl.bind(model.myId, model.state.session.sessionToken);
    service.snapshot(model);
    await model.setActive(false);
    await drain();
  });

  tearDown(() async {
    await service.signOut();
    service.dispose();
    await model.shutdown();
    model.dispose();
    await dir.delete(recursive: true);
  });

  test(
    'Windows shows one actionable invitation and withdraws a cancelled call',
    () async {
      final n = await incoming(video: true);
      expect(n.title, '林夏');
      expect(n.body, defaultStrings.callDesktopVideoInvitation);
      expect(n.target(CallAction.answer), isNot(contains('test-session')));
      expect(n.target(CallAction.answer), isNot(contains('first')));
      expect(n.actions.keys, [CallAction.reject, CallAction.answer]);
      final win = windowsCallDetails(n, {}, [], silent: false);
      expect(win.scenario, WindowsNotificationScenario.incomingCall);
      expect(win.actions.map((a) => a.arguments), [
        n.target(CallAction.reject),
        n.target(CallAction.answer),
      ]);
      await incoming(video: true);
      expect(host.history, hasLength(1));
      host.tap(n.target(CallAction.open));
      expect(restored, 1);
      expect(core.actions, isEmpty);
      event(_state(Phase.ENDED, reason: Reason.CANCELLED));
      await drain();
      expect(host.last.id, n.id);
      expect(host.last.actions, isEmpty);
      expect(host.last.body, defaultStrings.callPeerCancelled);
      expect(host.silent, [false, true]);
      expect(
        windowsCallDetails(host.last, {}, [], silent: true).actions,
        isEmpty,
      );
      host.tap(n.target(CallAction.answer));
      event(_state(Phase.RINGING));
      await drain();
      expect(core.actions, isEmpty);
      expect(host.last.stage, CallStage.finished);
    },
  );

  test(
    'answer once, reject stale buttons and hang up the connected call',
    () async {
      final n = await incoming();
      host.tap(n.target(CallAction.answer));
      host.tap(n.target(CallAction.answer));
      await drain();
      expect(core.actions, ['call/Accept/first']);
      expect(media!.opened, isTrue);
      expect(host.last.stage, CallStage.connecting);
      expect(host.last.connectedAt, 0);
      host.tap(n.target(CallAction.reject));
      host.tap(n.target(CallAction.cancel));
      event(_state(Phase.CONNECTED));
      await drain();
      expect(host.last.actions.keys, [CallAction.open, CallAction.hangup]);
      expect(host.last.body, contains('00:42'));
      host.tap(host.last.target(CallAction.hangup));
      await drain();
      expect(core.actions, ['call/Accept/first', 'call/Hangup/first']);
      expect(media!.closed, isTrue);
      expect(host.last.actions, isEmpty);
      expect(host.last.body, contains('00:42'));
    },
  );

  test(
    'cancel and another device answering both win over delayed checks',
    () async {
      for (final elsewhere in [false, true]) {
        final id = elsewhere ? 'second' : 'first';
        final n = await incoming(id: id);
        core.syncGate = Completer<void>();
        host.tap(n.target(CallAction.answer));
        await drain();
        expect(host.last.stage, CallStage.answering);
        event(
          _state(
            elsewhere ? Phase.CONNECTING : Phase.ENDED,
            id: id,
            reason: elsewhere ? null : Reason.CANCELLED,
          ),
          elsewhere: elsewhere,
        );
        await drain();
        core.syncGate!.complete();
        await drain();
        expect(
          host.last.body,
          elsewhere
              ? defaultStrings.callElsewhere
              : defaultStrings.callPeerCancelled,
        );
        expect(media, isNull);
        expect(core.actions, isEmpty);
      }
    },
  );

  test('reject and caller cancellation do not target a later call', () async {
    final old = await incoming();
    host.tap(old.target(CallAction.reject));
    await drain();
    expect(core.actions, ['call/Reject/first']);
    core.state = _state(Phase.RINGING, outgoing: true, id: 'dial');
    await model.calls.dial(Int64(2), false);
    await drain();
    expect(host.last.actions.keys, [CallAction.cancel]);
    host.tap(old.target(CallAction.reject));
    host.tap(old.target(CallAction.answer));
    host.tap(old.target(CallAction.hangup));
    expect(core.actions, hasLength(1));
    host.tap(host.last.target(CallAction.cancel));
    await drain();
    expect(core.actions.last, 'call/Hangup/dial');
    expect(host.last.body, defaultStrings.callCancelled);
  });

  test(
    'Android resumes before answering and retains the ongoing hangup action',
    () async {
      host.isAndroid = true;
      service.hideCaller(true);
      final n = await incoming();
      expect(n.hideCaller, isTrue);
      expect(host.pictures, isEmpty);
      host.tap(n.target(CallAction.answer));
      await drain();
      expect(core.actions, isEmpty);
      await model.setActive(true);
      await drain();
      expect(core.actions, ['call/Accept/first']);
      expect(host.last.mediaReady, isTrue);
      expect(host.last.actions.keys, [CallAction.hangup]);
      expect(host.pictures, [n.target(CallAction.hangup)]);
      event(_state(Phase.CONNECTED));
      await drain();
      expect(host.last.connectedAt, greaterThan(0));
      expect(host.pictures, hasLength(1));
      host.tap(host.last.target(CallAction.hangup));
      await drain();
      expect(media!.closed, isTrue);
      expect(host.shown, isEmpty);
      expect(host.pictures.last, isNull);
    },
  );

  test(
    'a lock screen voice tap validates the call before opening the microphone',
    () async {
      host.isAndroid = true;
      final n = await incoming();
      core.syncGate = Completer<void>();
      host.onLockedVoiceAnswer!(n.target(CallAction.answer));
      host.onLockedVoiceAnswer!(n.target(CallAction.answer));
      await drain();
      expect(host.last.stage, CallStage.answering);
      expect(media, isNull);
      core.syncGate!.complete();
      await drain();
      expect(model.inForeground, isFalse);
      expect(core.actions, ['call/Accept/first']);
      expect(media!.opened, isTrue);
      host.tap(host.last.target(CallAction.hangup));
      await drain();
      expect(media!.closed, isTrue);
    },
  );

  test(
    'the lock screen voice shortcut cannot accept video or revive a cancelled invitation',
    () async {
      host.isAndroid = true;
      final video = await incoming(video: true);
      host.onLockedVoiceAnswer!(video.target(CallAction.answer));
      await drain();
      expect(model.calls.canAnswer, isTrue);
      expect(media, isNull);
      event(_state(Phase.ENDED, video: true, reason: Reason.CANCELLED));
      await drain();
      final next = await incoming(id: 'next');
      host.onLockedVoiceAnswer!(video.target(CallAction.answer));
      await drain();
      expect(model.calls.canAnswer, isTrue);
      core.syncGate = Completer<void>();
      host.onLockedVoiceAnswer!(next.target(CallAction.answer));
      await drain();
      event(_state(Phase.ENDED, id: 'next', reason: Reason.CANCELLED));
      await drain();
      core.syncGate!.complete();
      await drain();
      expect(media, isNull);
      expect(core.actions, isEmpty);
    },
  );

  test(
    'unlock after cancel and proxy warning never grant media consent',
    () async {
      host.isAndroid = true;
      final n = await incoming();
      host.tap(n.target(CallAction.answer));
      event(_state(Phase.ENDED, reason: Reason.CANCELLED));
      await drain();
      await model.setActive(true);
      await drain();
      expect(media, isNull);
      host.isAndroid = false;
      await model.setActive(false);
      proxy = true;
      final next = await incoming(id: 'next');
      host.tap(next.target(CallAction.answer));
      await drain();
      expect(restored, 1);
      expect(core.actions, isEmpty);
    },
  );

  test(
    'foreground, pause and disabled channel suppress background ringing',
    () async {
      await model.setActive(true);
      await drain();
      event(_state(Phase.RINGING));
      await drain();
      expect(host.history, isEmpty);
      expect(model.calls.ringInApp, isTrue);
      await model.setActive(false);
      await drain();
      expect(model.calls.ringInApp, isFalse);
      final n = host.last;
      service.pause(true);
      await drain();
      host.tap(n.target(CallAction.answer));
      expect(core.actions, isEmpty);
      expect(host.shown, isEmpty);
      host.disabledChannels.add(Notice.androidChannel);
      service.pause(false);
      await drain();
      expect(host.shown, isEmpty);
    },
  );

  test(
    'Sync closes a cancelled call even when the final push was lost',
    () async {
      final n = await incoming();
      core.state = _state(Phase.ENDED, reason: Reason.CANCELLED);
      host.tap(n.target(CallAction.answer));
      await drain();
      expect(core.actions, isEmpty);
      expect(media, isNull);
      expect(host.last.body, defaultStrings.callPeerCancelled);
      expect(host.last.actions, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 3200));
      await drain();
      expect(host.shown, isEmpty);
    },
  );

  test('signing out during answer confirmation cannot start capture', () async {
    final n = await incoming();
    core.syncGate = Completer<void>();
    host.tap(n.target(CallAction.answer));
    await drain();
    expect(host.last.stage, CallStage.answering);
    await service.signOut();
    core.syncGate!.complete();
    await drain();
    expect(media, isNull);
    expect(host.shown, isEmpty);
    expect(core.actions, isEmpty);
  });

  test('dismissal stays local, signout invalidates actions', () async {
    final n = await incoming();
    host.shown.clear();
    event(_state(Phase.RINGING));
    await drain();
    expect(host.shown, isEmpty);
    expect(model.calls.canAnswer, isTrue);
    event(_state(Phase.ENDED, reason: Reason.MISSED));
    await drain();
    expect(host.shown, isEmpty);
    final next = await incoming(id: 'new');
    await service.signOut();
    host.tap(n.target(CallAction.answer));
    host.tap(next.target(CallAction.reject));
    await drain();
    expect(core.actions, isEmpty);
    expect(host.shown, isEmpty);
  });

  test(
    'an outstanding avatar load cannot resurrect the cancelled invitation',
    () async {
      model.profiles['2'] = user.Profile(
        avatarUrl: 'https://example.invalid/photo',
      );
      photo = Completer<Uint8List?>();
      event(_state(Phase.RINGING));
      await Future<void>.delayed(Duration.zero);
      event(_state(Phase.ENDED, reason: Reason.CANCELLED));
      await Future<void>.delayed(Duration.zero);
      photo!.complete(null);
      await drain();
      expect(host.shown, isEmpty);
      expect(host.history, isEmpty);
    },
  );

  test(
    'Android uses the current dial or hangup action even without notification permission',
    () async {
      host.isAndroid = true;
      host.allowed = false;
      final c = _state(Phase.RINGING, outgoing: true, id: 'dial');
      core.state = c;
      await model.calls.dial(Int64(2), false);
      await drain();
      expect(host.shown, isEmpty);
      final cancel = host.pictures.single!;
      expect(cancel, endsWith('/cancel'));
      event(_state(Phase.CONNECTING, outgoing: true, id: 'dial'));
      await drain();
      expect(host.pictures.last, endsWith('/hangup'));
      host.tap(cancel);
      expect(core.actions, isEmpty);
      event(
        _state(Phase.ENDED, outgoing: true, id: 'dial', reason: Reason.FAILED),
      );
      await drain();
      expect(host.pictures.last, isNull);
    },
  );

  test('the conversation summary does not alert twice', () async {
    await incoming();
    event(_state(Phase.ENDED, reason: Reason.MISSED));
    await drain();
    final chat = ConversationState(
      peerId: Int64(2),
      messages: [
        msg.Entry(
          msgId: Int64(7),
          senderId: Int64(2),
          kind: msg.Kind.KIND_CALL,
          content: msg.MessageContent(
            call: msg.CallContent(callId: 'first', result: 'MISSED'),
          ),
        ),
      ],
    );
    model.state.conversations.add(chat);
    model.preferences['p:2'] = user.ConversationPreferences();
    service.realtime(
      model,
      RuntimeEvent(
        kind: EventKind.REALTIME_NOTICE,
        peerId: Int64(2),
        messageId: Int64(7),
      ),
    );
    await service.delivered;
    expect(host.history.where((n) => n.kind == NoticeKind.chat), isEmpty);
    expect(model.unread(chat), 1);
  });
}
