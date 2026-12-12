import 'package:flutter/material.dart';

import '../../../models/trip.dart';
import '../../../models/trip_items.dart';
import '../../../services/weather_service.dart';
import '../../../theme.dart';
import '../../../utils/format.dart';
import '../../../widgets/add_trip_sheet.dart';
import '../../../widgets/ai_itinerary_sheet.dart';
import '../../../widgets/flat_icons.dart';
import '../../../widgets/glass_tokens.dart';
import '../../../widgets/stitch_ui.dart';
import 'documents_tab.dart';
import 'journal_tab.dart';

class OverviewTab extends StatelessWidget {
  const OverviewTab({
    super.key,
    required this.trip,
    required this.itinerary,
    required this.expenses,
    required this.checklist,
    required this.documentsStream,
    required this.journalStream,
    required this.weatherFuture,
    required this.onSelectTab,
    required this.onExportPdf,
    required this.onDeleteTrip,
  });

  final Trip trip;
  final List<ItineraryItem> itinerary;
  final List<Expense> expenses;
  final List<ChecklistItem> checklist;
  final Stream<List<TripDocument>> documentsStream;
  final Stream<List<JournalEntry>> journalStream;
  final Future<WeatherForecastResult?>? weatherFuture;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onExportPdf;
  final VoidCallback onDeleteTrip;

  /// Logika kegiatan terdekat berikutnya yang tepat menurut status trip:
  /// - Belum mulai (upcoming) -> kegiatan pertama dalam jadwal
  /// - Sedang berlangsung (ongoing) -> kegiatan pertama setelah jam sekarang
  /// - Sudah selesai (past) -> tidak menampilkan "berikutnya"
  static String itinerarySummarySubtitle(
      Trip trip, List<ItineraryItem> items, DateTime now) {
    if (items.isEmpty) return 'Belum ada agenda';
    switch (trip.statusAt(now)) {
      case TripStatus.upcoming:
        final first = items.first;
        return 'Mulai: ${fmtTime24(first.dateTime)} ${first.title}';
      case TripStatus.ongoing:
        for (final i in items) {
          if (!i.dateTime.isBefore(now)) {
            return 'Berikutnya: ${fmtTime24(i.dateTime)} ${i.title}';
          }
        }
        return '${items.length} agenda terjadwal';
      case TripStatus.past:
        return '${items.length} agenda selesai';
    }
  }

  Future<void> _openAiSheet(BuildContext context) async {
    final applied = await openAiItinerarySheet(
      context,
      trip: trip,
      existingCount: itinerary.length,
    );
    if (applied && context.mounted) {
      onSelectTab(1);
    }
  }

  IconData _weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_outlined;
    if (code <= 3) return Icons.cloud_outlined;
    if (code >= 51 && code <= 82) return Icons.grain_rounded;
    if (code >= 95) return Icons.thunderstorm_outlined;
    return Icons.wb_cloudy_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final isDark = scheme.brightness == Brightness.dark;
    final now = DateTime.now();

    final statusLabel = switch (trip.statusAt(now)) {
      TripStatus.upcoming => trip.daysUntilStartAt(now) == 0
          ? 'Berangkat hari ini'
          : '${trip.daysUntilStartAt(now)} hari lagi menuju keberangkatan',
      TripStatus.ongoing =>
        'Hari ke-${dateOnly(now).difference(dateOnly(trip.startDate)).inDays + 1} dari ${trip.durationDays}',
      TripStatus.past => 'Perjalanan telah selesai',
    };

    final spent = expenses.fold<int>(0, (s, e) => s + e.amountInt);
    final budget = trip.budgetInt;
    final hasBudget = budget > 0;
    final remaining = budget - spent;
    final ratio = hasBudget ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final pct = hasBudget ? ((spent / budget) * 100).round() : 0;
    final isOver = hasBudget && remaining < 0;
    final barColor = isOver
        ? scheme.error
        : ratio > 0.8
            ? semantic.statusWarning
            : semantic.statusSafe;
    final doneCount = checklist.where((i) => i.done).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassContainer(
          borderRadius: BorderRadius.circular(20),
          showShadow: true,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              PastelIconBadge(
                icon: Icons.flight_takeoff_rounded,
                backgroundColor: semantic.pastelBlue,
                iconColor: scheme.primary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(statusLabel, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${trip.destination} · ${trip.effectiveParticipants.length} peserta · ${trip.travelStyle}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () => showAddOrEditTripSheet(context, trip: trip),
                child: const Text('Edit'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const StitchSectionHeader(title: 'Status biaya'),
        const SizedBox(height: 8),
        GlassContainer(
          borderRadius: BorderRadius.circular(20),
          showShadow: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => onSelectTab(2),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          hasBudget
                              ? (remaining >= 0
                                  ? 'Sisa ${rupiah(remaining)}'
                                  : 'Melebihi ${rupiah(-remaining)}')
                              : rupiah(spent),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: isOver ? scheme.error : scheme.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOver
                              ? semantic.pastelRose
                              : semantic.pastelMint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          hasBudget ? '$pct% terpakai' : 'Belum diatur',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isOver
                                ? scheme.error
                                : const Color(0xFF15803D),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      backgroundColor: scheme.surfaceContainerHigh,
                      color: barColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    hasBudget
                        ? '${rupiah(spent)} dari ${rupiah(budget)}'
                        : 'Ketuk untuk atur anggaran di tab Biaya',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        const StitchSectionHeader(title: 'Ringkasan'),
        const SizedBox(height: 8),
        _ToonOverviewCard(
          icon: Icons.calendar_today_rounded,
          badgeBg: semantic.pastelBlue,
          badgeFg: scheme.primary,
          title: 'Jadwal perjalanan',
          subtitle: itinerarySummarySubtitle(trip, itinerary, now),
          onTap: () => onSelectTab(1),
        ),
        const SizedBox(height: 10),
        _ToonOverviewCard(
          icon: Icons.checklist_rounded,
          badgeBg: semantic.pastelMint,
          badgeFg: const Color(0xFF15803D),
          title: 'Daftar barang bawaan',
          subtitle: checklist.isEmpty
              ? 'Belum ada item'
              : '$doneCount dari ${checklist.length} siap',
          onTap: () => onSelectTab(3),
        ),
        const SizedBox(height: 10),
        _ToonOverviewCard(
          icon: Icons.description_outlined,
          badgeBg: semantic.pastelPeach,
          badgeFg: const Color(0xFFD97706),
          title: trip.notes.trim().isNotEmpty ? 'Catatan' : statusLabel,
          subtitle: trip.notes.trim().isNotEmpty
              ? trip.notes.trim()
              : '${trip.destination} · ${trip.effectiveParticipants.length} peserta · Gaya ${trip.travelStyle}',
          maxSubtitleLines: 3,
          onTap: () => showAddOrEditTripSheet(context, trip: trip),
        ),
        const SizedBox(height: 24),

        FutureBuilder<WeatherForecastResult?>(
          future: weatherFuture,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StitchSectionHeader(title: 'Cuaca destinasi'),
                  const SizedBox(height: 8),
                  GlassContainer(
                    padding: const EdgeInsets.all(16),
                    borderRadius: BorderRadius.circular(28),
                    enableBlur: false,
                    child: Text(
                      'Memuat prakiraan cuaca...',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              );
            }
            final data = snap.data;
            if (data == null || data.days.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StitchSectionHeader(title: 'Cuaca destinasi'),
                  const SizedBox(height: 8),
                  GlassContainer(
                    padding: const EdgeInsets.all(16),
                    borderRadius: BorderRadius.circular(28),
                    enableBlur: false,
                    child: Text(
                      'Prakiraan cuaca belum tersedia untuk lokasi/tanggal ini.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StitchSectionHeader(
                  title: 'Cuaca destinasi',
                  trailingText: data.isExactTripDates
                      ? 'Tanggal trip'
                      : 'Prakiraan saat ini',
                ),
                const SizedBox(height: 8),
                GlassContainer(
                  padding: const EdgeInsets.all(16),
                  borderRadius: BorderRadius.circular(28),
                  enableBlur: false,
                  child: SizedBox(
                    height: 76,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: data.days.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 16),
                      itemBuilder: (_, i) {
                        final w = data.days[i];
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              fmtShortDate(w.date),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Icon(_weatherIcon(w.code),
                                size: 22, color: scheme.onSurfaceVariant),
                            const SizedBox(height: 4),
                            Text(
                              '${w.minTemp.round()}°–${w.maxTemp.round()}°',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),

        const StitchSectionHeader(title: 'Menu cepat'),
        const SizedBox(height: 10),
        StreamBuilder<List<TripDocument>>(
          stream: documentsStream,
          builder: (context, docSnap) {
            final docCount = docSnap.data?.length ?? 0;
            return StreamBuilder<List<JournalEntry>>(
              stream: journalStream,
              builder: (context, journalSnap) {
                final journalCount = journalSnap.data?.length ?? 0;
                return Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _QuickMenuTile(
                              iconType: FlatIconType.ticket,
                              tone: FlatIconTone.purple,
                              title: 'Tiket & Dokumen',
                              subtitle: docCount == 0
                                  ? 'Simpan offline'
                                  : '$docCount tersimpan',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DocumentsScreen(trip: trip),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickMenuTile(
                              iconType: FlatIconType.note,
                              tone: FlatIconTone.orange,
                              title: 'Jurnal Kenangan',
                              subtitle: journalCount == 0
                                  ? 'Tulis cerita'
                                  : '$journalCount cerita',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => JournalScreen(trip: trip),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _QuickMenuTile(
                              iconType: FlatIconType.document,
                              tone: FlatIconTone.green,
                              title: 'Bagikan PDF',
                              subtitle: 'Cetak atau kirim',
                              onTap: onExportPdf,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickMenuTile(
                              iconType: FlatIconType.compass,
                              tone: FlatIconTone.blue,
                              title: 'Buat Jadwal AI',
                              subtitle: 'Isi jadwal otomatis',
                              onTap: () => _openAiSheet(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
        const SizedBox(height: 20),
        StitchSegmentedList(
          enableBlur: false,
          children: [
            InkWell(
              onTap: onDeleteTrip,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 24,
                        color: isDark ? scheme.error : scheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Hapus perjalanan',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: isDark
                                ? scheme.error
                                : scheme.onErrorContainer,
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
    );
  }
}

class _ToonOverviewCard extends StatelessWidget {
  const _ToonOverviewCard({
    required this.icon,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.maxSubtitleLines = 1,
  });

  final IconData icon;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int maxSubtitleLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return GlassContainer(
      borderRadius: BorderRadius.circular(20),
      showShadow: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              PastelIconBadge(
                icon: icon,
                backgroundColor: badgeBg,
                iconColor: badgeFg,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: maxSubtitleLines,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded,
                  size: 22, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickMenuTile extends StatelessWidget {
  const _QuickMenuTile({
    required this.iconType,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final FlatIconType iconType;
  final FlatIconTone tone;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return GlassContainer(
      borderRadius: BorderRadius.circular(20),
      showShadow: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FlatIconBadge(
                iconType,
                tone: tone,
                boxSize: 42,
                iconSize: 22,
                radius: 13,
              ),
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
