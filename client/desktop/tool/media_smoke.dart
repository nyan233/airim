// Opt-in real-service test. Creates isolated accounts and retains test artifacts.
import 'dart:convert';
import 'dart:async';
import 'package:protobuf/protobuf.dart';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/storage/private_storage.dart';
import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/core/privacy.dart';
import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';
import 'native_smoke.dart' show MemorySecrets, call, check, testInvitationCodes;

Future<void> main(List<String> args) => runMediaSmoke(args);

Future<void> runMediaSmoke(
  List<String> args, {
  int invitationOffset = 0,
}) async {
  if (args.length < 2) {
    throw ArgumentError('library path, fixture directory, optional gateway');
  }
  final codes = testInvitationCodes(2, offset: invitationOffset);
  final dir = await Directory.systemTemp.createTemp('airim-media-smoke-');
  final url = args.length > 2 ? args[2] : 'http://localhost:8080';
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final a = TimedCore(await NativeCore.open(args[0], url, '${dir.path}/a.pb'));
  final b = TimedCore(await NativeCore.open(args[0], url, '${dir.path}/b.pb'));
  try {
    for (final (core, suffix, code) in [
      (a, 'a', codes[0]),
      (b, 'b', codes[1]),
    ]) {
      await core.invoke(
        'runtime/Register',
        RuntimeCredentials(
          account: 'media_${suffix}_$stamp',
          password: 'Media-test-$stamp',
          name: '媒体集成测试 $suffix',
          invitationCode: code,
        ),
      );
    }
    final sa = await call(
      a,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    var sb = await call(
      b,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    final aid = sa.session.profile.id, bid = sb.session.profile.id;
    await a.invoke(
      'contact/Apply',
      contact.ApplyRequest(contactId: bid, requestId: 'media-$stamp'),
    );
    final pending = await call(
      b,
      'contact/List',
      contact.ListRequest(state: contact.State.STATE_PENDING),
      contact.ListResponse.fromBuffer,
    );
    await b.invoke(
      'contact/Respond',
      contact.RespondRequest(
        peerId: aid,
        applicationVersion: pending.contacts.single.applicationVersion,
        accept: true,
      ),
    );
    final pa = PrivacyController(a, MemorySecrets()),
        pb = PrivacyController(b, MemorySecrets());
    await pa.initialize(sa);
    await pb.initialize(sb);
    final device = (await pa.devices(
      sa,
      bid,
    )).singleWhere((d) => d.deviceId == sb.session.deviceId);
    final ma = MediaTransfers(a, () => sa, () async => dir);
    final mb = MediaTransfers(b, () => sb, () async => dir);
    final fixtures = Directory(args[1]).listSync().whereType<File>().toList();
    check(fixtures.isNotEmpty, 'fixtures required');
    for (final encrypted in [false, true]) {
      for (final fixture in fixtures) {
        stdout.writeln(
          'Checking ${encrypted ? "E2EE" : "normal"} ${fixture.path}',
        );
        final task = await ma.prepare(fixture.path, encrypted: encrypted);
        Attachment? cover;
        if (!encrypted &&
            task.mime == 'video/mp4' &&
            await File('${args[1]}/sample.png').exists()) {
          final picture = await ma.prepare(
            '${args[1]}/sample.png',
            encrypted: false,
            cover: true,
          );
          cover = await ma.upload(picture, (_) {});
        }
        final coverId = cover?.resourceId ?? '';
        final multipart = task.hashes.length > 32;
        if (multipart) {
          try {
            await ma.upload(task, (v) {
              if (v < 1 && (v * task.hashes.length).round() >= 32) {
                task.cancelled = true;
              }
            }, coverId: coverId);
            throw StateError('expected a cancelled transfer');
          } on ClientIssue catch (e) {
            if (e != ClientIssue.uploadCancelled) rethrow;
          }
        }
        final points = <double>[];
        final attachment = await ma.upload(task, points.add, coverId: coverId);
        if (multipart) {
          check(
            points.first > 0 && points.last == 1,
            'resume from storage receipt',
          );
        }
        check(
          (await ma.upload(task, (_) {}, coverId: coverId)).resourceId ==
              attachment.resourceId,
          'upload retry same resource',
        );
        final request = encrypted
            ? await pa.seal(
                sa,
                bid,
                task.id,
                jsonEncode(attachment.toJson()),
                {device.deviceId},
                resourceIds: [attachment.resourceId],
                mediaPayload: true,
              )
            : msg.SendRequest(
                peerId: bid,
                clientMsgId: task.id,
                kind: attachment.kind,
                content: msg.MessageContent(
                  media: msg.MediaContent(resourceId: attachment.resourceId),
                ),
              );
        final sent = await call(
          a,
          'runtime/Send',
          request,
          msg.MessageResponse.fromBuffer,
        );
        final retry = await call(
          a,
          'runtime/Send',
          request,
          msg.MessageResponse.fromBuffer,
        );
        check(
          sent.message.msgId == retry.message.msgId,
          'send retry same message',
        );
        await b.invoke('runtime/Sync', Empty());
        sb = await call(
          b,
          'runtime/Snapshot',
          Empty(),
          RuntimeState.fromBuffer,
        );
        final conversation = sb.conversations.singleWhere(
          (c) => c.peerId == aid,
        );
        final entry = conversation.messages.singleWhere(
          (e) => e.msgId == sent.message.msgId,
        );
        Attachment received;
        if (encrypted) {
          check(
            entry.kind == msg.Kind.KIND_ENCRYPTED && !entry.content.hasMedia(),
            'no plaintext media descriptor',
          );
          await pb.decrypt(sb, conversation, [entry]);
          final payload =
              jsonDecode(pb.cleartext[pb.cacheKey(conversation, entry)]!)
                  as Map<String, dynamic>;
          received = Attachment.parse(
            payload,
            entry.content.encrypted.resourceIds,
          );
          final asset = await call(
            b,
            'media/Get',
            mb.request(conversation, entry, received.resourceId),
            media.AssetResponse.fromBuffer,
          );
          check(
            asset.asset.filename.isEmpty &&
                asset.asset.mediaType == 'application/octet-stream' &&
                asset.asset.mode == media.Mode.MODE_CLIENT_ENCRYPTED,
            'opaque server metadata',
          );
          final broken = received.key!.deepCopy();
          broken.key = [...broken.key]..[0] ^= 1;
          try {
            await mb.download(
              conversation,
              entry,
              Attachment(
                resourceId: received.resourceId,
                filename: received.filename,
                mime: received.mime,
                size: received.size,
                kind: received.kind,
                key: broken,
              ),
            );
            throw StateError('wrong key accepted');
          } on CoreException {
            /* Authentication must fail in Go. */
          }
        } else {
          received = await mb.describe(conversation, entry);
          if (cover != null) {
            check(
              received.thumbnailUrl.isNotEmpty &&
                  received.thumbnailUrl == cover.thumbnailUrl,
              'video thumbnail',
            );
            final ref = mb.request(conversation, entry, cover.resourceId)
              ..parentFileId = received.resourceId;
            final original = await call(
              b,
              'media/Get',
              ref,
              media.AssetResponse.fromBuffer,
            );
            check(
              original.asset.purpose == 'cover' &&
                  original.asset.fileId == cover.resourceId &&
                  original.asset.ready,
              'authorized video cover',
            );
          }
        }
        final downloaded = await mb.download(conversation, entry, received);
        check(
          sha256.convert(await downloaded.readAsBytes()).toString() ==
              sha256.convert(await fixture.readAsBytes()).toString(),
          'download plaintext matches original',
        );
        stdout.writeln(
          'PASS ${encrypted ? "E2EE" : "normal"} ${fixture.uri.pathSegments.last}',
        );
      }
    }
    if (args.contains('--files-only')) {
      stdout.writeln('PASS native media transfers');
      return;
    }
    final preview = LinkPreviewResponse.fromBuffer(
      await a.invoke(
        'local/PreviewLink',
        LinkPreviewRequest(url: 'https://example.com'),
      ),
    );
    check(preview.title.isNotEmpty, 'public webpage preview');
    final logo = await File('${args[1]}/sample.png').readAsBytes();
    final link = msg.LinkContent(
      url: preview.url,
      title: preview.title,
      description: preview.description,
      logoPng: logo,
    );
    for (final encrypted in [false, true]) {
      final id = newMessageId();
      final request = encrypted
          ? await pa.seal(
              sa,
              bid,
              id,
              jsonEncode({
                'type': 'link',
                'version': 1,
                'link': base64Encode(link.writeToBuffer()),
              }),
              {device.deviceId},
              mediaPayload: true,
            )
          : msg.SendRequest(
              peerId: bid,
              clientMsgId: id,
              kind: msg.Kind.KIND_LINK,
              content: msg.MessageContent(link: link),
            );
      final sent = await call(
        a,
        'runtime/Send',
        request,
        msg.MessageResponse.fromBuffer,
      );
      await b.invoke('runtime/Sync', Empty());
      sb = await call(b, 'runtime/Snapshot', Empty(), RuntimeState.fromBuffer);
      final conversation = sb.conversations.singleWhere((c) => c.peerId == aid);
      final entry = conversation.messages.singleWhere(
        (e) => e.msgId == sent.message.msgId,
      );
      var result = entry.content.link;
      if (encrypted) {
        await pb.decrypt(sb, conversation, [entry]);
        final payload =
            jsonDecode(pb.cleartext[pb.cacheKey(conversation, entry)]!)
                as Map<String, dynamic>;
        result = msg.LinkContent.fromBuffer(
          base64Decode(payload['link'] as String),
        );
      }
      check(
        result.title == link.title &&
            base64Encode(result.logoPng) == base64Encode(logo),
        'link metadata retained',
      );
      stdout.writeln(
        'PASS ${encrypted ? "E2EE" : "normal"} link title/description/logo',
      );
    }
    stdout.writeln(
      'PASS all media checks; isolated test data retained at ${dir.path}',
    );
  } catch (e, stack) {
    stderr.writeln('$e\n$stack');
    rethrow;
  } finally {
    await b.close();
    await a.close();
  }
}

class TimedCore implements ClientCore, PrivateStorage {
  final NativeCore core;
  TimedCore(this.core);
  @override
  Future<T> privateQuery<T>(PrivateQuery<T> query) => core.privateQuery(query);
  @override
  Stream<RuntimeEvent> get events => core.events;
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) async {
    final result = await core
        .invoke(route, request)
        .timeout(const Duration(seconds: 30));
    return result;
  }

  @override
  Future<void> close() => core.close().timeout(const Duration(seconds: 5));
}
