import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/destinations.dart';
import '../../models/trip.dart';
import '../../services/auth_service.dart';
import '../../services/countdown_widget_service.dart';
import '../../services/trip_repository.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/chunky_button.dart';
import '../../widgets/flat_icons.dart';
import '../../widgets/glass_tokens.dart';
import '../../widgets/stitch_ui.dart';
import '../explore/destination_detail_screen.dart';
import '../explore/explore_screen.dart';
import '../home_shell.dart';
import '../trips/tabs/documents_tab.dart';
import '../trips/trip_detail_screen.dart';
import 'plan_trip_wizard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<Trip>> _tripsStream;
  final _destinationCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tripsStream = context.repo.watchTrips();
  }

  @override
  void dispose() {
    _destinationCtrl.dispose();
    super.dispose();
  }

  static String _initials(String rawName) {
    final cleaned = AuthService.normalizeName(rawName);
    final parts = cleaned.split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return 'T';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  String _countdownBadge(Trip trip, DateTime now) {
    final status = trip.statusAt(now);
    if (status == TripStatus.ongoing) return 'Sedang Berlangsung';
    final d = trip.daysUntilStartAt(now);
    if (d <= 0) return 'Hari ini';
    return 'H-$d';
  }

  void _startPlanning() {
    final query = _destinationCtrl.text.trim();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => query.isNotEmpty
            ? PlanTripWizardScreen(
                initialDestinationText: query,
                initialStep: 1,
              )
            : const PlanTripWizardScreen(initialStep: 0),
      ),
    );
  }

  void _openExplore() {
    final shell = HomeShellScope.maybeOf(context);
    if (shell != null) {
      shell.switchTab(1);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ExploreScreen(standalone: true),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final auth = context.watch<AuthService>();
    final firstName = auth.firstName;
    final fullName = auth.safeDisplayName;

    return StreamBuilder<List<Trip>>(
      stream: _tripsStream,
      builder: (context, tripsSnap) {
        final trips = tripsSnap.data ?? const <Trip>[];
        if (trips.isNotEmpty) {
          CountdownWidgetService.syncNextTrip(trips);
        }
        final now = DateTime.now();
        final activeTrips = trips
            .where((t) =>
                t.statusAt(now) == TripStatus.ongoing ||
                t.statusAt(now) == TripStatus.upcoming)
            .toList();
        final primaryTrip = activeTrips.isNotEmpty ? activeTrips.first : null;
        final otherUpcoming =
            activeTrips.length > 1 ? activeTrips.skip(1).take(2).toList() : <Trip>[];

        return StitchMainPageShell(
          title: 'Halo, $firstName',
          subtitle: primaryTrip != null
              ? 'Siap melanjutkan rencana liburanmu?'
              : 'Mau liburan ke mana berikutnya?',
          headerTrailing: Tooltip(
            message: 'Buka profil',
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => HomeShellScope.maybeOf(context)?.switchTab(3),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.primary, width: 1.5),
                ),
                child: Text(
                  _initials(fullName),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          children: [
            _PlanEntryCard(
              controller: _destinationCtrl,
              onStart: _startPlanning,
            ),
            if (primaryTrip != null) ...[
              const SizedBox(height: 16),
              _ActiveTripHeroCard(
                trip: primaryTrip,
                badgeText: _countdownBadge(primaryTrip, now),
                isOngoing: primaryTrip.statusAt(now) == TripStatus.ongoing,
                onOpenTab: (tab) => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TripDetailScreen(
                      tripId: primaryTrip.id,
                      initialTab: tab,
                    ),
                  ),
                ),
                onOpenDocuments: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DocumentsScreen(trip: primaryTrip),
                  ),
                ),
              ),
            ],

            if (otherUpcoming.isNotEmpty) ...[
              const SizedBox(height: 24),
              StitchSectionHeader(
                title: 'Trip mendatang lainnya',
                trailing: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () =>
                      HomeShellScope.maybeOf(context)?.switchTab(2),
                  child: Text(
                    'Lihat semua',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: scheme.primary),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              StitchSegmentedList(
                enableBlur: false,
                children: [
                  for (final t in otherUpcoming)
                    InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TripDetailScreen(tripId: t.id),
                        ),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 60),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              PastelIconBadge(
                                icon: resolveTripIconData(t.emoji),
                                backgroundColor: semantic.pastelBlue,
                                iconColor: scheme.primary,
                                size: 42,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    Text(
                                      '${fmtRange(t.startDate, t.endDate)} · ${t.durationDays} hari',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _countdownBadge(t, now),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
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
            ],

            const SizedBox(height: 24),
            StitchSectionHeader(
              title: 'Destinasi populer',
              trailing: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: _openExplore,
                child: Text(
                  'Lihat semua',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: scheme.primary),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 156 + MediaQuery.textScalerOf(context).scale(72),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: destinations.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final d = destinations[idx];
                  return _PopularDestinationCard(
                    destination: d,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            DestinationDetailScreen(destination: d),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PlanEntryCard extends StatelessWidget {
  const _PlanEntryCard({
    required this.controller,
    required this.onStart,
  });

  final TextEditingController controller;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      enableBlur: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              return TextField(
                controller: controller,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => onStart(),
                decoration: InputDecoration(
                  hintText: 'Mau ke mana?',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                  suffixIcon: value.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: controller.clear,
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          ChunkyButton(
            label: 'Mulai merencanakan',
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}

class _ActiveTripHeroCard extends StatelessWidget {
  const _ActiveTripHeroCard({
    required this.trip,
    required this.badgeText,
    required this.isOngoing,
    required this.onOpenTab,
    required this.onOpenDocuments,
  });

  final Trip trip;
  final String badgeText;
  final bool isOngoing;
  final ValueChanged<int> onOpenTab;
  final VoidCallback onOpenDocuments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final coverUrl = trip.coverImageUrl.isNotEmpty
        ? trip.coverImageUrl
        : coverUrlForTrip(trip.destination);

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      enableBlur: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => onOpenTab(0),
            child: SizedBox(
              height: 156,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: scheme.primaryContainer),
                  if (coverUrl.isNotEmpty)
                    Image.network(
                      coverUrl,
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                      errorBuilder: (_, _, _) => Center(
                        child: Icon(
                          resolveTripIconData(trip.emoji),
                          size: 48,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.35, 1.0],
                        colors: [Colors.transparent, Color(0xB3000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isOngoing
                            ? semantic.statusSafe
                            : scheme.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${fmtRange(trip.startDate, trip.endDate)} · ${trip.durationDays} hari · ${trip.effectiveParticipants.length} peserta',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
            child: Row(
              children: [
                _QuickShortcut(
                  iconType: FlatIconType.calendar,
                  tone: FlatIconTone.blue,
                  label: 'Jadwal',
                  onTap: () => onOpenTab(1),
                ),
                _QuickShortcut(
                  iconType: FlatIconType.ticket,
                  tone: FlatIconTone.purple,
                  label: 'Tiket',
                  onTap: onOpenDocuments,
                ),
                _QuickShortcut(
                  iconType: FlatIconType.wallet,
                  tone: FlatIconTone.amber,
                  label: 'Biaya',
                  onTap: () => onOpenTab(2),
                ),
                _QuickShortcut(
                  iconType: FlatIconType.checklist,
                  tone: FlatIconTone.green,
                  label: 'Barang',
                  onTap: () => onOpenTab(3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickShortcut extends StatelessWidget {
  const _QuickShortcut({
    required this.iconType,
    required this.tone,
    required this.label,
    required this.onTap,
  });

  final FlatIconType iconType;
  final FlatIconTone tone;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FlatIconBadge(
                iconType,
                tone: tone,
                boxSize: 42,
                iconSize: 22,
                radius: 13,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopularDestinationCard extends StatelessWidget {
  const _PopularDestinationCard({
    required this.destination,
    required this.onTap,
  });

  final Destination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;

    return SizedBox(
      width: 184,
      child: GlassContainer(
        borderRadius: BorderRadius.circular(20),
        enableBlur: false,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 118,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: scheme.primaryContainer),
                    if (destination.imageUrl.isNotEmpty)
                      Image.network(
                        destination.imageUrl,
                        fit: BoxFit.cover,
                        cacheWidth: 480,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            resolveTripIconData(destination.iconKey),
                            size: 36,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          destination.category,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            destination.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            destination.region,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Mulai ${rupiah(destination.dailyCost)}/hari',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: semantic.statusWarning,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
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
