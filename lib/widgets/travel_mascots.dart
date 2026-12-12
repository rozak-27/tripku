import 'package:flutter/material.dart';

/// 6 varian maskot traveler bergaya flat kawaii (tanpa outline hitam).
enum TravelMascotRole {
  explorer,
  beach,
  hiker,
  pilot,
  photographer,
  foodie,
}

class TravelMascot extends StatelessWidget {
  const TravelMascot(
    this.role, {
    super.key,
    this.size = 76,
  });

  final TravelMascotRole role;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TravelMascotPainter(role: role),
      ),
    );
  }
}

class _TravelMascotPainter extends CustomPainter {
  const _TravelMascotPainter({required this.role});

  final TravelMascotRole role;

  static const _fur = Color(0xFFE79B38);
  static const _furDark = Color(0xFFD18224);
  static const _tail = Color(0xFF9C5B2D);
  static const _snout = Color(0xFFFFE7C2);
  static const _nose = Color(0xFF8C4E22);
  static const _eye = Color(0xFF2B221C);
  static const _belly = Color(0xFFFAD196);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 80.0;
    canvas.save();
    canvas.scale(s, s);

    // 1. Ekor datar khas berang-berang di sisi kiri belakang
    final tailPath = Path()
      ..moveTo(18, 36)
      ..cubicTo(6, 38, 6, 56, 16, 62)
      ..lineTo(22, 58)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = _tail);

    // 2. Kaki mungil bulat di bawah
    final footPaint = Paint()..color = _furDark;
    canvas.drawCircle(const Offset(27, 67), 6.2, footPaint);
    canvas.drawCircle(const Offset(41, 68), 6.2, footPaint);
    canvas.drawCircle(const Offset(54, 67), 6.2, footPaint);

    // 3. Telinga bulat mungil di kiri & kanan atas kepala
    canvas.drawCircle(const Offset(25, 24), 5.2, Paint()..color = _furDark);
    canvas.drawCircle(const Offset(55, 24), 5.2, Paint()..color = _furDark);

    // 4. Badan kapsul bulat (golden-ochre)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(18, 20, 44, 48),
        const Radius.circular(20),
      ),
      Paint()..color = _fur,
    );

    // 5. Perut lembut di bagian bawah (terlihat bila tidak tertutup baju penuh)
    canvas.drawOval(
      const Rect.fromLTWH(28, 46, 26, 20),
      Paint()..color = _belly,
    );

    // 6. Kostum bawah / baju sesuai peran traveler
    _paintOutfit(canvas);

    // 7. Wajah dasar: moncong krem, gigi kecil putih, hidung, mata titik
    _paintFace(canvas);

    // 8. Topi & aksesori sesuai peran traveler
    _paintHeadgearAndProp(canvas);

    canvas.restore();
  }

  void _paintFace(Canvas canvas) {
    // Gigi kecil putih di bawah moncong
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(40.5, 40.5, 3.2, 3.8),
        const Radius.circular(1.2),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(44.2, 40.5, 3.2, 3.8),
        const Radius.circular(1.2),
      ),
      Paint()..color = Colors.white,
    );

    // Moncong krem bulat ganda
    final snoutPaint = Paint()..color = _snout;
    canvas.drawCircle(const Offset(41, 38.5), 4.6, snoutPaint);
    canvas.drawCircle(const Offset(47, 38.5), 4.6, snoutPaint);

    // Hidung coklat kecil
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(41.5, 34.5, 5, 3.4),
        const Radius.circular(1.7),
      ),
      Paint()..color = _nose,
    );

    // Mata titik (kecuali pantai memakai kacamata hitam)
    if (role != TravelMascotRole.beach) {
      final eyePaint = Paint()..color = _eye;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(31.5, 31.5, 3.4, 5.2),
          const Radius.circular(1.7),
        ),
        eyePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(51.5, 31.5, 3.4, 5.2),
          const Radius.circular(1.7),
        ),
        eyePaint,
      );
    }
  }

  void _paintOutfit(Canvas canvas) {
    switch (role) {
      case TravelMascotRole.explorer:
        // Rompi biru langit + syal merah petualang
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(18, 47, 44, 20),
            bottomLeft: const Radius.circular(16),
            bottomRight: const Radius.circular(16),
          ),
          Paint()..color = const Color(0xFF1CB0F6),
        );
        // Syal segitiga merah koral
        final scarf = Path()
          ..moveTo(22, 46)
          ..lineTo(58, 46)
          ..lineTo(44, 56)
          ..close();
        canvas.drawPath(scarf, Paint()..color = const Color(0xFFFF4B4B));

      case TravelMascotRole.beach:
        // Kemeja pantai biru cerah dengan kerah terbuka
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(18, 48, 44, 19),
            bottomLeft: const Radius.circular(16),
            bottomRight: const Radius.circular(16),
          ),
          Paint()..color = const Color(0xFF1CB0F6),
        );
        // Motif garis kuning cerah
        canvas.drawRect(
          const Rect.fromLTWH(24, 54, 8, 3),
          Paint()..color = const Color(0xFFFFC800),
        );
        canvas.drawRect(
          const Rect.fromLTWH(46, 58, 9, 3),
          Paint()..color = const Color(0xFFFFC800),
        );

      case TravelMascotRole.hiker:
        // Seragam ranger / pendaki khaki + sabuk hijau hutan
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(18, 46, 44, 14),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFC9C4B3),
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(18, 58, 44, 10),
            bottomLeft: const Radius.circular(16),
            bottomRight: const Radius.circular(16),
          ),
          Paint()..color = const Color(0xFF1F6E3D),
        );
        // Lencana emas di dada
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(47, 50, 7, 7),
            const Radius.circular(3.5),
          ),
          Paint()..color = const Color(0xFFFFC800),
        );

      case TravelMascotRole.pilot:
        // Seragam pilot biru dongker + dasi kuning emas
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(18, 47, 44, 20),
            bottomLeft: const Radius.circular(16),
            bottomRight: const Radius.circular(16),
          ),
          Paint()..color = const Color(0xFF23395D),
        );
        final shirt = Path()
          ..moveTo(35, 47)
          ..lineTo(49, 47)
          ..lineTo(42, 60)
          ..close();
        canvas.drawPath(shirt, Paint()..color = Colors.white);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(40.2, 48, 3.6, 11),
            const Radius.circular(1.5),
          ),
          Paint()..color = const Color(0xFFFFC800),
        );

      case TravelMascotRole.photographer:
        // Jaket ungu cerah + tali kamera
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(18, 48, 44, 19),
            bottomLeft: const Radius.circular(16),
            bottomRight: const Radius.circular(16),
          ),
          Paint()..color = const Color(0xFFA560E8),
        );
        // Kamera datar di dada
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(34, 51, 18, 12),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFF2B3445),
        );
        canvas.drawCircle(
          const Offset(43, 57),
          4.2,
          Paint()..color = const Color(0xFF84D8FF),
        );
        canvas.drawCircle(
          const Offset(43, 57),
          2.0,
          Paint()..color = const Color(0xFF1899D6),
        );

      case TravelMascotRole.foodie:
        // Jaket coklat hangat terbuka + gelas kopi (terinspirasi referensi baris 2 kolom 4)
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(18, 47, 15, 20),
            bottomLeft: const Radius.circular(14),
          ),
          Paint()..color = const Color(0xFF7D4427),
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTWH(49, 47, 13, 20),
            bottomRight: const Radius.circular(14),
          ),
          Paint()..color = const Color(0xFF7D4427),
        );
    }
  }

  void _paintHeadgearAndProp(Canvas canvas) {
    switch (role) {
      case TravelMascotRole.explorer:
        // Topi baseball biru langit + peta lipat kecil di tangan kanan
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(20, 12, 38, 15),
            const Radius.circular(10),
          ),
          Paint()..color = const Color(0xFF1899D6),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(32, 22, 34, 6),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFF1CB0F6),
        );
        // Peta lipat kuning di kanan
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(59, 45, 13, 15),
            const Radius.circular(2.5),
          ),
          Paint()..color = const Color(0xFFFFD666),
        );
        canvas.drawRect(
          const Rect.fromLTWH(64, 45, 4, 15),
          Paint()..color = const Color(0xFFE5A100),
        );

      case TravelMascotRole.beach:
        // Topi pantai kuning + pita biru + kacamata hitam keren
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13, 20, 54, 7),
            const Radius.circular(3.5),
          ),
          Paint()..color = const Color(0xFFFFC800),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(23, 10, 34, 13),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFFFFC800),
        );
        canvas.drawRect(
          const Rect.fromLTWH(23, 18, 34, 3.5),
          Paint()..color = const Color(0xFF1CB0F6),
        );
        // Kacamata hitam
        final glassPaint = Paint()..color = const Color(0xFF2B3445);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(26, 29, 13, 8.5),
            const Radius.circular(3),
          ),
          glassPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(45, 29, 13, 8.5),
            const Radius.circular(3),
          ),
          glassPaint,
        );
        canvas.drawRect(const Rect.fromLTWH(38, 31.5, 8, 2.5), glassPaint);

      case TravelMascotRole.hiker:
        // Topi ranger krem dengan pita hijau hutan (mirip baris 1 kolom 3 referensi!)
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13, 20, 54, 6.5),
            const Radius.circular(3.2),
          ),
          Paint()..color = const Color(0xFFF5EFE0),
        );
        final crown = Path()
          ..moveTo(22, 21)
          ..lineTo(29, 10)
          ..lineTo(51, 10)
          ..lineTo(58, 21)
          ..close();
        canvas.drawPath(crown, Paint()..color = const Color(0xFFE8DFC8));
        canvas.drawRect(
          const Rect.fromLTWH(23, 17, 34, 4),
          Paint()..color = const Color(0xFF1F6E3D),
        );

      case TravelMascotRole.pilot:
        // Topi kapten pilot biru dongker + emblem sayap emas
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(19, 10, 42, 14),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFF23395D),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(21, 21, 38, 5),
            const Radius.circular(2.5),
          ),
          Paint()..color = const Color(0xFF15243D),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(34, 14, 12, 4.5),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFFFC800),
        );

      case TravelMascotRole.photographer:
        // Topi baret ungu cerah
        canvas.drawOval(
          const Rect.fromLTWH(18, 10, 44, 15),
          Paint()..color = const Color(0xFFCE82FF),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(21, 20, 38, 4.5),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFA560E8),
        );

      case TravelMascotRole.foodie:
        // Topi santai biru dongker + gelas minuman di tangan kanan
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(20, 11, 38, 15),
            const Radius.circular(10),
          ),
          Paint()..color = const Color(0xFF2B3E5E),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(32, 21, 34, 5.5),
            const Radius.circular(2.8),
          ),
          Paint()..color = const Color(0xFF1E2D47),
        );
        // Gelas kopi / minuman
        final cup = Path()
          ..moveTo(60, 46)
          ..lineTo(72, 46)
          ..lineTo(70, 61)
          ..lineTo(62, 61)
          ..close();
        canvas.drawPath(cup, Paint()..color = const Color(0xFFD6CEC2));
        canvas.drawRect(
          const Rect.fromLTWH(61, 50, 10, 5),
          Paint()..color = const Color(0xFFFF9600),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _TravelMascotPainter oldDelegate) =>
      oldDelegate.role != role;
}
