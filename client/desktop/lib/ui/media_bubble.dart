import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/chat_model.dart';
import '../core/media_cache.dart';
import '../core/media_transfers.dart';
import '../core/social.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';
import 'chat_image_viewer.dart';
import 'chat_thumbnail.dart';
import 'contact_profile.dart';
import 'group_details.dart';
import 'progress_ring.dart';
import 'platform_media.dart';
import 'platform_playback.dart';
import '../core/native_plugins.dart';
import 'proxy_scope.dart';
import 'theme.dart';

typedef ImageActions = ({
  VoidCallback? original,
  VoidCallback? save,
  String saveLabel,
});
typedef MessageFrame = Widget Function(Widget child, {ImageActions? image});

/// The sender already has these bytes. No media/Get or server message ID is
/// needed to paint a pending image, video cover, audio or file.
class OutgoingAttachment extends StatelessWidget {
  final ChatModel model;
  final Outgoing job;
  final bool mobile;
  const OutgoingAttachment({
    super.key,
    required this.model,
    required this.job,
    required this.mobile,
  });

  @override
  Widget build(BuildContext context) {
    final file = job.file!;
    final photo = file.kind == msg.Kind.KIND_IMAGE;
    final video = file.kind == msg.Kind.KIND_VIDEO;
    final preview = photo ? file : job.cover;
    final ring = job.canCancel
        ? ValueListenableBuilder<double?>(
            valueListenable: job.progress,
            builder: (context, value, _) => UploadRing(
              value: job.stage == SendStage.uploading ? value : null,
              onImage: photo || video,
              mobile: mobile,
              cancel: () => model.outbox.cancel(job),
            ),
          )
        : null;
    if (photo || video) {
      final source = preview == null ? null : FileImage(File(preview.path));
      return ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          alignment: Alignment.center,
          children: [
            GestureDetector(
              onTap: source == null
                  ? null
                  : () async {
                      await showDialog<void>(
                        context: context,
                        builder: (ctx) => GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: InteractiveViewer(
                            child: Image(
                              image: source,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      );
                      imageCache.evict(source, includeLive: false);
                    },
              child: Container(
                constraints: const BoxConstraints(
                  minWidth: 96,
                  minHeight: 88,
                  maxWidth: 300,
                  maxHeight: 220,
                ),
                color: context.air.soft,
                child: source != null
                    ? Image(
                        image: chatPhoto(source),
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_outlined),
                      )
                    : SizedBox(
                        width: 252,
                        height: 146,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 75, 12, 0),
                            child: Text(
                              file.filename,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            if (video)
              Positioned(
                left: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          fileSize(file.size),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ?ring,
          ],
        ),
      );
    }
    return Container(
      width: 276,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.air.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            file.kind == msg.Kind.KIND_AUDIO
                ? Icons.audiotrack
                : Icons.insert_drive_file_outlined,
            size: 28,
            color: context.air.brand,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  file.filename,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  fileSize(file.size),
                  style: TextStyle(color: context.air.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          ?ring,
        ],
      ),
    );
  }
}

class RichMessage extends StatelessWidget {
  final ChatModel model;
  final ConversationState conversation;
  final msg.Entry entry;
  final bool selectable;
  // Stream blocks share their parent message's frame and context menu.
  final MessageFrame? frame;
  final ValueChanged<Int64>? openProfile;
  const RichMessage({
    super.key,
    required this.model,
    required this.conversation,
    required this.entry,
    this.selectable = true,
    this.openProfile,
    this.frame,
  });
  @override
  Widget build(BuildContext context) {
    if (entry.revokedAtMs != Int64.ZERO) {
      return Text(context.l10n.messageRecalled);
    }
    final payload = model.privatePayload(conversation, entry);
    final privateMedia = payload?['type'] == 'media';
    Widget child;
    try {
      if (entry.content.hasMedia() || privateMedia) {
        // The download API requires a real server message ID.
        if (entry.msgId != Int64.ZERO) {
          return AttachmentBubble(
            key: ValueKey((
              model,
              conversation.peerId,
              conversation.groupId,
              entry.msgId,
            )),
            model: model,
            conversation: conversation,
            entry: entry,
            privateAttachment: privateMedia
                ? Attachment.parse(
                    payload!,
                    entry.content.encrypted.resourceIds,
                  )
                : null,
            frame: frame,
          );
        }
        final filename = payload?['name'] ?? entry.content.media.caption;
        child = Text(
          '${model.displayText(conversation, entry, context.l10n)} $filename'
              .trimRight(),
        );
      } else {
        child = _content(context, payload);
      }
    } catch (_) {
      child = Text(context.l10n.badAttachment);
    }
    return frame?.call(child) ?? child;
  }

  Widget _content(BuildContext context, Map<String, dynamic>? payload) {
    if (entry.kind == msg.Kind.KIND_MULTI_BLOCK) {
      return _StreamBubble(
        key: ValueKey((conversation.peerId, conversation.groupId, entry.msgId)),
        model: model,
        chat: conversation,
        entry: entry,
        selectable: selectable,
      );
    }
    if (entry.content.hasCall() && entry.revokedAtMs == Int64.ZERO) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            entry.content.call.video
                ? Icons.videocam_outlined
                : Icons.call_outlined,
            size: 19,
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(messageText(entry, context.l10n))),
        ],
      );
    }
    if (entry.content.hasContactCard()) {
      final card = entry.content.contactCard;
      if (entry.msgId == Int64.ZERO) {
        final name = model.profiles['${card.contactId}']?.name ?? card.userName;
        return Text(context.l10n.cardPreview(name).trimRight());
      }
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: openProfile != null
              ? () => openProfile!(card.contactId)
              : () => contactProfile(context, model, card.contactId),
          child: SizedBox(
            width: 236,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Avatar(card.userName, url: card.userAvatar),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card.userName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (card.userSign.isNotEmpty)
                            Text(
                              card.userSign,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.air.muted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  children: [
                    Icon(
                      Icons.badge_outlined,
                      size: 15,
                      color: context.air.muted,
                    ),
                    SizedBox(width: 6),
                    Text(
                      context.l10n.contactCard,
                      style: TextStyle(color: context.air.muted, fontSize: 12),
                    ),
                    Spacer(),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: context.air.muted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (payload?['type'] == 'link') {
      return LinkBubble(
        link: msg.LinkContent.fromBuffer(
          base64Decode(payload!['link'] as String),
        ),
      );
    }
    if (entry.content.hasLink()) return LinkBubble(link: entry.content.link);
    if (conversation.groupId.isNotEmpty && entry.content.hasRichText()) {
      return Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 15, height: 1.56),
          children: [
            for (final n in entry.content.richText.nodes)
              if (n.mentionUserId == Int64.ZERO)
                TextSpan(text: n.text)
              else
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: InkWell(
                    onTap: () => groupDetails(
                      context,
                      model,
                      conversation,
                      member: n.mentionUserId,
                    ),
                    child: Text(
                      n.text,
                      semanticsLabel: '${n.text} ${n.mentionUserId}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
          ],
        ),
      );
    }
    final text = model.displayText(conversation, entry, context.l10n);
    const style = TextStyle(fontSize: 15, height: 1.56);
    return selectable
        ? SelectableText(text, style: style)
        : Text(text, style: style);
  }
}

class LinkBubble extends StatelessWidget {
  final msg.LinkContent link;
  const LinkBubble({super.key, required this.link});
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(link.url);
    final valid =
        uri != null &&
        {'http', 'https'}.contains(uri.scheme) &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
    return SizedBox(
      width: 300,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: !valid
              ? null
              : () async {
                  try {
                    if (await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    )) {
                      return;
                    }
                  } catch (_) {
                    // A missing handler can be reported as either false or an exception.
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l10n.browserFailed)),
                    );
                  }
                },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (link.logoPng.isNotEmpty && link.logoPng.length <= 4096)
                    Image.memory(
                      Uint8List.fromList(link.logoPng),
                      height: 32,
                      width: 32,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.language,
                        size: 28,
                        color: context.air.brand,
                      ),
                    )
                  else
                    const Icon(Icons.language, size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      link.title.isEmpty ? uri?.host ?? link.url : link.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              if (link.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    link.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                uri?.host ?? link.url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: context.air.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AttachmentBubble extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final msg.Entry entry;
  final Attachment? privateAttachment;
  final MessageFrame? frame;
  const AttachmentBubble({
    super.key,
    required this.model,
    required this.conversation,
    required this.entry,
    this.privateAttachment,
    this.frame,
  });
  @override
  State<AttachmentBubble> createState() => _AttachmentBubbleState();
}

class _AttachmentBubbleState extends State<AttachmentBubble> {
  late final storage = widget.model.media.cache;
  bool previewCleared = false;
  Attachment? attachment;
  File? file;
  Uint8List? image;
  bool loading = true, busy = false;
  double? progress;
  String? error;
  DialogRoute<void>? viewer;
  @override
  void initState() {
    super.initState();
    storage.addListener(cacheCleared);
    final sent = widget.model.outbox.takeImage(widget.entry);
    if (sent != null &&
        sent.attachment.resourceId ==
            (widget.privateAttachment?.resourceId ??
                widget.entry.content.media.resourceId)) {
      attachment = sent.attachment;
      file = sent.original;
      image = sent.bytes;
      loading = false;
    } else {
      load();
    }
  }

  void cacheCleared() {
    if (widget.privateAttachment != null) return;
    final removed = storage.cleared;
    setState(() {
      if (removed.contains(CacheKind.thumbnail)) previewCleared = true;
      if (removed.contains(CacheKind.image) &&
          widget.entry.kind == msg.Kind.KIND_IMAGE) {
        file = null;
      }
    });
  }

  Future<void> cleanPrivate(File? value) async {
    if (attachment?.key != null && value != null) {
      try {
        await value.delete();
        if (value.parent.path.contains('airim-private-media-')) {
          await value.parent.delete();
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    storage.removeListener(cacheCleared);
    // A private preview's cache key holds its decrypted buffer.
    if (image case final bytes?) {
      unawaited(chatPhoto(MemoryImage(bytes)).evict());
    }
    final route = viewer;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    unawaited(cleanPrivate(file));
    super.dispose();
  }

  Future<void> load() async {
    final imageVersion = storage.version(CacheKind.image);
    final retry = error != null;
    setState(() {
      previewCleared = false;
      loading = true;
      progress = null;
      error = null;
    });
    try {
      final value = widget.privateAttachment;
      if (value == null) {
        final result = await widget.model.media.loadChatAttachment(
          widget.conversation,
          widget.entry,
          retry: retry,
          onPreview: (a) {
            if (!mounted) throw ClientIssue.chatClosed;
            setState(() => attachment = a);
          },
          progress: reportProgress,
        );
        if (!mounted) return;
        attachment = result.attachment;
        if (imageVersion == storage.version(CacheKind.image)) {
          file = result.original;
        }
        return;
      }
      attachment = value;
      if (value.kind == msg.Kind.KIND_IMAGE &&
          value.size < MediaTransfers.autoImageLimit) {
        final downloaded = await download();
        if (!mounted) {
          await cleanPrivate(downloaded);
          return;
        }
        try {
          image = await downloaded.readAsBytes();
        } finally {
          await cleanPrivate(downloaded);
          file = null;
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = context.l10n.errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void reportProgress(double value) {
    if (mounted) setState(() => progress = value);
  }

  Future<File> download({ValueChanged<double>? onProgress}) async {
    if (!mounted) throw ClientIssue.chatClosed;
    final route = viewer;
    if (widget.privateAttachment != null &&
        file != null &&
        await file!.exists()) {
      return file!;
    }
    final value = await widget.model.media.download(
      widget.conversation,
      widget.entry,
      attachment!,
      progress: onProgress ?? reportProgress,
    );
    if (mounted && attachment?.key == null) setState(() => file = value);
    if (!mounted || (route != null && !route.isActive)) {
      await cleanPrivate(value);
      throw ClientIssue.chatClosed;
    }
    if (attachment?.key != null) file = value;
    return value;
  }

  Future<void> open({
    bool save = false,
    bool original = false,
    BuildContext? shareAnchor,
  }) async {
    final a = attachment;
    if (!mounted || busy || loading || a == null) return;
    setState(() {
      busy = true;
      error = null;
      progress = null;
    });
    try {
      if (save) {
        final saved = await exportAttachment(
          shareAnchor ?? context,
          a,
          download,
        );
        if (mounted && saved) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.fileSaved)));
        }
      } else if (a.kind == msg.Kind.KIND_IMAGE) {
        final local = originalProvider(a);
        final preview = local == null ? thumbnail(a) : null;
        final route = DialogRoute<void>(
          context: context,
          builder: (_) => ChatImageViewer(
            attachment: a,
            preview: preview,
            original: local,
            showOriginal: original || a.thumbnailUrl.isEmpty,
            download: (progress) => download(onProgress: progress),
          ),
        );
        viewer = route;
        await Navigator.of(context).push(route);
        viewer = null;
      } else {
        final source = await download();
        if (!mounted) return;
        final route = DialogRoute<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => usesMobilePlayback
              ? MobilePlaybackDialog(
                  file: source,
                  filename: a.filename,
                  isVideo: a.kind == msg.Kind.KIND_VIDEO,
                )
              : PlaybackDialog(file: source, attachment: a),
        );
        viewer = route;
        await Navigator.of(context).push(route);
        viewer = null;
      }
    } catch (e) {
      if (mounted) setState(() => error = context.l10n.errorText(e));
    } finally {
      if (attachment?.key != null) {
        await cleanPrivate(file);
        file = null;
      }
      if (mounted) setState(() => busy = false);
    }
  }

  ImageProvider? originalProvider(Attachment a) {
    if (image != null) return MemoryImage(image!);
    if (file != null && a.key == null) return FileImage(file!);
    return null;
  }

  ImageProvider? thumbnail(Attachment a) {
    if (previewCleared || a.key != null || a.thumbnailUrl.isEmpty) return null;
    final uri = Uri.tryParse(a.thumbnailUrl);
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    final source = ProxyScope.publicImage(context, a.thumbnailUrl, uri);
    return source == null
        ? null
        : ChatThumbnail(storage, source, uri, attachment: a);
  }

  Widget videoThumbnail(Attachment a) {
    final provider = thumbnail(a);
    const fallback = Icon(Icons.broken_image_outlined);
    if (provider == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: busy ? null : () => open(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image(
                image: provider,
                width: 280,
                height: 168,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => fallback,
              ),
              const CircleAvatar(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
                child: Icon(Icons.play_arrow),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget photo(Attachment? a) {
    final screen = MediaQuery.sizeOf(context);
    final width = screen.width < 650
        ? (screen.width * .76).clamp(210.0, 320.0)
        : screen.height <= 750
        ? 255.0
        : (screen.height * .55 - 145).clamp(270.0, 400.0);
    final local = a == null ? null : originalProvider(a);
    final provider = local != null
        ? chatPhoto(local)
        : a == null
        ? null
        : thumbnail(a);
    final transferring = loading || (busy && viewer == null);
    final enabled = !loading && !busy && a != null;
    final pending = SizedBox(
      width: 96,
      height: 88,
      child: Center(
        child: ProgressRing(
          label: loading && progress != null
              ? context.l10n.downloadProgress
              : context.l10n.loadingAttachment,
          value: loading ? progress : null,
        ),
      ),
    );
    final fallback = SizedBox(
      width: 96,
      height: 88,
      child: Icon(Icons.broken_image_outlined, color: context.air.muted),
    );
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading && provider == null)
          pending
        else if (a != null)
          Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(9),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? () => open() : null,
              child: Semantics(
                label: context.l10n.previewImage,
                button: true,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (provider == null)
                      SizedBox(
                        width: 96,
                        height: 88,
                        child: Icon(
                          previewCleared || a.thumbnailUrl.isEmpty
                              ? Icons.image_outlined
                              : Icons.broken_image_outlined,
                          color: context.air.muted,
                          size: 32,
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: width,
                          maxHeight: screen.height > 860 ? 260 : 220,
                        ),
                        child: Image(
                          image: provider,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                          gaplessPlayback: false,
                          frameBuilder: (_, child, frame, _) {
                            if (frame != null || local != null) return child;
                            return transferring
                                ? const SizedBox(width: 96, height: 88)
                                : pending;
                          },
                          errorBuilder: (_, _, _) {
                            final backup = local != null ? thumbnail(a) : null;
                            if (backup == null) return fallback;
                            return Image(
                              image: backup,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => fallback,
                            );
                          },
                        ),
                      ),
                    if (transferring)
                      Positioned.fill(
                        child: ProgressRing(
                          label: context.l10n.downloadProgress,
                          value: progress,
                          onImage: true,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (error != null) ...[
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          TextButton(
            onPressed: busy ? null : load,
            child: Text(context.l10n.retry),
          ),
        ],
      ],
    );
    return widget.frame?.call(
          child,
          image: (
            original: enabled ? () => open(original: true) : null,
            save: enabled ? () => open(save: true) : null,
            saveLabel: saveLabel(context),
          ),
        ) ??
        child;
  }

  Widget fileCard(Attachment file) {
    final details = [
      fileSize(file.size),
      if (file.key != null) context.l10n.encrypted,
    ].join(' · ');
    return Row(
      children: [
        _FileGlyph(file.filename),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: file.filename,
                child: Text(
                  file.filename,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.42),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                details,
                style: TextStyle(color: context.air.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        if (busy)
          SizedBox.square(
            dimension: 44,
            child: Center(
              child: ProgressRing(
                value: progress,
                label: context.l10n.downloadProgress,
              ),
            ),
          )
        else
          Builder(
            builder: (anchor) => IconButton(
              tooltip: saveLabel(context),
              style: IconButton.styleFrom(
                backgroundColor: context.air.soft,
                minimumSize: const Size.square(44),
                visualDensity: VisualDensity.standard,
                iconSize: 18,
              ),
              onPressed: loading
                  ? null
                  : () => open(save: true, shareAnchor: anchor),
              icon: Icon(
                usesMobileMediaPicker
                    ? LucideIcons.share
                    : LucideIcons.download,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = attachment;
    if ((widget.privateAttachment?.kind ?? widget.entry.kind) ==
        msg.Kind.KIND_IMAGE) {
      return photo(a);
    }
    final child = SizedBox(
      width: a?.kind == msg.Kind.KIND_FILE ? 258 : 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: ProgressRing(label: context.l10n.loadingAttachment),
            ),
          if (a != null && a.kind == msg.Kind.KIND_FILE)
            fileCard(a)
          else if (a != null) ...[
            if (a.thumbnailUrl.isNotEmpty &&
                a.key == null &&
                a.kind == msg.Kind.KIND_VIDEO)
              videoThumbnail(a)
            else
              Row(
                children: [
                  Icon(
                    a.kind == msg.Kind.KIND_AUDIO
                        ? Icons.audiotrack
                        : a.kind == msg.Kind.KIND_VIDEO
                        ? Icons.movie_outlined
                        : Icons.insert_drive_file_outlined,
                    size: 27,
                    color: context.air.brand,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      a.filename,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      fileSize(a.size),
                      if (a.durationMs > 0)
                        '${a.durationMs ~/ 60000}:${((a.durationMs ~/ 1000) % 60).toString().padLeft(2, '0')}',
                      if (a.key != null) context.l10n.encrypted,
                    ].join(' · '),
                    style: TextStyle(fontSize: 12, color: context.air.muted),
                  ),
                ),
                if (busy)
                  ProgressRing(
                    value: progress,
                    label: context.l10n.downloadProgress,
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: busy || loading ? null : () => open(),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(context.l10n.play),
                ),
                Builder(
                  builder: (anchor) => TextButton.icon(
                    onPressed: busy || loading
                        ? null
                        : () => open(save: true, shareAnchor: anchor),
                    icon: Icon(
                      usesMobileMediaPicker
                          ? Icons.ios_share
                          : Icons.download_outlined,
                    ),
                    label: Text(saveLabel(context)),
                  ),
                ),
              ],
            ),
          ],
          if (error != null) ...[
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            TextButton(
              onPressed: busy ? null : load,
              child: Text(context.l10n.retry),
            ),
          ],
        ],
      ),
    );
    return widget.frame?.call(child) ?? child;
  }
}

class _FileGlyph extends StatelessWidget {
  const _FileGlyph(this.name);
  final String name;

  @override
  Widget build(BuildContext context) {
    final suffix = name.contains('.') ? name.split('.').last.toUpperCase() : '';
    final color = switch (suffix) {
      'PDF' || 'PPT' || 'PPTX' => const Color(0xfffa625d),
      'DOC' || 'DOCX' || 'TXT' => const Color(0xff538ceb),
      'ZIP' || 'RAR' || '7Z' => const Color(0xffcb8833),
      _ => const Color(0xff1ba57d),
    };
    return Container(
      width: 35,
      height: 41,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: RegExp(r'^[A-Z0-9]{1,4}$').hasMatch(suffix)
          ? Padding(
              padding: const EdgeInsets.all(3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  suffix,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          : const Icon(LucideIcons.fileText, size: 21, color: Colors.white),
    );
  }
}

class PlaybackDialog extends StatefulWidget {
  final File file;
  final Attachment attachment;
  const PlaybackDialog({
    super.key,
    required this.file,
    required this.attachment,
  });
  @override
  State<PlaybackDialog> createState() => _PlaybackDialogState();
}

class _PlaybackDialogState extends State<PlaybackDialog> {
  late final Player player;
  bool playerReady = false;
  VideoController? video;
  StreamSubscription<String>? errors;
  bool playbackFailed = false;
  Future<void>? disposal;
  bool closing = false;
  Future<void> release() =>
      disposal ??= playerReady ? player.dispose() : Future<void>.value();
  Future<void> close() async {
    if (closing) return;
    setState(() => closing = true);
    await errors?.cancel();
    await release();
    if (mounted) Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    unawaited(initializePlayback());
  }

  Future<void> initializePlayback() async {
    try {
      await ensureDesktopPlayback();
      if (!mounted || closing) return;
      player = Player();
      setState(() => playerReady = true);
      errors = player.stream.error.listen((_) {
        if (mounted) setState(() => playbackFailed = true);
      });
      if (widget.attachment.kind == msg.Kind.KIND_VIDEO) {
        setState(() => video = VideoController(player));
      }
      if (!mounted || closing) return;
      await player.open(Media(widget.file.uri.toString()));
    } catch (_) {
      if (mounted && !closing) {
        setState(() => playbackFailed = true);
      }
    }
  }

  @override
  void dispose() {
    unawaited(errors?.cancel());
    unawaited(release());
    super.dispose();
  }

  String time(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) unawaited(close());
    },
    child: AlertDialog(
      title: Text(
        widget.attachment.filename,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SizedBox(
        width: 720,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.attachment.kind == msg.Kind.KIND_VIDEO)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .48,
                  ),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: video == null
                        ? const Center(child: CircularProgressIndicator())
                        : Video(controller: video!),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Icon(Icons.music_note, size: 60),
                ),
              if (playbackFailed)
                Text(
                  context.l10n.playbackFailed,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (playerReady)
                StreamBuilder<Duration>(
                  stream: player.stream.duration,
                  initialData: Duration.zero,
                  builder: (_, duration) => StreamBuilder<Duration>(
                    stream: player.stream.position,
                    initialData: Duration.zero,
                    builder: (_, position) {
                      final total = duration.data!.inMilliseconds;
                      return Column(
                        children: [
                          Slider(
                            value: position.data!.inMilliseconds
                                .clamp(0, total)
                                .toDouble(),
                            max: total > 0 ? total.toDouble() : 1,
                            onChanged: total > 0
                                ? (v) => player.seek(
                                    Duration(milliseconds: v.round()),
                                  )
                                : null,
                          ),
                          Text(
                            '${time(position.data!)} / ${time(duration.data!)}',
                          ),
                        ],
                      );
                    },
                  ),
                ),
              if (playerReady)
                StreamBuilder<bool>(
                  stream: player.stream.playing,
                  initialData: false,
                  builder: (_, state) => IconButton(
                    onPressed: () => player.playOrPause(),
                    tooltip: state.data!
                        ? context.l10n.pause
                        : context.l10n.play,
                    icon: Icon(state.data! ? Icons.pause : Icons.play_arrow),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: closing ? null : close,
          child: Text(closing ? context.l10n.closing : context.l10n.close),
        ),
      ],
    ),
  );
}

/// Each bubble holds at most one extra page while browsing a long reply.
class _StreamBubble extends StatefulWidget {
  final ChatModel model;
  final ConversationState chat;
  final msg.Entry entry;
  final bool selectable;
  const _StreamBubble({
    super.key,
    required this.model,
    required this.chat,
    required this.entry,
    required this.selectable,
  });
  @override
  State<_StreamBubble> createState() => _StreamBubbleState();
}

class _StreamBubbleState extends State<_StreamBubble> {
  late final api = SocialSession(widget.model);
  List<msg.Block> loaded = [];
  Int64 firstBlock = Int64.ZERO;
  bool earlier = false, later = false;
  int request = 0;
  bool loading = false, stopping = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (widget.model.paged) {
      unawaited(page(Int64.ZERO));
    } else if (!widget.chat.blocks.any((b) => b.msgId == widget.entry.msgId)) {
      read();
    }
  }

  @override
  void didUpdateWidget(_StreamBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.model.paged && !identical(oldWidget.chat, widget.chat)) {
      unawaited(page(firstBlock));
    }
  }

  Future<void> page(Int64 from, {bool fetch = true}) async {
    final ticket = ++request;
    try {
      final data = await widget.model.streamPage(
        widget.chat,
        widget.entry.msgId,
        from,
      );
      if (!mounted || ticket != request || data == null) return;
      if (data.blocks.isEmpty && fetch && from == Int64.ZERO) {
        await read();
        return;
      }
      setState(() {
        loaded = data.blocks;
        firstBlock = from;
        earlier = from > Int64.ZERO;
        later = loaded.isNotEmpty && loaded.last.blockId < data.lastBlockId;
        error = null;
      });
    } catch (e) {
      if (mounted && ticket == request) {
        setState(() => error = context.l10n.errorText(e));
      }
    }
  }

  Future<void> read({bool cancel = false}) async {
    if (loading || stopping) return;
    final id = widget.entry.msgId;
    setState(() {
      error = null;
      loading = !cancel;
      stopping = cancel;
    });
    try {
      if (cancel) await api.cancel(widget.chat, id);
      if (!mounted) return;
      final data = await api.blocks(widget.chat, id);
      if (!mounted) return;
      if (widget.model.paged) {
        await page(firstBlock, fetch: false);
      } else {
        loaded = data;
      }
      if (mounted) await widget.model.refresh();
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          stopping = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final current = widget.chat.blocks
        .where((b) => b.msgId == e.msgId)
        .toList();
    final blocks =
        (widget.model.paged && loaded.isNotEmpty) ||
            current.length < loaded.length
        ? loaded
        : current;
    final children = <Widget>[];
    final text = StringBuffer();
    void flush() {
      if (text.isEmpty) return;
      const style = TextStyle(fontSize: 15, height: 1.56);
      children.add(
        widget.selectable
            ? SelectableText(text.toString(), style: style)
            : Text(text.toString(), style: style),
      );
      text.clear();
    }

    bool finished = false;
    for (final b in blocks) {
      if (b.type == 'end') {
        finished = true;
        break;
      }
      if (b.content.hasText()) {
        text.write(b.content.text.text);
        continue;
      }
      if (b.content.hasRichText()) {
        text.write(b.content.richText.nodes.map((n) => n.text).join());
        continue;
      }
      flush();
      if (b.kind == msg.Kind.KIND_MULTI_BLOCK) continue;
      children.add(
        RichMessage(
          key: ValueKey(b.blockId),
          model: widget.model,
          conversation: widget.chat,
          selectable: widget.selectable,
          entry: msg.Entry(
            msgId: e.msgId,
            senderId: e.senderId,
            sentAtMs: e.sentAtMs,
            kind: b.kind,
            content: b.content,
          ),
        ),
      );
    }
    flush();
    if (earlier || later) {
      final labels = MaterialLocalizations.of(context);
      children.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: labels.previousPageTooltip,
              onPressed: earlier ? () => page(firstBlock - Int64(50)) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${firstBlock.toInt() ~/ 50 + 1}'),
            IconButton(
              tooltip: labels.nextPageTooltip,
              onPressed: later
                  ? () => page(blocks.last.blockId + Int64.ONE)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      );
    }
    if (!finished && !later) {
      children.add(
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              stopping
                  ? context.l10n.stopping
                  : loading
                  ? context.l10n.loadingHistory
                  : context.l10n.generating,
              style: TextStyle(fontSize: 12, color: context.air.muted),
            ),
            if (blocks.isNotEmpty)
              TextButton(
                onPressed: loading || stopping
                    ? null
                    : () => read(cancel: true),
                child: Text(context.l10n.stopGenerating),
              ),
            if (error != null)
              TextButton(onPressed: read, child: Text(context.l10n.reload)),
          ],
        ),
      );
      if (error != null) {
        children.add(
          Text(
            error!,
            style: TextStyle(fontSize: 12, color: context.air.muted),
          ),
        );
      }
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
