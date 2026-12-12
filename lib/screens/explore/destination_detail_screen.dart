import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/destinations.dart';
import '../../models/trip.dart';
import '../../models/trip_items.dart';
import '../../services/trip_repository.dart';
import '../../utils/format.dart';
import '../../widgets/add_trip_sheet.dart';
import '../../widgets/chunky_button.dart';
import '../../widgets/common.dart';
import '../../widgets/glass_tokens.dart';
import '../../widgets/stitch_ui.dart';
import '../trips/trip_detail_screen.dart';
import 'explore_screen.dart';

class DestinationDetailScreen extends StatefulWidget {
  const DestinationDetailScreen({super.key, required this.destination});
  final Destination destination;

  @override
  State<DestinationDetailScreen> createState() =>
      _DestinationDetailScreenState();
}

class _DestinationDetailScreenState extends State<DestinationDetailScreen> {
  late final Stream<Map<String, WishlistItem>> _wishlist;
  final _scrollController = ScrollController();
  bool _collapsed = false;
  bool? _optimisticFav;

  @override
  void initState() {
    super.initState();
    _wishlist = context.repo.watchWishlist();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final next = _scrollController.hasClients && _scrollController.offset > 170;
    if (next != _collapsed) setState(() => _collapsed = next);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _toggleFav(bool currentFav) async {
    final target = !currentFav;
    setState(() => _optimisticFav = target);
    await context.repo.setFavorite(widget.destination.id, target);
    if (mounted) setState(() => _optimisticFav = null);
  }

  Future<void> _copyTemplateToTrip(Destination d) async {
    final repo = context.repo;
    final trips = await repo.watchTrips().first;
    if (!mounted) return;
    if (trips.isEmpty) {
      final newId = await showAddOrEditTripSheet(
        context,
        destination: d,
        useDestinationTemplate: true,
      );
      if (newId != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: newId)),
        );
      }
      return;
    }

    final chosen = await showStitchBottomSheet<Trip>(
      context: context,
      builder: (ctx) => SheetScaffold(
        title: 'Salin ke trip',
        children: [
          StitchSegmentedList(
            children: [
              for (final t in trips)
                InkWell(
                  onTap: () => Navigator.pop(ctx, t),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(resolveTripIconData(t.emoji),
                            color: Theme.of(ctx).colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.title,
                                  style: Theme.of(ctx).textTheme.labelLarge),
                              Text(
                                '${fmtRange(t.startDate, t.endDate)} · ${t.durationDays} hari',
                                style: Theme.of(ctx)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                        color: Theme.of(ctx)
                                            .colorScheme
                                            .onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: Theme.of(ctx).colorScheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    await repo.addItineraryBatch(
      chosen.id,
      d.buildSampleItinerary(chosen.startDate),
    );
    if (!mounted) return;
    showSnack(context, 'Jadwal 3 hari ditambahkan ke ${chosen.title}');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: chosen.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final topPad = padding.top;
    final bottomPad = padding.bottom;

    final statusBarStyle = !_collapsed
        ? SystemUiOverlayStyle.light
        : (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyle,
      child: Scaffold(
        body: AmbientBackground(
          child: MobileFrame(
            child: StreamBuilder<Map<String, WishlistItem>>(
              stream: _wishlist,
              builder: (context, snap) {
                final wish = snap.data?[d.id];
                final isFav = _optimisticFav ?? (wish != null);

                final collapsedBg = GlassTokens.glassEnabled
                    ? Colors.white.withValues(
                        alpha: isDark
                            ? GlassTokens.fillDark
                            : GlassTokens.fillLight,
                      )
                    : scheme.surfaceContainer;
                final collapsedBorder = GlassTokens.glassEnabled
                    ? Colors.white.withValues(
                        alpha: isDark
                            ? GlassTokens.borderDark
                            : GlassTokens.borderLight,
                      )
                    : scheme.outlineVariant.withValues(alpha: 0.45);

                Widget topBar = AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 8),
                  decoration: BoxDecoration(
                    color: _collapsed ? collapsedBg : Colors.transparent,
                    border: Border(
                      bottom: BorderSide(
                        color:
                            _collapsed ? collapsedBorder : Colors.transparent,
                        width: GlassTokens.borderWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      StitchGlassIconButton(
                        icon: Icons.arrow_back_rounded,
                        size: 44,
                        overPhoto: !_collapsed,
                        enableBlur: !_collapsed,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          opacity: _collapsed ? 1 : 0,
                          child: Text(
                            d.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontSize: 18),
                          ),
                        ),
                      ),
                      StitchGlassIconButton(
                        icon: isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 44,
                        overPhoto: !_collapsed,
                        enableBlur: !_collapsed,
                        tooltip: 'Wishlist',
                        onTap: () => _toggleFav(isFav),
                      ),
                    ],
                  ),
                );

                if (_collapsed && GlassTokens.glassEnabled) {
                  topBar = RepaintBoundary(
                    child: ClipRect(
                      child: BackdropFilter.grouped(
                        filter: ImageFilter.blur(
                          sigmaX: GlassTokens.blurSigma,
                          sigmaY: GlassTokens.blurSigma,
                        ),
                        child: topBar,
                      ),
                    ),
                  );
                }

              return Stack(
                children: [
                  ListView(
                    controller: _scrollController,
                    padding: EdgeInsets.only(bottom: 112 + bottomPad),
                    children: [
                      SizedBox(
                        height: 240 + topPad,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: scheme.primaryContainer),
                            if (d.imageUrl.isNotEmpty)
                              Image.network(
                                d.imageUrl,
                                fit: BoxFit.cover,
                                cacheWidth: 960,
                                errorBuilder: (_, _, _) => Center(
                                  child: Icon(
                                    resolveTripIconData(d.iconKey),
                                    size: 64,
                                    color:
                                        scheme.primary.withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  stops: [0.55, 1.0],
                                  colors: [
                                    Colors.transparent,
                                    Color(0x8C000000),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 16,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    d.name,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(color: Colors.white),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    d.stitchSubtitle,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              d.description,
                              style: theme.textTheme.bodyLarge
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 24),

                            const StitchSectionHeader(
                                title: 'Informasi destinasi'),
                            const SizedBox(height: 8),
                            StitchSegmentedList(
                              children: [
                                _InfoRow(
                                  icon: Icons.payments_outlined,
                                  label: 'Estimasi biaya harian',
                                  value: '${rupiah(d.dailyCost)} / orang',
                                ),
                                _InfoRow(
                                  icon: Icons.wb_sunny_outlined,
                                  label: 'Waktu terbaik',
                                  value: d.bestTime,
                                ),
                                InkWell(
                                  onTap: () => showWishlistTargetSheet(
                                    context,
                                    destination: d,
                                    current: wish,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isFav
                                              ? Icons.favorite_rounded
                                              : Icons.favorite_border_rounded,
                                          size: 24,
                                          color: isFav
                                              ? scheme.primary
                                              : scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text('Target tabungan wishlist',
                                                  style: theme
                                                      .textTheme.labelLarge),
                                              Text(
                                                wish == null
                                                    ? 'Ketuk untuk atur target waktu & tabungan'
                                                    : (wish.targetBudget > 0
                                                        ? '${rupiah(wish.savedAmount)} dari ${rupiah(wish.targetBudget)}'
                                                        : 'Tersimpan di wishlist'),
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                        color: scheme
                                                            .onSurfaceVariant),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(Icons.chevron_right_rounded,
                                            color: scheme.onSurfaceVariant),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            StitchSectionHeader(
                              title: 'Contoh jadwal 3 hari',
                              trailing: TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8),
                                ),
                                onPressed: () => _copyTemplateToTrip(d),
                                child: Text(
                                  'Salin ke trip yang ada',
                                  style: theme.textTheme.labelMedium
                                      ?.copyWith(color: scheme.primary),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...() {
                              final grouped = <int, List<TemplateSpot>>{};
                              for (final spot in d.sampleItinerary) {
                                grouped
                                    .putIfAbsent(spot.day, () => [])
                                    .add(spot);
                              }
                              final days = grouped.keys.toList()..sort();
                              return [
                                for (final day in days) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 4, top: 6, bottom: 6),
                                    child: Text(
                                      'Hari $day',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(color: scheme.primary),
                                    ),
                                  ),
                                  StitchSegmentedList(
                                    enableBlur: false,
                                    children: [
                                      for (final spot in grouped[day]!)
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Row(
                                            children: [
                                              Text(
                                                '${spot.hour.toString().padLeft(2, '0')}:${spot.minute.toString().padLeft(2, '0')}',
                                                style: theme
                                                    .textTheme.labelLarge
                                                    ?.copyWith(
                                                  color: scheme.primary,
                                                  fontFeatures: const [
                                                    FontFeature
                                                        .tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(spot.title,
                                                        style: theme.textTheme
                                                            .labelLarge),
                                                    Text(
                                                      spot.location,
                                                      style: theme
                                                          .textTheme.bodyMedium
                                                          ?.copyWith(
                                                              color: scheme
                                                                  .onSurfaceVariant),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ];
                            }(),
                            const SizedBox(height: 14),

                            const StitchSectionHeader(title: 'Tips perjalanan'),
                            const SizedBox(height: 8),
                            StitchSegmentedList(
                              enableBlur: false,
                              children: [
                                for (final tip in d.tips)
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        Icon(Icons.check_rounded,
                                            size: 20, color: scheme.primary),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(tip,
                                              style: theme.textTheme.bodyLarge),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  Positioned(top: 0, left: 0, right: 0, child: topBar),

                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: bottomPad + 16,
                    child: ChunkyButton(
                      label: 'Buat trip baru (+ jadwal 3 hari)',
                      onPressed: () async {
                        final id = await showAddOrEditTripSheet(
                          context,
                          destination: d,
                          useDestinationTemplate: true,
                        );
                        if (id != null && context.mounted) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TripDetailScreen(tripId: id)),
                          );
                        }
                      },
                    ),
                  ),
                ],
              );
            },
          ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, size: 24, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
