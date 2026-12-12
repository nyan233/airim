import 'package:material_ui/material_ui.dart';
import 'package:fixnum/fixnum.dart';

const green = Color(0xff07a85d);
const ink = Color(0xff242827);
const muted = Color(0xff929895);

ThemeData airimTheme() => ThemeData(
  useMaterial3: true,
  fontFamilyFallback: const ['PingFang SC', 'Microsoft YaHei', 'sans-serif'],
  colorScheme: ColorScheme.fromSeed(
    seedColor: green,
    primary: green,
    surface: Colors.white,
  ),
  scaffoldBackgroundColor: const Color(0xfff5f6f5),
  textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 14, color: ink)),
  dividerColor: const Color(0xffe6e8e6),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xfff1f3f1),
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: green,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
    ),
  ),
);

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
