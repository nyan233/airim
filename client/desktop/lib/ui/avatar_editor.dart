import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'adaptive_dialog.dart';
import 'platform_media.dart';
import 'theme.dart';

const _maxSourceBytes = 20 * 1024 * 1024;
const _avatarSize = 512;
const _maxGifBytes = 5 * 1024 * 1024;
const _maxGifEdge = 1024;
const _maxGifFrames = 500;
const _maxGifPixels = 32 * 1024 * 1024;

typedef AvatarPicker = Future<XFile?> Function();

Future<XFile?> pickAvatarFile(BuildContext context) => openFile(
  acceptedTypeGroups: [
    XTypeGroup(
      label: context.l10n.avatarImage,
      extensions: ['png', 'jpg', 'jpeg', 'webp', 'gif', 'heic', 'heif'],
      mimeTypes: [
        'image/png',
        'image/jpeg',
        'image/webp',
        'image/gif',
        'image/heic',
        'image/heif',
      ],
      uniformTypeIdentifiers: [
        'public.png',
        'public.jpeg',
        'org.webmproject.webp',
        'com.compuserve.gif',
        'public.heic',
        'public.heif',
      ],
    ),
  ],
);

Future<XFile?> pickAvatarImage(BuildContext context) async {
  if (!usesMobileMediaPicker) return pickAvatarFile(context);
  final source = await chooseMediaSource(
    context,
    albumLabel: context.l10n.choosePhoto,
    filesLabel: context.l10n.chooseImageFile,
    useRootNavigator: false,
  );
  if (!context.mounted) return null;
  return switch (source) {
    MediaSource.album => ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    ),
    MediaSource.files => pickAvatarFile(context),
    null => null,
  };
}

Future<Uint8List> prepareAvatar(XFile file, [AppLocalizations? strings]) async {
  final l10n = strings ?? defaultStrings;
  if (await file.length() > _maxSourceBytes) {
    throw ValidationError(l10n.avatarTooLarge);
  }
  final bytes = BytesBuilder(copy: false);
  await for (final block in file.openRead()) {
    bytes.add(block);
    if (bytes.length > _maxSourceBytes) {
      throw ValidationError(l10n.avatarTooLarge);
    }
  }
  final source = bytes.takeBytes();
  final gif = _isGif(source);
  if (!gif && !_isStaticImage(source)) {
    throw ValidationError(l10n.avatarFormat);
  }

  if (gif && source.length > _maxGifBytes) {
    throw ValidationError(l10n.gifTooLarge);
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(source);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? frame, avatar;
  ui.Picture? picture;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    if (gif) {
      if (descriptor.width > _maxGifEdge || descriptor.height > _maxGifEdge) {
        throw ValidationError(l10n.gifDimensions);
      }
      codec = await descriptor.instantiateCodec();
      final frames = codec.frameCount;
      if (frames < 1 ||
          frames > _maxGifFrames ||
          descriptor.width * descriptor.height * frames > _maxGifPixels) {
        throw ValidationError(l10n.gifComplex);
      }
      for (var index = 0; index < frames; index++) {
        final decoded = await codec.getNextFrame();
        decoded.image.dispose();
      }
      return source;
    }

    if (descriptor.width > 10000 ||
        descriptor.height > 10000 ||
        descriptor.width * descriptor.height > 32 * 1000 * 1000) {
      throw ValidationError(l10n.imageResolution);
    }
    const decodeLimit = 2048;
    codec = await descriptor.instantiateCodec(
      targetWidth: descriptor.width >= descriptor.height
          ? math.min(decodeLimit, descriptor.width)
          : null,
      targetHeight: descriptor.height > descriptor.width
          ? math.min(decodeLimit, descriptor.height)
          : null,
    );
    frame = (await codec.getNextFrame()).image;
    final edge = math.min(frame.width, frame.height).toDouble();
    final crop = ui.Rect.fromLTWH(
      (frame.width - edge) / 2,
      (frame.height - edge) / 2,
      edge,
      edge,
    );
    final bounds = ui.Rect.fromLTWH(
      0,
      0,
      _avatarSize.toDouble(),
      _avatarSize.toDouble(),
    );
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      frame,
      crop,
      bounds,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    picture = recorder.endRecording();
    avatar = await picture.toImage(_avatarSize, _avatarSize);
    final png = await avatar.toByteData(format: ui.ImageByteFormat.png);
    if (png == null) throw ValidationError(l10n.avatarEncode);
    return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } on ValidationError {
    rethrow;
  } catch (_) {
    throw ValidationError(l10n.avatarDecode);
  } finally {
    avatar?.dispose();
    picture?.dispose();
    frame?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

bool _startsWith(Uint8List data, List<int> signature, [int offset = 0]) {
  if (data.length < offset + signature.length) return false;
  for (var i = 0; i < signature.length; i++) {
    if (data[offset + i] != signature[i]) return false;
  }
  return true;
}

bool _isGif(Uint8List data) =>
    _startsWith(data, const [71, 73, 70, 56, 55, 97]) ||
    _startsWith(data, const [71, 73, 70, 56, 57, 97]);

bool _isStaticImage(Uint8List data) =>
    _startsWith(data, const [137, 80, 78, 71, 13, 10, 26, 10]) ||
    _startsWith(data, const [255, 216, 255]) ||
    (_startsWith(data, const [82, 73, 70, 70]) &&
        _startsWith(data, const [87, 69, 66, 80], 8)) ||
    (_startsWith(data, const [102, 116, 121, 112], 4) &&
        const {
          'heic',
          'heix',
          'hevc',
          'hevx',
          'mif1',
          'msf1',
        }.any((brand) => _startsWith(data, brand.codeUnits, 8)));

class AvatarEditor extends StatefulWidget {
  final XFile initialFile;
  final AvatarPicker pick;
  final Future<void> Function(Uint8List) save;

  const AvatarEditor({
    super.key,
    required this.initialFile,
    required this.pick,
    required this.save,
  });

  @override
  State<AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<AvatarEditor> {
  Uint8List? preview;
  String? error;
  bool loading = true, saving = false;

  bool started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    load(widget.initialFile);
  }

  Future<void> load([XFile? initialFile]) async {
    if (initialFile == null) setState(() => loading = true);
    try {
      final file = initialFile ?? await widget.pick();
      if (file == null || !mounted) return;
      final data = await prepareAvatar(file, context.l10n);
      if (mounted) {
        setState(() {
          preview = data;
          error = null;
        });
      }
    } on ValidationError catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (e) {
      if (mounted) setState(() => error = pickerErrorMessage(e, context.l10n));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save() async {
    if (saving || loading || preview == null) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.save(preview!);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = context.l10n.avatarSaveFailed(context.l10n.errorText(e));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = loading || saving;
    return PopScope(
      canPop: !saving,
      child: AdaptiveDialog(
        title: Text(context.l10n.changeAvatar),
        content: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox.square(
                    dimension: 144,
                    child: preview == null
                        ? const ColoredBox(
                            color: chatSurface,
                            child: Icon(
                              Icons.person_outline,
                              size: 46,
                              color: muted,
                            ),
                          )
                        : Image.memory(
                            preview!,
                            key: const ValueKey('avatar-preview'),
                            fit: BoxFit.cover,
                            semanticLabel: context.l10n.avatarPreview,
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                if (preview != null)
                  Text(
                    _isGif(preview!)
                        ? context.l10n.gifPreview
                        : context.l10n.cropPreview,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                if (busy) ...[
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    semanticsLabel: saving
                        ? context.l10n.savingAvatar
                        : context.l10n.preparingAvatar,
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => load(),
            child: Text(context.l10n.chooseAnother),
          ),
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: busy || preview == null ? null : save,
            child: Text(saving ? context.l10n.saving : context.l10n.saveAvatar),
          ),
        ],
      ),
    );
  }
}
