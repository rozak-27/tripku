import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/destinations.dart';
import '../models/trip.dart';
import '../services/trip_repository.dart';
import '../utils/categories.dart';
import '../utils/format.dart';
import 'budget_estimator_sheet.dart';
import 'common.dart';
import 'glass_tokens.dart';
import 'stitch_ui.dart';

Future<String?> showAddOrEditTripSheet(
  BuildContext context, {
  Trip? trip,
  Destination? destination,
  bool useDestinationTemplate = false,
  double? initialBudget,
}) {
  return showStitchBottomSheet<String>(
    context: context,
    builder: (_) => AddTripSheet(
      trip: trip,
      destination: destination,
      useDestinationTemplate: useDestinationTemplate,
      initialBudget: initialBudget,
    ),
  );
}

class AddTripSheet extends StatefulWidget {
  const AddTripSheet({
    super.key,
    this.trip,
    this.destination,
    this.useDestinationTemplate = false,
    this.initialBudget,
  });

  final Trip? trip;
  final Destination? destination;
  final bool useDestinationTemplate;
  final double? initialBudget;

  @override
  State<AddTripSheet> createState() => _AddTripSheetState();
}

class _AddTripSheetState extends State<AddTripSheet> {
  final _destination = TextEditingController();
  final _title = TextEditingController();
  final _budget = TextEditingController();
  final _memberInput = TextEditingController();
  DateTimeRange? _range;
  String _iconKey = 'flight';
  String _style = 'Santai';
  List<String> _participants = ['Saya'];
  bool _showAdvanced = false;
  bool _saving = false;

  bool get _isEdit => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final t = widget.trip;
    final d = widget.destination;
    if (t != null) {
      _title.text = t.title;
      _destination.text = t.destination;
      _budget.text = t.budgetInt > 0 ? formatThousands(t.budgetInt) : '';
      _range = DateTimeRange(start: t.startDate, end: t.endDate);
      _iconKey = stitchTripIcons.containsKey(t.emoji) ? t.emoji : 'flight';
      _style = travelStyles.contains(t.travelStyle) ? t.travelStyle : 'Santai';
      _participants = List<String>.from(t.effectiveParticipants);
      _showAdvanced = t.budgetInt > 0 || _participants.length > 1;
    } else if (d != null) {
      _destination.text = d.name;
      _title.text = d.name;
      _iconKey = stitchTripIcons.containsKey(d.iconKey) ? d.iconKey : 'flight';
      if (widget.initialBudget != null && widget.initialBudget! > 0) {
        _budget.text = formatThousands(widget.initialBudget!);
        _showAdvanced = true;
      }
      final start = dateOnly(DateTime.now().add(const Duration(days: 7)));
      _range = DateTimeRange(
        start: start,
        end: start.add(const Duration(days: 2)),
      );
    }
  }

  @override
  void dispose() {
    _destination.dispose();
    _title.dispose();
    _budget.dispose();
    _memberInput.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _range,
      helpText: 'Pilih rentang tanggal',
    );
    if (picked != null) {
      final s = dateOnly(picked.start);
      final e = dateOnly(picked.end);
      setState(() {
        _range = DateTimeRange(start: s, end: e.isBefore(s) ? s : e);
      });
    }
  }

  void _addMember() {
    final name = _memberInput.text.trim();
    if (name.isEmpty) return;
    if (!_participants.any((p) => p.toLowerCase() == name.toLowerCase())) {
      setState(() {
        _participants.add(name);
        _memberInput.clear();
      });
    }
  }

  Future<void> _openEstimator() async {
    final days = _range == null
        ? 3
        : math.max(
            1,
            dateOnly(_range!.end).difference(dateOnly(_range!.start)).inDays +
                1,
          );
    final matched =
        widget.destination ?? findDestinationByText(_destination.text);
    final total = await showStitchBottomSheet<double>(
      context: context,
      builder: (_) => BudgetEstimatorSheet(
        days: days,
        travelers: math.max(1, _participants.length),
        dailyCostHint: matched?.dailyCost,
      ),
    );
    if (total != null && total > 0) {
      setState(() => _budget.text = formatThousands(total));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final dest = _destination.text.trim();
    if (dest.isEmpty) {
      showSnack(context, 'Tujuan wajib diisi.');
      return;
    }
    final rawStart =
        _range?.start ?? dateOnly(DateTime.now().add(const Duration(days: 7)));
    final rawEnd = _range?.end ?? rawStart.add(const Duration(days: 2));
    final start = dateOnly(rawStart);
    final end = dateOnly(rawEnd);
    if (end.isBefore(start)) {
      showSnack(
          context, 'Tanggal pulang tidak boleh sebelum tanggal berangkat.');
      return;
    }

    final tripTitle =
        _title.text.trim().isNotEmpty ? _title.text.trim() : dest;
    final budgetVal = parseRupiahInt(_budget.text).toDouble();

    setState(() => _saving = true);
    final repo = context.repo;
    final matched = widget.destination ?? findDestinationByText(dest);

    final trip = Trip(
      id: widget.trip?.id ?? '',
      title: tripTitle,
      destination: dest,
      startDate: start,
      endDate: end,
      budget: budgetVal,
      travelers: math.max(1, _participants.length),
      emoji: _iconKey,
      notes: widget.trip?.notes ?? '',
      participants: _participants.isEmpty ? const ['Saya'] : _participants,
      travelStyle: _style,
      lat: widget.trip?.lat ?? matched?.lat,
      lng: widget.trip?.lng ?? matched?.lng,
    );

    try {
      final id = await repo.saveTrip(trip);
      if (!_isEdit && widget.useDestinationTemplate && matched != null) {
        await repo.addItineraryBatch(id, matched.buildSampleItinerary(start));
      }
      if (mounted) Navigator.pop(context, id);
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
    final isDark = scheme.brightness == Brightness.dark;

    final durationDays = _range == null
        ? 0
        : math.max(
            1,
            dateOnly(_range!.end).difference(dateOnly(_range!.start)).inDays +
                1,
          );
    final dateText = _range == null
        ? ''
        : '${fmtRange(_range!.start, _range!.end)} · $durationDays hari';

    return SheetScaffold(
      title: _isEdit ? 'Edit trip' : 'Tambah trip',
      children: [
        GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(28),
          dense: true,
          enableBlur: false,
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ikon', style: theme.textTheme.bodyLarge),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 6,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final entry in stitchTripIcons.entries)
                    Material(
                      color: _iconKey == entry.key
                          ? scheme.primaryContainer
                          : Colors.white.withValues(alpha: isDark ? 0.08 : 0.65),
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _iconKey = entry.key),
                        child: Icon(
                          entry.value,
                          size: 24,
                          color: _iconKey == entry.key
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Tujuan',
              child: TextField(
                controller: _destination,
                textAlign: TextAlign.end,
                textCapitalization: TextCapitalization.words,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Contoh: Bali',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Tanggal',
              onTap: _pickDates,
              child: Text(
                dateText.isEmpty ? 'Pilih rentang tanggal' : dateText,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: dateText.isEmpty
                      ? scheme.onSurfaceVariant
                      : scheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (_showAdvanced) ...[
              StitchModalFieldRow(
                label: 'Judul',
                child: TextField(
                  controller: _title,
                  textAlign: TextAlign.end,
                  textCapitalization: TextCapitalization.words,
                  style: theme.textTheme.bodyLarge,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    hintText: 'Opsional (cth. Yogyakarta & Dieng)',
                    hintStyle: theme.textTheme.bodyLarge
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
              StitchModalFieldRow(
                label: 'Anggaran',
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _budget,
                        textAlign: TextAlign.end,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [RupiahInputFormatter()],
                        style: theme.textTheme.bodyLarge,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          hintText: 'Rp 0',
                          hintStyle: theme.textTheme.bodyLarge
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Kalkulator anggaran',
                      onPressed: _openEstimator,
                      icon: Icon(Icons.calculate_outlined,
                          size: 20, color: scheme.primary),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),

        if (_showAdvanced) ...[
          const SizedBox(height: 12),
          GlassContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(28),
            dense: true,
            enableBlur: false,
            showShadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gaya & peserta patungan',
                    style: theme.textTheme.labelMedium),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in travelStyles) ...[
                        StitchFilterChip(
                          label: s,
                          selected: _style == s,
                          onTap: () => setState(() => _style = s),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in _participants)
                      InputChip(
                        label: Text(p),
                        onDeleted: _participants.length > 1
                            ? () => setState(() => _participants.remove(p))
                            : null,
                      ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _memberInput,
                        onSubmitted: (_) => _addMember(),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: false,
                          hintText: 'Tambah peserta patungan...',
                          hintStyle: theme.textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _addMember,
                      icon: const Icon(Icons.person_add_outlined),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),
        Row(
          children: [
            TextButton(
              onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
              child: Text(
                _showAdvanced ? 'Ringkas' : 'Opsi lengkap',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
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
              child: _saving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onPrimary,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ],
    );
  }
}
