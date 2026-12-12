import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/logo_mark.dart';
import '../widgets/splash_tokens.dart';

/// Overlay splash screen beranimasi Tripku (maksimal 1,5 detik, satu AnimationController).
/// Berjalan paralel dengan pengecekan status login:
/// - Jika status login sudah siap sebelum fase fade-out (1100ms), animasi berjalan
///   tanpa jeda buatan hingga selesai (1500ms).
/// - Jika status login belum siap saat 1100ms, layar bertahan sebentar sebelum
///   memudar keluar begitu status login diketahui.
/// - Jika `MediaQuery.disableAnimations` aktif, logo & wordmark statis tampil 400ms.
class AnimatedSplashOverlay extends StatefulWidget {
  const AnimatedSplashOverlay({
    super.key,
    required this.isAuthReady,
    required this.onFinished,
    this.useHero = false,
  });

  final bool isAuthReady;
  final VoidCallback onFinished;

  /// Aktifkan bila splash dipasang sebagai rute terpisah (bukan Stack bersama Welcome)
  /// agar berbagi `Hero(tag: SplashTokens.logoHeroTag)` dengan layar Welcome.
  final bool useHero;

  @override
  State<AnimatedSplashOverlay> createState() => _AnimatedSplashOverlayState();
}

class _AnimatedSplashOverlayState extends State<AnimatedSplashOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseBobAnim;
  late final Animation<double> _pulseHaloAnim;
  late final Animation<double> _pinDropAnim;
  late final Animation<double> _routeDrawAnim;
  late final Animation<double> _routeDotAnim;
  late final Animation<double> _wordmarkOpacityAnim;
  late final Animation<double> _wordmarkRiseAnim;
  late final Animation<double> _screenFadeAnim;

  bool _started = false;
  bool _reducedMotion = false;
  bool _reducedTimerDone = false;
  bool _holdingForAuth = false;
  bool _showSlowHint = false;
  bool _completed = false;
  Timer? _reducedTimer;
  Timer? _slowAuthTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SplashTokens.totalDuration,
    );

    // Animasi berulang halus (bobbing + halo) selama splash aktif, berhenti otomatis saat selesai.
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _pulseBobAnim = Tween<double>(begin: 0.0, end: -6.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );
    _pulseHaloAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _pinDropAnim = Tween<double>(
      begin: -SplashTokens.pinDropDistance,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: SplashTokens.interval(
          SplashTokens.pinDropStartMs,
          SplashTokens.pinDropEndMs,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _routeDrawAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: SplashTokens.interval(
          SplashTokens.routeDrawStartMs,
          SplashTokens.routeDrawEndMs,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _routeDotAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: SplashTokens.interval(
          SplashTokens.routeDotStartMs,
          SplashTokens.routeDotEndMs,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _wordmarkOpacityAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: SplashTokens.interval(
          SplashTokens.wordmarkStartMs,
          SplashTokens.wordmarkEndMs,
          curve: Curves.easeOut,
        ),
      ),
    );

    _wordmarkRiseAnim = Tween<double>(
      begin: SplashTokens.wordmarkRiseDistance,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: SplashTokens.interval(
          SplashTokens.wordmarkStartMs,
          SplashTokens.wordmarkEndMs,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _screenFadeAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: SplashTokens.interval(
          SplashTokens.screenFadeStartMs,
          SplashTokens.screenFadeEndMs,
          curve: Curves.easeOut,
        ),
      ),
    );

    _controller.addListener(_onTick);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishIfReady();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reducedMotion = MediaQuery.disableAnimationsOf(context);

    if (_reducedMotion) {
      _reducedTimer = Timer(SplashTokens.reducedMotionDuration, () {
        if (!mounted) return;
        _reducedTimerDone = true;
        _finishIfReady();
      });
    } else {
      _controller.forward();
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedSplashOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isAuthReady && widget.isAuthReady) {
      _slowAuthTimer?.cancel();
      if (_showSlowHint) setState(() => _showSlowHint = false);
      if (_reducedMotion) {
        _finishIfReady();
      } else if (_holdingForAuth) {
        _holdingForAuth = false;
        _controller.forward();
      } else if (_controller.status == AnimationStatus.completed) {
        _finishIfReady();
      }
    }
  }

  void _onTick() {
    if (_reducedMotion || _completed) return;
    if (!widget.isAuthReady &&
        !_holdingForAuth &&
        _controller.value >= SplashTokens.holdBeforeFadeProgress) {
      _holdingForAuth = true;
      _controller.stop();
      _slowAuthTimer?.cancel();
      _slowAuthTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted || widget.isAuthReady) return;
        setState(() => _showSlowHint = true);
      });
    }
  }

  void _finishIfReady() {
    if (_completed || !mounted) return;
    if (!widget.isAuthReady) return;
    if (_reducedMotion && !_reducedTimerDone) return;
    if (!_reducedMotion && _controller.status != AnimationStatus.completed) {
      return;
    }
    _completed = true;
    _pulseController.stop();
    widget.onFinished();
  }

  @override
  void dispose() {
    _reducedTimer?.cancel();
    _slowAuthTimer?.cancel();
    _controller.removeListener(_onTick);
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reducedMotion) {
      return _buildFrame(
        screenOpacity: 1.0,
        pinOffsetY: 0.0,
        routeProgress: 1.0,
        dotScale: 1.0,
        wordmarkOpacity: 1.0,
        wordmarkOffsetY: 0.0,
        haloProgress: 0.0,
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _pulseController]),
      builder: (context, _) {
        return _buildFrame(
          screenOpacity: _screenFadeAnim.value,
          pinOffsetY: _pinDropAnim.value + _pulseBobAnim.value,
          routeProgress: _routeDrawAnim.value,
          dotScale: _routeDotAnim.value,
          wordmarkOpacity: _wordmarkOpacityAnim.value,
          wordmarkOffsetY: _wordmarkRiseAnim.value,
          haloProgress: _pulseHaloAnim.value,
        );
      },
    );
  }

  Widget _buildFrame({
    required double screenOpacity,
    required double pinOffsetY,
    required double routeProgress,
    required double dotScale,
    required double wordmarkOpacity,
    required double wordmarkOffsetY,
    required double haloProgress,
  }) {
    return IgnorePointer(
      ignoring: screenOpacity <= 0.05,
      child: Opacity(
        opacity: screenOpacity.clamp(0.0, 1.0),
        child: ColoredBox(
          color: SplashTokens.brandBlue,
          child: SizedBox.expand(
            child: SafeArea(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (haloProgress > 0.0)
                    Center(
                      child: Container(
                        width: SplashTokens.splashLogoSize + 24 + haloProgress * 22,
                        height: SplashTokens.splashLogoSize + 24 + haloProgress * 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white
                              .withValues(alpha: 0.14 * (1.0 - haloProgress * 0.5)),
                        ),
                      ),
                    ),
                  // LogoMark putih di tengah (posisi identik dengan splash native)
                  Center(
                    child: Semantics(
                      label: 'Logo Tripku',
                      child: widget.useHero
                          ? Hero(
                              tag: SplashTokens.logoHeroTag,
                              child: LogoMark(
                                size: SplashTokens.splashLogoSize,
                                color: SplashTokens.onBrandBlue,
                                pinOffsetY: pinOffsetY,
                                routeProgress: routeProgress,
                                dotScale: dotScale,
                              ),
                            )
                          : LogoMark(
                              size: SplashTokens.splashLogoSize,
                              color: SplashTokens.onBrandBlue,
                              pinOffsetY: pinOffsetY,
                              routeProgress: routeProgress,
                              dotScale: dotScale,
                            ),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: SplashTokens.wordmarkBottomPadding,
                    child: Transform.translate(
                      offset: Offset(0, wordmarkOffsetY),
                      child: Opacity(
                        opacity: wordmarkOpacity.clamp(0.0, 1.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const TripkuWordmark(
                              color: SplashTokens.onBrandBlue,
                            ),
                            if (_showSlowHint) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Memuat akun...',
                                style: TextStyle(
                                  fontFamily: SplashTokens.wordmarkFontFamily,
                                  fontSize: 13,
                                  color: SplashTokens.onBrandBlue
                                      .withValues(alpha: 0.8),
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
