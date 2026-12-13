import 'package:material_ui/material_ui.dart';
import 'package:fixnum/fixnum.dart';

const green = Color(0xff07875b);
const ink = Color(0xff202a26);
const muted = Color(0xff68756d);

const railSurface = Color(0xffedf1ee);
const listSurface = Color(0xfffafbf9);
const chatSurface = Color(0xfff5f7f5);
const chromeLine = Color(0xffdde5df);
const mintSelection = Color(0xffdeeee5);
const outgoingSurface = Color(0xffdcefe2);

const _fontFallback = ['PingFang SC', 'Microsoft YaHei', 'sans-serif'];

ThemeData airimTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    primary: green,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: chromeLine,
  );
  final inputShape = OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: chromeLine),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamilyFallback: _fontFallback,
    colorScheme: scheme,
    scaffoldBackgroundColor: chatSurface,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 14, color: ink),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    dividerColor: chromeLine,
    dividerTheme: const DividerThemeData(color: chromeLine, thickness: 1),
    focusColor: green.withValues(alpha: .16),
    hoverColor: green.withValues(alpha: .07),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: chatSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: inputShape,
      enabledBorder: inputShape,
      focusedBorder: inputShape.copyWith(
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
      hintStyle: const TextStyle(color: muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: green,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        minimumSize: const Size(64, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: muted, iconSize: 20),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: const TextStyle(
        fontFamilyFallback: _fontFallback,
        fontSize: 19,
        color: ink,
        fontWeight: FontWeight.w600,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: chromeLine),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: const TextStyle(
        fontFamilyFallback: _fontFallback,
        color: Colors.white,
        fontSize: 12,
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  final double size;
  const Brand({super.key, this.size = 56});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: green,
      borderRadius: BorderRadius.circular(size * .25),
    ),
    child: Icon(Icons.forum_rounded, size: size * .53, color: Colors.white),
  );
}

class Avatar extends StatelessWidget {
  final String name;
  final String? url;
  final bool group;
  final double size;
  const Avatar(
    this.name, {
    super.key,
    this.group = false,
    this.size = 44,
    this.url,
  });
  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xffdcebe3),
      Color(0xffe5e8f4),
      Color(0xfff0e5d6),
      Color(0xffe5e0ee),
      Color(0xffdce9ed),
    ];
    final color = colors[name.runes.fold(0, (a, b) => a + b) % colors.length];
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: group
          ? Icon(
              Icons.people_alt_rounded,
              size: size * .48,
              color: const Color(0xff5a7665),
            )
          : Text(
              name.isEmpty ? '?' : name.characters.first,
              style: TextStyle(
                fontSize: size * .4,
                color: const Color(0xff496052),
                fontWeight: FontWeight.w600,
              ),
            ),
    );
    final uri = Uri.tryParse(url ?? '');
    if (!group &&
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.network(
          url!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }
    return fallback;
  }
}

String timeLabel(Int64 millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis.toInt());
  final now = DateTime.now();
  if (date.year != now.year || date.month != now.month || date.day != now.day) {
    return '${date.month}/${date.day}';
  }
  return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
