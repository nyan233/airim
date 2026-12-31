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
import 'chat_thumbnail.dart';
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
  ChatFile? task, cover;
  bool preparing = true;
  bool submitted = false;
  late final String token;
  String? error;
  @override
  void initState() {
    super.initState();
    token = widget.model.state.session.sessionToken;
    prepare();
  }

  Future<void> prepare() async {
    try {
      final t = await ChatFile.inspect(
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

  Future<void> chooseCover() async {
    final strings = context.l10n;
    if (preparing) return;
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
      final selected = await ChatFile.inspect(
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

  void send() {
    if (submitted || preparing || task == null) return;
    final model = widget.model, c = widget.conversation;
    if (model.disposed ||
        !model.loggedIn ||
        model.state.session.sessionToken != token ||
        model.selected != conversationKey(c.peerId, c.groupId)) {
      setState(() => error = context.l10n.errorText(ClientIssue.chatClosed));
      return;
    }
    submitted = true;
    model.outbox.sendFile(c, task!, cover: cover, devices: widget.devices);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AdaptiveDialog(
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
                    child: Image(
                      image: chatPhoto(FileImage(File(widget.path))),
                      height: 156,
                      width: double.infinity,
                      fit: BoxFit.contain,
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
                          File(cover!.path),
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
                        onPressed: preparing ? null : chooseCover,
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
                        onPressed: preparing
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
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      FilledButton(
        onPressed: preparing || task == null ? null : send,
        child: Text(context.l10n.send),
      ),
    ],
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
  String? error, preparedURL;
  bool submitted = false;
  late final String token;
  @override
  void initState() {
    super.initState();
    token = widget.model.state.session.sessionToken;
  }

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

  void send() {
    if (submitted || busy) return;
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
    final model = widget.model, devices = widget.devices;
    if (model.disposed ||
        !model.loggedIn ||
        model.state.session.sessionToken != token ||
        model.selected !=
            conversationKey(
              widget.conversation.peerId,
              widget.conversation.groupId,
            )) {
      setState(() => error = context.l10n.errorText(ClientIssue.chatClosed));
      return;
    }
    submitted = true;
    model.outbox.enqueue(
      widget.conversation,
      msg.Entry(
        clientMsgId: newMessageId(),
        kind: msg.Kind.KIND_LINK,
        content: msg.MessageContent(link: link),
      ),
      (job) => model.sendLink(job.target, link, job.id, devices),
      private: devices != null,
    );
    Navigator.pop(context);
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
