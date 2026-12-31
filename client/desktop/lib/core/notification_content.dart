import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';
import 'chat_model.dart';

String notificationHash(String value) =>
    sha256.convert(utf8.encode(value)).toString().substring(0, 32);

// This must match the FCM tag/collapse ID emitted by syspush.
String notificationRef(ChatModel model, String key) {
  final owner = model.myId;
  final device = model.state.session.deviceId;
  final hash = notificationHash('airim:1:$owner:$device:$key');
  return 'chat-$hash';
}

String notificationLine(String value, int limit) {
  final line = value
      .replaceAll(RegExp(r'[\x00-\x1f\x7f\s\u202a-\u202e\u2066-\u2069]+'), ' ')
      .trim();
  final chars = line.characters;
  if (chars.length <= limit) return line;
  return '${chars.take(limit - 1)}…';
}

String _filename(String name) {
  if (name.contains('://') || name.endsWith('/') || name.endsWith(r'\')) {
    return '';
  }
  final base = name.split(RegExp(r'[/\\]')).last.trim();
  if (base == '.' ||
      base == '..' ||
      RegExp(r'^a_[a-f0-9]{32}$').hasMatch(base)) {
    return '';
  }
  return base;
}

String messagePreview(
  msg.Kind kind,
  msg.MessageContent content,
  AppLocalizations l,
) {
  final label = switch (kind) {
    msg.Kind.KIND_IMAGE => l.image,
    msg.Kind.KIND_AUDIO => l.voice,
    msg.Kind.KIND_VIDEO => l.video,
    msg.Kind.KIND_FILE => l.file,
    msg.Kind.KIND_CONTACT_CARD => l.notifyCard,
    msg.Kind.KIND_CALL => l.notifyCall,
    msg.Kind.KIND_LINK => l.notifyLink,
    _ => l.message,
  };
  if (kind == msg.Kind.KIND_FILE) {
    final name = _filename(content.media.filename);
    return name.isEmpty ? '[$label]' : '[$label] $name';
  }
  if (kind == msg.Kind.KIND_IMAGE ||
      kind == msg.Kind.KIND_VIDEO ||
      kind == msg.Kind.KIND_AUDIO) {
    return '[$label] ${content.media.caption}'.trim();
  }
  final text = content.hasLink()
      ? content.link.title
      : content.hasRichText()
      ? content.richText.nodes.map((n) => n.text).join()
      : content.text.text;
  return text.trim().isEmpty ? '[$label]' : text;
}

String? _preview(
  ChatModel m,
  ConversationState c,
  msg.Entry entry,
  AppLocalizations l,
) {
  if (entry.kind == msg.Kind.KIND_MULTI_BLOCK) {
    final text = c.blocks
        .where(
          (b) =>
              b.msgId == entry.msgId &&
              (b.content.hasText() || b.content.hasRichText()),
        )
        .map((b) => messagePreview(b.kind, b.content, l))
        .join();
    return text.isEmpty ? '[${l.message}]' : text;
  }
  if (entry.kind != msg.Kind.KIND_ENCRYPTED) {
    return messagePreview(entry.kind, entry.content, l);
  }
  final plain = m.privacy.cleartext[m.privacy.cacheKey(c, entry)];
  if (plain == null) return null;
  if (entry.content.encrypted.protocol != 'airim-sealed-media-v1') {
    return plain;
  }
  // Sealed attachments contain key material. Never use raw JSON as a preview.
  final data = m.privatePayload(c, entry);
  try {
    if (data?['type'] == 'link') {
      final link = msg.LinkContent.fromBuffer(
        base64Decode(data!['link'] as String),
      );
      return messagePreview(
        msg.Kind.KIND_LINK,
        msg.MessageContent(link: link),
        l,
      );
    }
    if (data?['type'] == 'media') {
      final kind = msg.Kind.valueOf(data!['kind'] as int);
      if (kind != null) {
        return messagePreview(
          kind,
          msg.MessageContent(
            media: msg.MediaContent(filename: data['name'] as String?),
          ),
          l,
        );
      }
    }
  } catch (_) {
    return null;
  }
  return null;
}

enum NoticeKind { chat, contact, test, call }

enum CallStage { incoming, outgoing, answering, connecting, ongoing, finished }

enum CallAction { open, answer, reject, cancel, hangup }

// Only the opaque per-call reference and the action leave the process.
// In particular the OS does not receive the session token or the call ID.
class CallAlert extends Notice {
  const CallAlert({
    required String ref,
    required String title,
    required String body,
    required this.stage,
    required this.actions,
    required this.video,
    required this.anonymousTitle,
    this.unlockHint,
    this.hideCaller = false,
    this.mediaReady = false,
    this.connectedAt = 0,
    this.expiresAt = 0,
    super.avatarUrl,
  }) : super(NoticeKind.call, ref, title, body);

  final CallStage stage;
  final Map<CallAction, String> actions;
  final bool video, hideCaller, mediaReady;
  final String anonymousTitle;
  final String? unlockHint;
  final int connectedAt, expiresAt;

  String target(CallAction action) => 'call/$ref/${action.name}';

  // Android foreground services require a non-zero, untagged ID.
  @override
  int get id => super.id == 0 ? 1 : super.id;
}

@immutable
class Notice {
  const Notice(
    this.kind,
    this.ref,
    this.title,
    this.body, {
    this.key,
    this.avatarUrl,
    this.avatarUserId,
  });
  final NoticeKind kind;
  final String ref;
  final String title;
  final String body;
  final String? key;
  final String? avatarUrl;
  final Int64? avatarUserId;

  int get id =>
      int.parse(notificationHash(ref).substring(0, 8), radix: 16) & 0x7fffffff;

  // Reuse the existing chat channel so upgrades retain the user's choices.
  // Kind, tag and tap destination are independent of the Android channel.
  static const androidChannel = 'airim_chat';
}

String notificationDisplayName(ChatModel model, Int64 id) {
  for (final c in model.contacts) {
    if (c.peerId == id && c.remark.trim().isNotEmpty) return c.remark;
  }
  return model.profiles['$id']?.name ?? '';
}

Notice? chatNotice(
  ChatModel m,
  ConversationState c,
  AppLocalizations l, {
  Int64? newId,
}) {
  final key = conversationKey(c.peerId, c.groupId);
  final prefs = m.preferences[key];
  if (prefs == null || prefs.muted || prefs.blocked) {
    return null;
  }
  String name;
  String? avatar;
  if (c.groupId.isNotEmpty) {
    final group = m.groups.where((g) => g.groupId == c.groupId).firstOrNull;
    if (group == null) return null;
    name = group.name;
  } else {
    name = notificationDisplayName(m, c.peerId);
    if (name.trim().isEmpty) name = m.greeting(c)?.name ?? '';
    avatar = m.profiles['${c.peerId}']?.avatarUrl;
  }
  final seen = <Int64>{};
  msg.Entry? latest;
  String? text;
  var eligible = newId == null;
  for (final e in c.messages) {
    if (!m.isUnread(c, e) || !seen.add(e.msgId)) continue;
    if (e.msgId != newId && latest != null && latest.msgId >= e.msgId) continue;
    final preview = _preview(m, c, e, l);
    if (preview == null) continue;
    if (e.msgId == newId) eligible = true;
    if (latest == null || latest.msgId < e.msgId) {
      latest = e;
      text = preview;
    }
  }
  if (!eligible || latest == null || text == null) return null;
  if (c.groupId.isNotEmpty) {
    final sender = notificationLine(
      notificationDisplayName(m, latest.senderId),
      80,
    );
    if (sender.isNotEmpty) text = l.notifySender(text, sender);
  }
  final count = m.paged ? m.unread(c) : seen.length;
  final suffixLength = count > 1
      ? l.notifyUnread(count, '').characters.length
      : 0;
  name = notificationLine(name, 80 - suffixLength);
  if (name.isEmpty) name = 'AirIM';
  final title = count > 1 ? l.notifyUnread(count, name) : name;
  return Notice(
    NoticeKind.chat,
    notificationRef(m, key),
    title,
    notificationLine(text, 180),
    key: key,
    avatarUrl: avatar,
    avatarUserId: c.groupId.isEmpty ? c.peerId : null,
  );
}

bool isCurrentApplication(ChatModel m, contact.NotificationHint hint) =>
    hint.peerId != m.myId &&
    hint.applicationVersion > Int64.ZERO &&
    hint.appliedAtMs > Int64.ZERO &&
    m.state.applications.any(
      (app) =>
          app.peerId == hint.peerId &&
          app.requestedBy == hint.peerId &&
          app.applicationVersion == hint.applicationVersion &&
          app.appliedAtMs == hint.appliedAtMs &&
          m.activeApplication(app),
    );
