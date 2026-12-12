import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Streamline-inspired duotone flat icons (no outlines, two tones per hue).
enum FlatIconType {
  home,
  explore,
  luggage,
  profile,
  calendar,
  map,
  pin,
  note,
  bus,
  ticket,
  wallet,
  checklist,
  compass,
  document,
  landmark,
  photo,
  sliders,
  sun,
  chart,
  heart,
  cloud,
  bell,
  moon,
  trash,
  logout,
}

enum FlatIconTone {
  blue,
  green,
  amber,
  orange,
  purple,
  red,
  navy,
  muted,
}

class CoreFlatIcon extends StatelessWidget {
  const CoreFlatIcon(
    this.type, {
    super.key,
    this.size = 24,
    this.tone = FlatIconTone.blue,
    this.onSolidBadge = false,
  });

  final FlatIconType type;
  final double size;
  final FlatIconTone tone;
  final bool onSolidBadge;

  static (Color light, Color dark) paletteFor(
    FlatIconTone tone, {
    required bool isDark,
    bool onSolidBadge = false,
  }) {
    if (onSolidBadge) {
      return switch (tone) {
        FlatIconTone.amber => (const Color(0xFFFFFFFF), const Color(0xFF9A5B00)),
        _ => (const Color(0xFFFFFFFF), const Color(0xFFFFFFFF).withValues(alpha: 0.72)),
      };
    }
    switch (tone) {
      case FlatIconTone.blue:
        return isDark
            ? (const Color(0xFF7DD3FC), const Color(0xFF1CB0F6))
            : (const Color(0xFF84D8FF), const Color(0xFF1CB0F6));
      case FlatIconTone.green:
        return isDark
            ? (const Color(0xFF86EFAC), const Color(0xFF58CC02))
            : (const Color(0xFFA5ED6E), const Color(0xFF58CC02));
      case FlatIconTone.amber:
        return isDark
            ? (const Color(0xFFFDE68A), const Color(0xFFFFC800))
            : (const Color(0xFFFFE57F), const Color(0xFFE5A100));
      case FlatIconTone.orange:
        return isDark
            ? (const Color(0xFFFDBA74), const Color(0xFFFF9600))
            : (const Color(0xFFFFCA7A), const Color(0xFFFF9600));
      case FlatIconTone.purple:
        return isDark
            ? (const Color(0xFFE9D5FF), const Color(0xFFCE82FF))
            : (const Color(0xFFE5C1FF), const Color(0xFFA560E8));
      case FlatIconTone.red:
        return isDark
            ? (const Color(0xFFFCA5A5), const Color(0xFFFF4B4B))
            : (const Color(0xFFFFA8A8), const Color(0xFFFF4B4B));
      case FlatIconTone.navy:
        return isDark
            ? (const Color(0xFF5B82B8), const Color(0xFFD6E6FF))
            : (const Color(0xFFAAD4FA), const Color(0xFF1899D6));
      case FlatIconTone.muted:
        return isDark
            ? (const Color(0xFF2B3A55), const Color(0xFF8FA3C4))
            : (const Color(0xFFE5E5E5), const Color(0xFFAFAFAF));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (light, dark) = paletteFor(
      tone,
      isDark: isDark,
      onSolidBadge: onSolidBadge,
    );
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CoreFlatIconPainter(
          type: type,
          light: light,
          dark: dark,
        ),
      ),
    );
  }
}

/// Duolingo-style tactile rounded-square badge with a 2.5px bottom lip.
class FlatIconBadge extends StatelessWidget {
  const FlatIconBadge(
    this.type, {
    super.key,
    this.boxSize = 44,
    this.iconSize = 24,
    this.tone = FlatIconTone.blue,
    this.radius = 14,
  });

  final FlatIconType type;
  final double boxSize;
  final double iconSize;
  final FlatIconTone tone;
  final double radius;

  static (Color face, Color lip) _badgeColors(FlatIconTone tone) {
    return switch (tone) {
      FlatIconTone.blue => (const Color(0xFF1CB0F6), const Color(0xFF1899D6)),
      FlatIconTone.green => (const Color(0xFF58CC02), const Color(0xFF46A302)),
      FlatIconTone.amber => (const Color(0xFFFFC800), const Color(0xFFE5A100)),
      FlatIconTone.orange => (const Color(0xFFFF9600), const Color(0xFFD97700)),
      FlatIconTone.purple => (const Color(0xFFCE82FF), const Color(0xFFA560E8)),
      FlatIconTone.red => (const Color(0xFFFF4B4B), const Color(0xFFEA2B2B)),
      FlatIconTone.navy => (const Color(0xFF2B70C9), const Color(0xFF1D5299)),
      FlatIconTone.muted => (const Color(0xFFE5E5E5), const Color(0xFFCFCFCF)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (face, lip) = _badgeColors(tone);
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: face,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: lip,
            offset: const Offset(0, 2.5),
            blurRadius: 0,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: CoreFlatIcon(
        type,
        size: iconSize,
        tone: tone,
        onSolidBadge: true,
      ),
    );
  }
}

class _CoreFlatIconPainter extends CustomPainter {
  const _CoreFlatIconPainter({
    required this.type,
    required this.light,
    required this.dark,
  });

  final FlatIconType type;
  final Color light;
  final Color dark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final pLight = Paint()
      ..color = light
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final pDark = Paint()
      ..color = dark
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final pDarkStroke = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    switch (type) {
      case FlatIconType.home:
        final house = Path()
          ..moveTo(4, 11)
          ..lineTo(12, 4.5)
          ..lineTo(20, 11)
          ..lineTo(20, 19.5)
          ..quadraticBezierTo(20, 21, 18.5, 21)
          ..lineTo(5.5, 21)
          ..quadraticBezierTo(4, 21, 4, 19.5)
          ..close();
        canvas.drawPath(house, pLight);
        final roof = Path()
          ..moveTo(2.5, 11.4)
          ..lineTo(11.1, 4.1)
          ..quadraticBezierTo(12, 3.3, 12.9, 4.1)
          ..lineTo(21.5, 11.4);
        canvas.drawPath(
          roof,
          pDarkStroke..strokeWidth = 2.6,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(9.5, 13.5, 5, 7.5),
            topLeft: const Radius.circular(2.5),
            topRight: const Radius.circular(2.5),
          ),
          pDark,
        );

      case FlatIconType.explore:
        // Streamline binoculars: two angled blue barrels + light circular lenses
        final leftBarrel = Path()
          ..moveTo(6.2, 5.5)
          ..quadraticBezierTo(6.5, 4, 8, 4)
          ..lineTo(10.5, 4)
          ..lineTo(11, 16)
          ..lineTo(4.2, 16)
          ..close();
        final rightBarrel = Path()
          ..moveTo(17.8, 5.5)
          ..quadraticBezierTo(17.5, 4, 16, 4)
          ..lineTo(13.5, 4)
          ..lineTo(13, 16)
          ..lineTo(19.8, 16)
          ..close();
        canvas.drawPath(leftBarrel, pDark);
        canvas.drawPath(rightBarrel, pDark);
        canvas.drawRect(const Rect.fromLTWH(9.5, 8.5, 5, 3.5), pDark);
        canvas.drawCircle(const Offset(7.4, 16.4), 4.0, pDark);
        canvas.drawCircle(const Offset(16.6, 16.4), 4.0, pDark);
        canvas.drawCircle(const Offset(7.4, 16.4), 2.3, pLight);
        canvas.drawCircle(const Offset(16.6, 16.4), 2.3, pLight);

      case FlatIconType.luggage:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(8.5, 3.5, 7, 4),
            const Radius.circular(2),
          ),
          pDarkStroke..strokeWidth = 2.0,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 7, 16, 13.5),
            const Radius.circular(3.5),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7.2, 7, 2.2, 13.5),
            const Radius.circular(1),
          ),
          pDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(14.6, 7, 2.2, 13.5),
            const Radius.circular(1),
          ),
          pDark,
        );

      case FlatIconType.profile:
        canvas.drawCircle(const Offset(12, 8), 4.4, pDark);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(4.5, 14, 15, 7),
            topLeft: const Radius.circular(7),
            topRight: const Radius.circular(7),
            bottomLeft: const Radius.circular(3),
            bottomRight: const Radius.circular(3),
          ),
          pLight,
        );

      case FlatIconType.calendar:
        // Streamline two-tone calendar
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.5, 5.5, 17, 15.5),
            const Radius.circular(3.5),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(3.5, 5.5, 17, 5),
            topLeft: const Radius.circular(3.5),
            topRight: const Radius.circular(3.5),
          ),
          pDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7, 3, 2.4, 4.5),
            const Radius.circular(1.2),
          ),
          pDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(14.6, 3, 2.4, 4.5),
            const Radius.circular(1.2),
          ),
          pDark,
        );

      case FlatIconType.map:
        // Streamline 3-panel folded map
        final leftPanel = Path()
          ..moveTo(3, 6.2)
          ..lineTo(9, 4.2)
          ..lineTo(9, 18.2)
          ..lineTo(3, 20.2)
          ..close();
        final midPanel = Path()
          ..moveTo(9, 4.2)
          ..lineTo(15, 6.2)
          ..lineTo(15, 20.2)
          ..lineTo(9, 18.2)
          ..close();
        final rightPanel = Path()
          ..moveTo(15, 6.2)
          ..lineTo(21, 4.2)
          ..lineTo(21, 18.2)
          ..lineTo(15, 20.2)
          ..close();
        canvas.drawPath(leftPanel, pLight);
        canvas.drawPath(midPanel, pDark);
        canvas.drawPath(rightPanel, pLight);

      case FlatIconType.pin:
        final pinBody = Path()
          ..moveTo(12, 21)
          ..cubicTo(12, 21, 5, 14.8, 5, 9.8)
          ..arcToPoint(
            const Offset(19, 9.8),
            radius: const Radius.circular(7),
          )
          ..cubicTo(19, 14.8, 12, 21, 12, 21)
          ..close();
        canvas.drawPath(pinBody, pLight);
        canvas.drawCircle(const Offset(12, 9.8), 3.0, pDark);

      case FlatIconType.note:
        // Streamline rounded pad + diagonal pencil
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.5, 5, 15.5, 15.5),
            const Radius.circular(3.5),
          ),
          pLight,
        );
        canvas.save();
        canvas.translate(15.2, 8.8);
        canvas.rotate(-math.pi / 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, -1.8, 11.5, 3.6),
            const Radius.circular(1.4),
          ),
          pDark,
        );
        canvas.restore();

      case FlatIconType.bus:
        // Streamline flat bus
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4.5, 4, 15, 14.5),
            const Radius.circular(4),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6.8, 7.5, 10.4, 5.2),
            const Radius.circular(1.6),
          ),
          pDark,
        );
        canvas.drawCircle(const Offset(8, 15.6), 1.3, pDark);
        canvas.drawCircle(const Offset(16, 15.6), 1.3, pDark);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6.2, 18.2, 2.8, 2.4),
            const Radius.circular(1.2),
          ),
          pDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(15, 18.2, 2.8, 2.4),
            const Radius.circular(1.2),
          ),
          pDark,
        );

      case FlatIconType.ticket:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 6.5, 18, 11),
            const Radius.circular(3),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(3, 6.5, 6.5, 11),
            topLeft: const Radius.circular(3),
            bottomLeft: const Radius.circular(3),
          ),
          pDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(12, 10.5, 6, 2),
            const Radius.circular(1),
          ),
          pDark,
        );

      case FlatIconType.wallet:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 5.5, 17.5, 13.5),
            const Radius.circular(3.5),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13.5, 9.5, 7.5, 5.5),
            const Radius.circular(2.2),
          ),
          pDark,
        );
        canvas.drawCircle(const Offset(16.2, 12.25), 1.2, pLight);

      case FlatIconType.checklist:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4.5, 4.5, 15, 16.5),
            const Radius.circular(3.5),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(8.5, 2.8, 7, 3.4),
            const Radius.circular(1.7),
          ),
          pDark,
        );
        canvas.drawLine(const Offset(8.5, 11), const Offset(15.5, 11), pDarkStroke);
        canvas.drawLine(const Offset(8.5, 15.5), const Offset(14, 15.5), pDarkStroke);

      case FlatIconType.compass:
        canvas.drawCircle(const Offset(12, 12), 8.8, pLight);
        final needle = Path()
          ..moveTo(15.8, 8.2)
          ..lineTo(13.2, 13.2)
          ..lineTo(8.2, 15.8)
          ..lineTo(10.8, 10.8)
          ..close();
        canvas.drawPath(needle, pDark);

      case FlatIconType.document:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5, 3.5, 14, 17),
            const Radius.circular(3),
          ),
          pLight,
        );
        canvas.drawLine(const Offset(8.5, 9.5), const Offset(15.5, 9.5), pDarkStroke);
        canvas.drawLine(const Offset(8.5, 13.5), const Offset(15.5, 13.5), pDarkStroke);
        canvas.drawLine(const Offset(8.5, 17), const Offset(12.5, 17), pDarkStroke);

      case FlatIconType.landmark:
        // Streamline museum/temple columns
        final roof = Path()
          ..moveTo(3.5, 9)
          ..lineTo(12, 3.8)
          ..lineTo(20.5, 9)
          ..close();
        canvas.drawPath(roof, pLight);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.5, 17.5, 17, 3),
            const Radius.circular(1.2),
          ),
          pLight,
        );
        for (final x in [5.5, 10.8, 16.1]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 10, 2.4, 7),
              const Radius.circular(0.8),
            ),
            pDark,
          );
        }

      case FlatIconType.photo:
        // Streamline rounded landscape photo
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.5, 4.5, 17, 15),
            const Radius.circular(3.5),
          ),
          pLight,
        );
        canvas.drawCircle(const Offset(15.5, 9.2), 2.1, pDark);
        final hill = Path()
          ..moveTo(3.5, 16.5)
          ..quadraticBezierTo(8.5, 10.5, 14, 16.5)
          ..lineTo(14, 19.5)
          ..lineTo(7, 19.5)
          ..quadraticBezierTo(3.5, 19.5, 3.5, 16.5)
          ..close();
        canvas.drawPath(hill, pDark);

      case FlatIconType.sliders:
        // Streamline stacked toggle pills
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.5, 5, 17, 5.5),
            const Radius.circular(2.75),
          ),
          pLight,
        );
        canvas.drawCircle(const Offset(17, 7.75), 1.9, pDark);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.5, 13.5, 17, 5.5),
            const Radius.circular(2.75),
          ),
          pLight,
        );
        canvas.drawCircle(const Offset(7, 16.25), 1.9, pDark);

      case FlatIconType.sun:
        canvas.drawCircle(const Offset(12, 12), 5.2, pDark);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            Offset(12 + math.cos(a) * 7.2, 12 + math.sin(a) * 7.2),
            Offset(12 + math.cos(a) * 9.0, 12 + math.sin(a) * 9.0),
            Paint()
              ..color = light
              ..strokeWidth = 2.2
              ..strokeCap = StrokeCap.round
              ..isAntiAlias = true,
          );
        }

      case FlatIconType.chart:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 12, 4, 8.5),
            const Radius.circular(1.6),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(10, 7.5, 4, 13),
            const Radius.circular(1.6),
          ),
          pDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(16, 4.5, 4, 16),
            const Radius.circular(1.6),
          ),
          pLight,
        );

      case FlatIconType.heart:
        final heart = Path()
          ..moveTo(12, 20.2)
          ..cubicTo(12, 20.2, 4, 14.8, 4, 9.5)
          ..cubicTo(4, 6.2, 6.6, 4.2, 9.2, 4.2)
          ..cubicTo(10.8, 4.2, 11.7, 5.1, 12, 5.9)
          ..cubicTo(12.3, 5.1, 13.2, 4.2, 14.8, 4.2)
          ..cubicTo(17.4, 4.2, 20, 6.2, 20, 9.5)
          ..cubicTo(20, 14.8, 12, 20.2, 12, 20.2)
          ..close();
        canvas.drawPath(heart, pDark);
        canvas.drawCircle(const Offset(8.5, 8.2), 1.4, pLight);

      case FlatIconType.cloud:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 10, 16, 8),
            const Radius.circular(4),
          ),
          pLight,
        );
        canvas.drawCircle(const Offset(10.5, 10), 4.5, pLight);
        canvas.drawCircle(const Offset(15.5, 11.5), 3.2, pDark);

      case FlatIconType.bell:
        final bell = Path()
          ..moveTo(6, 15.5)
          ..lineTo(6, 10.5)
          ..arcToPoint(const Offset(18, 10.5), radius: const Radius.circular(6))
          ..lineTo(18, 15.5)
          ..lineTo(19.5, 17)
          ..lineTo(4.5, 17)
          ..close();
        canvas.drawPath(bell, pLight);
        canvas.drawCircle(const Offset(12, 19), 2.1, pDark);

      case FlatIconType.moon:
        final moon = Path()
          ..addOval(const Rect.fromLTWH(4.5, 4.5, 15, 15));
        final cutout = Path()
          ..addOval(const Rect.fromLTWH(10.5, 3, 12, 12));
        canvas.drawPath(
          Path.combine(PathOperation.difference, moon, cutout),
          pDark,
        );
        canvas.drawCircle(const Offset(17.5, 7.5), 1.6, pLight);

      case FlatIconType.trash:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6, 8, 12, 12.5),
            const Radius.circular(2.5),
          ),
          pLight,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4.5, 5.5, 15, 2.6),
            const Radius.circular(1.3),
          ),
          pDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(9.5, 3.5, 5, 2.2),
            const Radius.circular(1.1),
          ),
          pDark,
        );

      case FlatIconType.logout:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 4.5, 9, 15),
            const Radius.circular(3),
          ),
          pLight,
        );
        canvas.drawLine(const Offset(11, 12), const Offset(19.5, 12), pDarkStroke);
        canvas.drawLine(const Offset(16.5, 8.8), const Offset(19.8, 12), pDarkStroke);
        canvas.drawLine(const Offset(16.5, 15.2), const Offset(19.8, 12), pDarkStroke);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoreFlatIconPainter oldDelegate) =>
      oldDelegate.type != type ||
      oldDelegate.light != light ||
      oldDelegate.dark != dark;
}
