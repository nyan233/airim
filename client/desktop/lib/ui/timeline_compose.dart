import 'package:file_selector/file_selector.dart';
import 'package:fixnum/fixnum.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/media_transfers.dart';
import '../core/timeline_api.dart';
import '../generated/client/protocol.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import '../generated/timeline/api.pb.dart' as pb;
import 'media_bubble.dart';
import 'platform_media.dart';
import 'theme.dart';
import 'timeline_media.dart';
import '../l10n/strings.dart';

enum PostKind {
  image('图文', Icons.photo_outlined),
  link('分享链接', Icons.link),
  video('视频', Icons.videocam_outlined);

  const PostKind(this.label, this.icon);
  final String label;
  final IconData icon;
}

class TimelineComposer extends StatefulWidget {
  final TimelineApi api;
  final PostKind kind;
  const TimelineComposer({super.key, required this.api, required this.kind});
  @override
  State<TimelineComposer> createState() => _TimelineComposerState();
}

class _TimelineComposerState extends State<TimelineComposer> {
  final caption = TextEditingController(), url = TextEditingController();
  final images = <UploadTask>[];
  UploadTask? video;
  Duration duration = Duration.zero;
  LinkPreviewResponse? preview;
  String? error, stage;
  double? progress;
  pb.PublishPostRequest? pending;
  bool get frozen => stage != null || pending != null;
  TimelineApi get api => widget.api;
  bool get clip => widget.kind == PostKind.video;
  bool get link => widget.kind == PostKind.link;
  bool get valid => mounted && api.current;

  @override
  void dispose() {
    for (final task in [...images, ?video]) {
      task.cancelled = true;
    }
    caption.dispose();
    url.dispose();
    super.dispose();
  }

  static const imageTypes = XTypeGroup(
    label: '图片',
    extensions: ['png', 'jpg', 'jpeg', 'gif', 'webp'],
    mimeTypes: ['image/*'],
  );
  static const videoTypes = XTypeGroup(
    label: '视频',
    extensions: ['mp4', 'webm'],
    mimeTypes: ['video/mp4', 'video/webm'],
  );
  Future<void> pick({bool movie = false}) async {
    if (frozen) return;
    final strings = context.l10n;
    setState(() {
      stage = '正在选择…';
      error = null;
    });
    try {
      final List<XFile> files;
      final picker = ImagePicker();
      final limit = clip ? 1 : 9 - images.length;
      if (usesMobileMediaPicker) {
        final source = await chooseMediaSource(
          context,
          albumLabel: movie ? '从相册选择视频' : '从相册选择图片',
          filesLabel: '从文件中选择',
          useRootNavigator: false,
        );
        if (!valid || source == null) return;
        if (source == MediaSource.album) {
          if (movie) {
            files = [?await picker.pickVideo(source: ImageSource.gallery)];
          } else if (limit == 1) {
            files = [?await picker.pickImage(source: ImageSource.gallery)];
          } else {
            files = await picker.pickMultiImage(limit: limit);
          }
        } else {
          files = [
            ?await openFile(
              acceptedTypeGroups: [movie ? videoTypes : imageTypes],
            ),
          ];
        }
      } else if (movie || limit == 1) {
        files = [
          ?await openFile(
            acceptedTypeGroups: [movie ? videoTypes : imageTypes],
          ),
        ];
      } else {
        files = await openFiles(acceptedTypeGroups: [imageTypes]);
      }
      if (!valid || files.isEmpty) return;
      if (files.length > limit) throw StateError('最多再选择 $limit 张图片');
      setState(() => stage = '正在检查文件…');
      for (final f in files) {
        if (!valid) return;
        final type = fileMime(f.path);
        if (movie
            ? !['video/mp4', 'video/webm'].contains(type)
            : ![
                'image/jpeg',
                'image/png',
                'image/gif',
                'image/webp',
              ].contains(type)) {
          throw StateError(
            movie ? '请选择 MP4 或 WebM 视频' : '请选择 JPG、PNG、GIF 或 WebP 图片',
          );
        }
        if (!movie && images.any((i) => i.file.path == f.path)) continue;
        final task = await api.model.media.prepare(f.path, encrypted: false);
        if (!valid) return;
        if (movie) {
          final length = await videoDuration(task.file);
          if (!valid) return;
          if (length.inMilliseconds < 1) throw StateError('无法读取视频时长，请重新选择');
          video = task;
          duration = length;
        } else {
          if (clip) images.clear();
          images.add(task);
        }
      }
    } catch (e) {
      if (valid) {
        error = e is StateError ? e.message : pickerErrorMessage(e, strings);
      }
    } finally {
      if (mounted) setState(() => stage = null);
    }
  }

  String address() {
    final value = url.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw StateError('请输入有效的 HTTP 或 HTTPS 网址');
    }
    return value;
  }

  Future<void> loadPreview() async {
    setState(() {
      stage = '正在获取预览…';
      error = null;
      preview = null;
    });
    try {
      final value = address();
      final info = await api.model.call(
        'local/PreviewLink',
        LinkPreviewRequest(url: value),
        LinkPreviewResponse.fromBuffer,
      );
      if (valid && value == url.text.trim()) preview = info;
    } catch (e) {
      if (valid) error = e is StateError ? e.message : '无法获取预览，仍可发布原网址';
    } finally {
      if (mounted) setState(() => stage = null);
    }
  }

  Future<pb.PostContent> content() async {
    final text = caption.text.trim();
    if (link) {
      return pb.PostContent(
        link: pb.Link(
          url: address(),
          caption: text,
          title: preview?.title,
          description: preview?.description,
          logoPng: preview?.logoPng,
        ),
      );
    }
    if (clip && video == null) throw StateError('请先选择视频');
    if (!clip && images.isEmpty && text.isEmpty) throw StateError('请写下文字或添加图片');
    final tasks = [...images, ?video];
    final ids = <String>[];
    for (final task in tasks) {
      if (!valid || !api.active) throw const TimelineCancelled();
      setState(() {
        stage = '上传附件 ${ids.length + 1}/${tasks.length}';
        progress = 0;
      });
      final result = await api.model.media.upload(task, (v) {
        if (valid) setState(() => progress = v);
      });
      ids.add(result.resourceId);
    }
    if (clip) {
      return pb.PostContent(
        video: pb.Video(
          caption: text,
          videoId: ids.last,
          coverId: images.isEmpty ? null : ids.first,
          durationMs: Int64(duration.inMilliseconds),
        ),
      );
    }
    return pb.PostContent(
      imageText: pb.ImageText(text: text, imageIds: ids),
    );
  }

  Future<void> publish() async {
    if (stage != null || !api.active) return;
    setState(() {
      stage = '准备发布…';
      error = null;
    });
    try {
      pending ??= pb.PublishPostRequest(
        requestId: newMessageId(),
        content: await content(),
      );
      if (!valid || !api.active) throw const TimelineCancelled();
      setState(() {
        stage = '正在发布…';
        progress = null;
      });
      await api.call('PublishPost', pending!, pb.PostResponse.fromBuffer);
      if (mounted && api.current) Navigator.pop(context, true);
    } catch (e) {
      if (!valid) return;
      if (rejected(e)) pending = null;
      setState(() {
        error = pending == null ? timelineError(e) : '发布结果尚未确认，重试会沿用同一条动态。';
        stage = null;
        progress = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!api.current) return const SizedBox.shrink();
    final title = clip
        ? '发布视频'
        : link
        ? '分享链接'
        : '发布动态';
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: stage == null && api.current ? publish : null,
              child: Text(pending != null && stage == null ? '重试' : '发布'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                TextField(
                  controller: caption,
                  enabled: !frozen,
                  minLines: 4,
                  maxLines: 9,
                  maxLength: 3000,
                  autofocus: !link,
                  decoration: const InputDecoration(
                    hintText: '分享这一刻…',
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 12),
                if (link) ...[
                  TextField(
                    controller: url,
                    enabled: !frozen,
                    autofocus: true,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {
                      preview = null;
                      error = null;
                    }),
                    decoration: const InputDecoration(
                      labelText: '网址',
                      hintText: 'https://',
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: frozen ? null : loadPreview,
                      icon: const Icon(Icons.language),
                      label: const Text('获取网页预览'),
                    ),
                  ),
                  const Text(
                    '获取预览会访问该网站。也可以直接发布原网址。',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                  if (preview case final info?)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: LinkBubble(
                        link: msg.LinkContent(
                          url: url.text.trim(),
                          title: info.title,
                          description: info.description,
                          logoPng: info.logoPng,
                        ),
                      ),
                    ),
                ] else ...[
                  if (clip) ...[
                    if (video != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.play_circle_outline,
                          color: green,
                          size: 36,
                        ),
                        title: Text(
                          video!.filename,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '试播 · ${videoLength(duration.inMilliseconds)}',
                        ),
                        onTap: () => showDialog<void>(
                          context: context,
                          useRootNavigator: false,
                          builder: (_) => videoPlayer(video!.file),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: frozen ? null : () => pick(movie: true),
                      icon: const Icon(Icons.videocam_outlined),
                      label: Text(video == null ? '选择视频' : '更换视频'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < images.length; i++) imageTile(i),
                      if (images.length < (clip ? 1 : 9))
                        SizedBox.square(
                          dimension: 108,
                          child: Material(
                            color: chatSurface,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              onTap: frozen ? null : pick,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    color: green,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    clip ? '可选封面' : '添加图片',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!clip)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        '${images.length}/9 张 · 点击箭头可调整顺序',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                if (stage != null) ...[
                  Text(stage!),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: progress),
                ],
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget imageTile(int index) => SizedBox.square(
    dimension: 108,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            images[index].file,
            fit: BoxFit.cover,
            cacheWidth: 300,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          ),
          Align(
            alignment: Alignment.topRight,
            child: IconButton.filled(
              tooltip: '移除图片',
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
              onPressed: frozen
                  ? null
                  : () => setState(() => images.removeAt(index)),
              icon: const Icon(Icons.close, size: 18),
            ),
          ),
          if (index > 0)
            Align(
              alignment: Alignment.bottomLeft,
              child: IconButton.filled(
                tooltip: '向前移动',
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                onPressed: frozen
                    ? null
                    : () => setState(
                        () => images.insert(index - 1, images.removeAt(index)),
                      ),
                icon: const Icon(Icons.arrow_back, size: 18),
              ),
            ),
        ],
      ),
    ),
  );
}
