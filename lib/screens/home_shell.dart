import 'package:flutter/material.dart';

import '../widgets/flat_icons.dart';
import '../widgets/glass_tokens.dart';
import 'explore/explore_screen.dart';
import 'home/home_screen.dart';
import 'profile_screen.dart';
import 'trips/trips_screen.dart';

class HomeShellScope extends InheritedWidget {
  const HomeShellScope({
    super.key,
    required this.currentIndex,
    required this.switchTab,
    required super.child,
  });

  final int currentIndex;
  final ValueChanged<int> switchTab;

  static HomeShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeShellScope>();

  @override
  bool updateShouldNotify(covariant HomeShellScope oldWidget) =>
      oldWidget.currentIndex != currentIndex;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [
    HomeScreen(),
    ExploreScreen(),
    TripsScreen(),
    ProfileScreen(),
  ];

  void _switchTab(int next) {
    if (next == _index || next < 0 || next >= _pages.length) return;
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return HomeShellScope(
      currentIndex: _index,
      switchTab: _switchTab,
      child: Scaffold(
        extendBody: true,
        body: AmbientBackground(
          child: Stack(
            children: [
              IndexedStack(index: _index, children: _pages),
              Positioned(
                left: 0,
                right: 0,
                bottom: bottomSafe + 12,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: GlassContainer(
                        borderRadius: BorderRadius.circular(24),
                        enableBlur: false,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 6),
                        child: Row(
                          children: [
                            _NavItem(
                              label: 'Beranda',
                              iconType: FlatIconType.home,
                              activeTone: FlatIconTone.blue,
                              selected: _index == 0,
                              onTap: () => _switchTab(0),
                              theme: theme,
                            ),
                            _NavItem(
                              label: 'Jelajah',
                              iconType: FlatIconType.explore,
                              activeTone: FlatIconTone.green,
                              selected: _index == 1,
                              onTap: () => _switchTab(1),
                              theme: theme,
                            ),
                            _NavItem(
                              label: 'Trip Saya',
                              iconType: FlatIconType.luggage,
                              activeTone: FlatIconTone.orange,
                              selected: _index == 2,
                              onTap: () => _switchTab(2),
                              theme: theme,
                            ),
                            _NavItem(
                              label: 'Profil',
                              iconType: FlatIconType.profile,
                              activeTone: FlatIconTone.purple,
                              selected: _index == 3,
                              onTap: () => _switchTab(3),
                              theme: theme,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.iconType,
    required this.activeTone,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  final String label;
  final FlatIconType iconType;
  final FlatIconTone activeTone;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final scheme = theme.colorScheme;
    final pillBg = selected ? scheme.primaryContainer : Colors.transparent;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: CoreFlatIcon(
                    iconType,
                    size: 22,
                    tone: selected ? activeTone : FlatIconTone.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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
