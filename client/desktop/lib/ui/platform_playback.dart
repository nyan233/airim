import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../l10n/strings.dart';

bool get usesMobilePlayback => Platform.isAndroid || Platform.isIOS;

VideoPlayerController createMobilePlaybackController(File file) =>
    VideoPlayerController.file(file);

class MobilePlaybackDialog extends StatefulWidget {
  final File file;
  final String filename;
  final bool isVideo;

  const MobilePlaybackDialog({
    super.key,
    required this.file,
    required this.filename,
    required this.isVideo,
  });

  @override
  State<MobilePlaybackDialog> createState() => _MobilePlaybackDialogState();
}

class _MobilePlaybackDialogState extends State<MobilePlaybackDialog> {
  late final VideoPlayerController _controller;
  Future<void>? _disposal;
  bool _closing = false;
  double? _seekPosition;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = createMobilePlaybackController(widget.file);
    unawaited(_start());
  }

  Future<void> _start() async {
    try {
      await _controller.initialize().timeout(const Duration(seconds: 20));
      if (mounted && !_closing) await _controller.play();
    } catch (_) {
      _showError();
    }
  }

  void _showError() {
    if (mounted && !_closing) setState(() => _failed = true);
  }

  Future<void> _togglePlayback() async {
    try {
      if (_controller.value.isPlaying) {
        await _controller.pause();
      } else {
        await _controller.play();
      }
    } catch (_) {
      _showError();
    }
  }

  Future<void> _seek(double milliseconds) async {
    setState(() => _seekPosition = null);
    try {
      await _controller.seekTo(Duration(milliseconds: milliseconds.round()));
    } catch (_) {
      _showError();
    }
  }

  Future<void> _release() => _disposal ??= _controller.dispose();

  Future<void> _close() async {
    if (_closing) return;
    setState(() => _closing = true);
    try {
      await _release().timeout(const Duration(seconds: 2));
    } catch (_) {
      // A native controller that fails during creation may not finish disposal.
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    unawaited(_release().catchError((Object _) {}));
    super.dispose();
  }

  String _time(Duration duration) =>
      '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(_close());
    },
    child: AlertDialog(
      title: Text(
        widget.filename,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 720,
          child: ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, _) {
              final failed = _failed || value.hasError;
              final ready = value.isInitialized && !_closing && !failed;
              final total = value.duration.inMilliseconds;
              final position =
                  _seekPosition ?? value.position.inMilliseconds.toDouble();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isVideo && value.isInitialized)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .48,
                      ),
                      child: AspectRatio(
                        aspectRatio: value.aspectRatio,
                        child: VideoPlayer(_controller),
                      ),
                    )
                  else if (!widget.isVideo)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Icon(Icons.music_note, size: 60),
                    ),
                  if (failed)
                    Text(
                      context.l10n.playbackFailed,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    )
                  else if (!value.isInitialized || value.isBuffering)
                    LinearProgressIndicator(
                      semanticsLabel: context.l10n.loadingMedia,
                    ),
                  Slider(
                    value: position.clamp(0, total).toDouble(),
                    max: total > 0 ? total.toDouble() : 1,
                    label: _time(Duration(milliseconds: position.round())),
                    onChanged: ready && total > 0
                        ? (value) => setState(() => _seekPosition = value)
                        : null,
                    onChangeEnd: ready && total > 0 ? _seek : null,
                  ),
                  Text(
                    '${_time(Duration(milliseconds: position.round()))} / ${_time(value.duration)}',
                  ),
                  IconButton(
                    onPressed: ready ? _togglePlayback : null,
                    tooltip: value.isPlaying
                        ? context.l10n.pause
                        : context.l10n.play,
                    icon: Icon(
                      value.isPlaying ? Icons.pause : Icons.play_arrow,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _closing ? null : _close,
          child: Text(_closing ? context.l10n.closing : context.l10n.close),
        ),
      ],
    ),
  );
}
