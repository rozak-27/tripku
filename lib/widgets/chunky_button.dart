import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'splash_tokens.dart';

enum ChunkyButtonVariant { primary, secondary, success }

/// Chunky 3D button with a 4px bottom lip that compresses on press.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ChunkyButtonVariant.primary,
    this.isLoading = false,
    this.leading,
    this.height = 52.0,
  });

  final String label;
  final VoidCallback? onPressed;
  final ChunkyButtonVariant variant;
  final bool isLoading;
  final Widget? leading;
  final double height;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  static const double _depth = 4.0;
  static const double _radius = 16.0;
  static const Duration _pressDuration = Duration(milliseconds: 100);

  bool _pressed = false;
  bool _focused = false;
  bool _tapLocked = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (!_enabled || _tapLocked) return;
    _tapLocked = true;
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
    Future<void>.delayed(_pressDuration, () {
      _tapLocked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isSecondary = widget.variant == ChunkyButtonVariant.secondary;
    final buttonHeight = widget.height;

    final Color faceColor;
    final Color edgeColor;
    final Color borderColor;
    final Color textColor;

    switch (widget.variant) {
      case ChunkyButtonVariant.primary:
        const base = Color(0xFF1CB0F6);
        const lip = Color(0xFF1899D6);
        faceColor = _enabled ? base : base.withValues(alpha: 0.45);
        edgeColor = _enabled ? lip : lip.withValues(alpha: 0.35);
        borderColor = Colors.transparent;
        textColor = Colors.white;
      case ChunkyButtonVariant.success:
        const base = Color(0xFF58CC02);
        const lip = Color(0xFF46A302);
        faceColor = _enabled ? base : base.withValues(alpha: 0.45);
        edgeColor = _enabled ? lip : lip.withValues(alpha: 0.35);
        borderColor = Colors.transparent;
        textColor = Colors.white;
      case ChunkyButtonVariant.secondary:
        faceColor = isDark ? const Color(0xFF142038) : const Color(0xFFFFFFFF);
        edgeColor = isDark ? const Color(0xFF243656) : const Color(0xFFE5E5E5);
        borderColor = edgeColor;
        final baseAccent =
            isDark ? const Color(0xFF7DD3FC) : const Color(0xFF1899D6);
        textColor = _enabled ? baseAccent : baseAccent.withValues(alpha: 0.45);
    }

    final activeDepth = (_pressed && _enabled) ? 0.0 : _depth;
    final topOffset = _depth - activeDepth;
    final animDuration = disableAnim ? Duration.zero : _pressDuration;

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _handleTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: () => _setPressed(false),
          onTap: _enabled ? _handleTap : null,
          child: SizedBox(
            height: buttonHeight + _depth,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: buttonHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: edgeColor,
                      borderRadius: BorderRadius.circular(_radius),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: animDuration,
                  curve: Curves.easeOut,
                  left: 0,
                  right: 0,
                  top: topOffset,
                  height: buttonHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: faceColor,
                      borderRadius: BorderRadius.circular(_radius),
                      border: _focused
                          ? Border.all(
                              color: !isSecondary
                                  ? (isDark ? Colors.white : const Color(0xFF1254B0))
                                  : const Color(0xFF1A73E8),
                              width: 2.5,
                            )
                          : isSecondary
                              ? Border.all(color: borderColor, width: 2)
                              : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          if (widget.isLoading) ...[
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ] else if (widget.leading != null) ...[
                            widget.leading!,
                            const SizedBox(width: 10),
                          ],
                          Flexible(
                            child: Text(
                              widget.label.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: SplashTokens.wordmarkFontFamily,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                letterSpacing: 0.6,
                                color: textColor,
                              ),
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
        ),
      ),
    );
  }
}
