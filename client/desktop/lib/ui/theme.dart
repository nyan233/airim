import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'avatar_image.dart';
import 'proxy_scope.dart';

// Semantic colours mirror the two palettes in client/web/src/style.css.
class AirColors {
  final bool dark;
  const AirColors(this.dark);
  static const primary = Color(0xff079d74);
  static const unread = Color(0xfff56562);
  Color get surface => Color(dark ? 0xff202729 : 0xffffffff);
  Color get rail => Color(dark ? 0xff182021 : 0xfff1f5f4);
  Color get chat => Color(dark ? 0xff151c1d : 0xfff5f7f7);
  Color get ink => Color(dark ? 0xffecf3f1 : 0xff1a2426);
  Color get secondary => Color(dark ? 0xffb2bfbe : 0xff59656a);
  Color get muted => Color(dark ? 0xff9baba9 : 0xff717e83);
  Color get quiet => Color(dark ? 0xff91a2a1 : 0xff7a858b);
  Color get line => Color(dark ? 0xff323d3e : 0xffe8edec);
  Color get soft => Color(dark ? 0xff2c3537 : 0xfff3f5f6);
  Color get hover => Color(dark ? 0xff334141 : 0xffeef2f2);
  Color get brand => Color(dark ? 0xff5addad : 0xff07865f);
  Color get selected => Color(dark ? 0xff21463d : 0xffe0f4eb);
  Color get mint => Color(dark ? 0xff20483d : 0xffd5f0e6);
  Color get outgoing => Color(dark ? 0xff205d4c : 0xffccf4e0);
  Color get bubble => Color(dark ? 0xff283235 : 0xffffffff);
  Color get warning => Color(dark ? 0xff493922 : 0xfffff5df);
}

extension AirTheme on BuildContext {
  AirColors get air => AirColors(Theme.of(this).brightness == Brightness.dark);
}

// Use native families so Chinese text is available offline from first launch.
const _fontFallback = [
  'Microsoft YaHei UI',
  'PingFang SC',
  'Noto Sans SC',
  'Noto Sans CJK SC',
  'Microsoft YaHei',
  'Segoe UI Emoji',
  'Apple Color Emoji',
  'Noto Color Emoji',
  'sans-serif',
];

// Keep Latin and Chinese on one family on Windows so mixed runs share the
// same metrics and weights; Segoe UI has no CJK glyphs and falls back glyph by
// glyph to YaHei, which makes small regular Chinese text look thin.
String get _fontFamily => switch (defaultTargetPlatform) {
  TargetPlatform.windows => 'Microsoft YaHei UI',
  TargetPlatform.iOS || TargetPlatform.macOS => 'PingFang SC',
  _ => 'Noto Sans CJK SC',
};

ThemeData airimTheme({Brightness brightness = Brightness.light}) {
  final palette = AirColors(brightness == Brightness.dark);
  final green = palette.brand;
  final ink = palette.ink;
  final muted = palette.muted;
  final chromeLine = palette.line;
  final scheme = ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: green,
    primary: green,
    onPrimary: palette.dark ? palette.chat : Colors.white,
    surface: palette.surface,
    surfaceContainer: palette.surface,
    surfaceContainerLow: palette.soft,
    surfaceContainerHighest: palette.hover,
    surfaceTint: Colors.transparent,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: chromeLine,
  );
  final inputShape = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: chromeLine),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: _fontFamily,
    fontFamilyFallback: _fontFallback,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.chat,
    textTheme: TextTheme(
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        color: ink,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
    ),
    dividerColor: chromeLine,
    dividerTheme: DividerThemeData(color: chromeLine, thickness: 1),
    focusColor: green.withValues(alpha: .16),
    hoverColor: palette.hover,
    appBarTheme: AppBarTheme(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: ink,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: palette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: AirColors.unread,
      textColor: Colors.white,
      largeSize: 18,
      textStyle: TextStyle(
        fontFamily: _fontFamily,
        fontFamilyFallback: _fontFallback,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      height: 66,
      backgroundColor: palette.surface,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? green
              : palette.secondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: _fontFamily,
          fontFamilyFallback: _fontFallback,
          fontSize: 11,
          color: states.contains(WidgetState.selected)
              ? green
              : palette.secondary,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.soft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: inputShape,
      enabledBorder: inputShape,
      focusedBorder: inputShape.copyWith(
        borderSide: BorderSide(color: green, width: 1.5),
      ),
      hintStyle: TextStyle(color: muted, fontWeight: FontWeight.w400),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AirColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        minimumSize: const Size(64, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: palette.secondary,
        iconSize: 21,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: TextStyle(
        fontFamily: _fontFamily,
        fontFamilyFallback: _fontFallback,
        fontSize: 19,
        color: ink,
        fontWeight: FontWeight.w600,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: chromeLine),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: TextStyle(
        fontFamily: _fontFamily,
        fontFamilyFallback: _fontFallback,
        color: palette.surface,
        fontSize: 12,
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  final double size;
  const Brand({super.key, this.size = 56});
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/airim.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

class Avatar extends StatelessWidget {
  final String name;
  final Int64? userId;
  final bool cacheOnly;
  final String? url;
  final bool group;
  final double size;
  const Avatar(
    this.name, {
    super.key,
    this.userId,
    this.cacheOnly = false,
    this.group = false,
    this.size = 48,
    this.url,
  });

  // Share decodes across chat rows, profiles and cached notifications.
  static const cacheEdges = [128, 256, 512];

  static int edgeFor(num pixels) => cacheEdges.firstWhere(
    (edge) => edge >= pixels,
    orElse: () => cacheEdges.last,
  );
  static ResizeImage thumbnail(ImageProvider source, num pixels) {
    final edge = edgeFor(pixels);
    return ResizeImage(
      source,
      width: edge,
      height: edge,
      policy: ResizeImagePolicy.fit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * .2);
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: group ? const Color(0xff5778af) : const Color(0xff12896c),
        borderRadius: radius,
      ),
      child: ExcludeSemantics(
        child: Text(
          name.trim().characters.firstOrNull ?? '?',
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: size * .45,
            color: Colors.white,
            height: 1.15,
          ),
        ),
      ),
    );
    if (group || (userId == null && (url?.isEmpty ?? true))) return fallback;
    final images = ProxyScope.images(context);
    final pixels = size * MediaQuery.devicePixelRatioOf(context);
    if (images != null) {
      return ClipRRect(
        borderRadius: radius,
        child: SizedBox.square(
          dimension: size,
          child: AvatarPicture(
            repository: images,
            userId: userId?.toInt(),
            url: url,
            edge: edgeFor(pixels),
            fallback: cacheOnly
                ? Image.asset('assets/airim.png', width: size, height: size)
                : fallback,
            cacheOnly: cacheOnly,
          ),
        ),
      );
    }
    if (cacheOnly) return fallback;
    final uri = Uri.tryParse(url ?? '');
    if (!group &&
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https')) {
      final provider = ProxyScope.publicImage(context, url!, uri);
      if (provider == null) return fallback;
      return ClipRRect(
        borderRadius: radius,
        child: Image(
          image: thumbnail(provider, pixels),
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

double desktopBarHeight(double height) => height <= 750
    ? 62
    : height <= 860
    ? 68
    : height <= 950
    ? 72
    : 76;

String timeLabel(BuildContext context, Int64 millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis.toInt());
  final now = DateTime.now();
  if (date.year != now.year || date.month != now.month || date.day != now.day) {
    return DateFormat.Md(
      Localizations.localeOf(context).toString(),
    ).format(date);
  }
  return DateFormat.Hm(Localizations.localeOf(context).toString()).format(date);
}

String dateTimeLabel(BuildContext context, DateTime date) =>
    '${MaterialLocalizations.of(context).formatShortDate(date)} ${TimeOfDay.fromDateTime(date).format(context)}';
