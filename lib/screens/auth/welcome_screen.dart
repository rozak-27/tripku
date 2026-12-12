import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/theme_controller.dart';
import '../../theme.dart';
import '../../widgets/chunky_button.dart';
import '../../widgets/logo_mark.dart';
import '../../widgets/splash_tokens.dart';
import '../../widgets/travel_mascots.dart';

/// Layar sambutan bertema langit biru & awan (gaya Duolingo Welcome).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onStartSignUp,
    required this.onStartSignIn,
  });

  final VoidCallback onStartSignUp;
  final VoidCallback onStartSignIn;

  @override
  Widget build(BuildContext context) {
    final themeCtrl = context.watch<ThemeController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final skyBg = isDark ? const Color(0xFF0E2942) : const Color(0xFF1CB0F6);
    final cloudColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.18);

    return Scaffold(
      backgroundColor: skyBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              painter: _SkyCloudsPainter(cloudColor: cloudColor),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            tooltip: 'Ganti tema terang atau gelap',
                            constraints: const BoxConstraints(
                                minWidth: 48, minHeight: 48),
                            onPressed: themeCtrl.toggleTheme,
                            icon: Icon(
                              themeCtrl.isDark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          TravelMascot(TravelMascotRole.beach, size: 64),
                          SizedBox(width: 8),
                          Hero(
                            tag: SplashTokens.logoHeroTag,
                            child: TravelMascot(
                              TravelMascotRole.explorer,
                              size: 86,
                            ),
                          ),
                          SizedBox(width: 8),
                          TravelMascot(TravelMascotRole.hiker, size: 64),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const TripkuWordmark(
                        fontSize: 36,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Susun jadwal, biaya, dan barang bawaan liburanmu. Gratis.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          height: 1.45,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                      const Spacer(flex: 2),
                      ChunkyButton(
                        label: 'MULAI',
                        variant: ChunkyButtonVariant.secondary,
                        onPressed: onStartSignUp,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: onStartSignIn,
                          child: const Text(
                            'SAYA SUDAH PUNYA AKUN',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lapisan awan datar lembut bertema perjalanan udara di latar Welcome.
class _SkyCloudsPainter extends CustomPainter {
  const _SkyCloudsPainter({required this.cloudColor});

  final Color cloudColor;

  void _drawCloud(Canvas canvas, Offset center, double scale, Paint paint) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: 140 * scale,
          height: 44 * scale,
        ),
        Radius.circular(22 * scale),
      ),
      paint,
    );
    canvas.drawCircle(
      center + Offset(-24 * scale, -18 * scale),
      26 * scale,
      paint,
    );
    canvas.drawCircle(
      center + Offset(18 * scale, -24 * scale),
      32 * scale,
      paint,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = cloudColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    _drawCloud(canvas, Offset(size.width * 0.92, size.height * 0.22), 1.0, paint);
    _drawCloud(canvas, Offset(size.width * 0.65, size.height * 0.36), 0.72, paint);
    _drawCloud(canvas, Offset(size.width * 0.14, size.height * 0.56), 1.15, paint);
    _drawCloud(canvas, Offset(size.width * 0.58, size.height * 0.78), 1.35, paint);
  }

  @override
  bool shouldRepaint(covariant _SkyCloudsPainter oldDelegate) =>
      oldDelegate.cloudColor != cloudColor;
}
