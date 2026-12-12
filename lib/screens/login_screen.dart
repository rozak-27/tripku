import 'package:flutter/material.dart';

import 'auth/onboarding_screen.dart';
import 'auth/sign_in_screen.dart';
import 'auth/sign_up_screen.dart';
import 'auth/welcome_screen.dart';

enum _AuthStep {
  welcome,
  onboardingOrigin,
  onboardingInterests,
  onboardingStyle,
  signUp,
  signIn,
}

/// Pintu masuk autentikasi bertahap:
/// Welcome -> Berangkat dari mana? -> Liburan seperti apa? -> Gaya perjalananmu -> Buat Akun / Masuk.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  _AuthStep _step = _AuthStep.welcome;
  String _originCity = '';
  Set<String> _interests = {'Pantai', 'Kuliner'};

  void _go(_AuthStep next) {
    if (_step == next) return;
    setState(() => _step = next);
  }

  void _handleBack() {
    switch (_step) {
      case _AuthStep.onboardingOrigin:
      case _AuthStep.signIn:
        _go(_AuthStep.welcome);
      case _AuthStep.onboardingInterests:
        _go(_AuthStep.onboardingOrigin);
      case _AuthStep.onboardingStyle:
        _go(_AuthStep.onboardingInterests);
      case _AuthStep.signUp:
        _go(_AuthStep.onboardingStyle);
      case _AuthStep.welcome:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final Widget page = switch (_step) {
      _AuthStep.welcome => WelcomeScreen(
          key: const ValueKey('auth_welcome'),
          onStartSignUp: () => _go(_AuthStep.onboardingOrigin),
          onStartSignIn: () => _go(_AuthStep.signIn),
        ),
      _AuthStep.onboardingOrigin => OnboardingOriginScreen(
          key: const ValueKey('auth_onboarding_origin'),
          initialOrigin: _originCity,
          onBack: () => _go(_AuthStep.welcome),
          onSelectOrigin: (city) {
            _originCity = city;
            _go(_AuthStep.onboardingInterests);
          },
        ),
      _AuthStep.onboardingInterests => OnboardingInterestsScreen(
          key: const ValueKey('auth_onboarding_interests'),
          initialInterests: _interests,
          onBack: () => _go(_AuthStep.onboardingOrigin),
          onConfirm: (picked) {
            _interests = picked;
            _go(_AuthStep.onboardingStyle);
          },
        ),
      _AuthStep.onboardingStyle => OnboardingStyleScreen(
          key: const ValueKey('auth_onboarding_style'),
          originCity: _originCity,
          onBack: () => _go(_AuthStep.onboardingInterests),
          onConfirm: (_) => _go(_AuthStep.signUp),
        ),
      _AuthStep.signUp => SignUpScreen(
          key: const ValueKey('auth_signup'),
          onBack: () => _go(_AuthStep.onboardingStyle),
          onSwitchToSignIn: () => _go(_AuthStep.signIn),
        ),
      _AuthStep.signIn => SignInScreen(
          key: const ValueKey('auth_signin'),
          onBack: () => _go(_AuthStep.welcome),
          onSwitchToSignUp: () => _go(_AuthStep.onboardingOrigin),
        ),
    };

    return PopScope(
      canPop: _step == _AuthStep.welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step != _AuthStep.welcome) {
          _handleBack();
        }
      },
      child: AnimatedSwitcher(
        duration: disableAnim
            ? Duration.zero
            : const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: page,
      ),
    );
  }
}
