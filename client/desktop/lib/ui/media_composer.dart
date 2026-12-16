import 'dart:io';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import '../core/chat_model.dart';
import '../core/media_transfers.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/client/protocol.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import 'theme.dart';
import 'adaptive_dialog.dart';
import 'platform_media.dart';
import '../l10n/strings.dart';

Future<void> composeAttachment(
  BuildContext context,
  ChatModel model,
  ConversationState conversation,
  Set<String>? devices, {
  bool asFile = false,
  bool useRootNavigator = true,
}) async {
  final account = model.myId;
  final device = model.state.session.deviceId;
  final XFile? file;
  try {
    if (asFile) {
      file = await openFile();
    } else if (usesMobileMediaPicker) {
      final source = await chooseMediaSource(
        context,
        albumLabel: '从相册选择图片或视频',
        filesLabel: '从文件选择音频',
        useRootNavigator: useRootNavigator,
      );
      if (!context.mounted) return;
      file = switch (source) {
        MediaSource.album => await ImagePicker().pickMedia(
          requestFullMetadata: false,
        ),
        MediaSource.files => await openFile(acceptedTypeGroups: [_audioTypes]),
        null => null,
      };
    } else {
      file = await openFile(acceptedTypeGroups: [_desktopMediaTypes]);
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

const _audioTypes = XTypeGroup(
  label: '音频',
  extensions: ['mp3', 'm4a', 'aac', 'wav', 'ogg', 'flac'],
  mimeTypes: ['audio/*', 'application/ogg'],
  uniformTypeIdentifiers: [
    'public.audio',
    'org.xiph.ogg-audio',
    'org.xiph.flac',
  ],
);

const _desktopMediaTypes = XTypeGroup(
  label: '图片、视频和音频',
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
  UploadTask? task;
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
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  Future<void> send() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.devices != null) {
        final online = await widget.model.privacy.devices(
          widget.model.state,
          widget.conversation.peerId,
        );
        if (widget.devices!.isEmpty ||
            widget.devices!.any(
              (id) => !online.any(
                (d) =>
                    d.deviceId == id &&
                    d.online &&
                    !widget.model.privacy.changed(d),
              ),
            )) {
          throw StateError('接收设备离线或身份变化，请重新选择并核验');
        }
      }
      final attachment = await widget.model.media.upload(task!, (v) {
        if (mounted) setState(() => progress = v);
      });
      await widget.model.sendAttachment(
        widget.conversation,
        attachment,
        task!.id,
        widget.devices,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy && !preparing,
    child: AdaptiveDialog(
      title: Text(widget.devices == null ? '发送附件' : '发送私密附件'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (preparing) ...[
                const Text('正在准备附件…', style: TextStyle(color: muted)),
                const SizedBox(height: 10),
                const LinearProgressIndicator(semanticsLabel: '正在准备附件'),
              ],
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
                        errorBuilder: (_, _, _) =>
                            const Text('无法预览此图片，仍可作为文件发送'),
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
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                if (widget.devices != null)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      '附件和文件信息会在本机加密后发送。',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ),
              ],
              if (busy) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: progress,
                  semanticsLabel: '附件上传进度',
                ),
                const SizedBox(height: 6),
                Text(
                  progress < 1 ? '上传 ${(progress * 100).round()}%' : '正在发送消息…',
                  style: const TextStyle(color: muted, fontSize: 12),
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
              ? (progress < 1 ? () => task?.cancelled = true : null)
              : () => Navigator.pop(context),
          child: Text(busy ? '取消上传' : '取消'),
        ),
        FilledButton(
          onPressed: preparing || busy || task == null ? null : send,
          child: Text(busy ? '发送中…' : '发送'),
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
      setState(() => error = '请输入完整的 http/https 网页地址');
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
      if (mounted) setState(() => error = '获取预览失败，可手动填写或直接发送链接：$e');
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
      setState(() => error = '请输入完整的 http/https 网页地址');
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
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AdaptiveDialog(
      title: Text(widget.devices == null ? '发送链接' : '发送私密链接'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: url,
                enabled: !busy,
                decoration: const InputDecoration(
                  labelText: '网页 URL',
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
                  label: Text(fetchingPreview ? '正在获取预览…' : '获取网页预览'),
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
                decoration: const InputDecoration(labelText: '标题（可选）'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                enabled: !busy,
                maxLines: 3,
                decoration: const InputDecoration(labelText: '描述（可选）'),
              ),
              if (busy || error != null) const SizedBox(height: 12),
              if (busy)
                LinearProgressIndicator(
                  semanticsLabel: fetchingPreview ? '正在获取预览' : '正在发送链接',
                ),
              if (error != null) _MediaError(error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: busy ? null : send,
          child: Text(busy && !fetchingPreview ? '发送中…' : '发送'),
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
