import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import '../core/media_transfers.dart';
import '../core/timeline_api.dart';
import '../generated/message/api.pb.dart' as msg;
import '../generated/timeline/api.pb.dart' as pb;
import '../l10n/strings.dart';
import 'media_bubble.dart';
import 'progress_ring.dart';
import 'platform_playback.dart';
import '../core/native_plugins.dart';
import 'theme.dart';

class PostBody extends StatelessWidget {
  final TimelineApi api;
  final pb.Post post;
  const PostBody({super.key, required this.api, required this.post});
  @override
  Widget build(BuildContext context) {
    final body = post.content;
    final text = body.hasLink()
        ? body.link.caption
        : body.hasVideo()
        ? body.video.caption
        : body.imageText.text;
    final ids = body.imageText.imageIds;
    final columns = ids.length == 4 ? 2 : ids.length.clamp(1, 3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SelectableText(
              text,
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
          ),
        if (body.hasLink())
          Container(
            decoration: BoxDecoration(
              color: context.air.chat,
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(12),
            child: LinkBubble(
              link: msg.LinkContent(
                title: body.link.title,
                url: body.link.url,
                description: body.link.description,
                logoPng: body.link.logoPng,
              ),
            ),
          ),
        if (ids.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ids.length == 1 ? 350 : 430),
            child: GridView.count(
              shrinkWrap: true,
              primary: false,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: columns,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              childAspectRatio: ids.length == 1 ? 1.3 : 1,
              children: [
                for (final id in ids)
                  _Photo(
                    key: ValueKey((api.revision, post.postId, id)),
                    api: api,
                    postId: post.postId,
                    id: id,
                  ),
              ],
            ),
          ),
        if (body.hasVideo())
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: InkWell(
                onTap: () =>
                    _view(context, api, post.postId, video: body.video),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0xff25352f)),
                    if (body.video.coverId.isNotEmpty)
                      IgnorePointer(
                        child: _Photo(
                          key: ValueKey((
                            api.revision,
                            post.postId,
                            body.video.coverId,
                          )),
                          api: api,
                          postId: post.postId,
                          id: body.video.coverId,
                        ),
                      ),
                    Center(
                      child: Icon(
                        Icons.play_circle_fill_rounded,
                        size: 52,
                        color: Colors.white,
                        semanticLabel: context.l10n.playVideo,
                        shadows: [Shadow(blurRadius: 8)],
                      ),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: ColoredBox(
                        color: Colors.black54,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            videoLength(body.video.durationMs.toInt()),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Photo extends StatefulWidget {
  final TimelineApi api;
  final String postId, id;
  const _Photo({
    super.key,
    required this.api,
    required this.postId,
    required this.id,
  });
  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  late Future<Uint8List> data;
  ResizeImage? preview;
  double? progress;
  @override
  void initState() {
    super.initState();
    data = read();
  }

  Future<Uint8List> read() {
    progress = null;
    return widget.api.download(
      widget.postId,
      widget.id,
      () => mounted,
      onProgress: (value) => setState(() => progress = value),
    );
  }

  @override
  void dispose() {
    // The MemoryImage key owns the downloaded bytes. A new visit downloads
    // a different buffer after checking visibility, so it cannot reuse this key.
    unawaited(preview?.evict());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(5),
    child: ColoredBox(
      color: context.air.rail,
      child: FutureBuilder<Uint8List>(
        future: data,
        builder: (_, s) {
          if (s.hasError) {
            return Center(
              child: IconButton(
                tooltip: context.l10n.reloadImage,
                icon: const Icon(Icons.refresh),
                onPressed: () => setState(() => data = read()),
              ),
            );
          }
          if (!s.hasData) {
            return Center(
              child: ProgressRing(
                label: context.l10n.downloadProgress,
                value: progress,
              ),
            );
          }
          return InkWell(
            onTap: () =>
                _view(context, widget.api, widget.postId, photo: s.data!),
            child: Image(
              image: preview ??= ResizeImage(MemoryImage(s.data!), width: 680),
              fit: BoxFit.cover,
              semanticLabel: context.l10n.originalImage,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          );
        },
      ),
    ),
  );
}

Future<void> _view(
  BuildContext context,
  TimelineApi api,
  String postId, {
  pb.Video? video,
  Uint8List? photo,
}) => showDialog<void>(
  context: context,
  useRootNavigator: false,
  builder: (_) => _Viewer(api, postId, video, photo),
);

class _Viewer extends StatefulWidget {
  final TimelineApi api;
  final String postId;
  final pb.Video? video;
  final Uint8List? photo;
  const _Viewer(this.api, this.postId, this.video, this.photo);
  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  File? video;
  double? progress;
  bool ready = false;
  String? error;
  Timer? timer, expiry;
  int verification = 0;
  TimelineApi get api => widget.api;
  @override
  void initState() {
    super.initState();
    api.model.timelineRevision.addListener(revalidate);
    load();
  }

  void revalidate() {
    if (!api.active || !ready) {
      stop(context.l10n.reopenPage);
    } else {
      unawaited(check());
    }
  }

  void stop([String? message]) {
    if (!mounted || error != null) return;
    verification++;
    timer?.cancel();
    expiry?.cancel();
    setState(() {
      ready = false;
      error = message ?? context.l10n.postUnavailable;
    });
  }

  Future<bool> check() async {
    if (error != null) return false;
    final id = ++verification;
    try {
      final remaining = await api.remainingVisibility(widget.postId);
      if (!mounted || id != verification) return false;
      expiry?.cancel();
      if (remaining != null) expiry = Timer(remaining, stop);
      return true;
    } catch (e) {
      if (mounted && id == verification) {
        stop(context.l10n.errorText(e, fallback: context.l10n.viewStopped));
      }
      return false;
    }
  }

  Future<void> load() async {
    final revision = api.revision;
    try {
      if (!await check()) return;
      if (!mounted ||
          error != null ||
          !api.active ||
          revision != api.revision) {
        throw const TimelineCancelled();
      }
      if (widget.video case final v?) {
        final data = await api.download(
          widget.postId,
          v.videoId,
          () => mounted && error == null,
          onProgress: (value) => setState(() => progress = value),
        );
        final dir = await Directory.systemTemp.createTemp('airim-moment-');
        try {
          final file = await File('${dir.path}/video.mp4').writeAsBytes(data);
          if (!mounted ||
              error != null ||
              !api.active ||
              revision != api.revision) {
            throw const TimelineCancelled();
          }
          video = file;
        } catch (_) {
          await dir.delete(recursive: true);
          rethrow;
        }
      }
      timer = Timer.periodic(const Duration(seconds: 20), (_) => check());
      setState(() => ready = true);
    } catch (e) {
      if (mounted) stop(context.l10n.errorText(e));
    }
  }

  @override
  void dispose() {
    api.model.timelineRevision.removeListener(revalidate);
    expiry?.cancel();
    timer?.cancel();
    if (widget.photo case final bytes?) {
      imageCache.evict(MemoryImage(bytes), includeLive: false);
    }
    if (video case final file?) unawaited(_removeVideo(file));
    super.dispose();
  }

  Future<void> _removeVideo(File file) async {
    // Let the platform player release its file handle before deleting on Windows.
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      try {
        await file.delete();
        await file.parent.delete();
        return;
      } on FileSystemException {
        if (!await file.exists()) return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return AlertDialog(
        content: error != null
            ? Text(error!)
            : ProgressRing(
                label: context.l10n.downloadProgress,
                value: progress,
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.close),
          ),
        ],
      );
    }
    if (video != null) return videoPlayer(context, video!);
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              maxScale: 6,
              child: Image.memory(
                widget.photo!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Center(
                  child: Text(
                    context.l10n.cannotShowImage,
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: context.l10n.close,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String videoLength(int ms) {
  final d = Duration(milliseconds: ms);
  return '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, "0")}';
}

Widget videoPlayer(BuildContext context, File file) => usesMobilePlayback
    ? MobilePlaybackDialog(
        file: file,
        filename: context.l10n.momentsVideo,
        isVideo: true,
      )
    : PlaybackDialog(
        file: file,
        attachment: Attachment(
          resourceId: '',
          filename: context.l10n.momentsVideo,
          mime: 'video/mp4',
          size: file.lengthSync(),
          kind: msg.Kind.KIND_VIDEO,
        ),
      );

Future<Duration> videoDuration(File file) async {
  if (usesMobilePlayback) {
    final controller = createMobilePlaybackController(file);
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      return controller.value.duration;
    } finally {
      await controller.dispose();
    }
  }
  await ensureDesktopPlayback();
  final player = Player();
  try {
    await player.open(Media(file.uri.toString()), play: false);
    if (player.state.duration > Duration.zero) return player.state.duration;
    return await player.stream.duration
        .firstWhere((v) => v > Duration.zero)
        .timeout(const Duration(seconds: 15));
  } finally {
    await player.dispose();
  }
}
