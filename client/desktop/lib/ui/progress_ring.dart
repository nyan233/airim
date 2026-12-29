import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'theme.dart';

/// A null value means the operation has no measured progress yet.
class ProgressRing extends StatelessWidget {
  final String label;
  final double? value;
  final bool onImage;

  const ProgressRing({
    super.key,
    required this.label,
    this.value,
    this.onImage = false,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final color = onImage
        ? Colors.white
        : Theme.of(context).colorScheme.primary;
    final size = onImage ? 44.0 : 20.0;
    final fraction = value?.clamp(0.0, 1.0);
    final percent = fraction == null ? null : '${(fraction * 100).floor()}%';

    Widget ring(double? fill) => CircularProgressIndicator(
      value: fill,
      color: color,
      backgroundColor: color.withValues(alpha: onImage ? .3 : .16),
      strokeWidth: onImage ? 3.5 : 2.5,
      strokeCap: StrokeCap.round,
      trackGap: 0,
      padding: EdgeInsets.zero,
      semanticsLabel: label,
      semanticsValue: percent,
    );

    final indicator = SizedBox.square(
      dimension: size,
      child: fraction != null
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction),
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              builder: (_, fill, _) => ring(fill),
            )
          : reduced
          ? Icon(
              Icons.pending_outlined,
              color: color,
              size: size,
              semanticLabel: label,
            )
          : ring(null),
    );
    // List rows and dialog content may force their children to full width.
    if (!onImage) {
      return Center(widthFactor: 1, heightFactor: 1, child: indicator);
    }
    return IgnorePointer(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xa6000000),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                indicator,
                if (percent != null)
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 32,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          percent,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class UploadRing extends StatefulWidget {
  final double? value;
  final bool onImage, mobile;
  final VoidCallback cancel;
  const UploadRing({
    super.key,
    required this.value,
    required this.onImage,
    required this.mobile,
    required this.cancel,
  });
  @override
  State<UploadRing> createState() => _UploadRingState();
}

class _UploadRingState extends State<UploadRing> {
  bool hover = false, focus = false;
  @override
  Widget build(BuildContext context) {
    final image = widget.onImage;
    final size = image ? 52.0 : 44.0;
    final active = hover || focus;
    final base = image ? Colors.white : context.air.brand;
    final value = widget.value?.clamp(0.0, 1.0);
    final reduced = MediaQuery.disableAnimationsOf(context);
    Widget arc(double? fill) => CircularProgressIndicator(
      value: fill,
      strokeWidth: 2.6,
      strokeCap: StrokeCap.round,
      trackGap: 0,
      color: base.withValues(alpha: image ? .82 : .72),
      backgroundColor: base.withValues(alpha: image ? .20 : .14),
    );
    return Semantics(
      button: true,
      label: context.l10n.cancelUpload,
      value: value == null
          ? context.l10n.uploadProgress
          : '${(value * 100).floor()}%',
      onTap: widget.cancel,
      child: ExcludeSemantics(
        child: Tooltip(
          message: context.l10n.cancelUpload,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.cancel,
              onHover: (v) => setState(() => hover = v),
              onFocusChange: (v) => setState(() => focus = v),
              child: Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: image
                      ? Colors.black.withValues(alpha: active ? .34 : .18)
                      : base.withValues(alpha: .04),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: value == null
                          ? (reduced
                                ? Icon(Icons.pending_outlined, color: base)
                                : arc(null))
                          : TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: value),
                              duration: reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                              builder: (_, v, _) => arc(v),
                            ),
                    ),
                    if (active || widget.mobile)
                      Icon(
                        Icons.close,
                        size: 17,
                        color: base,
                        shadows: image ? const [Shadow(blurRadius: 3)] : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
