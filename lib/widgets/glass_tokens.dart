import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Satu sumber konstanta untuk seluruh efek glass dan latar ambient aplikasi.
/// Ubah nilai di sini untuk menyetel transparansi, kilau, blur, atau performa.
abstract final class GlassTokens {
  /// Nonaktif secara default untuk sistem desain Toon Colourful (permukaan putih/pastel bersih + bayangan lembut).
  static const bool glassEnabled = false;

  static const int maxBackdropFiltersPerScreen = 4;
  static const double blurSigma = 22.0;

  static const Color ambientBaseLight = Color(0xFFF4F8FD);
  static const Color ambientBaseDark = Color(0xFF0D1526);

  static const Color ambientCircleTopLeft = Color(0xFF1565D8);
  static const Color ambientCircleMidRight = Color(0xFF5B9BFF);
  static const Color ambientCircleBottomLeft = Color(0xFF8CC8FF);

  static const double ambientOpacityLight = 0.08;
  static const double ambientOpacityDark = 0.14;

  static const double ambientSizeTopLeft = 350.0;
  static const double ambientSizeMidRight = 300.0;
  static const double ambientSizeBottomLeft = 330.0;

  // --- Fill Dasar GlassContainer ---
  static const double fillLight = 0.42;
  static const double fillDark = 0.08;

  /// Fill lebih pekat untuk bottom sheet dan kolom input form agar teks tajam.
  static const double fillDenseLight = 0.80;
  static const double fillDenseDark = 0.14;
  static const double denseDarkBackdropTint = 0.28;

  /// Fill khusus tombol melayang di atas header foto Detail Perjalanan/Destinasi.
  static const double photoButtonFill = 0.25;
  static const double photoButtonBorder = 0.38;

  // --- Kilau Tepi (LinearGradient kiri-atas -> kanan-bawah di atas fill dasar) ---
  static const double sheenLightStart = 0.55;
  static const double sheenLightEnd = 0.15;

  /// Pada Dark Mode kilau dijaga tipis agar permukaan tetap gelap dan kontras
  /// teks (`onSurface` & `onSurfaceVariant`) selalu >= 4.5:1 di atas ambient.
  static const double sheenDarkStart = 0.025;
  static const double sheenDarkEnd = 0.01;
  static const double sheenDenseDarkStart = 0.015;
  static const double sheenDenseDarkEnd = 0.00;

  // --- Border & Bayangan ---
  static const double borderWidth = 1.0;
  static const double borderLight = 0.70;
  static const double borderDark = 0.18;

  static const double shadowOpacity = 0.06;
  static const double shadowBlur = 24.0;
  static const Offset shadowOffset = Offset(0, 8);

  /// Menghitung warna komposit terburuk (tepat di pusat lingkaran ambient +
  /// seluruh lapisan fill glass) untuk verifikasi kontras WCAG >= 4.5:1.
  static Color worstCaseSurfaceColor({
    required bool isDark,
    required Color ambientCircleColor,
    bool dense = false,
  }) {
    final base = isDark ? ambientBaseDark : ambientBaseLight;
    final ambientAlpha = isDark ? ambientOpacityDark : ambientOpacityLight;
    var afterAmbient = Color.alphaBlend(
      ambientCircleColor.withValues(alpha: ambientAlpha),
      base,
    );
    if (dense && isDark) {
      afterAmbient = Color.alphaBlend(
        ambientBaseDark.withValues(alpha: denseDarkBackdropTint),
        afterAmbient,
      );
    }
    final fillAlpha = dense
        ? (isDark ? fillDenseDark : fillDenseLight)
        : (isDark ? fillDark : fillLight);
    final afterFill = Color.alphaBlend(
      Colors.white.withValues(alpha: fillAlpha),
      afterAmbient,
    );
    // Untuk light mode, latar tergelap (terburuk bagi teks gelap) berada di ujung
    // kilau terendah (sheenLightEnd). Untuk dark mode, latar paling terang
    // (terburuk bagi teks terang) berada di ujung kilau tertinggi (sheenDarkStart).
    final worstSheen = isDark
        ? (dense ? sheenDenseDarkStart : sheenDarkStart)
        : sheenLightEnd;
    return Color.alphaBlend(
      Colors.white.withValues(alpha: worstSheen),
      afterFill,
    );
  }

  /// Rasio kontras WCAG 2.1 antara dua warna solid (1.0 .. 21.0).
  static double contrastRatio(Color foreground, Color background) {
    final l1 = foreground.computeLuminance();
    final l2 = background.computeLuminance();
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }
}

/// Latar belakang tetap (tidak ikut scroll) dengan 3 lingkaran RadialGradient
/// ringan tanpa blur agar permukaan glass di atasnya terlihat jelas dan jernih.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? GlassTokens.ambientBaseDark : GlassTokens.ambientBaseLight;

    if (!GlassTokens.glassEnabled) {
      return ColoredBox(
        color: baseColor,
        child: child ?? const SizedBox.expand(),
      );
    }

    final centerAlpha =
        isDark ? GlassTokens.ambientOpacityDark : GlassTokens.ambientOpacityLight;

    final bg = RepaintBoundary(
      child: IgnorePointer(
        child: ColoredBox(
          color: baseColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: -90,
                top: -70,
                width: GlassTokens.ambientSizeTopLeft,
                height: GlassTokens.ambientSizeTopLeft,
                child: _RadialOrb(
                  color: GlassTokens.ambientCircleTopLeft,
                  centerOpacity: centerAlpha,
                ),
              ),
              Align(
                alignment: const Alignment(1.35, -0.05),
                child: SizedBox(
                  width: GlassTokens.ambientSizeMidRight,
                  height: GlassTokens.ambientSizeMidRight,
                  child: _RadialOrb(
                    color: GlassTokens.ambientCircleMidRight,
                    centerOpacity: centerAlpha,
                  ),
                ),
              ),
              Positioned(
                left: -80,
                bottom: -60,
                width: GlassTokens.ambientSizeBottomLeft,
                height: GlassTokens.ambientSizeBottomLeft,
                child: _RadialOrb(
                  color: GlassTokens.ambientCircleBottomLeft,
                  centerOpacity: centerAlpha,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (child == null) return bg;
    return BackdropGroup(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: bg),
          child!,
        ],
      ),
    );
  }
}

class _RadialOrb extends StatelessWidget {
  const _RadialOrb({
    required this.color,
    required this.centerOpacity,
  });

  final Color color;
  final double centerOpacity;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: centerOpacity),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 1.0],
        ),
      ),
    );
  }
}

/// Kontainer kaca standar aplikasi:
/// - `RepaintBoundary` -> `ClipRRect` -> `BackdropFilter.grouped` (sigma 22)
/// - Fill dasar putih + kilau tepi `LinearGradient` + border 1px + 1 bayangan lembut
/// - Otomatis fallback ke permukaan tonal solid saat `GlassTokens.glassEnabled == false`.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.dense = false,
    this.enableBlur = true,
    this.showShadow = true,
    this.enabledOverride,
    this.backgroundColor,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool dense;
  final bool enableBlur;
  final bool showShadow;
  final bool? enabledOverride;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final useGlass = enabledOverride ?? GlassTokens.glassEnabled;

    if (!useGlass) {
      final fallbackBg = backgroundColor ??
          (dense ? scheme.surfaceContainerHigh : scheme.surfaceContainer);
      final borderCol = isDark
          ? const Color(0xFF243656)
          : const Color(0xFFD6E4F5);
      return Container(
        decoration: BoxDecoration(
          color: fallbackBg,
          borderRadius: borderRadius,
          boxShadow: showShadow && !isDark
              ? [
                  BoxShadow(
                    color: const Color(0xFF0F1D3A).withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
          border: Border.all(
            color: borderCol,
            width: 1.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Material(
            type: MaterialType.transparency,
            child: padding != null
                ? Padding(padding: padding!, child: child)
                : child,
          ),
        ),
      );
    }

    final baseAlpha = dense
        ? (isDark ? GlassTokens.fillDenseDark : GlassTokens.fillDenseLight)
        : (isDark ? GlassTokens.fillDark : GlassTokens.fillLight);
    final sheenStart = isDark
        ? (dense
            ? GlassTokens.sheenDenseDarkStart
            : GlassTokens.sheenDarkStart)
        : GlassTokens.sheenLightStart;
    final sheenEnd = isDark
        ? (dense ? GlassTokens.sheenDenseDarkEnd : GlassTokens.sheenDarkEnd)
        : GlassTokens.sheenLightEnd;
    final borderAlpha =
        isDark ? GlassTokens.borderDark : GlassTokens.borderLight;

    final baseFillColor = (dense && isDark)
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: baseAlpha),
            GlassTokens.ambientBaseDark
                .withValues(alpha: GlassTokens.denseDarkBackdropTint),
          )
        : Colors.white.withValues(alpha: baseAlpha);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: baseFillColor,
        borderRadius: borderRadius,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: sheenStart),
              Colors.white.withValues(alpha: sheenEnd),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: borderAlpha),
            width: GlassTokens.borderWidth,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child:
              padding != null ? Padding(padding: padding!, child: child) : child,
        ),
      ),
    );

    if (enableBlur) {
      surface = BackdropFilter.grouped(
        filter: ImageFilter.blur(
          sigmaX: GlassTokens.blurSigma,
          sigmaY: GlassTokens.blurSigma,
        ),
        child: surface,
      );
    }

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: showShadow
              ? [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: GlassTokens.shadowOpacity),
                    blurRadius: GlassTokens.shadowBlur,
                    offset: GlassTokens.shadowOffset,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: surface,
        ),
      ),
    );
  }
}
