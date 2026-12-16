import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'adaptive_dialog.dart';
import 'platform_media.dart';
import 'theme.dart';
import '../l10n/strings.dart';

const _maxSourceBytes = 20 * 1024 * 1024;
const _avatarSize = 512;
const _maxGifBytes = 5 * 1024 * 1024;
const _maxGifEdge = 1024;
const _maxGifFrames = 500;
const _maxGifPixels = 32 * 1024 * 1024;

typedef AvatarPicker = Future<XFile?> Function();

Future<XFile?> pickAvatarFile() => openFile(
  acceptedTypeGroups: const [
    XTypeGroup(
      label: '头像图片',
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
  if (!usesMobileMediaPicker) return pickAvatarFile();
  final source = await chooseMediaSource(
    context,
    albumLabel: '从相册选择图片',
    filesLabel: '从文件选择图片或 GIF',
    useRootNavigator: false,
  );
  if (!context.mounted) return null;
  return switch (source) {
    MediaSource.album => ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    ),
    MediaSource.files => pickAvatarFile(),
    null => null,
  };
}

Future<Uint8List> prepareAvatar(XFile file) async {
  if (await file.length() > _maxSourceBytes) {
    throw const FormatException('请选择 20 MB 以内的图片。');
  }
  final bytes = BytesBuilder(copy: false);
  await for (final block in file.openRead()) {
    bytes.add(block);
    if (bytes.length > _maxSourceBytes) {
      throw const FormatException('请选择 20 MB 以内的图片。');
    }
  }
  final source = bytes.takeBytes();
  final gif = _isGif(source);
  if (!gif && !_isStaticImage(source)) {
    throw const FormatException('请选择 PNG、JPEG、WebP、HEIC 或 GIF 图片。');
  }

  if (gif && source.length > _maxGifBytes) {
    throw const FormatException('请选择 5 MB 以内的 GIF。');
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
        throw const FormatException('GIF 的宽和高均不能超过 1024 像素。');
      }
      codec = await descriptor.instantiateCodec();
      final frames = codec.frameCount;
      if (frames < 1 ||
          frames > _maxGifFrames ||
          descriptor.width * descriptor.height * frames > _maxGifPixels) {
        throw const FormatException('GIF 帧数过多或画面过大，请选择更小的动图。');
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
      throw const FormatException('图片分辨率过高，请先缩小图片。');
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
    if (png == null) throw const FormatException('无法生成头像，请更换图片。');
    return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('无法读取图片，请更换图片。');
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

  @override
  void initState() {
    super.initState();
    load(widget.initialFile);
  }

  Future<void> load([XFile? initialFile]) async {
    if (initialFile == null) setState(() => loading = true);
    try {
      final file = initialFile ?? await widget.pick();
      if (file == null || !mounted) return;
      final data = await prepareAvatar(file);
      if (mounted) {
        setState(() {
          preview = data;
          error = null;
        });
      }
    } on FormatException catch (e) {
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
          error = '头像保存失败：$e';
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
        title: const Text('更换头像'),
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
                            semanticLabel: '新头像预览',
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                if (preview != null)
                  Text(
                    _isGif(preview!) ? '保留完整 GIF，头像将居中显示。' : '图片将居中裁成正方形。',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                if (busy) ...[
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    semanticsLabel: saving ? '正在保存头像' : '正在准备头像',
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
            child: const Text('换一张'),
          ),
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: busy || preview == null ? null : save,
            child: Text(saving ? '正在保存…' : '保存头像'),
          ),
        ],
      ),
    );
  }
}
