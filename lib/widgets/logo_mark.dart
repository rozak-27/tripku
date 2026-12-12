import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'splash_tokens.dart';

/// Logo geometris orisinal Tripku yang digambar murni dengan kode:
/// pin lokasi berlubang lingkaran + satu busur rute putus-putus + titik akhir.
/// Satu warna solid, tanpa gradien, tanpa bayangan, tanpa kilau.
class LogoMark extends StatelessWidget {
  const LogoMark({
    super.key,
    required this.size,
    required this.color,
    this.pinOffsetY = 0.0,
    this.routeProgress = 1.0,
    this.dotScale = 1.0,
  });

  final double size;
  final Color color;

  /// Pergeseran vertikal pin dalam piksel logis (mis. -24.0 -> 0.0 saat splash).
  final double pinOffsetY;

  /// Progres gambar garis rute putus-putus dari kiri ke kanan (0.0..1.0).
  final double routeProgress;

  /// Skala titik akhir rute (0.0..1.0).
  final double dotScale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: LogoMarkPainter(
          color: color,
          pinOffsetY: pinOffsetY,
          routeProgress: routeProgress,
          dotScale: dotScale,
        ),
      ),
    );
  }
}

class LogoMarkPainter extends CustomPainter {
  const LogoMarkPainter({
    required this.color,
    this.pinOffsetY = 0.0,
    this.routeProgress = 1.0,
    this.dotScale = 1.0,
  });

  final Color color;
  final double pinOffsetY;
  final double routeProgress;
  final double dotScale;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0) return;

    final dx = (size.width - side) / 2;
    final dy = (size.height - side) / 2;
    final s = side / 100.0;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final routePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.4 * s
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.save();
    canvas.translate(dx, dy);

    // 1. Pin lokasi geometris (lingkaran + garis singgung lurus + lubang lingkaran)
    canvas.save();
    canvas.translate(0, pinOffsetY);
    final pinPath = _buildPinPath(s);
    canvas.drawPath(pinPath, fillPaint);
    canvas.restore();

    // 2. Busur rute putus-putus melengkung di bawah pin (trim kiri ke kanan)
    final clampedRoute = routeProgress.clamp(0.0, 1.0);
    if (clampedRoute > 0) {
      final routePath = _buildRoutePath(s);
      final metrics = routePath.computeMetrics();
      final dashLen = 9.2 * s;
      final gapLen = 7.4 * s;
      for (final metric in metrics) {
        final targetLen = metric.length * clampedRoute;
        var dist = 0.0;
        while (dist < targetLen) {
          final end = math.min(dist + dashLen, targetLen);
          if (end - dist > 0.2 * s) {
            canvas.drawPath(metric.extractPath(dist, end), routePaint);
          }
          dist += dashLen + gapLen;
        }
      }
    }

    // 3. Titik kecil di ujung kanan busur rute
    final clampedDot = dotScale.clamp(0.0, 1.25);
    if (clampedDot > 0) {
      final dotCenter = Offset(83.5 * s, 74.5 * s);
      canvas.drawCircle(dotCenter, 4.9 * s * clampedDot, fillPaint);
    }

    canvas.restore();
  }

  Path _buildPinPath(double s) {
    const cx = 50.0;
    const cy = 32.0;
    const outerR = 23.0;
    const innerR = 9.5;
    const tipY = 71.0;

    // Sudut singgung tepat dari titik ujung (cx, tipY) ke lingkaran (cx, cy, outerR)
    final d = tipY - cy;
    final alpha = math.asin(outerR / d);
    final rightX = cx + outerR * math.cos(alpha);
    final leftX = cx - outerR * math.cos(alpha);
    final tangY = cy + outerR * math.sin(alpha);

    final pin = Path()..fillType = PathFillType.evenOdd;

    // Busur lingkaran atas dari titik singgung kiri searah jarum jam ke titik singgung kanan
    pin.addArc(
      Rect.fromCircle(center: Offset(cx * s, cy * s), radius: outerR * s),
      math.pi - alpha,
      math.pi + 2 * alpha,
    );

    // Garis singgung kanan -> ujung bawah membulat kecil -> garis singgung kiri
    pin.lineTo(51.6 * s, 69.2 * s);
    pin.arcToPoint(
      Offset(48.4 * s, 69.2 * s),
      radius: Radius.circular(2.4 * s),
      clockwise: true,
    );
    pin.lineTo(leftX * s, tangY * s);
    pin.close();

    // Lubang tengah berbentuk lingkaran (evenOdd)
    pin.addOval(
      Rect.fromCircle(center: Offset(cx * s, cy * s), radius: innerR * s),
    );

    // Pastikan koordinat kanan dipakai agar bentuk simetris eksak
    assert(rightX > cx);
    return pin;
  }

  Path _buildRoutePath(double s) {
    // Satu busur lingkaran lembut di bawah ujung pin (kiri ke kanan)
    final path = Path()
      ..moveTo(17.5 * s, 82.0 * s)
      ..arcToPoint(
        Offset(73.0 * s, 79.0 * s),
        radius: Radius.circular(56.0 * s),
        clockwise: false,
      );
    return path;
  }

  @override
  bool shouldRepaint(covariant LogoMarkPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.pinOffsetY != pinOffsetY ||
        oldDelegate.routeProgress != routeProgress ||
        oldDelegate.dotScale != dotScale;
  }
}

/// Wordmark resmi "tripku": huruf kecil, Figtree Bold dari aset bundel,
/// letter spacing -0.5, tanpa efek khusus.
class TripkuWordmark extends StatelessWidget {
  const TripkuWordmark({
    super.key,
    this.color = SplashTokens.onBrandBlue,
    this.fontSize = SplashTokens.wordmarkFontSize,
  });

  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      SplashTokens.appWordmark,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: SplashTokens.wordmarkFontFamily,
        fontWeight: FontWeight.w700,
        fontSize: fontSize,
        height: 1.1,
        letterSpacing: SplashTokens.wordmarkLetterSpacing,
        color: color,
        decoration: TextDecoration.none,
      ),
    );
  }
}
