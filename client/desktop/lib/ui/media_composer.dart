import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart';
import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';
import 'adaptive_dialog.dart';
import 'progress_ring.dart';
import 'platform_media.dart';
import 'theme.dart';

Future<void> composeAttachment(
  BuildContext context,
  ChatModel model,
  ConversationState conversation,
  Set<String>? devices, {
  bool asFile = false,
  bool useRootNavigator = true,
}) async {
  final strings = context.l10n;
  final account = model.myId;
  final device = model.state.session.deviceId;
  final XFile? file;
  try {
    if (asFile) {
      file = await openFile();
    } else if (usesMobileMediaPicker) {
      final source = await chooseMediaSource(
        context,
        albumLabel: context.l10n.chooseMedia,
        filesLabel: context.l10n.chooseAudio,
        useRootNavigator: useRootNavigator,
      );
      if (!context.mounted) return;
      file = switch (source) {
        MediaSource.album => await ImagePicker().pickMedia(
          requestFullMetadata: false,
        ),
        MediaSource.files => await openFile(
          acceptedTypeGroups: [_audioTypes(strings)],
        ),
        null => null,
      };
    } else {
      file = await openFile(acceptedTypeGroups: [_desktopMediaTypes(context)]);
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pickerErrorMessage(error, context.l10n))),
      );
    }
    return;
  }
  final path = file?.path;
  if (path == null ||
      !context.mounted ||
      model.disposed ||
      !model.loggedIn ||
      model.myId != account ||
      model.state.session.deviceId != device ||
      model.selected !=
          conversationKey(conversation.peerId, conversation.groupId)) {
    return;
  }
  await showDialog<void>(
    context: context,
    useRootNavigator: useRootNavigator,
    barrierDismissible: false,
    builder: (_) => AttachmentComposer(
      model: model,
      conversation: conversation,
      path: path,
      devices: devices == null ? null : {...devices},
      asFile: asFile,
    ),
  );
}

XTypeGroup _audioTypes(AppLocalizations strings) => XTypeGroup(
  label: strings.audio,
  extensions: ['mp3', 'm4a', 'aac', 'wav', 'ogg', 'flac'],
  mimeTypes: ['audio/*', 'application/ogg'],
  uniformTypeIdentifiers: [
    'public.audio',
    'org.xiph.ogg-audio',
    'org.xiph.flac',
  ],
);

XTypeGroup _desktopMediaTypes(BuildContext context) => XTypeGroup(
  label: context.l10n.mediaFiles,
  extensions: [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'mp4',
    'mov',
    'mkv',
    'webm',
    'mp3',
    'm4a',
    'aac',
    'wav',
    'ogg',
    'flac',
  ],
);

class AttachmentComposer extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final String path;
  final Set<String>? devices;
  final bool asFile;
  const AttachmentComposer({
    super.key,
    required this.model,
    required this.conversation,
    required this.path,
    required this.devices,
    required this.asFile,
  });
  @override
  State<AttachmentComposer> createState() => _AttachmentComposerState();
}

class _AttachmentComposerState extends State<AttachmentComposer> {
  UploadTask? task, cover;
  bool preparing = true, busy = false;
  double progress = 0;
  String? error;
  @override
  void initState() {
    super.initState();
    prepare();
  }

  Future<void> prepare() async {
    try {
      final t = await widget.model.media.prepare(
        widget.path,
        encrypted: widget.devices != null,
        asFile: widget.asFile,
      );
      if (mounted) setState(() => task = t);
    } catch (e) {
      if (mounted) setState(() => error = context.l10n.errorText(e));
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  @override
  void dispose() {
    task?.cancelled = true;
    cover?.cancelled = true;
    super.dispose();
  }

  Future<void> chooseCover() async {
    final strings = context.l10n;
    if (busy || preparing) return;
    setState(() {
      preparing = true;
      error = null;
    });
    try {
      final image = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: strings.image,
            extensions: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
            mimeTypes: ['image/*'],
          ),
        ],
      );
      if (!mounted || image == null || widget.model.disposed) return;
      if (!fileMime(image.path).startsWith('image/')) {
        throw ClientIssue.invalidMedia;
      }
      final selected = await widget.model.media.prepare(
        image.path,
        encrypted: false,
        cover: true,
      );
      if (mounted) setState(() => cover = selected);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = strings.errorText(
            e,
            fallback: pickerErrorMessage(e, strings),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  Future<void> send() async {
    if (busy) return;
    task?.cancelled = false;
    cover?.cancelled = false;
    setState(() {
      progress = 0;
      busy = true;
      error = null;
    });
    try {
      if (widget.devices != null) {
        await widget.model.privacy.recipientsFor(
          widget.model.state,
          widget.conversation.peerId,
          widget.devices!,
        );
      } else if (widget.conversation.groupId.isEmpty) {
        await widget.model.ensureRegularUpload(widget.conversation);
      }
      if (!mounted || widget.model.disposed) return;
      final selected = cover;
      final total = task!.size + (selected?.size ?? 0);
      final preview = selected == null
          ? null
          : await widget.model.media.upload(selected, (v) {
              if (mounted) setState(() => progress = v * selected.size / total);
            });
      if (!mounted || widget.model.disposed) return;
      if (task!.cancelled) throw ClientIssue.uploadCancelled;
      final attachment = await widget.model.media.upload(task!, (v) {
        if (mounted) {
          setState(
            () => progress = ((selected?.size ?? 0) + v * task!.size) / total,
          );
        }
      }, coverId: preview?.resourceId ?? '');
      if (!mounted ||
          widget.model.disposed ||
          widget.model.selected !=
              conversationKey(
                widget.conversation.peerId,
                widget.conversation.groupId,
              )) {
        throw ClientIssue.chatClosed;
      }
      await widget.model.sendAttachment(
        widget.conversation,
        attachment,
        task!.id,
        widget.devices,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = context.l10n.errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy && !preparing,
    child: AdaptiveDialog(
      title: Text(
        widget.devices == null
            ? context.l10n.sendAttachment
            : context.l10n.sendPrivateAttachment,
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (preparing)
                Row(
                  children: [
                    ProgressRing(label: context.l10n.prepareAttachment),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.l10n.preparingAttachment,
                        style: TextStyle(color: context.air.muted),
                      ),
                    ),
                  ],
                ),
              if (task != null) ...[
                if (task!.kind == msg.Kind.KIND_IMAGE)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(widget.path),
                        height: 156,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        cacheWidth: 600,
                        errorBuilder: (_, _, _) => Text(context.l10n.noPreview),
                      ),
                    ),
                  ),
                Text(
                  task!.filename,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  fileSize(task!.size),
                  style: TextStyle(color: context.air.muted, fontSize: 12),
                ),
                if (widget.devices == null && task!.kind == msg.Kind.KIND_VIDEO)
                  Row(
                    children: [
                      if (cover != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Image.file(
                            cover!.file,
                            width: 52,
                            height: 36,
                            fit: BoxFit.cover,
                            cacheWidth: 128,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      Flexible(
                        child: TextButton.icon(
                          onPressed: busy || preparing ? null : chooseCover,
                          icon: const Icon(Icons.image_outlined),
                          label: Text(
                            cover?.filename ?? context.l10n.optionalCover,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (cover != null)
                        IconButton(
                          tooltip: context.l10n.removeImage,
                          onPressed: busy || preparing
                              ? null
                              : () => setState(() => cover = null),
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
                if (widget.devices != null)
                  Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      context.l10n.encryptedAttachment,
                      style: TextStyle(color: context.air.muted, fontSize: 12),
                    ),
                  ),
              ],
              if (busy) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    ProgressRing(
                      value: progress < 1 ? progress : null,
                      label: progress < 1
                          ? context.l10n.uploadProgress
                          : context.l10n.sendingMessage,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        progress < 1
                            ? context.l10n.uploadPercent(
                                (progress * 100).floor(),
                              )
                            : context.l10n.sendingMessage,
                        style: TextStyle(
                          color: context.air.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _MediaError(error!),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: preparing
              ? null
              : busy
              ? (progress < 1
                    ? () {
                        task?.cancelled = true;
                        cover?.cancelled = true;
                      }
                    : null)
              : () => Navigator.pop(context),
          child: Text(busy ? context.l10n.cancelUpload : context.l10n.cancel),
        ),
        FilledButton(
          onPressed: preparing || busy || task == null ? null : send,
          child: Text(busy ? context.l10n.sending : context.l10n.send),
        ),
      ],
    ),
  );
}

class LinkComposer extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final Set<String>? devices;
  const LinkComposer({
    super.key,
    required this.model,
    required this.conversation,
    this.devices,
  });
  @override
  State<LinkComposer> createState() => _LinkComposerState();
}

class _LinkComposerState extends State<LinkComposer> {
  final url = TextEditingController(),
      title = TextEditingController(),
      description = TextEditingController();
  List<int> logo = [];
  bool busy = false;
  bool fetchingPreview = false;
  String? error, preparedURL, sendId, sendContent;
  @override
  void dispose() {
    url.dispose();
    title.dispose();
    description.dispose();
    super.dispose();
  }

  bool get valid {
    final u = Uri.tryParse(url.text.trim());
    return u != null &&
        {'http', 'https'}.contains(u.scheme) &&
        u.host.isNotEmpty &&
        u.userInfo.isEmpty;
  }

  Future<void> preview() async {
    if (!valid) {
      setState(() => error = context.l10n.invalidUrl);
      return;
    }
    setState(() {
      busy = true;
      error = null;
      logo = [];
      fetchingPreview = true;
    });
    final address = url.text.trim();
    try {
      final result = LinkPreviewResponse.fromBuffer(
        await widget.model.core.invoke(
          'local/PreviewLink',
          LinkPreviewRequest(url: address),
        ),
      );
      if (!mounted) return;
      title.text = result.title;
      description.text = result.description;
      setState(() {
        logo = result.logoPng;
        preparedURL = address;
      });
    } catch (e) {
      if (mounted) setState(() => error = context.l10n.previewFailed);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          fetchingPreview = false;
        });
      }
    }
  }

  Future<void> send() async {
    if (!valid) {
      setState(() => error = context.l10n.invalidUrl);
      return;
    }
    final link = msg.LinkContent(
      url: url.text.trim(),
      title: title.text.trim(),
      description: description.text.trim(),
      logoPng: preparedURL == url.text.trim() ? logo : null,
    );
    final content = link.writeToJson();
    if (content != sendContent) {
      sendId = newMessageId();
      sendContent = content;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.model.sendLink(
        widget.conversation,
        link,
        sendId!,
        widget.devices,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = context.l10n.errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AdaptiveDialog(
      title: Text(
        widget.devices == null
            ? context.l10n.sendLink
            : context.l10n.sendPrivateLink,
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: url,
                enabled: !busy,
                decoration: InputDecoration(
                  labelText: context.l10n.urlLabel,
                  hintText: 'https://example.com',
                ),
                onChanged: (_) {
                  setState(() {
                    logo = [];
                    title.clear();
                    description.clear();
                    preparedURL = null;
                    error = null;
                  });
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: busy ? null : preview,
                  icon: const Icon(Icons.travel_explore),
                  label: Text(
                    fetchingPreview
                        ? context.l10n.fetchingPreview
                        : context.l10n.getPreview,
                  ),
                ),
              ),
              if (logo.isNotEmpty)
                Image.memory(
                  logoAsBytes(),
                  height: 32,
                  width: 32,
                  errorBuilder: (_, _, _) => const Icon(Icons.link),
                ),
              TextField(
                controller: title,
                enabled: !busy,
                decoration: InputDecoration(
                  labelText: context.l10n.optionalTitle,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                enabled: !busy,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: context.l10n.optionalDescription,
                ),
              ),
              if (busy || error != null) const SizedBox(height: 12),
              if (busy)
                ProgressRing(
                  label: fetchingPreview
                      ? context.l10n.loadPreview
                      : context.l10n.sendingLink,
                ),
              if (error != null) _MediaError(error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: busy ? null : send,
          child: Text(
            busy && !fetchingPreview ? context.l10n.sending : context.l10n.send,
          ),
        ),
      ],
    ),
  );
  Uint8List logoAsBytes() => Uint8List.fromList(logo);
}

class _MediaError extends StatelessWidget {
  final String message;
  const _MediaError(this.message);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(
          message,
          style: TextStyle(color: colors.onErrorContainer, fontSize: 12),
        ),
      ),
    );
  }
}
