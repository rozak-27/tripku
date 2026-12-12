import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/trip_repository.dart';
import '../widgets/splash_tokens.dart';
import 'home_shell.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  /// Penanda cold start tingkat proses agar splash hanya diputar sekali,
  /// tidak diputar ulang saat aplikasi kembali dari background.
  static bool _coldStartSplashDone = false;
  bool _nativeSplashRemoved = false;

  @override
  void initState() {
    super.initState();
    // Lepas native splash tepat setelah frame pertama Flutter (yang berlatar
    // #0B57D0 identik) tergambar, sehingga animasi berjalan paralel dengan
    // pengecekan status login tanpa memperlambat startup.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _releaseNativeSplashOnce();
    });
  }

  void _releaseNativeSplashOnce() {
    if (_nativeSplashRemoved) return;
    _nativeSplashRemoved = true;
    FlutterNativeSplash.remove();
  }

  void _onSplashFinished() {
    if (_coldStartSplashDone) return;
    setState(() {
      _coldStartSplashDone = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final repo = context.watch<TripRepository?>();

    final ready = auth.isInitialized && (auth.user == null || repo != null);
    final Widget destination = !ready
        ? const ColoredBox(color: SplashTokens.brandBlue)
        : (auth.user == null || repo == null)
            ? const LoginScreen(key: ValueKey('login'))
            : HomeShell(key: ValueKey(auth.user!.uid));

    final Widget content = ready
        ? AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: destination,
          )
        : destination;

    if (_coldStartSplashDone) {
      return content;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        content,
        AnimatedSplashOverlay(
          isAuthReady: ready,
          onFinished: _onSplashFinished,
        ),
      ],
    );
  }
}
