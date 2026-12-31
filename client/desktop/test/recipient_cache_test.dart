import 'dart:async';
import 'dart:convert';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/key/api.pb.dart' as k;
import 'package:airim_desktop/generated/message/api.pb.dart' as m;
import 'package:airim_desktop/storage/private_storage.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';

import 'private_history_test.dart' show Fixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Fixture f;
  final peer = Int64(8);
  k.Bundle device(String id, {int fp = 1, bool online = false}) => k.Bundle(
    deviceId: id,
    userId: peer,
    fingerprint: List.filled(32, fp),
    version: Int64(fp),
    online: online,
  );
  setUp(() async {
    f = Fixture();
    f.state.contacts.add(
      contact.Contact(
        peerId: peer,
        state: contact.State.STATE_ACCEPTED,
        applicationVersion: Int64.ONE,
      ),
    );
    f.devices = (_) => k.ListResponse(
      bundles: [device('mobile'), device('desktop', online: true)],
    );
    await f.privacy.initialize(f.state);
  });
  tearDown(() async => f.close());

  test(
    'acceptance and offline contact refresh prefetch before the next send',
    () async {
      final friend = f.state.contacts.removeLast();
      final model = ChatModel(f, secretStore: f.secrets);
      addTearDown(model.dispose);
      await model.refresh(directory: true);
      final called = Completer<void>();
      f.devices = (_) {
        if (!called.isCompleted) called.complete();
        return k.ListResponse(bundles: [device('mobile')]);
      };
      f.state.contacts.add(friend);
      await model.respond(friend, true);
      await called.future.timeout(const Duration(seconds: 2));
      f.routes.clear();
      await model.privacy.seal(model.state, peer, 'ready', 'hello', {});
      expect(f.routes, isNot(contains('key/List')));
      f.state.contacts.clear();
      await model.refresh(directory: true);
      friend.applicationVersion = Int64(2);
      f.state.contacts.add(friend);
      final sync = Completer<void>();
      f.devices = (_) {
        if (!sync.isCompleted) sync.complete();
        return k.ListResponse(bundles: [device('desktop')]);
      };
      await model.refresh(directory: true);
      await sync.future.timeout(const Duration(seconds: 2));
      final recipients = await model.privacy.recipientsFor(
        model.state,
        peer,
        {},
      );
      expect(recipients.single.deviceId, 'desktop');
    },
  );

  test(
    'preload collapses concurrent fetches; 10 sends need no List, Exchange or OS writes',
    () async {
      final writes = f.secrets.writes;
      f.routes.clear();
      await Future.wait(List.generate(6, (_) => f.privacy.warm(f.state, peer)));
      expect(f.routes.where((x) => x == 'key/List'), hasLength(1));
      f.routes.clear();
      for (var i = 0; i < 10; i++) {
        final sealed = await f.privacy.seal(
          f.state,
          peer,
          'send-$i',
          'message $i',
          {},
        );
        expect(sealed.content.encrypted.envelopes.map((e) => e.deviceId), [
          '',
          'mobile',
          'desktop',
        ]);
        await f.invoke('runtime/Send', sealed);
      }
      expect(f.routes.where((x) => x == 'runtime/Send'), hasLength(10));
      expect(f.routes, isNot(contains('key/List')));
      expect(f.routes, isNot(contains('local/Exchange')));
      expect(f.secrets.writes, writes);
      expect(f.secrets.values.values.single, isNot(contains('desktop')));
      f.restart();
      await f.privacy.initialize(f.state);
      f.routes.clear();
      await f.privacy.seal(f.state, peer, 'from-disk', 'new', {});
      expect(f.routes, isNot(contains('key/List')));
      f.state.contacts.single.applicationVersion = Int64(2);
      await f.privacy.seal(f.state, peer, 'new-friendship', 'new', {});
      expect(f.routes.where((x) => x == 'key/List'), hasLength(1));
    },
  );

  test(
    'offline hand selection and encrypted retry are immutable across restart and rotation',
    () async {
      final first = await f.privacy.seal(f.state, peer, 'id', 'hello', {
        'mobile',
      });
      expect(first.content.encrypted.envelopes.map((e) => e.deviceId), [
        '',
        'mobile',
      ]);
      f.restart();
      f.devices = (_) =>
          k.ListResponse(bundles: [device('mobile', fp: 2), device('new')]);
      await f.privacy.devices(f.state, peer);
      final retry = await f.privacy.seal(f.state, peer, 'id', 'hello', {
        'mobile',
      });
      expect(retry.writeToBuffer(), first.writeToBuffer());
      await expectLater(
        f.privacy.seal(f.state, peer, 'id', 'different', {'mobile'}),
        throwsA(ClientIssue.privateRetryChanged),
      );
      await expectLater(
        f.privacy.seal(f.state, peer, 'new-id', 'hello', {}),
        throwsA(ClientIssue.verifyAgain),
      );
      await expectLater(
        f.privacy.seal(f.state, peer, 'new-id', 'hello', {'desktop'}),
        throwsA(ClientIssue.chooseValidDevices),
      );
      await f.privacy.trust(device('mobile', fp: 2), true);
      await expectLater(
        f.privacy.seal(
          f.state,
          peer,
          'upload',
          'file',
          {'mobile'},
          expectedVersions: {'mobile': Int64.ONE},
        ),
        throwsA(ClientIssue.checkDevice),
      );
    },
  );

  test(
    'empty first page, failed prefetch, payload and envelope limits',
    () async {
      f.devices = (_) => throw StateError('offline');
      await f.privacy.warm(f.state, peer);
      f.devices = (q) => q.afterDeviceId.isEmpty
          ? k.ListResponse(nextDeviceId: 'inactive')
          : k.ListResponse(bundles: [device('mobile')]);
      expect(
        (await f.privacy.recipientsFor(f.state, peer, {})).single.deviceId,
        'mobile',
      );
      await expectLater(
        f.privacy.seal(f.state, peer, 'oversize', 'x' * 6144, {}),
        throwsA(ClientIssue.privateTooLarge),
      );
      f.devices = (_) =>
          k.ListResponse(bundles: List.generate(32, (i) => device('d$i')));
      await f.privacy.devices(f.state, peer);
      await expectLater(
        f.privacy.seal(f.state, peer, 'crowded', 'x', {}),
        throwsA(ClientIssue.privateTooLarge),
      );
      expect(f.routes, isNot(contains('local/SealText')));
    },
  );

  test(
    'v1 pins and unresolved seals migrate once; confirmed requests never replay',
    () async {
      final scope = privateScope(f.state);
      final old = jsonDecode(f.secrets.values[scope]!) as Map;
      final stamp = '01' * 32;
      final pending = m.SendRequest(
        peerId: peer,
        clientMsgId: 'retry',
        kind: m.Kind.KIND_ENCRYPTED,
        content: m.MessageContent(
          encrypted: m.EncryptedContent(protocol: 'test'),
        ),
      );
      final confirmed = pending.deepCopy()..clientMsgId = 'done';
      f.chat.messages.add(
        m.Entry(
          senderId: f.state.ownerId,
          msgId: Int64.ONE,
          clientMsgId: 'done',
        ),
      );
      old.remove('dataKey');
      old['seen'] = {'8/mobile': stamp};
      old['verified'] = {'8/mobile': stamp};
      old['sendInputs'] = {'retry': 'digest', 'done': 'other'};
      old['sends'] = {
        'retry': base64Encode(pending.writeToBuffer()),
        'done': base64Encode(confirmed.writeToBuffer()),
      };
      f.secrets.values[scope] = jsonEncode(old);
      f.restart();
      await f.privacy.devices(f.state, peer);
      expect(f.privacy.verified(device('mobile')), isTrue);
      expect(
        f.db.query(FindSeal(scope, 8, 'retry'))!.request,
        pending.writeToBuffer(),
      );
      expect(f.db.query(FindSeal(scope, 8, 'done')), isNull);
      expect(
        jsonDecode(f.secrets.values[scope]!).keys,
        unorderedEquals(['keys', 'bundle', 'dataKey']),
      );
      expect(f.routes, isNot(contains('runtime/Send')));
    },
  );
}
