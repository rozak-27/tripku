import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../widgets/auth_ui.dart';
import '../../widgets/chunky_button.dart';
import '../../widgets/common.dart';
import '../../widgets/splash_tokens.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    required this.onBack,
    required this.onSwitchToSignIn,
  });

  final VoidCallback onBack;
  final VoidCallback onSwitchToSignIn;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _obscure = true;
  bool _submitted = false;
  bool _loadingEmail = false;
  bool _loadingGoogle = false;

  String? _emailError;
  String? _passwordError;

  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  bool get _busy => _loadingEmail || _loadingGoogle;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => _showLegalSheet(isTerms: true);
    _privacyTap = TapGestureRecognizer()..onTap = () => _showLegalSheet(isTerms: false);
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _revalidateEmail(String value) {
    if (!_submitted) return;
    final next = AuthValidators.validateEmail(value);
    if (next != _emailError) setState(() => _emailError = next);
  }

  void _revalidatePassword(String value) {
    if (!_submitted) return;
    final next = AuthValidators.validatePassword(value);
    if (next != _passwordError) setState(() => _passwordError = next);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final trimmedEmail = _email.text.trim();
    if (_email.text != trimmedEmail) {
      _email.value = _email.value.copyWith(
        text: trimmedEmail,
        selection: TextSelection.collapsed(offset: trimmedEmail.length),
      );
    }

    final emailErr = AuthValidators.validateEmail(trimmedEmail);
    final passErr = AuthValidators.validatePassword(_password.text);
    setState(() {
      _submitted = true;
      _emailError = emailErr;
      _passwordError = passErr;
    });
    if (emailErr != null || passErr != null) return;

    setState(() => _loadingEmail = true);
    final auth = context.read<AuthService>();
    try {
      await auth.register(_name.text.trim(), trimmedEmail, _password.text);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.messageForError(e));
    } finally {
      if (mounted) setState(() => _loadingEmail = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_busy) return;
    setState(() => _loadingGoogle = true);
    final auth = context.read<AuthService>();
    try {
      await auth.signInWithGoogle();
    } catch (e) {
      if (mounted) showSnack(context, AuthService.messageForError(e));
    } finally {
      if (mounted) setState(() => _loadingGoogle = false);
    }
  }

  void _showLegalSheet({required bool isTerms}) {
    final p = AuthPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isTerms ? 'Ketentuan Layanan' : 'Kebijakan Privasi',
                  style: TextStyle(
                    fontFamily: SplashTokens.wordmarkFontFamily,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  isTerms
                      ? 'Akun Tripku digunakan untuk menyimpan rencana perjalanan, jadwal, anggaran, dan checklist pribadi milikmu.'
                      : 'Data akun dan rencana perjalananmu disimpan di Firebase sesuai akun yang kamu gunakan dan tidak dibagikan ke pihak ketiga.',
                  style: TextStyle(
                    fontFamily: SplashTokens.wordmarkFontFamily,
                    fontWeight: FontWeight.w400,
                    fontSize: 14,
                    height: 1.5,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                ChunkyButton(
                  label: 'MENGERTI',
                  variant: ChunkyButtonVariant.secondary,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette.of(context);
    return AuthScreenScaffold(
      topBar: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            tooltip: 'Kembali',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: _busy ? null : widget.onBack,
            icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
          ),
        ),
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Text(
              'Buat profilmu',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTokens.wordmarkFontFamily,
                fontWeight: FontWeight.w700,
                fontSize: 24,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 28),
            AuthTextField(
              controller: _name,
              label: 'Nama (opsional)',
              hint: 'Nama lengkap',
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _email,
              label: 'Email',
              hint: 'nama@email.com',
              errorText: _emailError,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              onChanged: _revalidateEmail,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _password,
              label: 'Kata sandi',
              hint: 'Minimal 6 karakter',
              errorText: _passwordError,
              enabled: !_busy,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              onToggleObscure: () => setState(() => _obscure = !_obscure),
              onChanged: _revalidatePassword,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 24),
            ChunkyButton(
              label: 'BUAT AKUN',
              variant: ChunkyButtonVariant.primary,
              isLoading: _loadingEmail,
              onPressed: _busy ? null : _submit,
            ),
            const SizedBox(height: 20),
            const AuthOrDivider(),
            const SizedBox(height: 20),
            ChunkyButton(
              label: 'LANJUT DENGAN GOOGLE',
              variant: ChunkyButtonVariant.secondary,
              leading: const GoogleGMark(size: 20),
              isLoading: _loadingGoogle,
              onPressed: _busy ? null : _continueWithGoogle,
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: p.textSecondary,
                ),
                onPressed: _busy ? null : widget.onSwitchToSignIn,
                child: Text.rich(
                  TextSpan(
                    text: 'Sudah punya akun? ',
                    style: TextStyle(
                      fontFamily: SplashTokens.wordmarkFontFamily,
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                      color: p.textSecondary,
                    ),
                    children: [
                      TextSpan(
                        text: 'Masuk',
                        style: TextStyle(
                          fontFamily: SplashTokens.wordmarkFontFamily,
                          fontWeight: FontWeight.w700,
                          color: p.accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: 'Dengan membuat akun, kamu menyetujui ',
                style: TextStyle(
                  fontFamily: SplashTokens.wordmarkFontFamily,
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                  height: 1.5,
                  color: p.textSecondary,
                ),
                children: [
                  TextSpan(
                    text: 'Ketentuan',
                    recognizer: _termsTap,
                    style: TextStyle(
                      fontFamily: SplashTokens.wordmarkFontFamily,
                      fontWeight: FontWeight.w700,
                      color: p.accentText,
                      decoration: TextDecoration.underline,
                      decorationColor: p.accentText,
                    ),
                  ),
                  const TextSpan(text: ' dan '),
                  TextSpan(
                    text: 'Kebijakan Privasi',
                    recognizer: _privacyTap,
                    style: TextStyle(
                      fontFamily: SplashTokens.wordmarkFontFamily,
                      fontWeight: FontWeight.w700,
                      color: p.accentText,
                      decoration: TextDecoration.underline,
                      decorationColor: p.accentText,
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
