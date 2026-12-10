import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ilovaning barcha ranglari. Bitta urg'u rangi, qolgani neytral.
/// Gradient yo'q, soya yo'q: faqat tekis yuzalar va ingichka chiziqlar.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.surface,
    required this.fill,
    required this.label,
    required this.secondary,
    required this.tertiary,
    required this.separator,
    required this.accent,
    required this.accentSoft,
    required this.danger,
    required this.dangerSoft,
    required this.onAccent,
  });

  final Color bg; // sahifa foni
  final Color surface; // kartalar
  final Color fill; // tugmalar, input fon
  final Color label; // asosiy matn
  final Color secondary; // ikkinchi darajali matn
  final Color tertiary; // o'chiq holat
  final Color separator; // ingichka chiziq
  final Color accent; // yagona urg'u rangi
  final Color accentSoft; // urg'u fon
  final Color danger;
  final Color dangerSoft;
  final Color onAccent;

  static const light = Palette(
    bg: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    fill: Color(0xFFE9E9EE),
    label: Color(0xFF111113),
    secondary: Color(0xFF86868B),
    tertiary: Color(0xFFC4C4C9),
    separator: Color(0xFFDCDCE0),
    accent: Color(0xFF1F7A57),
    accentSoft: Color(0xFFE3F1EA),
    danger: Color(0xFFD93025),
    dangerSoft: Color(0xFFFBE7E5),
    onAccent: Color(0xFFFFFFFF),
  );

  static const dark = Palette(
    bg: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    fill: Color(0xFF2C2C2E),
    label: Color(0xFFF5F5F7),
    secondary: Color(0xFF8E8E93),
    tertiary: Color(0xFF48484A),
    separator: Color(0xFF38383A),
    accent: Color(0xFF3DBE8B),
    accentSoft: Color(0xFF15291F),
    danger: Color(0xFFFF5A4F),
    dangerSoft: Color(0xFF2E1715),
    onAccent: Color(0xFF00170D),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      fill: l(fill, other.fill),
      label: l(label, other.label),
      secondary: l(secondary, other.secondary),
      tertiary: l(tertiary, other.tertiary),
      separator: l(separator, other.separator),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      danger: l(danger, other.danger),
      dangerSoft: l(dangerSoft, other.dangerSoft),
      onAccent: l(onAccent, other.onAccent),
    );
  }
}

/// iOS shkalasiga yaqin matn o'lchamlari.
class T {
  static TextStyle _base(
    double size,
    FontWeight w,
    double ls, [
    double h = 1.25,
  ]) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: w,
    letterSpacing: ls,
    height: h,
  );

  static final largeTitle = _base(32, FontWeight.w700, -0.8, 1.15);
  static final title = _base(22, FontWeight.w700, -0.4);
  static final headline = _base(17, FontWeight.w600, -0.3);
  static final body = _base(17, FontWeight.w400, -0.3);
  static final callout = _base(15, FontWeight.w400, -0.2);
  static final subhead = _base(15, FontWeight.w500, -0.2);
  static final footnote = _base(13, FontWeight.w400, -0.05);
  static final caption = _base(12, FontWeight.w500, 0);
  static final sectionHeader = _base(13, FontWeight.w500, 0.1);
  static final number = _base(40, FontWeight.w700, -1.2, 1.0);
}

extension ThemeX on BuildContext {
  Palette get c => Theme.of(this).extension<Palette>()!;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final base = ThemeData(
    brightness: b,
    useMaterial3: true,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: b,
      primary: p.accent,
      onPrimary: p.onAccent,
      surface: p.surface,
      error: p.danger,
    ),
    extensions: [p],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
  final text = GoogleFonts.interTextTheme(
    base.textTheme,
  ).apply(bodyColor: p.label, displayColor: p.label);
  return base.copyWith(
    textTheme: text,
    dividerColor: p.separator,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.accent.withValues(alpha: 0.25),
      selectionHandleColor: p.accent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.label,
      contentTextStyle: T.subhead.copyWith(color: p.bg),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: p.accent,
      titleTextStyle: T.headline.copyWith(color: p.label, fontSize: 18),
      leadingWidth: 56,
      systemOverlayStyle: b == Brightness.dark
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
            )
          : SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
            ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.accent : p.fill,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      thumbIcon: WidgetStateProperty.all(const Icon(null)),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}
