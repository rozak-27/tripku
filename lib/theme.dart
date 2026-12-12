import 'package:flutter/material.dart';

/// Warna semantik & pastel dari sistem desain Toon Colourful.
@immutable
class StitchSemanticColors extends ThemeExtension<StitchSemanticColors> {
  const StitchSemanticColors({
    required this.statusSafe,
    required this.onStatusSafe,
    required this.statusWarning,
    required this.onStatusWarning,
    required this.inkPill,
    required this.onInkPill,
    required this.pastelBlue,
    required this.pastelMint,
    required this.pastelPeach,
    required this.pastelPurple,
    required this.pastelRose,
  });

  final Color statusSafe;
  final Color onStatusSafe;
  final Color statusWarning;
  final Color onStatusWarning;
  final Color inkPill;
  final Color onInkPill;
  final Color pastelBlue;
  final Color pastelMint;
  final Color pastelPeach;
  final Color pastelPurple;
  final Color pastelRose;

  static const light = StitchSemanticColors(
    statusSafe: Color(0xFF58CC02),
    onStatusSafe: Color(0xFFFFFFFF),
    statusWarning: Color(0xFFFF9600),
    onStatusWarning: Color(0xFFFFFFFF),
    inkPill: Color(0xFF3C3C3C),
    onInkPill: Color(0xFFFFFFFF),
    pastelBlue: Color(0xFFDDF4FF),
    pastelMint: Color(0xFFE5FAD2),
    pastelPeach: Color(0xFFFFF2CC),
    pastelPurple: Color(0xFFF3E5FF),
    pastelRose: Color(0xFFFFE5E5),
  );

  static const dark = StitchSemanticColors(
    statusSafe: Color(0xFF58CC02),
    onStatusSafe: Color(0xFF0D1526),
    statusWarning: Color(0xFFFF9600),
    onStatusWarning: Color(0xFF0D1526),
    inkPill: Color(0xFFF4F8FD),
    onInkPill: Color(0xFF0D1526),
    pastelBlue: Color(0xFF15344D),
    pastelMint: Color(0xFF1B3A18),
    pastelPeach: Color(0xFF3D2E10),
    pastelPurple: Color(0xFF321E4A),
    pastelRose: Color(0xFF421A20),
  );

  @override
  StitchSemanticColors copyWith({
    Color? statusSafe,
    Color? onStatusSafe,
    Color? statusWarning,
    Color? onStatusWarning,
    Color? inkPill,
    Color? onInkPill,
    Color? pastelBlue,
    Color? pastelMint,
    Color? pastelPeach,
    Color? pastelPurple,
    Color? pastelRose,
  }) {
    return StitchSemanticColors(
      statusSafe: statusSafe ?? this.statusSafe,
      onStatusSafe: onStatusSafe ?? this.onStatusSafe,
      statusWarning: statusWarning ?? this.statusWarning,
      onStatusWarning: onStatusWarning ?? this.onStatusWarning,
      inkPill: inkPill ?? this.inkPill,
      onInkPill: onInkPill ?? this.onInkPill,
      pastelBlue: pastelBlue ?? this.pastelBlue,
      pastelMint: pastelMint ?? this.pastelMint,
      pastelPeach: pastelPeach ?? this.pastelPeach,
      pastelPurple: pastelPurple ?? this.pastelPurple,
      pastelRose: pastelRose ?? this.pastelRose,
    );
  }

  @override
  StitchSemanticColors lerp(
      covariant ThemeExtension<StitchSemanticColors>? other, double t) {
    if (other is! StitchSemanticColors) return this;
    return StitchSemanticColors(
      statusSafe: Color.lerp(statusSafe, other.statusSafe, t)!,
      onStatusSafe: Color.lerp(onStatusSafe, other.onStatusSafe, t)!,
      statusWarning: Color.lerp(statusWarning, other.statusWarning, t)!,
      onStatusWarning: Color.lerp(onStatusWarning, other.onStatusWarning, t)!,
      inkPill: Color.lerp(inkPill, other.inkPill, t)!,
      onInkPill: Color.lerp(onInkPill, other.onInkPill, t)!,
      pastelBlue: Color.lerp(pastelBlue, other.pastelBlue, t)!,
      pastelMint: Color.lerp(pastelMint, other.pastelMint, t)!,
      pastelPeach: Color.lerp(pastelPeach, other.pastelPeach, t)!,
      pastelPurple: Color.lerp(pastelPurple, other.pastelPurple, t)!,
      pastelRose: Color.lerp(pastelRose, other.pastelRose, t)!,
    );
  }
}

class AppTheme {
  static const fontFamily = 'Nunito';

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1CB0F6),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDDF4FF),
    onPrimaryContainer: Color(0xFF1477A8),
    secondary: Color(0xFF58CC02),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE5FAD2),
    onSecondaryContainer: Color(0xFF3B8500),
    tertiary: Color(0xFFCE82FF),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFF3E5FF),
    onTertiaryContainer: Color(0xFF7B32B3),
    error: Color(0xFFFF4B4B),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFE5E5),
    onErrorContainer: Color(0xFFB91C1C),
    surface: Color(0xFFF7F9FC),
    onSurface: Color(0xFF2B3445),
    surfaceDim: Color(0xFFEDF2F7),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF7F9FC),
    surfaceContainer: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFF0F4F9),
    surfaceContainerHighest: Color(0xFFE5E9F0),
    onSurfaceVariant: Color(0xFF5E6B80),
    outline: Color(0xFFAFAFAF),
    outlineVariant: Color(0xFFE5E5E5),
    shadow: Color(0xFF0F1D3A),
    scrim: Color(0xFF0F1D3A),
    inverseSurface: Color(0xFF2B3445),
    onInverseSurface: Color(0xFFFFFFFF),
    inversePrimary: Color(0xFF84D8FF),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF5B9BFF),
    onPrimary: Color(0xFF0D1526),
    primaryContainer: Color(0xFF182C4D),
    onPrimaryContainer: Color(0xFFE8F2FF),
    secondary: Color(0xFF8CC8FF),
    onSecondary: Color(0xFF0D1526),
    secondaryContainer: Color(0xFF1D355C),
    onSecondaryContainer: Color(0xFFE8F2FF),
    tertiary: Color(0xFF7CC4FA),
    onTertiary: Color(0xFF0D1526),
    tertiaryContainer: Color(0xFF182C4D),
    onTertiaryContainer: Color(0xFFE8F2FF),
    error: Color(0xFFF87171),
    onError: Color(0xFF0D1526),
    errorContainer: Color(0xFF3A1A20),
    onErrorContainer: Color(0xFFFEE8E8),
    surface: Color(0xFF0D1526),
    onSurface: Color(0xFFF4F8FD),
    surfaceDim: Color(0xFF090F1C),
    surfaceBright: Color(0xFF142038),
    surfaceContainerLowest: Color(0xFF111B30),
    surfaceContainerLow: Color(0xFF111B30),
    surfaceContainer: Color(0xFF142038),
    surfaceContainerHigh: Color(0xFF1B2B4A),
    surfaceContainerHighest: Color(0xFF243656),
    onSurfaceVariant: Color(0xFFA7B8D4),
    outline: Color(0xFF6B80A3),
    outlineVariant: Color(0xFF243656),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF4F8FD),
    onInverseSurface: Color(0xFF0D1526),
    inversePrimary: Color(0xFF1565D8),
  );

  static ThemeData get light => _build(_lightScheme, StitchSemanticColors.light);
  static ThemeData get dark => _build(_darkScheme, StitchSemanticColors.dark);

  static ThemeData _build(
      ColorScheme scheme, StitchSemanticColors semanticColors) {
    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 30,
        height: 38 / 30,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w700,
        color: scheme.onSurfaceVariant,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w700,
        color: scheme.onSurfaceVariant,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: scheme.onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w700,
        color: scheme.onSurfaceVariant,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      extensions: [semanticColors],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: scheme.outlineVariant, width: 1.5),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
