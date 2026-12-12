import 'package:flutter/material.dart';

/// Satu file konstanta untuk menyetel warna, ukuran, tata letak,
/// dan seluruh durasi animasi splash screen Tripku.
abstract final class SplashTokens {
  // --- Warna & Identitas ---
  static const Color brandBlue = Color(0xFF1CB0F6);
  static const Color onBrandBlue = Color(0xFFFFFFFF);
  static const Color onLightSurface = brandBlue;
  static const String appWordmark = 'tripku';
  static const String wordmarkFontFamily = 'Nunito';
  static const String logoHeroTag = 'tripku_logo_hero';

  // --- Tata letak (identik antara splash native & frame pertama Flutter) ---
  /// Ukuran kotak LogoMark di tengah layar splash (px logis).
  static const double splashLogoSize = 144.0;

  /// Ukuran font wordmark di bagian bawah splash.
  static const double wordmarkFontSize = 26.0;
  static const double wordmarkLetterSpacing = -0.5;

  /// Jarak wordmark dari tepi bawah area aman (identik dengan branding_bottom_padding native).
  static const double wordmarkBottomPadding = 48.0;

  /// Jarak gerak animasi.
  static const double pinDropDistance = 24.0;
  static const double wordmarkRiseDistance = 8.0;

  // --- Durasi utama (total maksimal 1,5 detik) ---
  static const Duration totalDuration = Duration(milliseconds: 1500);

  /// Durasi tampilan statis saat pengaturan sistem "kurangi animasi" aktif.
  static const Duration reducedMotionDuration = Duration(milliseconds: 400);

  // --- Rentang fase animasi (dalam milidetik dari 0..totalDuration) ---
  /// Fase 1 (0–500ms): pin turun 24px ke posisi akhir dengan easeOutBack.
  static const int pinDropStartMs = 0;
  static const int pinDropEndMs = 500;

  /// Fase 2 (300–900ms): garis rute putus-putus tergambar kiri->kanan,
  /// lalu titik akhir muncul dengan skala 0 ke 1.
  static const int routeDrawStartMs = 300;
  static const int routeDrawEndMs = 820;
  static const int routeDotStartMs = 740;
  static const int routeDotEndMs = 900;

  /// Fase 3 (700–1100ms): wordmark memudar masuk sambil naik 8px.
  static const int wordmarkStartMs = 700;
  static const int wordmarkEndMs = 1100;

  /// Fase 4 (1100–1500ms): seluruh layar splash memudar ke layar berikutnya.
  static const int screenFadeStartMs = 1100;
  static const int screenFadeEndMs = 1500;

  /// Titik nilai controller tepat sebelum fase fade-out layar (0.0..1.0).
  static double get holdBeforeFadeProgress =>
      screenFadeStartMs / totalDuration.inMilliseconds;

  static Interval interval(int startMs, int endMs, {Curve curve = Curves.linear}) {
    final total = totalDuration.inMilliseconds.toDouble();
    return Interval(
      (startMs / total).clamp(0.0, 1.0),
      (endMs / total).clamp(0.0, 1.0),
      curve: curve,
    );
  }
}
