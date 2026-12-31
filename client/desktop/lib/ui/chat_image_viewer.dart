import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/media_transfers.dart';
import '../l10n/strings.dart';
import 'progress_ring.dart';
import 'platform_media.dart';

class ChatImageViewer extends StatefulWidget {
  final Attachment attachment;
  final ImageProvider? preview;
  final ImageProvider? original;
  final bool showOriginal;
  final Future<File> Function(ValueChanged<double> progress) download;

  const ChatImageViewer({
    super.key,
    required this.attachment,
    required this.preview,
    this.original,
    required this.showOriginal,
    required this.download,
  });

  @override
  State<ChatImageViewer> createState() => _ChatImageViewerState();
}

class _ChatImageViewerState extends State<ChatImageViewer> {
  ImageProvider? original;
  bool busy = false;
  double? progress;
  String? feedback;

  @override
  void initState() {
    super.initState();
    original = widget.original;
    if (original == null && (widget.showOriginal || widget.preview == null)) {
      load();
    }
  }

  Future<File> fetch() async {
    final file = await widget.download((value) {
      if (mounted) setState(() => progress = value);
    });
    if (!mounted) throw ClientIssue.chatClosed;
    // Saving an already open private photo must not decode it again from disk.
    if (original == null) setState(() => original = FileImage(file));
    return file;
  }

  @override
  void dispose() {
    // FileImage and MemoryImage use themselves as keys. Leave the bubble's
    // resized copy, the local file and any other live listeners alone.
    final source = original;
    if (source is FileImage || source is MemoryImage) {
      imageCache.evict(source!, includeLive: false);
    }
    super.dispose();
  }

  Future<void> load({BuildContext? saveAnchor}) async {
    if (busy) return;
    setState(() {
      busy = true;
      progress = null;
      feedback = null;
    });
    try {
      if (saveAnchor == null) {
        await fetch();
      } else if (await exportAttachment(saveAnchor, widget.attachment, fetch) &&
          mounted) {
        feedback = context.l10n.fileSaved;
      }
    } catch (e) {
      if (mounted) feedback = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final provider = original ?? widget.preview;
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white54,
      minimumSize: const Size(44, 44),
    );
    return Dialog.fullscreen(
      backgroundColor: const Color(0xff111513),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.attachment.filename,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: l.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (provider != null)
                    InteractiveViewer(
                      maxScale: 8,
                      child: Image(
                        image: provider,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => Center(
                          child: Text(
                            original == null
                                ? l.cannotShowImage
                                : l.imageDecodeFailed,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                    ),
                  if (busy)
                    ProgressRing(
                      label: l.downloadProgress,
                      value: progress,
                      onImage: true,
                    ),
                ],
              ),
            ),
            if (feedback != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  feedback!,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  if (original == null)
                    TextButton.icon(
                      style: buttonStyle,
                      onPressed: busy ? null : load,
                      icon: const Icon(Icons.zoom_in),
                      label: Text(l.originalImage),
                    ),
                  Text(
                    [
                      if (original != null) l.fullImage,
                      fileSize(widget.attachment.size),
                    ].join(' · '),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Builder(
                    builder: (anchor) => TextButton.icon(
                      style: buttonStyle,
                      onPressed: busy ? null : () => load(saveAnchor: anchor),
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
            ),
          ],
        ),
      ),
    );
  }
}
