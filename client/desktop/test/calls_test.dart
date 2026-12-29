import 'dart:async';
import 'dart:io';

import 'package:airim_desktop/core/call_media.dart';
import 'package:airim_desktop/core/call_health.dart';
import 'package:airim_desktop/core/call_settings.dart';
import 'package:airim_desktop/core/calls.dart';
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/desktop_proxy.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/call/api.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/infra/mqtt/api.pb.dart' as mqtt;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/call_overlay.dart';
import 'package:airim_desktop/ui/conversation_pane.dart';
import 'package:airim_desktop/ui/proxy_scope.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show StatsReport;
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

Call _call(Phase phase, {bool video = true}) => Call(
  callId: 'test',
  callerId: Int64(1),
  calleeId: Int64(2),
  video: video,
  generation: 1,
  phase: phase,
  version: Int64(phase.value),
  expiresAtMs: Int64(DateTime.now().millisecondsSinceEpoch + 20000),
);

class _EnabledProxy extends DesktopProxy {
  _EnabledProxy() : super(Directory.current);
  @override
  ProxySettings get value => ProxySettings.manual('127.0.0.1', '1080');
}

class _Core implements ClientCore {
  _Core({this.e2ee = false});

  final bool e2ee;
  final eventsIn = StreamController<RuntimeEvent>.broadcast();
  final signals = <Signal>[];
  final routes = <String>[];
  Call? state;
  List<Signal> replay = [];
  @override
  Stream<RuntimeEvent> get events => eventsIn.stream;
  @override
  Future<void> close() => eventsIn.close();
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    routes.add(route);
    if (route == 'user/GetConversationPreferences') {
      return user.PreferencesResponse(
        preferences: user.ConversationPreferences(e2ee: e2ee),
      ).writeToBuffer();
    }
    if (route == 'call/Invite') {
      state = _call(Phase.RINGING, video: (request as InviteRequest).video);
    }
    if (route == 'call/Accept') state = _call(Phase.CONNECTING);
    if (route == 'call/Signal') signals.add((request as SignalRequest).signal);
    return CallResponse(
      update: state == null
          ? null
          : Update(call: state, signals: route == 'call/Sync' ? replay : null),
    ).writeToBuffer();
  }
}

Future<ChatModel> _openChat(
  WidgetTester tester,
  _Core core, {
  bool mobile = false,
  DesktopProxy? proxy,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = mobile
      ? const Size(320, 640)
      : const Size(760, 560);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final model = ChatModel(core);
  model.state.session = user.AuthResponse(
    sessionToken: 'session',
    profile: user.Profile(id: Int64(1)),
  );
  model.calls.bind(model.myId, model.state.session.sessionToken);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    model.dispose();
    proxy?.dispose();
    await core.close();
  });
  await tester.pumpWidget(
    ProxyScope(
      notifier: proxy,
      core: core,
      child: MaterialApp(
        home: Scaffold(
          body: ConversationPane(
            model: model,
            conversation: ConversationState(peerId: Int64(2)),
            mobile: mobile,
            onInvite: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final mode = core.e2ee
      ? defaultStrings.privateChat
      : defaultStrings.directChat;
  expect(find.text(mode), findsOneWidget);
  return model;
}

class _Media extends WebRtcMedia {
  _Media(super.send, super.connection, super.refresh);
  bool opened = false, stopped = false;
  int statsReads = 0;
  @override
  Future<List<StatsReport>> getStats() async {
    if (++statsReads == 1) throw StateError('Stats temporarily unavailable');
    return [
      StatsReport('rx', 'inbound-rtp', 0, {
        'kind': 'video',
        'frameWidth': 1280,
        'frameHeight': 720,
        'decoderImplementation': 'example decoder',
      }),
    ];
  }

  final applied = <int>[];
  @override
  Future<void> open(
    bool video,
    List<IceServer> servers,
    CallSettings settings,
  ) async {
    opened = true;
  }

  @override
  Future<void> offer({bool restart = false}) async {
    send(Signal(kind: SignalKind.OFFER, sdp: 'offer'));
    send(Signal(kind: SignalKind.ICE, complete: true));
  }

  @override
  Future<void> receive(Signal s) async {
    applied.add(s.seq);
    if (s.kind == SignalKind.OFFER) {
      send(Signal(kind: SignalKind.ANSWER, sdp: 'answer'));
    }
  }

  @override
  Future<void> switchCamera() async => throw StateError('No second camera');

  @override
  Future<void> close() async {
    stopped = true;
  }
}

class _RecoveryCore extends _Core {
  bool peerStalled = false;
  bool loseAck = true;
  int requests = 0;
  final retries = <List<int>>[];
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    if (request is SyncRequest && state != null) {
      if (request.requestRecovery.isNotEmpty) {
        requests++;
        state!
          ..recoveryId = request.requestRecovery
          ..recoveryReady = true;
      }
      if (request.connected &&
          request.generation > 1 &&
          request.generation == state!.generation) {
        state!
          ..phase = Phase.CONNECTED
          ..version = Int64(12);
      }
    }
    if (request is SignalRequest &&
        request.signal.kind == SignalKind.OFFER &&
        request.signal.generation > 1) {
      final sig = request.signal;
      retries.add(sig.writeToBuffer());
      state!
        ..phase = Phase.CONNECTING
        ..generation = sig.generation
        ..version = Int64(6 + sig.generation)
        ..recoveryId = ''
        ..recoveryReady = false
        ..rebuilt = sig.rebuild;
      replay = [
        Signal(
          kind: SignalKind.ANSWER,
          generation: sig.generation,
          seq: 1,
          sdp: 'test',
        ),
      ];
      if (loseAck) {
        loseAck = false;
        throw TimeoutException('lost reply');
      }
    }
    final data = await super.invoke(route, request);
    if (request is SyncRequest && peerStalled) {
      final response = CallResponse.fromBuffer(data);
      response.update.peerTracks = TrackState(videoStalled: true);
      return response.writeToBuffer();
    }
    return data;
  }
}

class _RecoveringMedia extends _Media {
  _RecoveringMedia(super.send, super.connection, super.refresh);
  int frames = 0, packets = 0, restarts = 0, rebuilds = 0;
  bool stoppedPath = false, stoppedVideo = false, needRebuild = false;
  int videoRepairs = 0;
  @override
  Future<void> refreshVideoSender() async {
    videoRepairs++;
  }

  @override
  Future<List<StatsReport>> getStats() async {
    if (!stoppedPath) {
      packets += 20;
      if (!stoppedVideo) frames += 10;
    }
    return [
      StatsReport('in-a', 'inbound-rtp', 0, {
        'kind': 'audio',
        'packetsReceived': packets,
      }),
      StatsReport('in-v', 'inbound-rtp', 0, {
        'kind': 'video',
        'packetsReceived': frames,
        'framesDecoded': frames,
      }),
    ];
  }

  @override
  Future<void> offer({bool restart = false}) async {
    if (restart) restarts++;
    await super.offer(restart: restart);
  }

  @override
  Future<void> rebuild(List<IceServer> servers) async {
    rebuilds++;
  }

  @override
  Future<bool> isConnected() async => !stoppedPath;
  @override
  Future<void> receive(Signal s) async {
    await super.receive(s);
    if (s.generation > 1 && (!needRebuild || s.generation == 3)) {
      stoppedPath = false;
    }
  }
}

void main() {
  test(
    'voice detects confirmed lost RTP but respects silence, missing samples and stream replacement',
    () {
      final h = CallHealth();
      void sample(int tick, int packets, int ssrc) => h.sample([
        StatsReport('audio', 'inbound-rtp', tick.toDouble(), {
          'kind': 'audio',
          'ssrc': ssrc,
          'packetsReceived': packets,
        }),
      ], tick);
      final peer = TrackState(sendingAudio: true);
      bool lost() => h.lostPath(peer, video: false, changedNetwork: false);
      for (var n = 0; n <= 6; n++) {
        sample(n, 40, 1);
      }
      expect(lost(), isTrue);
      peer.muted = true;
      expect(lost(), isFalse);
      peer.muted = false;
      peer.sendingAudio = false;
      expect(lost(), isFalse);
      peer.sendingAudio = true;
      sample(7, 0, 2);
      expect(lost(), isFalse);
      h.sample([], 8);
      sample(21, 0, 2);
      expect(lost(), isFalse);
    },
  );
  test('restart requires both new ICE attributes and TURN is UDP-only', () {
    const sdp = 'a=ice-ufrag:x\r\na=ice-pwd:p\r\n';
    expect(newIceCredentials(sdp, sdp), isFalse);
    expect(newIceCredentials(sdp, sdp.replaceFirst(':x', ':y')), isFalse);
    expect(newIceCredentials(sdp, 'a=ice-ufrag:y\na=ice-pwd:q\n'), isTrue);
    final config = peerConfiguration([
      IceServer(
        urls: [
          'turn:a?transport=tcp',
          'turns:b',
          'turn:c?transport=udp',
          'stun:d',
        ],
      ),
    ]);
    expect(config['iceServers'].toString(), contains('transport=udp'));
    expect(config['iceServers'].toString(), isNot(contains('tcp')));
    expect(config['tcpCandidatePolicy'], 'disabled');
  });
  for (final rebuild in [false, true]) {
    testWidgets(
      'frozen RTP without failed recovers with lost offer ack, rebuild=$rebuild',
      (tester) async {
        final core = _RecoveryCore();
        late _RecoveringMedia media;
        final ctl = CallController(
          core,
          createMedia: (a, b, c) => media = _RecoveringMedia(a, b, c),
        );
        addTearDown(() async {
          ctl.dispose();
          await core.close();
        });
        ctl.bind(Int64.ONE, 'session');
        await tester.pump();
        await ctl.dial(Int64(2), true);
        core.state = _call(Phase.CONNECTING)..recoverySupported = true;
        ctl.event('call.accepted', Update(call: core.state).writeToBuffer());
        await tester.pump();
        core.state = _call(Phase.CONNECTED)
          ..recoverySupported = true
          ..connectedAtMs = Int64(1);
        core.replay = [
          Signal(kind: SignalKind.ANSWER, seq: 1, generation: 1, sdp: 'answer'),
        ];
        media.connection(true);
        Future<void> tick(int n) async {
          for (var i = 0; i < n; i++) {
            await tester.pump(const Duration(seconds: 1));
          }
        }

        await tick(4);
        expect(media.frames, greaterThan(0));
        core.peerStalled = true;
        ctl.sync();
        await tester.pump();
        ctl.sync();
        await tester.pump();
        expect(media.videoRepairs, 1);
        core.peerStalled = false;
        media.stoppedVideo = true;
        await tick(7);
        expect(ctl.videoStalled, isTrue);
        expect(core.requests, 0);
        media.stoppedVideo = false;
        await tick(3);
        expect(ctl.videoStalled, isFalse);
        final before = media.frames;
        media
          ..needRebuild = rebuild
          ..stoppedPath = true;
        ctl.toggleMic();
        ctl.toggleVideo();
        ctl.networkChanged();
        await tick(7);
        expect(ctl.reconnecting, isTrue);
        await tick(rebuild ? 17 : 7);
        expect(media.frames, greaterThan(before));
        expect(media.restarts, 1);
        expect(media.rebuilds, rebuild ? 1 : 0);
        expect(core.retries[0], core.retries[1]);
        expect(ctl.reconnecting, isFalse);
        expect(ctl.current?.phase, Phase.CONNECTED);
        expect(ctl.muted && ctl.cameraOff, isTrue);
        expect(core.routes.where((s) => s == 'call/Invite'), hasLength(1));
        await ctl.end();
        expect(media.stopped, isTrue);
      },
    );
  }
  testWidgets(
    'callee requests repair after disconnection and hangup cancels all work',
    (tester) async {
      final core = _RecoveryCore();
      late _RecoveringMedia media;
      final ctl = CallController(
        core,
        createMedia: (a, b, c) => media = _RecoveringMedia(a, b, c),
      );
      ctl.bind(Int64(2), 'session');
      await tester.pump();
      core.state = _call(Phase.RINGING);
      ctl.event('call.invite', Update(call: core.state).writeToBuffer());
      await tester.pump();
      await ctl.accept();
      core.state = _call(Phase.CONNECTED)
        ..recoverySupported = true
        ..connectedAtMs = Int64(1);
      core.replay = [
        Signal(kind: SignalKind.OFFER, generation: 1, seq: 1, sdp: 'test'),
      ];
      media.connection(true);
      await tester.pump();
      media.stoppedPath = true;
      media.onDisconnected!();
      await tester.pump(const Duration(seconds: 3));
      expect(core.requests, greaterThan(0));
      expect(media.restarts, 0);
      await ctl.end();
      await tester.pump(const Duration(seconds: 65));
      expect(core.routes.last, 'call/Hangup');
      expect(ctl.current, isNull);
      ctl.dispose();
      await core.close();
    },
  );
  for (final size in [
    const Size(320, 640),
    const Size(640, 280),
    const Size(760, 560),
  ]) {
    testWidgets(
      'video stats only sample while visible and keep hangup accessible $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final core = _Core(), model = ChatModel(core);
        final media = _Media((_) {}, (_) {}, () {});
        model.calls
          ..current = _call(Phase.CONNECTED)
          ..media = media
          ..mediaReady = true;
        await tester.pumpWidget(
          MaterialApp(
            builder: (_, child) => CallOverlay(model: model, child: child!),
            home: const SizedBox(),
          ),
        );
        final toggle = find.byTooltip(defaultStrings.callStats);
        expect(media.statsReads, 0);
        await tester.tap(toggle);
        await tester.pump();
        await tester.pump();
        expect(find.text(defaultStrings.callStatsUnavailable), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(media.statsReads, 2);
        expect(find.textContaining('1280×720'), findsOneWidget);
        expect(
          find.byTooltip(defaultStrings.callHangup).hitTestable(),
          findsOneWidget,
        );
        await tester.tap(toggle);
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        expect(media.statsReads, 2);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        model.dispose();
        await core.close();
      },
      variant: TargetPlatformVariant.only(
        size.width >= 760 ? TargetPlatform.windows : TargetPlatform.android,
      ),
    );
  }

  testWidgets('call control, candidate gap, duplicates and account switch', (
    tester,
  ) async {
    final core = _Core();
    late _Media media;
    final calls = CallController(
      core,
      createMedia: (a, b, c) => media = _Media(a, b, c),
    );
    calls.bind(Int64(2), 'session');
    await tester.pump();
    core.state = _call(Phase.RINGING);
    final invite = Update(call: core.state).writeToBuffer();
    calls.event('call.invite', invite);
    await tester.pump();
    expect(calls.incoming, isTrue);
    expect(calls.media, isNull);
    await calls.accept();
    expect(media.opened, isTrue);
    final ice = Signal(
      kind: SignalKind.ICE,
      seq: 2,
      generation: 1,
      complete: true,
    );
    core.replay = [
      Signal(kind: SignalKind.OFFER, seq: 1, generation: 1, sdp: 'offer'),
      ice,
    ];
    calls.event(
      'call.signal',
      Update(call: core.state, signals: [ice]).writeToBuffer(),
    );
    await tester.pump();
    calls.event(
      'call.signal',
      Update(call: core.state, signals: core.replay).writeToBuffer(),
    );
    await tester.pump();
    expect(media.applied, [1, 2]);
    expect(core.signals.single.kind, SignalKind.ANSWER);
    await calls.switchCamera();
    expect(calls.switchFailed, isTrue);
    expect(calls.mediaReady, isTrue);
    expect(media.stopped, isFalse);
    calls.toggleMic();
    calls.toggleVideo();
    expect(calls.muted && calls.cameraOff, isTrue);
    calls.bind(Int64(4), 'new-session');
    calls.event('call.invite', invite);
    await tester.pump();
    expect(media.stopped, isTrue);
    expect(calls.current, isNull);
    calls.dispose();
  });
  testWidgets('voice caller offers after acceptance and stops on hangup', (
    tester,
  ) async {
    final core = _Core();
    late _Media media;
    final calls = CallController(
      core,
      createMedia: (a, b, c) => media = _Media(a, b, c),
    );
    calls.bind(Int64(1), 'session');
    await tester.pump();
    await calls.dial(Int64(2), false);
    expect(calls.media, isNull);
    core.state = _call(Phase.CONNECTING, video: false);
    final accepted = Update(call: core.state).writeToBuffer();
    calls.event('call.accepted', accepted);
    await tester.pump();
    expect(core.signals.map((s) => s.seq), [1, 2]);
    expect(calls.current?.video, isFalse);
    await calls.end();
    calls.event('call.accepted', accepted);
    await tester.pump();
    expect(media.stopped, isTrue);
    expect(calls.current, isNull);
    expect(core.routes.last, 'call/Hangup');
    calls.dispose();
  });
  test(
    'a ringing overlay blocks read receipts and closing the app does not decline',
    () async {
      final core = _Core()..state = _call(Phase.RINGING);
      final model = ChatModel(core);
      model.calls.bind(Int64(2), 'session');
      await Future<void>.delayed(Duration.zero);
      expect(model.calls.incoming, isTrue);
      model.calls.toggleMic();
      expect(model.calls.muted, isFalse);
      await model.markRead(
        ConversationState(
          peerId: Int64(1),
          messages: [msg.Entry(msgId: Int64.ONE, kind: msg.Kind.KIND_TEXT)],
        ),
      );
      expect(core.routes, isNot(contains('message/MarkRead')));
      await model.shutdown();
      expect(core.routes, isNot(contains('call/Reject')));
      expect(core.routes, isNot(contains('call/Hangup')));
      model.dispose();
    },
  );

  testWidgets('a restored call cannot open capture without consent', (
    tester,
  ) async {
    final core = _Core()..state = _call(Phase.CONNECTED);
    final calls = CallController(core);
    calls.bind(Int64(1), 'session');
    await tester.pump();
    expect(calls.current, isNull);
    expect(calls.media, isNull);
    calls.dispose();
  });
  for (final mobile in [false, true]) {
    for (final video in [false, true]) {
      final label = video ? defaultStrings.callVideo : defaultStrings.callAudio;
      testWidgets(
        '${mobile ? 'mobile' : 'desktop'} can start a '
        '${video ? 'video' : 'voice'} call with E2EE enabled',
        (tester) async {
          final core = _Core(e2ee: true);
          final model = await _openChat(tester, core, mobile: mobile);
          if (mobile) {
            await tester.tap(find.byTooltip(defaultStrings.chatActions));
            await tester.pumpAndSettle();
            await tester.tap(find.text(label));
          } else {
            await tester.tap(find.byTooltip(label));
          }
          await tester.pumpAndSettle();
          expect(core.routes.where((r) => r == 'call/Invite'), hasLength(1));
          expect(model.calls.current?.video, video);
          await model.calls.end();
          await tester.pumpAndSettle();
          expect(
            model.preferences[conversationKey(Int64(2), '')]?.e2ee,
            isTrue,
          );
          expect(
            core.routes,
            isNot(contains('user/SetConversationPreferences')),
          );
          expect(find.text(defaultStrings.privateChat), findsOneWidget);
        },
        variant: mobile
            ? const TargetPlatformVariant({
                TargetPlatform.android,
                TargetPlatform.iOS,
              })
            : TargetPlatformVariant.desktop(),
      );
    }
  }
  for (final e2ee in [false, true]) {
    testWidgets(
      'desktop proxy users decide before an invitation is sent (E2EE $e2ee)',
      (tester) async {
        final core = _Core(e2ee: e2ee);
        final model = await _openChat(tester, core, proxy: _EnabledProxy());
        await tester.tap(find.byTooltip(defaultStrings.callAudio));
        await tester.pumpAndSettle();
        expect(find.text(defaultStrings.callProxyNotice), findsOneWidget);
        expect(core.routes, isNot(contains('call/Invite')));
        await tester.tap(find.text(defaultStrings.cancel));
        await tester.pumpAndSettle();
        expect(core.routes, isNot(contains('call/Invite')));
        await tester.tap(find.byTooltip(defaultStrings.callVideo));
        await tester.pumpAndSettle();
        await tester.tap(find.text(defaultStrings.callVideo));
        await tester.pumpAndSettle();
        expect(core.routes.where((r) => r == 'call/Invite'), hasLength(1));
        expect(model.calls.current?.video, isTrue);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );
  }
  for (final size in [const Size(320, 640), const Size(760, 560)]) {
    testWidgets(
      'incoming overlay, other-device answer and late invitation $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final core = _Core();
        final model = ChatModel(core);
        model.calls.bind(Int64(2), 'session');
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) =>
                CallOverlay(model: model, child: child!),
            home: const SizedBox(),
          ),
        );
        core.state = _call(Phase.RINGING);
        void event(String kind, Update u) => core.eventsIn.add(
          RuntimeEvent(
            kind: EventKind.NOTIFICATION,
            notification: mqtt.Notification(
              eventType: kind,
              schemaVersion: 1,
              payload: u.writeToBuffer(),
            ),
          ),
        );
        final invite = Update(call: core.state);
        event('call.invite', invite);
        await tester.pump();
        await tester.pump();
        expect(find.byTooltip(defaultStrings.callPickUp), findsOneWidget);
        expect(find.byTooltip(defaultStrings.callReject), findsOneWidget);
        await tester.longPress(find.byTooltip(defaultStrings.callPickUp));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text(defaultStrings.callPickUp), findsOneWidget);
        expect(tester.takeException(), isNull);
        event(
          'call.accepted',
          Update(call: _call(Phase.CONNECTING), answeredElsewhere: true),
        );
        event('call.invite', invite);
        await tester.pump();
        await tester.pump();
        expect(find.byTooltip(defaultStrings.callPickUp), findsNothing);
        expect(find.text(defaultStrings.callElsewhere), findsOneWidget);
        expect(core.routes, isNot(contains('runtime/Snapshot')));
        await tester.pumpWidget(const SizedBox());
        model.dispose();
        await core.close();
      },
    );
  }
  test('call summaries keep the type and elapsed time', () {
    final entry = msg.Entry(
      kind: msg.Kind.KIND_CALL,
      content: msg.MessageContent(
        call: msg.CallContent(result: 'COMPLETED', durationMs: Int64(125000)),
      ),
    );
    expect(messageText(entry, defaultStrings), '语音通话 · 02:05');
  });
}
