import 'package:file_selector/file_selector.dart';
import 'package:fixnum/fixnum.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/media_transfers.dart';
import '../core/timeline_api.dart';
import '../generated/client/protocol.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import '../generated/timeline/api.pb.dart' as pb;
import '../l10n/strings.dart';
import 'media_bubble.dart';
import 'progress_ring.dart';
import 'platform_media.dart';
import 'theme.dart';
import 'timeline_media.dart';

enum PostKind {
  image(Icons.photo_outlined),
  link(Icons.link),
  video(Icons.videocam_outlined);

  const PostKind(this.icon);
  final IconData icon;
  String label(BuildContext context) => switch (this) {
    image => context.l10n.textAndImages,
    link => context.l10n.shareLink,
    video => context.l10n.video,
  };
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

  XTypeGroup get imageTypes => XTypeGroup(
    label: context.l10n.image,
    extensions: ['png', 'jpg', 'jpeg', 'gif', 'webp'],
    mimeTypes: ['image/*'],
  );
  XTypeGroup get videoTypes => XTypeGroup(
    label: context.l10n.video,
    extensions: ['mp4', 'webm'],
    mimeTypes: ['video/mp4', 'video/webm'],
  );
  Future<void> pick({bool movie = false}) async {
    final strings = context.l10n;
    if (frozen) return;
    setState(() {
      stage = strings.choosing;
      error = null;
    });
    try {
      final List<XFile> files;
      final picker = ImagePicker();
      final limit = clip ? 1 : 9 - images.length;
      if (usesMobileMediaPicker) {
        final source = await chooseMediaSource(
          context,
          albumLabel: movie ? strings.chooseVideoAlbum : strings.choosePhoto,
          filesLabel: strings.chooseFile,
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
      if (files.length > limit) {
        throw ValidationError(strings.imageLimit(limit));
      }
      setState(() => stage = strings.checkingFile);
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
          throw ValidationError(
            movie ? strings.videoFormat : strings.imageFormat,
          );
        }
        if (!movie && images.any((i) => i.file.path == f.path)) continue;
        final task = await api.model.media.prepare(
          f.path,
          encrypted: false,
          cover: clip && !movie,
        );
        if (!valid) return;
        if (movie) {
          final length = await videoDuration(task.file);
          if (!valid) return;
          if (length.inMilliseconds < 1) {
            throw ValidationError(strings.videoDurationFailed);
          }
          task.durationMs = length.inMilliseconds;
          video = task;
          duration = length;
        } else {
          if (clip) images.clear();
          images.add(task);
        }
      }
    } catch (e) {
      if (valid) {
        error = strings.errorText(e, fallback: pickerErrorMessage(e, strings));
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
      throw ValidationError(context.l10n.invalidPostUrl);
    }
    return value;
  }

  Future<void> loadPreview() async {
    final strings = context.l10n;
    setState(() {
      stage = strings.fetchingPreview;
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
      if (valid) {
        error = e is ValidationError ? e.message : strings.postPreviewFailed;
      }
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
    if (clip && video == null) {
      throw ValidationError(context.l10n.selectVideoFirst);
    }
    if (!clip && images.isEmpty && text.isEmpty) {
      throw ValidationError(context.l10n.emptyPost);
    }
    final tasks = [...images, ?video];
    final ids = <String>[];
    for (final task in tasks) {
      if (!valid || !api.active) throw const TimelineCancelled();
      setState(() {
        stage = context.l10n.uploadItem(ids.length + 1, tasks.length);
        progress = 0;
      });
      final result = await api.model.media.upload(task, (v) {
        if (valid) setState(() => progress = v);
      }, coverId: task == video && ids.isNotEmpty ? ids.first : '');
      if (task == video && result.durationMs > 0) {
        duration = Duration(milliseconds: result.durationMs);
      }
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
      stage = context.l10n.preparingPost;
      error = null;
    });
    try {
      pending ??= pb.PublishPostRequest(
        requestId: newMessageId(),
        content: await content(),
      );
      if (!valid || !api.active) throw const TimelineCancelled();
      setState(() {
        stage = context.l10n.posting;
        progress = null;
      });
      await api.call('PublishPost', pending!, pb.PostResponse.fromBuffer);
      if (mounted && api.current) Navigator.pop(context, true);
    } catch (e) {
      if (!valid) return;
      if (rejected(e)) pending = null;
      setState(() {
        error = pending == null
            ? context.l10n.errorText(e)
            : context.l10n.postPending;
        stage = null;
        progress = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!api.current) return const SizedBox.shrink();
    final title = clip
        ? context.l10n.postVideo
        : link
        ? context.l10n.shareLink
        : context.l10n.newPost;
    return Scaffold(
      backgroundColor: context.air.surface,
      appBar: AppBar(
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: stage == null && api.current ? publish : null,
              child: Text(
                pending != null && stage == null
                    ? context.l10n.retry
                    : context.l10n.publish,
              ),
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
                  decoration: InputDecoration(
                    hintText: context.l10n.postHint,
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
                    decoration: InputDecoration(
                      labelText: context.l10n.url,
                      hintText: 'https://',
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: frozen ? null : loadPreview,
                      icon: const Icon(Icons.language),
                      label: Text(context.l10n.getPreview),
                    ),
                  ),
                  Text(
                    context.l10n.previewPrivacy,
                    style: TextStyle(color: context.air.muted, fontSize: 12),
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
                        leading: Icon(
                          Icons.play_circle_outline,
                          color: context.air.brand,
                          size: 36,
                        ),
                        title: Text(
                          video!.filename,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          context.l10n.playPreview(
                            videoLength(duration.inMilliseconds),
                          ),
                        ),
                        onTap: () => showDialog<void>(
                          context: context,
                          useRootNavigator: false,
                          builder: (_) => videoPlayer(context, video!.file),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: frozen ? null : () => pick(movie: true),
                      icon: const Icon(Icons.videocam_outlined),
                      label: Text(
                        video == null
                            ? context.l10n.chooseVideo
                            : context.l10n.replaceVideo,
                      ),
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
                            color: context.air.chat,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              onTap: frozen ? null : pick,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_outlined,
                                    color: context.air.brand,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    clip
                                        ? context.l10n.optionalCover
                                        : context.l10n.addImage,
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
                        context.l10n.reorderPhotos(images.length),
                        style: TextStyle(
                          color: context.air.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                if (stage != null)
                  Row(
                    children: [
                      ProgressRing(
                        key: ValueKey(stage),
                        label: stage!,
                        value: progress,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(stage!)),
                    ],
                  ),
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
              tooltip: context.l10n.removeImage,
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
                tooltip: context.l10n.moveEarlier,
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
