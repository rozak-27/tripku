import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/destinations.dart';
import '../models/trip.dart';
import '../services/trip_repository.dart';
import '../utils/format.dart';
import '../widgets/chunky_button.dart';
import '../widgets/common.dart';
import '../widgets/glass_tokens.dart';
import '../widgets/stitch_ui.dart';
import 'home/plan_trip_wizard_screen.dart';
import 'trips/trip_detail_screen.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late final Stream<List<Trip>> _tripsStream;
  Future<Map<String, double>>? _expensesFuture;
  String _cachedTripIdsKey = '';

  @override
  void initState() {
    super.initState();
    _tripsStream = context.repo.watchTrips();
  }

  Future<Map<String, double>> _getExpensesFuture(List<Trip> trips) {
    final ids = trips.map((t) => t.id).toList();
    final key = ids.join(',');
    if (_expensesFuture == null || key != _cachedTripIdsKey) {
      _cachedTripIdsKey = key;
      _expensesFuture = context.repo.fetchExpensesTotalByTrip(ids);
    }
    return _expensesFuture!;
  }

  String _extractCountry(Trip t) {
    final matched = findDestinationByText(t.destination);
    if (matched != null) return matched.country;
    final parts = t.destination.split(',');
    return parts.length > 1 ? parts.last.trim() : t.destination.trim();
  }

  (double, double)? _coordsOf(Trip t) {
    if (t.lat != null && t.lng != null) return (t.lat!, t.lng!);
    final matched = findDestinationByText(t.destination);
    if (matched != null) return (matched.lat, matched.lng);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Statistik perjalanan'),
      ),
      extendBodyBehindAppBar: false,
      body: AmbientBackground(
        child: MobileFrame(
        child: StreamBuilder<List<Trip>>(
          stream: _tripsStream,
          builder: (context, snap) {
            if (!snap.hasData) return LoadingOrError(snapshot: snap);
            final trips = snap.data!;
            if (trips.isEmpty) {
              return EmptyState(
                icon: Icons.insights_rounded,
                title: 'Belum ada data perjalanan',
                message:
                    'Statistik dan peta jejak akan muncul otomatis setelah kamu memiliki trip.',
                action: SizedBox(
                  width: 240,
                  child: ChunkyButton(
                    label: 'Buat trip pertama',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PlanTripWizardScreen(),
                      ),
                    ),
                  ),
                ),
              );
            }

            final now = DateTime.now();
            final ongoingCount =
                trips.where((t) => t.statusAt(now) == TripStatus.ongoing).length;
            final upcomingCount =
                trips.where((t) => t.statusAt(now) == TripStatus.upcoming).length;
            final pastCount =
                trips.where((t) => t.statusAt(now) == TripStatus.past).length;

            final totalDays =
                trips.fold<int>(0, (sum, t) => sum + t.durationDays);
            final uniqueDestinations =
                trips.map((t) => t.destination.trim().toLowerCase()).toSet();
            final uniqueCountries = trips.map(_extractCountry).toSet();
            final mappedTrips = [
              for (final t in trips)
                if (_coordsOf(t) != null) (t, _coordsOf(t)!),
            ];

            return FutureBuilder<Map<String, double>>(
              future: _getExpensesFuture(trips),
              builder: (context, expSnap) {
                final loadingExpenses =
                    expSnap.connectionState == ConnectionState.waiting;
                final byTrip = expSnap.data ?? const <String, double>{};
                final grandTotal =
                    byTrip.values.fold<double>(0, (s, v) => s + v);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    const StitchSectionHeader(title: 'Ringkasan sepanjang waktu'),
                    const SizedBox(height: 8),
                    StitchSegmentedList(
                      children: [
                        _StatRow(
                          label: 'Total pengeluaran',
                          value: loadingExpenses
                              ? 'Memuat...'
                              : rupiah(grandTotal),
                        ),
                        _StatRow(
                          label: 'Total perjalanan',
                          value: '${trips.length} trip',
                        ),
                        _StatRow(
                          label: 'Status trip',
                          value:
                              '$ongoingCount berlangsung · $upcomingCount mendatang · $pastCount selesai',
                        ),
                        _StatRow(
                          label: 'Total durasi',
                          value: '$totalDays hari',
                        ),
                        _StatRow(
                          label: 'Destinasi & negara',
                          value:
                              '${uniqueDestinations.length} lokasi · ${uniqueCountries.length} negara',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    StitchSectionHeader(
                      title: 'Peta jejak perjalanan',
                      trailingText: '${mappedTrips.length} lokasi',
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: SizedBox(
                        height: 260,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: mappedTrips.isNotEmpty
                                ? LatLng(mappedTrips.first.$2.$1,
                                    mappedTrips.first.$2.$2)
                                : const LatLng(-2.5, 118.0),
                            initialZoom: 3.5,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.tripku.travel_planner',
                            ),
                            MarkerLayer(
                              markers: [
                                for (final (t, (lat, lng)) in mappedTrips)
                                  Marker(
                                    point: LatLng(lat, lng),
                                    width: 38,
                                    height: 38,
                                    child: GestureDetector(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                TripDetailScreen(tripId: t.id)),
                                      ),
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: scheme.primary,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: scheme.onPrimary,
                                              width: 2),
                                        ),
                                        child: Icon(
                                          resolveTripIconData(t.emoji),
                                          size: 18,
                                          color: scheme.onPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (mappedTrips.length < trips.length) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Hanya trip dengan lokasi yang dikenali yang muncul di peta.',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 24),
                    const StitchSectionHeader(title: 'Rincian per trip'),
                    const SizedBox(height: 8),
                    StitchSegmentedList(
                      enableBlur: false,
                      children: [
                        for (final t in trips)
                          InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      TripDetailScreen(tripId: t.id)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      resolveTripIconData(t.emoji),
                                      size: 22,
                                      color: scheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(t.title,
                                            style: theme.textTheme.labelLarge),
                                        Text(
                                          t.destination,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    loadingExpenses
                                        ? 'Memuat...'
                                        : rupiah(byTrip[t.id] ?? 0),
                                    style:
                                        theme.textTheme.labelLarge?.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyLarge),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.labelLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
