import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../widgets/auth_ui.dart';
import '../../widgets/chunky_button.dart';
import '../../widgets/common.dart';
import '../../widgets/splash_tokens.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.onBack,
    required this.onSwitchToSignUp,
  });

  final VoidCallback onBack;
  final VoidCallback onSwitchToSignUp;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _obscure = true;
  bool _submitted = false;
  bool _loadingEmail = false;
  bool _loadingGoogle = false;

  String? _emailError;
  String? _passwordError;

  bool get _busy => _loadingEmail || _loadingGoogle;

  @override
  void dispose() {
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
      await auth.signIn(trimmedEmail, _password.text);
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

  Future<void> _openResetPasswordSheet() async {
    if (_busy) return;
    final p = AuthPalette.of(context);
    final resetCtrl = TextEditingController(text: _email.text.trim());
    String? sheetErr;
    bool sending = false;

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: p.background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              Future<void> sendReset() async {
                if (sending) return;
                final clean = resetCtrl.text.trim();
                final err = AuthValidators.validateEmail(clean);
                if (err != null) {
                  setSheetState(() => sheetErr = err);
                  return;
                }
                setSheetState(() {
                  sending = true;
                  sheetErr = null;
                });
                try {
                  await context.read<AuthService>().resetPassword(clean);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (mounted) {
                    showSnack(
                      context,
                      'Jika email terdaftar, tautan reset kata sandi telah dikirim.',
                    );
                  }
                } on FirebaseAuthException catch (e) {
                  if (e.code == 'user-not-found') {
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      showSnack(
                        context,
                        'Jika email terdaftar, tautan reset kata sandi telah dikirim.',
                      );
                    }
                  } else {
                    setSheetState(() {
                      sending = false;
                      sheetErr = AuthService.messageFor(e);
                    });
                  }
                } catch (e) {
                  setSheetState(() {
                    sending = false;
                    sheetErr = AuthService.messageForError(e);
                  });
                }
              }

              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    20,
                    24,
                    24 + MediaQuery.viewInsetsOf(ctx).bottom,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Reset kata sandi',
                        style: TextStyle(
                          fontFamily: SplashTokens.wordmarkFontFamily,
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Kami akan mengirim tautan untuk membuat kata sandi baru ke emailmu.',
                        style: TextStyle(
                          fontFamily: SplashTokens.wordmarkFontFamily,
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          height: 1.45,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        controller: resetCtrl,
                        label: 'Email',
                        hint: 'nama@email.com',
                        errorText: sheetErr,
                        enabled: !sending,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (_) {
                          if (sheetErr != null) {
                            setSheetState(() => sheetErr = null);
                          }
                        },
                        onSubmitted: (_) => sendReset(),
                      ),
                      const SizedBox(height: 20),
                      ChunkyButton(
                        label: 'KIRIM TAUTAN RESET',
                        variant: ChunkyButtonVariant.primary,
                        isLoading: sending,
                        onPressed: sending ? null : sendReset,
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      resetCtrl.dispose();
    }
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
              'Masuk',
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
              hint: 'Masukkan kata sandi',
              errorText: _passwordError,
              enabled: !_busy,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onToggleObscure: () => setState(() => _obscure = !_obscure),
              onChanged: _revalidatePassword,
              onSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: p.accentText,
                ),
                onPressed: _busy ? null : _openResetPasswordSheet,
                child: Text(
                  'Lupa kata sandi?',
                  style: TextStyle(
                    fontFamily: SplashTokens.wordmarkFontFamily,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: p.accentText,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ChunkyButton(
              label: 'MASUK',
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
                onPressed: _busy ? null : widget.onSwitchToSignUp,
                child: Text.rich(
                  TextSpan(
                    text: 'Belum punya akun? ',
                    style: TextStyle(
                      fontFamily: SplashTokens.wordmarkFontFamily,
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                      color: p.textSecondary,
                    ),
                    children: [
                      TextSpan(
                        text: 'Daftar',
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
          ],
        ),
      ),
    );
  }
}
