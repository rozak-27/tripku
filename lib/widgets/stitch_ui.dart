import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/theme_controller.dart';
import 'glass_tokens.dart';

/// Penanda bahwa subtree berada di dalam bottom sheet kaca pekat (`SheetScaffold`),
/// sehingga komponen input di dalamnya memakai fill `dense` tanpa `BackdropFilter` ganda.
class GlassSheetScope extends InheritedWidget {
  const GlassSheetScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSheetScope>() != null;

  @override
  bool updateShouldNotify(covariant GlassSheetScope oldWidget) => false;
}

/// 12 ikon perjalanan resmi berupa const Map (aman untuk tree-shaking build rilis).
const stitchTripIcons = <String, IconData>{
  'beach_access': Icons.beach_access_rounded,
  'landscape': Icons.landscape_rounded,
  'forest': Icons.forest_rounded,
  'temple_buddhist': Icons.temple_buddhist_rounded,
  'location_city': Icons.location_city_rounded,
  'restaurant': Icons.restaurant_rounded,
  'flight': Icons.flight_rounded,
  'sailing': Icons.sailing_rounded,
  'hiking': Icons.hiking_rounded,
  'castle': Icons.castle_rounded,
  'photo_camera': Icons.photo_camera_rounded,
  'luggage': Icons.luggage_rounded,
};

/// Memetakan kunci ikon Stitch atau emoji lama ke Material IconData (fallback ke luggage).
IconData resolveTripIconData(String keyOrEmoji) {
  final direct = stitchTripIcons[keyOrEmoji];
  if (direct != null) return direct;
  return switch (keyOrEmoji) {
    '🏖️' || '🏝️' || '🐠' => Icons.beach_access_rounded,
    '🏔️' || '🌋' || '🏞️' => Icons.landscape_rounded,
    '🦎' || '🏕️' => Icons.forest_rounded,
    '🛕' || '⛩️' => Icons.temple_buddhist_rounded,
    '🏙️' || '🗼' || '🦁' || '🌄' => Icons.location_city_rounded,
    '🍽️' || '🍜' || '🍲' => Icons.restaurant_rounded,
    '✈️' => Icons.flight_rounded,
    '🚢' => Icons.sailing_rounded,
    '🎒' => Icons.hiking_rounded,
    '🏯' => Icons.castle_rounded,
    _ => Icons.luggage_rounded,
  };
}

class MobileFrame extends StatelessWidget {
  const MobileFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    );
  }
}

BorderRadius segmentedRadius(int index, int total) {
  const outer = Radius.circular(28);
  const inner = Radius.circular(8);
  if (total <= 1) return const BorderRadius.all(outer);
  if (index == 0) {
    return const BorderRadius.only(
      topLeft: outer,
      topRight: outer,
      bottomLeft: inner,
      bottomRight: inner,
    );
  }
  if (index == total - 1) {
    return const BorderRadius.only(
      topLeft: inner,
      topRight: inner,
      bottomLeft: outer,
      bottomRight: outer,
    );
  }
  return const BorderRadius.all(inner);
}

/// Satu kartu glass utuh untuk satu grup daftar (SATU GlassContainer per kartu,
/// bukan satu BackdropFilter per baris) dengan garis pemisah tipis di dalamnya.
class StitchSegmentedList extends StatelessWidget {
  const StitchSegmentedList({
    super.key,
    required this.children,
    this.dense,
    this.enableBlur,
  });

  final List<Widget> children;
  final bool? dense;
  final bool? enableBlur;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final inSheet = GlassSheetScope.of(context);

    final effectiveDense = dense ?? inSheet;
    final effectiveBlur = enableBlur ?? !inSheet;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : scheme.outlineVariant.withValues(alpha: 0.45);

    return GlassContainer(
      borderRadius: const BorderRadius.all(Radius.circular(28)),
      dense: effectiveDense,
      enableBlur: effectiveBlur,
      showShadow: !inSheet,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: dividerColor,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class StitchFilterChip extends StatelessWidget {
  const StitchFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    final bgColor = selected
        ? (isDark ? scheme.primary : scheme.primaryContainer)
        : scheme.surfaceContainer;
    final fgColor = selected
        ? (isDark ? scheme.onPrimary : scheme.primary)
        : scheme.onSurfaceVariant;
    final borderColor = selected ? scheme.primary : scheme.outlineVariant;

    final inner = InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: fgColor),
              const SizedBox(width: 6),
            ] else if (selected) ...[
              Icon(Icons.check_rounded, size: 18, color: fgColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: textTheme.labelLarge?.copyWith(
                color: fgColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor, width: selected ? 2 : 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }
}

/// Lingkaran ikon pastel lembut untuk kartu Ringkasan Trip & Profil (Toon Colourful).
class PastelIconBadge extends StatelessWidget {
  const PastelIconBadge({
    super.key,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.size = 44,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: size * 0.5, color: iconColor),
    );
  }
}

class StitchSectionHeader extends StatelessWidget {
  const StitchSectionHeader({
    super.key,
    required this.title,
    this.trailingText,
    this.trailing,
  });

  final String title;
  final String? trailingText;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(title, style: textTheme.labelMedium)),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Flexible(child: trailing!),
          ] else if (trailingText != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                trailingText!,
                textAlign: TextAlign.end,
                style: textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tombol ikon kaca bulat:
/// - `overPhoto: true` -> tetap memakai glass putih opacity 0.25 untuk header foto.
/// - `overPhoto: false` -> memakai `GlassContainer` standar dengan ikon solid tema.
class StitchGlassIconButton extends StatelessWidget {
  const StitchGlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.overPhoto = false,
    this.enableBlur = true,
    this.iconColor,
    this.size = 48,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool overPhoto;
  final bool enableBlur;
  final Color? iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget button;
    if (overPhoto) {
      Widget inner = Material(
        color: Colors.white.withValues(alpha: GlassTokens.photoButtonFill),
        shape: CircleBorder(
          side: BorderSide(
            color: Colors.white.withValues(alpha: GlassTokens.photoButtonBorder),
            width: GlassTokens.borderWidth,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 24, color: Colors.white),
          ),
        ),
      );

      if (GlassTokens.glassEnabled && enableBlur) {
        inner = RepaintBoundary(
          child: ClipOval(
            child: BackdropFilter.grouped(
              filter: ImageFilter.blur(
                sigmaX: GlassTokens.blurSigma,
                sigmaY: GlassTokens.blurSigma,
              ),
              child: inner,
            ),
          ),
        );
      }
      button = inner;
    } else {
      button = GlassContainer(
        borderRadius: BorderRadius.circular(999),
        enableBlur: enableBlur,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              icon,
              size: 24,
              color: iconColor ?? scheme.primary,
            ),
          ),
        ),
      );
    }

    return tooltip != null ? Tooltip(message: tooltip!, child: button) : button;
  }
}

class StitchMainPageShell extends StatefulWidget {
  const StitchMainPageShell({
    super.key,
    required this.title,
    this.onAddTrip,
    required this.children,
    this.subtitle,
    this.headerExtra,
    this.headerTrailing,
    this.showBackButton = false,
    this.showThemeToggle = false,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onAddTrip;
  final List<Widget> children;
  final Widget? headerExtra;
  final Widget? headerTrailing;
  final bool showBackButton;
  final bool showThemeToggle;

  @override
  State<StitchMainPageShell> createState() => _StitchMainPageShellState();
}

class _StitchMainPageShellState extends State<StitchMainPageShell> {
  final _scrollController = ScrollController();
  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final next = _scrollController.hasClients && _scrollController.offset > 44;
    if (next != _collapsed) setState(() => _collapsed = next);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final themeCtrl = context.watch<ThemeController>();
    final padding = MediaQuery.paddingOf(context);
    final topPad = padding.top;
    final bottomPad = padding.bottom;

    final collapsedBg = GlassTokens.glassEnabled
        ? Colors.white.withValues(
            alpha: isDark ? GlassTokens.fillDark : GlassTokens.fillLight,
          )
        : scheme.surfaceContainer;
    final collapsedBorder = GlassTokens.glassEnabled
        ? Colors.white.withValues(
            alpha: isDark ? GlassTokens.borderDark : GlassTokens.borderLight,
          )
        : scheme.outlineVariant.withValues(alpha: 0.45);

    Widget topBarContent = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 8),
      decoration: BoxDecoration(
        color: _collapsed ? collapsedBg : Colors.transparent,
        border: Border(
          bottom: BorderSide(
            color: _collapsed ? collapsedBorder : Colors.transparent,
            width: GlassTokens.borderWidth,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (widget.showBackButton) ...[
            StitchGlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Kembali',
              iconColor: scheme.onSurface,
              enableBlur: false,
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: _collapsed ? 1 : 0,
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.showThemeToggle)
                StitchGlassIconButton(
                  icon: themeCtrl.isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  tooltip: 'Ganti tema terang atau gelap',
                  iconColor: scheme.onSurfaceVariant,
                  enableBlur: false,
                  onTap: themeCtrl.toggleTheme,
                ),
              if (widget.headerTrailing != null) ...[
                if (widget.showThemeToggle) const SizedBox(width: 8),
                widget.headerTrailing!,
              ],
              if (widget.onAddTrip != null) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Buat rencana liburan baru',
                  child: Material(
                    color: scheme.primary,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: widget.onAddTrip!,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.add_rounded,
                          size: 24,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    // Hanya aktifkan 1 BackdropFilter pada topBar saat benar-benar tergulung
    if (_collapsed && GlassTokens.glassEnabled) {
      topBarContent = RepaintBoundary(
        child: ClipRect(
          child: BackdropFilter.grouped(
            filter: ImageFilter.blur(
              sigmaX: GlassTokens.blurSigma,
              sigmaY: GlassTokens.blurSigma,
            ),
            child: topBarContent,
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: MobileFrame(
        child: Stack(
          children: [
            ListView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(
                16,
                topPad + 64,
                16,
                132 + bottomPad,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title, style: theme.textTheme.headlineLarge),
                      if (widget.subtitle != null &&
                          widget.subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle!,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.headerExtra != null) ...[
                  const SizedBox(height: 16),
                  widget.headerExtra!,
                ],
                const SizedBox(height: 24),
                ...widget.children,
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: topBarContent,
            ),
          ],
        ),
      ),
    );
  }
}

class StitchModalFieldRow extends StatelessWidget {
  const StitchModalFieldRow({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final content = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(child: child),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.unfold_more_rounded,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );
    return onTap != null ? InkWell(onTap: onTap, child: content) : content;
  }
}

Future<T?> showStitchBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.74 : 0.35),
    builder: builder,
  );
}
