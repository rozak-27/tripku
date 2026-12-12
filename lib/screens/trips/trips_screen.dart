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
import '../../widgets/common.dart';
import '../../widgets/glass_tokens.dart';
import '../../widgets/stitch_ui.dart';
import '../home/plan_trip_wizard_screen.dart';
import 'trip_detail_screen.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  late final Stream<List<Trip>> _stream;
  bool _showUpcoming = true;

  @override
  void initState() {
    super.initState();
    _stream = context.repo.watchTrips();
  }

  Future<void> _openAddTrip() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PlanTripWizardScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstName = context.watch<AuthService>().firstName;

    return StreamBuilder<List<Trip>>(
      stream: _stream,
      builder: (context, snap) {
        if (!snap.hasData) {
          return StitchMainPageShell(
            title: 'Trip Saya',
            subtitle: 'Halo, $firstName',
            onAddTrip: _openAddTrip,
            children: [
              const SizedBox(height: 48),
              LoadingOrError(snapshot: snap),
            ],
          );
        }

        final trips = snap.data!;
        CountdownWidgetService.syncNextTrip(trips);

        final upcoming = trips
            .where((t) =>
                t.status == TripStatus.upcoming ||
                t.status == TripStatus.ongoing)
            .toList();
        final past = trips
            .where((t) => t.status == TripStatus.past)
            .toList()
            .reversed
            .toList();

        final activeList = _showUpcoming ? upcoming : past;

        return StitchMainPageShell(
          title: 'Trip Saya',
          subtitle: 'Halo, $firstName',
          onAddTrip: _openAddTrip,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  StitchFilterChip(
                    label: 'Mendatang (${upcoming.length})',
                    selected: _showUpcoming,
                    onTap: () => setState(() => _showUpcoming = true),
                  ),
                  const SizedBox(width: 8),
                  StitchFilterChip(
                    label: 'Selesai (${past.length})',
                    selected: !_showUpcoming,
                    onTap: () => setState(() => _showUpcoming = false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (activeList.isEmpty)
              EmptyState(
                icon: Icons.luggage_rounded,
                title: _showUpcoming
                    ? 'Belum ada trip mendatang'
                    : 'Belum ada trip selesai',
                message: _showUpcoming
                    ? 'Buat rencana liburan baru dan atur jadwal, biaya, serta barang bawaanmu.'
                    : null,
                action: _showUpcoming
                    ? SizedBox(
                        width: 240,
                        child: ChunkyButton(
                          label: 'Buat trip baru',
                          onPressed: _openAddTrip,
                        ),
                      )
                    : null,
              )
            else ...[
              StitchSectionHeader(
                title: _showUpcoming ? 'Mendatang' : 'Selesai',
                trailingText: '${activeList.length} trip',
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activeList.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent:
                      166 + MediaQuery.textScalerOf(context).scale(52),
                ),
                itemBuilder: (context, index) =>
                    _ToonTripGridCard(trip: activeList[index]),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ToonTripGridCard extends StatelessWidget {
  const _ToonTripGridCard({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final iconData = resolveTripIconData(trip.emoji);
    final photoUrl = trip.coverImageUrl.isNotEmpty
        ? trip.coverImageUrl
        : coverUrlForTrip(trip.destination);

    final now = DateTime.now();
    final status = trip.statusAt(now);
    final daysLeft = trip.daysUntilStartAt(now);
    final String? badgeText = switch (status) {
      TripStatus.ongoing => 'Berlangsung',
      TripStatus.upcoming => daysLeft == 0 ? 'Hari ini' : 'H-$daysLeft',
      TripStatus.past => null,
    };

    void openDetail() {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: trip.id)),
      );
    }

    return GlassContainer(
      borderRadius: BorderRadius.circular(20),
      showShadow: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: openDetail,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Stack(
                alignment: Alignment.topRight,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.surfaceContainerLowest,
                      border: Border.all(
                        color: scheme.surfaceContainerLowest,
                        width: 3,
                      ),
                    ),
                    child: ClipOval(
                      child: photoUrl.isNotEmpty
                          ? Image.network(
                              photoUrl,
                              fit: BoxFit.cover,
                              cacheWidth: 240,
                              errorBuilder: (_, _, _) => Icon(
                                iconData,
                                size: 32,
                                color: scheme.primary,
                              ),
                            )
                          : Icon(iconData, size: 32, color: scheme.primary),
                    ),
                  ),
                  if (badgeText != null)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: status == TripStatus.ongoing
                              ? scheme.primary
                              : semantic.inkPill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            color: status == TripStatus.ongoing
                                ? scheme.onPrimary
                                : semantic.onInkPill,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Column(
                children: [
                  Text(
                    trip.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${fmtRange(trip.startDate, trip.endDate)} · ${trip.durationDays} hr',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 36,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: theme.textTheme.labelSmall,
                  ),
                  onPressed: openDetail,
                  child: const Text('Lihat detail'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
