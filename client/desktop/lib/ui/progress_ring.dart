import 'package:material_ui/material_ui.dart';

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
