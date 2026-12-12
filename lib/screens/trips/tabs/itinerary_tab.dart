import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/destinations.dart';
import '../../../models/trip.dart';
import '../../../models/trip_items.dart';
import '../../../services/trip_repository.dart';
import '../../../services/weather_service.dart';
import '../../../utils/format.dart';
import '../../../widgets/ai_itinerary_sheet.dart';
import '../../../widgets/common.dart';
import '../../../widgets/flat_icons.dart';
import '../../../widgets/glass_tokens.dart';
import '../../../widgets/stitch_ui.dart';

Future<void> openItineraryFormSheet(
  BuildContext context, {
  required Trip trip,
  required DateTime initialDay,
  ItineraryItem? item,
}) {
  return showStitchBottomSheet<void>(
    context: context,
    builder: (_) =>
        ItineraryFormSheet(trip: trip, initialDay: initialDay, item: item),
  );
}

class ItineraryTab extends StatefulWidget {
  const ItineraryTab({
    super.key,
    required this.trip,
    required this.items,
  });

  final Trip trip;
  final List<ItineraryItem> items;

  @override
  State<ItineraryTab> createState() => _ItineraryTabState();
}

class _ItineraryTabState extends State<ItineraryTab> {
  /// 0 = Semua, 1..N = Hari ke-N, -1 = Peta rute
  int _selectedFilter = 0;

  Future<void> _openAiGenerator() async {
    await openAiItinerarySheet(
      context,
      trip: widget.trip,
      existingCount: widget.items.length,
    );
  }

  Future<void> _deleteWithUndo(ItineraryItem item) async {
    final repo = context.repo;
    final tripId = widget.trip.id;
    await repo.deleteItinerary(tripId, item.id);
    if (!mounted) return;
    showUndoSnack(
      context,
      message: '"${item.title}" dihapus',
      onUndo: () => repo.saveItinerary(tripId, item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final items = widget.items;
    final tripDays = trip.days;
    final matchedDest = findDestinationByText(trip.destination);

    // Pastikan filter hari tidak keluar batas jika durasi trip baru saja dipersingkat
    final activeFilter =
        _selectedFilter > tripDays.length ? 0 : _selectedFilter;

    final byDay = <DateTime, List<ItineraryItem>>{};
    for (final i in items) {
      byDay.putIfAbsent(dateOnly(i.dateTime), () => []).add(i);
    }
    // Kegiatan di hari yang hilang bila tanggal trip dipersingkat
    final outside = items
        .where((i) => !tripDays.contains(dateOnly(i.dateTime)))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: StitchFilterChip(
                label: 'Daftar jadwal',
                selected: activeFilter != -1,
                onTap: () {
                  if (activeFilter == -1) setState(() => _selectedFilter = 0);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StitchFilterChip(
                label: 'Peta rute',
                selected: activeFilter == -1,
                onTap: () => setState(() => _selectedFilter = -1),
              ),
            ),
          ],
        ),
        if (activeFilter != -1) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                StitchFilterChip(
                  label: 'Semua',
                  selected: activeFilter == 0,
                  onTap: () => setState(() => _selectedFilter = 0),
                ),
                const SizedBox(width: 8),
                for (var d = 0; d < tripDays.length; d++) ...[
                  StitchFilterChip(
                    label: 'Hari ${d + 1}',
                    selected: activeFilter == d + 1,
                    onTap: () => setState(() => _selectedFilter = d + 1),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),

        if (activeFilter == -1)
          _StitchRouteMap(
            trip: trip,
            items: items,
            onTapItem: (item) => openItineraryFormSheet(
              context,
              trip: trip,
              initialDay: dateOnly(item.dateTime),
              item: item,
            ),
          )
        else if (items.isEmpty)
          EmptyState(
            icon: Icons.route_outlined,
            title: 'Belum ada agenda',
            action: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton(
                  onPressed: () => openItineraryFormSheet(
                    context,
                    trip: trip,
                    initialDay: trip.startDate,
                  ),
                  child: const Text('Tambah agenda'),
                ),
                OutlinedButton.icon(
                  onPressed: _openAiGenerator,
                  icon: const CoreFlatIcon(FlatIconType.compass, size: 18),
                  label: const Text('Buat jadwal dengan AI'),
                ),
                if (matchedDest != null)
                  OutlinedButton(
                    onPressed: () async {
                      await context.repo.addItineraryBatch(
                        trip.id,
                        matchedDest.buildSampleItinerary(trip.startDate),
                      );
                    },
                    child: Text('Template ${matchedDest.name}'),
                  ),
              ],
            ),
          )
        else ...[
          for (var d = 0; d < tripDays.length; d++)
            if (activeFilter == 0 || activeFilter == d + 1) ...[
              if ((byDay[tripDays[d]] ?? const []).isNotEmpty ||
                  activeFilter == d + 1) ...[
                StitchSectionHeader(
                  title: 'Hari ${d + 1} · ${fmtDate(tripDays[d])}',
                ),
                const SizedBox(height: 8),
                if ((byDay[tripDays[d]] ?? const []).isEmpty)
                  EmptyState(
                    icon: Icons.event_note_outlined,
                    title: 'Belum ada agenda di Hari ${d + 1}',
                    action: FilledButton(
                      onPressed: () => openItineraryFormSheet(
                        context,
                        trip: trip,
                        initialDay: tripDays[d],
                      ),
                      child: const Text('Tambah agenda'),
                    ),
                  )
                else
                  StitchSegmentedList(
                    enableBlur: d == 0 || activeFilter > 0,
                    children: [
                      for (final item in byDay[tripDays[d]]!)
                        _StitchAgendaRow(
                          item: item,
                          onTap: () => openItineraryFormSheet(
                            context,
                            trip: trip,
                            initialDay: tripDays[d],
                            item: item,
                          ),
                          onDismissed: () => _deleteWithUndo(item),
                        ),
                    ],
                  ),
                const SizedBox(height: 24),
              ],
            ],

          if (activeFilter == 0 && outside.isNotEmpty) ...[
            StitchSectionHeader(
              title: 'Di luar tanggal trip',
              trailingText: '${outside.length} agenda',
            ),
            const SizedBox(height: 8),
            StitchSegmentedList(
              enableBlur: false,
              children: [
                for (final item in outside)
                  _StitchAgendaRow(
                    item: item,
                    showFullDate: true,
                    onTap: () => openItineraryFormSheet(
                      context,
                      trip: trip,
                      initialDay: dateOnly(item.dateTime),
                      item: item,
                    ),
                    onDismissed: () => _deleteWithUndo(item),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _StitchAgendaRow extends StatelessWidget {
  const _StitchAgendaRow({
    required this.item,
    required this.onTap,
    required this.onDismissed,
    this.showFullDate = false,
  });

  final ItineraryItem item;
  final VoidCallback onTap;
  final VoidCallback onDismissed;
  final bool showFullDate;

  String? _aiEstimateLabel() {
    if (!item.isAiEstimate && item.estCostMax == null) return null;
    final min = item.estCostMin ?? 0;
    final max = item.estCostMax ?? 0;
    if (min == 0 && max == 0) return 'perkiraan AI: Gratis';
    if (min == max) return 'perkiraan AI: ${rupiah(min)}/org';
    return 'perkiraan AI: ${rupiah(min)}–${rupiah(max)}/org';
  }

  Future<void> _openMaps(BuildContext context) async {
    final query = item.hasCoords
        ? '${item.lat},${item.lng}'
        : Uri.encodeComponent(
            item.location.isNotEmpty ? item.location : item.title);
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$query');
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        showSnack(context, 'Tidak bisa membuka Google Maps.');
      }
    } catch (_) {
      if (context.mounted) {
        showSnack(context, 'Tidak bisa membuka Google Maps.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rawSub = item.location.isNotEmpty ? item.location : item.notes;
    final sub = showFullDate
        ? '${fmtShortDate(item.dateTime)}${rawSub.isNotEmpty ? ' · $rawSub' : ''}'
        : rawSub;
    final aiLabel = _aiEstimateLabel();
    final canOpenMap = item.hasCoords || item.location.trim().isNotEmpty;

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: scheme.errorContainer,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Icon(Icons.delete_outline_rounded,
                color: scheme.onErrorContainer),
          ),
        ),
      ),
      onDismissed: (_) => onDismissed(),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  fmtTime24(item.dateTime),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge,
                      ),
                      if (sub.isNotEmpty)
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      if (aiLabel != null)
                        Text(
                          aiLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (canOpenMap)
                  IconButton(
                    tooltip: 'Arah Google Maps',
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () => _openMaps(context),
                    icon: Icon(Icons.directions_outlined,
                        size: 22, color: scheme.primary),
                  ),
                Icon(Icons.chevron_right_rounded,
                    size: 24, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StitchRouteMap extends StatelessWidget {
  const _StitchRouteMap({
    required this.trip,
    required this.items,
    required this.onTapItem,
  });

  final Trip trip;
  final List<ItineraryItem> items;
  final ValueChanged<ItineraryItem> onTapItem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mapped = items.where((i) => i.hasCoords).toList();
    final matched = findDestinationByText(trip.destination);
    final center = mapped.isNotEmpty
        ? LatLng(mapped.first.lat!, mapped.first.lng!)
        : LatLng(
            trip.lat ?? matched?.lat ?? -7.7956,
            trip.lng ?? matched?.lng ?? 110.3695,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StitchSectionHeader(
          title: 'Peta urutan rute',
          trailingText: '${mapped.length} titik lokasi',
        ),
        if (mapped.isEmpty) ...[
          const SizedBox(height: 8),
          GlassContainer(
            padding: const EdgeInsets.all(12),
            borderRadius: BorderRadius.circular(16),
            enableBlur: false,
            child: Text(
              'Belum ada pin lokasi. Isi kolom "Lokasi" saat menambah agenda agar muncul otomatis di peta.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            height: 360,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: mapped.isEmpty ? 10 : 12,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.tripku.travel_planner',
                ),
                if (mapped.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [
                          for (final m in mapped) LatLng(m.lat!, m.lng!),
                        ],
                        strokeWidth: 4,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    for (var idx = 0; idx < mapped.length; idx++)
                      Marker(
                        point: LatLng(mapped[idx].lat!, mapped[idx].lng!),
                        width: 38,
                        height: 38,
                        child: GestureDetector(
                          onTap: () => onTapItem(mapped[idx]),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: scheme.onPrimary, width: 2),
                            ),
                            child: Text(
                              '${idx + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onPrimary,
                              ),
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
      ],
    );
  }
}

class ItineraryFormSheet extends StatefulWidget {
  const ItineraryFormSheet({
    super.key,
    required this.trip,
    required this.initialDay,
    this.item,
  });

  final Trip trip;
  final DateTime initialDay;
  final ItineraryItem? item;

  @override
  State<ItineraryFormSheet> createState() => _ItineraryFormSheetState();
}

class _ItineraryFormSheetState extends State<ItineraryFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _location;
  late DateTime _day;
  late TimeOfDay _time;
  double? _lat;
  double? _lng;
  bool _saving = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _title = TextEditingController(text: i?.title ?? '');
    _location = TextEditingController(
      text: i != null ? (i.location.isNotEmpty ? i.location : i.notes) : '',
    );
    _day = dateOnly(i?.dateTime ?? widget.initialDay);
    _time = i != null
        ? TimeOfDay.fromDateTime(i.dateTime)
        : const TimeOfDay(hour: 14, minute: 0);
    _lat = i?.lat;
    _lng = i?.lng;
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _title.text.trim();
    if (title.isEmpty) {
      showSnack(context, 'Nama kegiatan wajib diisi.');
      return;
    }
    setState(() => _saving = true);
    final repo = context.repo;

    if (_lat == null && _location.text.trim().isNotEmpty) {
      try {
        final geo = await WeatherService.geocodePlace(_location.text.trim())
            .timeout(const Duration(seconds: 2));
        if (geo != null) {
          _lat = geo.lat;
          _lng = geo.lng;
        }
      } catch (_) {}
    }

    try {
      await repo.saveItinerary(
        widget.trip.id,
        ItineraryItem(
          id: widget.item?.id ?? '',
          dateTime: DateTime(
              _day.year, _day.month, _day.day, _time.hour, _time.minute),
          title: title,
          location: _location.text.trim(),
          category: widget.item?.category ?? 'sightseeing',
          notes: widget.item?.notes ?? '',
          lat: _lat,
          lng: _lng,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Gagal menyimpan: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final days = widget.trip.days;
    final dayIdx = days.indexOf(_day);
    final timeStr =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

    return SheetScaffold(
      title: _isEdit ? 'Edit agenda' : 'Tambah agenda',
      children: [
        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Kegiatan',
              child: TextField(
                controller: _title,
                autofocus: !_isEdit,
                textAlign: TextAlign.end,
                textCapitalization: TextCapitalization.sentences,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Contoh: Kawah Sikidang',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Jam',
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _time,
                );
                if (picked != null) setState(() => _time = picked);
              },
              child: Text(
                timeStr,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Hari',
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _day,
                  firstDate:
                      widget.trip.startDate.subtract(const Duration(days: 30)),
                  lastDate: widget.trip.endDate.add(const Duration(days: 30)),
                );
                if (picked != null) setState(() => _day = dateOnly(picked));
              },
              child: Text(
                dayIdx >= 0
                    ? 'Hari ${dayIdx + 1} · ${fmtDate(_day)}'
                    : fmtDate(_day),
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            StitchModalFieldRow(
              label: 'Lokasi',
              child: TextField(
                controller: _location,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Contoh: Dataran Tinggi Dieng',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (_isEdit) ...[
              IconButton(
                tooltip: 'Hapus agenda',
                onPressed: () async {
                  final repo = context.repo;
                  final backup = widget.item!;
                  final tripId = widget.trip.id;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  await repo.deleteItinerary(tripId, backup.id);
                  messenger
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('"${backup.title}" dihapus'),
                        action: SnackBarAction(
                          label: 'Urungkan',
                          onPressed: () => repo.saveItinerary(tripId, backup),
                        ),
                      ),
                    );
                },
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
              if (widget.item!.location.isNotEmpty || widget.item!.hasCoords)
                IconButton(
                  tooltip: 'Buka di Google Maps',
                  onPressed: () {
                    final i = widget.item!;
                    final q = i.hasCoords
                        ? '${i.lat},${i.lng}'
                        : Uri.encodeComponent(i.location);
                    launchUrl(
                      Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=$q'),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  icon: Icon(Icons.directions_outlined,
                      color: scheme.onSurfaceVariant),
                ),
            ],
            const Spacer(),
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: Text('Batal',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: scheme.primary)),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ],
    );
  }
}
