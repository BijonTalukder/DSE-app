import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Navy surfaces with a green brand colour. Green and red also show price
/// direction; gold is for learning and rewards.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.card,
    required this.card2,
    required this.line,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.onAccent,
    required this.up,
    required this.upBg,
    required this.down,
    required this.downBg,
    required this.gold,
    required this.goldBg,
  });

  final Color bg, card, card2, line, ink, muted, faint, accent, onAccent;
  final Color up, upBg, down, downBg, gold, goldBg;

  static const dark = AppColors(
    bg: Color(0xFF0B1020),
    card: Color(0xFF141B2D),
    card2: Color(0xFF1C2540),
    line: Color(0xFF222C45),
    ink: Color(0xFFF2F5FB),
    muted: Color(0xFF9AA6C0),
    faint: Color(0xFF5C6885),
    accent: Color(0xFF19D37A),
    onAccent: Color(0xFF04210F),
    up: Color(0xFF19D37A),
    upBg: Color(0x1F19D37A),
    down: Color(0xFFFF5A6E),
    downBg: Color(0x1FFF5A6E),
    gold: Color(0xFFFFC457),
    goldBg: Color(0x1FFFC457),
  );

  static const light = AppColors(
    bg: Color(0xFFF3F6FB),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFE8EEF7),
    line: Color(0xFFDCE3F0),
    ink: Color(0xFF0B1020),
    muted: Color(0xFF56617A),
    faint: Color(0xFF9AA3B8),
    accent: Color(0xFF0B7A46),
    onAccent: Color(0xFFFFFFFF),
    up: Color(0xFF0B7A46),
    upBg: Color(0xFFDFF5E8),
    down: Color(0xFFC92A48),
    downBg: Color(0xFFFCE5E9),
    gold: Color(0xFF9A6414),
    goldBg: Color(0xFFFCF0D9),
  );

  /// Colour for a price move: green up, red down, muted flat.
  Color move(num? change) {
    if (change == null || change == 0) return muted;
    return change > 0 ? up : down;
  }

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: l(bg, other.bg),
      card: l(card, other.card),
      card2: l(card2, other.card2),
      line: l(line, other.line),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      faint: l(faint, other.faint),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      up: l(up, other.up),
      upBg: l(upBg, other.upBg),
      down: l(down, other.down),
      downBg: l(downBg, other.downBg),
      gold: l(gold, other.gold),
      goldBg: l(goldBg, other.goldBg),
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
}

/// Typography: Plus Jakarta Sans for numbers, Hind Siliguri for Bangla text.
class AppText {
  AppText._();

  static const String bn = 'HindSiliguri';
  static const String numFamily = 'PlusJakartaSans';

  /// Numeric style. The number font is variable, so the weight is also set
  /// on the `wght` axis; digits are tabular so columns line up.
  static TextStyle num(double size, {FontWeight weight = FontWeight.w600, Color? color, double? letterSpacing}) {
    return TextStyle(
      fontFamily: numFamily,
      fontFamilyFallback: const [bn],
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      fontFeatures: const [FontFeature.tabularFigures()],
      letterSpacing: letterSpacing ?? (size >= 24 ? -0.5 : 0),
      color: color,
      height: 1.15,
    );
  }
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppText.bn,
    fontFamilyFallback: const [AppText.numFamily],
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
    ).copyWith(
      primary: c.accent,
      onPrimary: c.onAccent,
      surface: c.bg,
      onSurface: c.ink,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.card,
      surfaceContainer: c.card,
      surfaceContainerHigh: c.card2,
      surfaceContainerHighest: c.card2,
      outline: c.line,
      outlineVariant: c.line,
      error: c.down,
      onSurfaceVariant: c.muted,
    ),
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
  );

  final text = base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink);

  return base.copyWith(
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 24),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 20),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 16),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, height: 1.5),
      bodySmall: text.bodySmall?.copyWith(fontSize: 12, color: c.muted, height: 1.45),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(fontFamily: AppText.bn, fontSize: 18, fontWeight: FontWeight.w600, color: c.ink),
    ),
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: c.line)),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: AppText.bn, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.ink,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        side: BorderSide(color: c.line),
        textStyle: const TextStyle(fontFamily: AppText.bn, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.ink,
        textStyle: const TextStyle(fontFamily: AppText.bn, fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: TextStyle(color: c.muted),
      labelStyle: TextStyle(color: c.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.ink, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.down)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.down, width: 1.5)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(fontFamily: AppText.bn, color: c.bg, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.faint,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.ink, linearTrackColor: c.card2),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
    }),
  );
}
