import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart';
import '../core/social.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';
import 'contact_profile.dart';
import 'platform_media.dart';
import 'platform_playback.dart';
import 'proxy_scope.dart';
import 'theme.dart';

class RichMessage extends StatelessWidget {
  final ChatModel model;
  final ConversationState conversation;
  final msg.Entry entry;
  final bool selectable;
  const RichMessage({
    super.key,
    required this.model,
    required this.conversation,
    required this.entry,
    this.selectable = true,
  });
  @override
  Widget build(BuildContext context) {
    try {
      if (entry.kind == msg.Kind.KIND_MULTI_BLOCK) {
        return _StreamBubble(
          key: ValueKey((
            conversation.peerId,
            conversation.groupId,
            entry.msgId,
          )),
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
          final name =
              model.profiles['${card.contactId}']?.name ?? card.userName;
          return Text(context.l10n.cardPreview(name).trimRight());
        }
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => contactProfile(context, model, card.contactId),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (card.userSign.isNotEmpty)
                              Text(
                                card.userSign,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: muted,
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
                      Icon(Icons.badge_outlined, size: 15, color: muted),
                      SizedBox(width: 6),
                      Text(
                        context.l10n.contactCard,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      Spacer(),
                      Icon(Icons.chevron_right, size: 16, color: muted),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }
      final payload = model.privatePayload(conversation, entry);
      // The download API requires a real server message ID.
      if (entry.msgId == Int64.ZERO &&
          (entry.content.hasMedia() || payload?['type'] == 'media')) {
        final filename = payload?['name'] ?? entry.content.media.caption;
        return Text(
          '${model.displayText(conversation, entry, context.l10n)} $filename'
              .trimRight(),
        );
      }
      if (payload?['type'] == 'media') {
        return AttachmentBubble(
          model: model,
          conversation: conversation,
          entry: entry,
          privateAttachment: Attachment.parse(
            payload!,
            entry.content.encrypted.resourceIds,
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
      if (entry.content.hasMedia()) {
        return AttachmentBubble(
          model: model,
          conversation: conversation,
          entry: entry,
        );
      }
      if (entry.content.hasLink()) return LinkBubble(link: entry.content.link);
    } catch (_) {
      return Text(context.l10n.badAttachment);
    }
    final text = model.displayText(conversation, entry, context.l10n);
    const style = TextStyle(fontSize: 15, height: 1.5);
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
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.language, size: 28, color: green),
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
                style: const TextStyle(fontSize: 12, color: muted),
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
  const AttachmentBubble({
    super.key,
    required this.model,
    required this.conversation,
    required this.entry,
    this.privateAttachment,
  });
  @override
  State<AttachmentBubble> createState() => _AttachmentBubbleState();
}

class _AttachmentBubbleState extends State<AttachmentBubble> {
  Attachment? attachment;
  File? file;
  Uint8List? image;
  bool loading = true, busy = false;
  double progress = 0;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> cleanPrivate(File? value) async {
    if (widget.privateAttachment != null && value != null) {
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
    unawaited(cleanPrivate(file));
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value =
          widget.privateAttachment ??
          await widget.model.media.describe(widget.conversation, widget.entry);
      if (!mounted) return;
      setState(() => attachment = value);
      // New public previews never require the original's download header.
      if (value.thumbnailUrl.isEmpty &&
          value.kind == msg.Kind.KIND_IMAGE &&
          value.size <= 20 * 1048576) {
        final downloaded = await download();
        if (!mounted) {
          await cleanPrivate(downloaded);
          return;
        }
        if (value.key != null) {
          image = await downloaded.readAsBytes();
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

  Future<File> download() async {
    if (widget.privateAttachment != null &&
        file != null &&
        await file!.exists()) {
      return file!;
    }
    final value = await widget.model.media.download(
      widget.conversation,
      widget.entry,
      attachment!,
      progress: (v) {
        if (mounted) setState(() => progress = v);
      },
    );
    if (!mounted) {
      await cleanPrivate(value);
      throw ClientIssue.chatClosed;
    }
    file = value;
    return value;
  }

  Future<void> open({bool save = false, BuildContext? shareAnchor}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      progress = 0;
    });
    try {
      if (save && usesMobileMediaPicker) {
        final source = await download();
        if (!mounted) return;
        final origin = shareAnchor != null && shareAnchor.mounted
            ? shareOrigin(shareAnchor)
            : shareOrigin(context);
        await shareAttachmentFile(
          source,
          filename: attachment!.filename,
          mime: attachment!.mime,
          origin: origin,
        );
      } else if (save) {
        final location = await getSaveLocation(
          suggestedName: attachment!.filename,
        );
        if (location == null) return;
        final source = await download();
        await XFile(source.path).saveTo(location.path);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.fileSaved)));
        }
      } else {
        final source = await download();
        if (!mounted) return;
        if (attachment!.kind == msg.Kind.KIND_IMAGE) {
          await showDialog<void>(
            context: context,
            builder: (ctx) => Dialog(
              child: Stack(
                children: [
                  InteractiveViewer(
                    child: Image.file(
                      source,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(context.l10n.imageDecodeFailed),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            ),
          );
        } else {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => usesMobilePlayback
                ? MobilePlaybackDialog(
                    file: source,
                    filename: attachment!.filename,
                    isVideo: attachment!.kind == msg.Kind.KIND_VIDEO,
                  )
                : PlaybackDialog(file: source, attachment: attachment!),
          );
        }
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

  Widget thumbnail(Attachment a) {
    final uri = Uri.tryParse(a.thumbnailUrl);
    final proxy = ProxyScope.of(context);
    final address = proxy?.notifier?.value.address ?? '';
    const fallback = Icon(Icons.broken_image_outlined);
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (address.isNotEmpty && proxy?.core == null)) {
      return fallback;
    }
    final ImageProvider provider = address.isEmpty
        ? NetworkImage(a.thumbnailUrl)
        : ProxyAvatarImage(proxy!.core!, address, a.thumbnailUrl);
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
              if (a.kind == msg.Kind.KIND_VIDEO)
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

  @override
  Widget build(BuildContext context) {
    final a = attachment;
    return SizedBox(
      width: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(
                semanticsLabel: context.l10n.loadingAttachment,
              ),
            ),
          if (a != null) ...[
            if (a.thumbnailUrl.isNotEmpty &&
                a.key == null &&
                (a.kind == msg.Kind.KIND_IMAGE ||
                    a.kind == msg.Kind.KIND_VIDEO))
              thumbnail(a)
            else if (a.kind == msg.Kind.KIND_IMAGE &&
                (image != null || file != null))
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: busy ? null : () => open(),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: image != null
                        ? Image.memory(
                            image!,
                            width: 280,
                            height: 180,
                            fit: BoxFit.contain,
                            cacheWidth: 600,
                            errorBuilder: (_, _, _) =>
                                Text(context.l10n.saveToView),
                          )
                        : Image.file(
                            file!,
                            width: 280,
                            height: 180,
                            fit: BoxFit.contain,
                            cacheWidth: 600,
                            errorBuilder: (_, _, _) =>
                                Text(context.l10n.saveToView),
                          ),
                  ),
                ),
              )
            else
              Row(
                children: [
                  Icon(
                    a.kind == msg.Kind.KIND_AUDIO
                        ? Icons.audiotrack
                        : a.kind == msg.Kind.KIND_VIDEO
                        ? Icons.movie_outlined
                        : a.kind == msg.Kind.KIND_IMAGE
                        ? Icons.image_outlined
                        : Icons.insert_drive_file_outlined,
                    size: 27,
                    color: green,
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
            Text(
              [
                fileSize(a.size),
                if (a.durationMs > 0)
                  '${a.durationMs ~/ 60000}:${((a.durationMs ~/ 1000) % 60).toString().padLeft(2, '0')}',
                if (a.key != null) context.l10n.encrypted,
              ].join(' · '),
              style: const TextStyle(fontSize: 12, color: muted),
            ),
            if (busy)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(
                  value: progress,
                  semanticsLabel: context.l10n.downloadProgress,
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                if (a.kind != msg.Kind.KIND_FILE)
                  TextButton.icon(
                    onPressed: busy || loading ? null : () => open(),
                    icon: Icon(
                      a.kind == msg.Kind.KIND_IMAGE
                          ? Icons.zoom_in
                          : Icons.play_arrow,
                    ),
                    label: Text(
                      a.kind == msg.Kind.KIND_IMAGE
                          ? context.l10n.originalImage
                          : context.l10n.play,
                    ),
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
                    label: Text(
                      usesMobileMediaPicker
                          ? context.l10n.shareOrSave
                          : context.l10n.saveAs,
                    ),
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
  VideoController? video;
  StreamSubscription<String>? errors;
  bool playbackFailed = false;
  Future<void>? disposal;
  bool closing = false;
  Future<void> release() => disposal ??= player.dispose();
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
    player = Player();
    errors = player.stream.error.listen((_) {
      if (mounted) setState(() => playbackFailed = true);
    });
    unawaited(initializePlayback());
  }

  Future<void> initializePlayback() async {
    try {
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
              StreamBuilder<bool>(
                stream: player.stream.playing,
                initialData: false,
                builder: (_, state) => IconButton(
                  onPressed: () => player.playOrPause(),
                  tooltip: state.data! ? context.l10n.pause : context.l10n.play,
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

/// The Go core stores contiguous blocks and fetches gaps on MQTT notifications.
/// Historical headers outside its sync window need an explicit ReadBlocks.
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
  bool loading = false, stopping = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (!widget.chat.blocks.any((b) => b.msgId == widget.entry.msgId)) read();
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
      loaded = await api.blocks(widget.chat, id);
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
    final blocks = current.length >= loaded.length ? current : loaded;
    final children = <Widget>[];
    final text = StringBuffer();
    void flush() {
      if (text.isEmpty) return;
      const style = TextStyle(fontSize: 15, height: 1.5);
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
    if (!finished) {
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
              style: const TextStyle(fontSize: 12, color: muted),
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
          Text(error!, style: const TextStyle(fontSize: 12, color: muted)),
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
