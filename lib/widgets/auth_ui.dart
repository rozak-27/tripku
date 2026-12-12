import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'splash_tokens.dart';

/// Palet warna datar khusus layar autentikasi (tanpa glass, tanpa gradien).
class AuthPalette {
  const AuthPalette._({
    required this.background,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.inputFill,
    required this.accent,
    required this.accentText,
    required this.error,
    required this.isDark,
  });

  final Color background;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color inputFill;
  final Color accent;
  final Color accentText;
  final Color error;
  final bool isDark;

  static AuthPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const AuthPalette._(
        background: Color(0xFF0D1526),
        textPrimary: Color(0xFFF4F8FD),
        textSecondary: Color(0xFFA7B8D4),
        border: Color(0xFF243656),
        inputFill: Color(0xFF142038),
        accent: SplashTokens.brandBlue,
        accentText: Color(0xFF8CC8FF),
        error: Color(0xFFF87171),
        isDark: true,
      );
    }
    return const AuthPalette._(
      background: Color(0xFFF4F8FD),
      textPrimary: Color(0xFF0F1D3A),
      textSecondary: Color(0xFF4B5E7E),
      border: Color(0xFFD6E4F5),
      inputFill: Color(0xFFFFFFFF),
      accent: SplashTokens.brandBlue,
      accentText: SplashTokens.brandBlue,
      error: Color(0xFFD9383A),
      isDark: false,
    );
  }
}

/// Wadah layar auth datar dengan margin 24px dan lebar maksimal 400px di web/layar lebar.
class AuthScreenScaffold extends StatelessWidget {
  const AuthScreenScaffold({
    super.key,
    required this.child,
    this.topBar,
  });

  final Widget child;
  final Widget? topBar;

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?topBar,
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.only(bottom: 24),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math.max(0, constraints.maxHeight - 24),
                            ),
                            child: child,
                          ),
                        );
                      },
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

/// Kolom input datar radius 16, border 2px aksen saat fokus, 2px merah + pesan 13 saat error.
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.errorText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.obscureText = false,
    this.onToggleObscure,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final VoidCallback? onToggleObscure;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette.of(context);
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final borderColor = hasError
        ? p.error
        : _focused
            ? p.accent
            : p.border;
    final borderWidth = (hasError || _focused) ? 2.0 : 1.5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontFamily: SplashTokens.wordmarkFontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 120),
          constraints: const BoxConstraints(minHeight: 52),
          decoration: BoxDecoration(
            color: p.inputFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          alignment: Alignment.center,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  obscureText: widget.obscureText,
                  keyboardType: widget.keyboardType,
                  textCapitalization: widget.textCapitalization,
                  textInputAction: widget.textInputAction,
                  autofillHints: widget.autofillHints,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  style: TextStyle(
                    fontFamily: SplashTokens.wordmarkFontFamily,
                    fontWeight: FontWeight.w400,
                    fontSize: 16,
                    color: p.textPrimary,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.fromLTRB(
                      16,
                      14,
                      widget.onToggleObscure != null ? 4 : 16,
                      14,
                    ),
                    hintText: widget.hint,
                    hintStyle: TextStyle(
                      fontFamily: SplashTokens.wordmarkFontFamily,
                      fontWeight: FontWeight.w400,
                      fontSize: 16,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ),
              if (widget.onToggleObscure != null)
                IconButton(
                  tooltip: widget.obscureText
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: widget.enabled ? widget.onToggleObscure : null,
                  icon: Icon(
                    widget.obscureText
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: p.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            widget.errorText!,
            style: TextStyle(
              fontFamily: SplashTokens.wordmarkFontFamily,
              fontWeight: FontWeight.w400,
              fontSize: 13,
              color: p.error,
            ),
          ),
        ],
      ],
    );
  }
}

/// Garis pemisah horizontal dengan teks "ATAU" di tengah.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette.of(context);
    return Row(
      children: [
        Expanded(child: Container(height: 1.5, color: p.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'ATAU',
            style: TextStyle(
              fontFamily: SplashTokens.wordmarkFontFamily,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 0.6,
              color: p.textSecondary,
            ),
          ),
        ),
        Expanded(child: Container(height: 1.5, color: p.border)),
      ],
    );
  }
}

/// Validasi email dan password spesifik per isian dalam bahasa Indonesia.
abstract final class AuthValidators {
  static String? validateEmail(String raw) {
    final email = raw.trim();
    if (email.isEmpty) return 'Masukkan alamat email.';
    final parts = email.split('@');
    if (parts.length != 2 ||
        parts[0].isEmpty ||
        !parts[1].contains('.') ||
        parts[1].startsWith('.') ||
        parts[1].endsWith('.')) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static String? validatePassword(String value) {
    if (value.isEmpty) return 'Masukkan kata sandi.';
    if (value.length < 6) return 'Kata sandi minimal 6 karakter.';
    return null;
  }
}

/// Logo "G" 4 warna sesuai pedoman warna merek resmi Google Identity.
class GoogleGMark extends StatelessWidget {
  const GoogleGMark({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size + (isDark ? 6 : 0),
      height: size + (isDark ? 6 : 0),
      padding: EdgeInsets.all(isDark ? 3 : 0),
      decoration: isDark
          ? const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            )
          : null,
      child: CustomPaint(
        size: Size.square(size),
        painter: const _GoogleGPainter(),
      ),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    double deg(double d) => d * math.pi / 180.0;

    paint.color = _red;
    canvas.drawArc(arcRect, deg(-148), deg(104), false, paint);

    paint.color = _yellow;
    canvas.drawArc(arcRect, deg(148), deg(64), false, paint);

    paint.color = _green;
    canvas.drawArc(arcRect, deg(46), deg(102), false, paint);

    paint.color = _blue;
    canvas.drawArc(arcRect, deg(-10), deg(58), false, paint);

    final barPaint = Paint()
      ..color = _blue
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final cy = size.height * 0.5;
    final barHeight = stroke * 0.92;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(
          size.width * 0.50,
          cy - barHeight * 0.45,
          size.width * 0.96,
          cy + barHeight * 0.55,
        ),
        topRight: Radius.circular(stroke * 0.25),
        bottomRight: Radius.circular(stroke * 0.25),
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
