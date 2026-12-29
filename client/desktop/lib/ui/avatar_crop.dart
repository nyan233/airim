import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'theme.dart';

const _outputEdge = 1024;
const _maxZoom = 4.0;

/// Keep the crop in source pixels so resizing the window never changes it.
class AvatarCrop {
  final ui.Image image;
  final bool banner;
  double get ratio => banner ? 2.5 : 1;
  late final double _edge = math.min(
    image.width.toDouble(),
    image.height * ratio,
  );
  late Rect rect;
  double get zoom => _edge / rect.width;

  AvatarCrop(this.image, {this.banner = false}) {
    reset();
  }

  void reset() {
    rect = Rect.fromLTWH(
      (image.width - _edge) / 2,
      (image.height - _edge / ratio) / 2,
      _edge,
      _edge / ratio,
    );
  }

  // Focal coordinates are fractions of the crop, from top left to bottom right.
  void adjust(
    double scale, {
    Offset focal = const Offset(.5, .5),
    Offset delta = Offset.zero,
  }) {
    final side = _edge / scale.clamp(1.0, _maxZoom);
    final origin =
        rect.topLeft +
        (focal - delta).scale(rect.width, rect.height) -
        focal.scale(side, side / ratio);
    rect = Rect.fromLTWH(
      origin.dx.clamp(0.0, image.width - side),
      origin.dy.clamp(0.0, image.height - side / ratio),
      side,
      side / ratio,
    );
  }

  Future<Uint8List> encode(AppLocalizations l10n) async {
    final recorder = ui.PictureRecorder();
    final width = banner ? 1500 : _outputEdge;
    final height = banner ? 600 : _outputEdge;
    _CropPainter(
      image,
      rect,
    ).paint(ui.Canvas(recorder), Size(width.toDouble(), height.toDouble()));
    final picture = recorder.endRecording();
    ui.Image? result;
    try {
      result = await picture.toImage(width, height);
      final png = await result.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw ValidationError(l10n.avatarEncode);
      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      result?.dispose();
      picture.dispose();
    }
  }

  void dispose() => image.dispose();
}

class _CropPainter extends CustomPainter {
  final ui.Image image;
  final Rect rect;
  const _CropPainter(this.image, this.rect);

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    // The public preview is a JPEG. Show the same matte for transparent PNGs.
    canvas.drawRect(bounds, Paint()..color = Colors.white);
    canvas.drawImageRect(
      image,
      rect,
      bounds,
      Paint()
        ..filterQuality = rect.width > size.width
            ? FilterQuality.medium
            : FilterQuality.high,
    );
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      image != old.image || rect != old.rect;
}

class AvatarCropView extends StatefulWidget {
  final AvatarCrop crop;
  final double edge;
  final bool enabled;
  const AvatarCropView({
    super.key,
    required this.crop,
    required this.edge,
    required this.enabled,
  });

  @override
  State<AvatarCropView> createState() => _AvatarCropViewState();
}

class _AvatarCropViewState extends State<AvatarCropView> {
  double startZoom = 1;

  Widget preview(BuildContext context, BoxConstraints constraints) {
    final crop = widget.crop;
    final edge = constraints.maxWidth;
    Offset normalized(Offset value) => value.scale(1 / edge, crop.ratio / edge);
    void onScroll(PointerSignalEvent event) {
      if (event is! PointerScrollEvent) return;
      GestureBinding.instance.pointerSignalResolver.register(event, (_) {
        setState(
          () => crop.adjust(
            crop.zoom - event.scrollDelta.dy / 400,
            focal: normalized(event.localPosition),
          ),
        );
      });
    }

    void onScale(ScaleUpdateDetails d) {
      setState(
        () => crop.adjust(
          startZoom * d.scale,
          focal: normalized(d.localFocalPoint),
          delta: normalized(d.focalPointDelta),
        ),
      );
    }

    return Semantics(
      label: crop.banner
          ? context.l10n.profileBackground
          : context.l10n.avatarPreview,
      image: true,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.move
            : SystemMouseCursors.basic,
        child: Listener(
          onPointerSignal: widget.enabled ? onScroll : null,
          child: GestureDetector(
            key: const ValueKey('avatar-preview'),
            behavior: HitTestBehavior.opaque,
            onScaleStart: (_) => startZoom = crop.zoom,
            onScaleUpdate: widget.enabled ? onScale : null,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black12),
              ),
              child: CustomPaint(painter: _CropPainter(crop.image, crop.rect)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final crop = widget.crop;
    final zoom = crop.zoom.clamp(1.0, _maxZoom);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.edge,
          child: AspectRatio(
            aspectRatio: crop.ratio,
            child: LayoutBuilder(builder: preview),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          context.l10n.cropPreview,
          textAlign: TextAlign.center,
          style: TextStyle(color: context.air.muted, fontSize: 12),
        ),
        Row(
          children: [
            Icon(Icons.zoom_in, color: context.air.muted, size: 20),
            Expanded(
              child: Semantics(
                label: crop.banner
                    ? context.l10n.backgroundZoom
                    : context.l10n.avatarZoom,
                child: Slider(
                  value: zoom,
                  min: 1,
                  max: _maxZoom,
                  semanticFormatterCallback: (value) =>
                      '${(value * 100).round()}%',
                  onChanged: !widget.enabled
                      ? null
                      : (value) => setState(() => crop.adjust(value)),
                ),
              ),
            ),
            Text(
              '${zoom.toStringAsFixed(1)}×',
              style: const TextStyle(fontSize: 13),
            ),
            TextButton(
              onPressed: !widget.enabled ? null : () => setState(crop.reset),
              child: Text(context.l10n.resetCrop),
            ),
          ],
        ),
      ],
    );
  }
}
