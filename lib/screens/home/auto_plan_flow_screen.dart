import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/destinations.dart';
import '../../models/trip.dart';
import '../../services/auto_plan_service.dart';
import '../../services/cost_estimator.dart';
import '../../services/trip_repository.dart';
import '../../utils/categories.dart';
import '../../utils/format.dart';
import '../../widgets/chunky_button.dart';
import '../../widgets/common.dart';
import '../../widgets/flat_icons.dart';
import '../../widgets/glass_tokens.dart';
import '../../widgets/stitch_ui.dart';
import '../trips/trip_detail_screen.dart';

/// Hasil dari bottom sheet "Isi harga asli" untuk tiket PP per orang.
class TicketOverrideAction {
  const TicketOverrideAction.save(this.perPerson) : isDelete = false;
  const TicketOverrideAction.delete()
      : perPerson = null,
        isDelete = true;

  final int? perPerson;
  final bool isDelete;
}

/// Membuka tautan cek harga tiket PP lewat aplikasi eksternal.
Future<void> launchTicketSearch(
  BuildContext context, {
  required String mode,
  required String originCity,
  required String destination,
  required DateTime startDate,
  required DateTime endDate,
}) async {
  final uri = AutoPlanService.ticketSearchUri(
    mode: mode,
    originCity: originCity,
    destination: destination,
    startDate: startDate,
    endDate: endDate,
  );
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      showSnack(context, 'Tidak dapat membuka tautan pencarian tiket.');
    }
  } catch (_) {
    if (context.mounted) {
      showSnack(context, 'Tidak dapat membuka tautan pencarian tiket.');
    }
  }
}

/// Bottom sheet dengan satu isian rupiah "Harga PP per orang" + tombol Hapus bila ada override.
Future<TicketOverrideAction?> showTicketPriceOverrideSheet(
  BuildContext context, {
  required int? initialPerPerson,
}) {
  return showStitchBottomSheet<TicketOverrideAction>(
    context: context,
    builder: (_) => _TicketPriceOverrideSheet(
      initialPerPerson: initialPerPerson,
    ),
  );
}

class _TicketPriceOverrideSheet extends StatefulWidget {
  const _TicketPriceOverrideSheet({required this.initialPerPerson});

  final int? initialPerPerson;

  @override
  State<_TicketPriceOverrideSheet> createState() =>
      _TicketPriceOverrideSheetState();
}

class _TicketPriceOverrideSheetState extends State<_TicketPriceOverrideSheet> {
  late final TextEditingController _ctrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.initialPerPerson != null && widget.initialPerPerson! > 0
          ? formatThousands(widget.initialPerPerson!)
          : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final parsed = parseRupiahInt(_ctrl.text);
    if (parsed <= 0) {
      setState(() => _errorText = 'Masukkan angka positif lebih dari Rp 0.');
      return;
    }
    Navigator.pop(context, TicketOverrideAction.save(parsed));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasExisting =
        widget.initialPerPerson != null && widget.initialPerPerson! > 0;

    return SheetScaffold(
      title: 'Isi harga asli',
      children: [
        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Harga PP per orang',
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
                onSubmitted: (_) => _save(),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  prefixText: 'Rp ',
                  hintText: '1.500.000',
                ),
              ),
            ),
          ],
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 8),
          Text(
            _errorText!,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            if (hasExisting)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.error,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () =>
                    Navigator.pop(context, const TicketOverrideAction.delete()),
                child: const Text('Hapus'),
              ),
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              onPressed: _save,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Layar pratinjau penuh hasil rencana AI sebelum disimpan sebagai trip.
class AutoPlanPreviewScreen extends StatefulWidget {
  const AutoPlanPreviewScreen({
    super.key,
    required this.initialPlan,
    required this.originCity,
    required this.dateRange,
    required this.travelers,
    required this.tempo,
    required this.budgetLevel,
    required this.interests,
    required this.surpriseMe,
    required this.excludeDestinations,
  });

  final AutoPlanResult initialPlan;
  final String originCity;
  final DateTimeRange dateRange;
  final int travelers;
  final String tempo;
  final String budgetLevel;
  final List<String> interests;
  final bool surpriseMe;
  final List<String> excludeDestinations;

  @override
  State<AutoPlanPreviewScreen> createState() => _AutoPlanPreviewScreenState();
}

class _AutoPlanPreviewScreenState extends State<AutoPlanPreviewScreen> {
  late AutoPlanResult _plan;
  late List<AutoPlanActivity> _activities;
  late List<String> _checklist;
  late final TextEditingController _budgetCtrl;
  late final List<String> _excluded;

  final Set<String> _expandedRows = {};
  TransportPriceOverride? _transportOverride;
  bool _budgetEditedManually = false;
  bool _regenerating = false;
  bool _saving = false;
  String _stageText = '';
  AutoPlanCancelToken? _cancelToken;

  int get _durationDays => math.max(
        1,
        dateOnly(widget.dateRange.end)
                .difference(dateOnly(widget.dateRange.start))
                .inDays +
            1,
      );

  int get _nights => math.max(0, _durationDays - 1);

  CostBreakdown get _breakdown => _plan.recalculateCost(
        _activities,
        transportOverride: _transportOverride,
      );

  @override
  void initState() {
    super.initState();
    _plan = widget.initialPlan;
    _transportOverride = widget.initialPlan.transport.override;
    _activities = List<AutoPlanActivity>.from(widget.initialPlan.activities);
    _checklist = List<String>.from(widget.initialPlan.checklist);
    _excluded = List<String>.from(widget.excludeDestinations);
    if (widget.surpriseMe && !_excluded.contains(_plan.destination)) {
      _excluded.add(_plan.destination);
    }
    _budgetCtrl = TextEditingController(
      text: formatThousands(_breakdown.suggestedBudget),
    );
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _budgetCtrl.dispose();
    super.dispose();
  }

  String _rangeRp(int minVal, int maxVal) {
    if (minVal == 0 && maxVal == 0) return 'Gratis';
    if (minVal == maxVal) return rupiah(minVal);
    return '${rupiah(minVal)} - ${rupiah(maxVal)}';
  }

  void _syncSuggestedBudgetIfUnedited() {
    if (_budgetEditedManually) return;
    _budgetCtrl.text = formatThousands(_breakdown.suggestedBudget);
  }

  Future<void> _regenerate() async {
    if (_regenerating || _saving) return;
    _cancelToken?.cancel();
    final token = AutoPlanCancelToken();
    _cancelToken = token;

    setState(() {
      _regenerating = true;
      _stageText = 'Memperkirakan tiket dan biaya';
    });

    try {
      final res = await AutoPlanService.generatePlan(
        repo: context.repo,
        destination: widget.surpriseMe ? '' : _plan.destination,
        surpriseMe: widget.surpriseMe,
        originCity: widget.originCity,
        startDate: widget.dateRange.start,
        endDate: widget.dateRange.end,
        travelers: widget.travelers,
        tempo: widget.tempo,
        budgetLevel: widget.budgetLevel,
        interests: widget.interests,
        excludeDestinations: _excluded,
        cancelToken: token,
        onStageChanged: (stage) {
          if (mounted) setState(() => _stageText = stage);
        },
      );
      if (!mounted || token.isCanceled) return;
      if (widget.surpriseMe && !_excluded.contains(res.destination)) {
        _excluded.add(res.destination);
      }
      setState(() {
        _plan = res;
        _transportOverride = res.transport.override;
        _activities = List<AutoPlanActivity>.from(res.activities);
        _checklist = List<String>.from(res.checklist);
        _budgetEditedManually = false;
        _budgetCtrl.text = formatThousands(res.costBreakdown.suggestedBudget);
        _regenerating = false;
      });
    } on AutoPlanException catch (e) {
      if (!mounted) return;
      setState(() => _regenerating = false);
      if (!e.isCanceled) {
        showSnack(context, e.message);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _regenerating = false);
      showSnack(context, 'Gagal membuat ulang rencana. Data sebelumnya tetap ada.');
    }
  }

  Future<void> _openBookingSite() {
    return launchTicketSearch(
      context,
      mode: _plan.transport.mode,
      originCity: widget.originCity,
      destination: _plan.destination,
      startDate: widget.dateRange.start,
      endDate: widget.dateRange.end,
    );
  }

  Future<void> _editTicketOverride() async {
    final action = await showTicketPriceOverrideSheet(
      context,
      initialPerPerson: _transportOverride?.perPerson,
    );
    if (!mounted || action == null) return;
    setState(() {
      if (action.isDelete) {
        _transportOverride = null;
      } else if (action.perPerson != null && action.perPerson! > 0) {
        _transportOverride = TransportPriceOverride(
          perPerson: action.perPerson!,
          enteredAt: DateTime.now(),
        );
      }
      _syncSuggestedBudgetIfUnedited();
    });
  }

  Future<void> _saveAsTrip() async {
    if (_saving || _regenerating) return;
    setState(() => _saving = true);

    final repo = context.repo;
    final matched = findDestinationByText(_plan.destination);
    final start = dateOnly(widget.dateRange.start);
    final end = dateOnly(widget.dateRange.end);
    final breakdown = _breakdown;
    final parsedBudget = parseRupiahInt(_budgetCtrl.text);
    final finalBudget =
        parsedBudget > 0 ? parsedBudget : breakdown.suggestedBudget;

    final participants = widget.travelers <= 1
        ? const ['Saya']
        : [
            'Saya',
            for (var i = 2; i <= widget.travelers; i++) 'Peserta $i',
          ];

    final trip = Trip(
      title: _plan.destination,
      destination: _plan.destination,
      startDate: start,
      endDate: end,
      budget: finalBudget.toDouble(),
      travelers: widget.travelers,
      emoji: AutoPlanService.iconKeyForDestination(_plan.destination),
      notes: _plan.reason,
      participants: participants,
      travelStyle: widget.tempo,
      lat: matched?.lat,
      lng: matched?.lng,
      coverImageUrl: matched?.imageUrl ?? '',
      estimate: _plan.toEstimateMap(
        overrideBreakdown: breakdown,
        transportOverride: _transportOverride,
        originCity: widget.originCity,
      ),
    );

    final itineraryItems = [
      for (final act in _activities) act.toItineraryItem(start),
    ];

    try {
      final tripId = await repo.saveAutoPlanAsTrip(
        trip: trip,
        itinerary: itineraryItems,
        checklistTitles: _checklist,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: tripId)),
        (route) => route.isFirst,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(
        context,
        'Gagal menyimpan trip. Periksa koneksi internet. Tidak ada data yang tersimpan.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pad = MediaQuery.paddingOf(context);
    final breakdown = _breakdown;
    final tr = _plan.transport;
    final matched = findDestinationByText(_plan.destination);

    final grouped = <int, List<AutoPlanActivity>>{};
    for (final a in _activities) {
      grouped.putIfAbsent(a.day, () => []).add(a);
    }
    final sortedDays = grouped.keys.toList()..sort();

    final costRows = <(String key, String label, CostRange range, String assumption)>[
      (
        'ticket',
        'Tiket PP',
        breakdown.roundTripTicket,
        '${breakdown.travelers} orang x ${_rangeRp(tr.perPersonMin, tr.perPersonMax)}',
      ),
      (
        'stay',
        'Penginapan',
        breakdown.accommodation,
        breakdown.nights == 0
            ? '0 malam (perjalanan 1 hari)'
            : '${breakdown.nights} malam x ${breakdown.rooms} kamar x ${_rangeRp(_plan.stayPerRoomNight.min, _plan.stayPerRoomNight.max)}${_plan.stayPerRoomNight.type.isNotEmpty ? ' (${_plan.stayPerRoomNight.type})' : ''}',
      ),
      (
        'meal',
        'Makan',
        breakdown.meals,
        '${breakdown.days} hari x ${breakdown.travelers} orang x ${_rangeRp(_plan.mealPerPersonPerDay.min, _plan.mealPerPersonPerDay.max)}',
      ),
      (
        'local',
        'Transport lokal',
        breakdown.localTransport,
        '${breakdown.days} hari x ${_rangeRp(_plan.localTransportPerDayPerGroup.min, _plan.localTransportPerDayPerGroup.max)} per rombongan',
      ),
      (
        'activities',
        'Aktivitas',
        breakdown.activities,
        '${_activities.length} kegiatan x ${breakdown.travelers} orang (${_rangeRp(breakdown.activityTicketSumPerPerson.min, breakdown.activityTicketSumPerPerson.max)}/orang)',
      ),
      (
        'contingency',
        'Cadangan',
        breakdown.contingency,
        '10% dari subtotal (${_rangeRp(breakdown.subtotal.min, breakdown.subtotal.max)})',
      ),
    ];

    final busy = _saving || _regenerating;

    return Scaffold(
      body: AmbientBackground(
        child: MobileFrame(
          child: Column(
            children: [
              // Header atas
              Padding(
                padding: EdgeInsets.fromLTRB(8, pad.top + 6, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Ubah pilihan',
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: busy ? null : () => Navigator.pop(context),
                      icon: Icon(Icons.arrow_back_rounded,
                          color: scheme.onSurface),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Pratinjau rencana',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
              ),

              if (_regenerating)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: GlassContainer(
                    borderRadius: BorderRadius.circular(16),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _stageText.isEmpty
                                ? 'Memperkirakan tiket dan biaya'
                                : _stageText,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            _cancelToken?.cancel();
                            setState(() => _regenerating = false);
                          },
                          child: const Text('Batal'),
                        ),
                      ],
                    ),
                  ),
                ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    // a. Ringkasan
                    GlassContainer(
                      borderRadius: BorderRadius.circular(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (matched != null && matched.imageUrl.isNotEmpty)
                            SizedBox(
                              height: 148,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(color: scheme.primaryContainer),
                                  Image.network(
                                    matched.imageUrl,
                                    fit: BoxFit.cover,
                                    cacheWidth: 960,
                                    errorBuilder: (_, _, _) => Center(
                                      child: Icon(
                                        resolveTripIconData(matched.iconKey),
                                        size: 44,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_plan.destination,
                                    style: theme.textTheme.headlineMedium),
                                const SizedBox(height: 4),
                                Text(
                                  '${fmtRange(widget.dateRange.start, widget.dateRange.end)} · $_durationDays hari $_nights malam',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${widget.travelers} traveler · ${widget.tempo} · ${widget.budgetLevel}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                if (_plan.reason.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(_plan.reason,
                                      style: theme.textTheme.bodyMedium),
                                ],
                                const SizedBox(height: 12),
                                Divider(
                                  height: 1,
                                  color: scheme.outlineVariant,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Total perkiraan AI',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                              color: scheme.onSurfaceVariant),
                                    ),
                                    Flexible(
                                      child: Text(
                                        _rangeRp(breakdown.total.min,
                                            breakdown.total.max),
                                        textAlign: TextAlign.end,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Per orang (perkiraan AI)',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    Flexible(
                                      child: Text(
                                        _rangeRp(breakdown.perPerson.min,
                                            breakdown.perPerson.max),
                                        textAlign: TextAlign.end,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tingkat keyakinan estimasi: ${_plan.confidence}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Anggaran trip yang dapat diubah pengguna
                    StitchSegmentedList(
                      children: [
                        StitchModalFieldRow(
                          label: 'Anggaran trip',
                          child: TextField(
                            controller: _budgetCtrl,
                            enabled: !busy,
                            textAlign: TextAlign.end,
                            keyboardType: TextInputType.number,
                            inputFormatters: const [RupiahInputFormatter()],
                            onChanged: (_) => _budgetEditedManually = true,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                              prefixText: 'Rp ',
                              hintText: formatThousands(
                                  breakdown.suggestedBudget),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, top: 6),
                      child: Text(
                        'Terisi otomatis dari titik tengah perkiraan AI (kelipatan Rp 50.000). Bisa diubah sebelum disimpan.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // b. Rincian biaya (ketuk untuk lihat asumsi)
                    const StitchSectionHeader(
                      title: 'Rincian biaya',
                      trailingText: 'perkiraan AI',
                    ),
                    const SizedBox(height: 8),
                    StitchSegmentedList(
                      children: [
                        for (final row in costRows)
                          InkWell(
                            onTap: () => setState(() {
                              if (_expandedRows.contains(row.$1)) {
                                _expandedRows.remove(row.$1);
                              } else {
                                _expandedRows.add(row.$1);
                              }
                            }),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 54),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            row.$2,
                                            style: theme.textTheme.bodyLarge,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            _rangeRp(row.$3.min, row.$3.max),
                                            textAlign: TextAlign.end,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          _expandedRows.contains(row.$1)
                                              ? Icons.expand_less_rounded
                                              : Icons.expand_more_rounded,
                                          size: 20,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                    if (_expandedRows.contains(row.$1)) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        row.$4,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, top: 6),
                      child: Text(
                        'Ketuk tiap baris untuk melihat asumsi perhitungan. Estimasi tidak masuk ke total terpakai.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // c. Kartu tiket PP
                    StitchSectionHeader(
                      title: 'Tiket PP',
                      trailingText: AutoPlanService.ticketSourceLabel(
                        override: _transportOverride,
                        isReference: tr.isReference,
                        referenceCheckedAt: tr.referenceCheckedAt,
                        confidence: _plan.confidence,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GlassContainer(
                      borderRadius: BorderRadius.circular(20),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const FlatIconBadge(
                                FlatIconType.ticket,
                                tone: FlatIconTone.blue,
                                boxSize: 42,
                                iconSize: 22,
                                radius: 13,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(tr.mode,
                                        style: theme.textTheme.labelLarge),
                                    Text(
                                      tr.routeSummary,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color: scheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Durasi sekali jalan',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant),
                              ),
                              Text(
                                '${tr.durationHoursOneWay.toStringAsFixed(tr.durationHoursOneWay.truncateToDouble() == tr.durationHoursOneWay ? 0 : 1)} jam',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  '${AutoPlanService.ticketSourceLabel(
                                    override: _transportOverride,
                                    isReference: tr.isReference,
                                    referenceCheckedAt: tr.referenceCheckedAt,
                                    confidence: _plan.confidence,
                                  )} / orang',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _transportOverride != null
                                      ? rupiah(_transportOverride!.perPerson)
                                      : _rangeRp(
                                          tr.perPersonMin, tr.perPersonMax),
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (tr.note.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              tr.note,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: _openBookingSite,
                                icon: const Icon(Icons.open_in_new_rounded,
                                    size: 18),
                                label: const Text('Cek harga'),
                              ),
                              FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: busy ? null : _editTicketOverride,
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Isi harga asli'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, top: 6),
                      child: Text(
                        'Harga tiket berubah dan biasanya naik mendekati tanggal berangkat.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // d. Jadwal per hari
                    StitchSectionHeader(
                      title: 'Jadwal per hari',
                      trailingText: '${_activities.length} kegiatan',
                    ),
                    const SizedBox(height: 8),
                    if (_activities.isEmpty)
                      const EmptyState(
                        icon: Icons.event_busy_outlined,
                        title: 'Semua kegiatan dihapus',
                      )
                    else
                      for (final dayNum in sortedDays) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                              left: 4, bottom: 6, top: 4),
                          child: Text(
                            'Hari $dayNum · ${fmtDate(dateOnly(widget.dateRange.start).add(Duration(days: dayNum - 1)))}',
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: scheme.primary),
                          ),
                        ),
                        StitchSegmentedList(
                          children: [
                            for (final act in grouped[dayNum]!)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 6, 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 52,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            act.startTime,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                              color: scheme.primary,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '${act.durationMin} mnt',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(act.name,
                                              style:
                                                  theme.textTheme.labelLarge),
                                          Text(
                                            [
                                              categoryOf(itineraryCategories,
                                                      act.category)
                                                  .label,
                                              if (act.location.isNotEmpty)
                                                act.location,
                                              if (act.travelMinFromPrevious > 0)
                                                'Jeda ${act.travelMinFromPrevious} mnt',
                                            ].join(' · '),
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                    color: scheme
                                                        .onSurfaceVariant),
                                          ),
                                          if (act.note.isNotEmpty)
                                            Text(
                                              act.note,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                      color: scheme
                                                          .onSurfaceVariant),
                                            ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'perkiraan AI: ${_rangeRp(act.ticketPerPersonMin, act.ticketPerPersonMax)}/orang',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: scheme.primary,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus kegiatan',
                                      constraints: const BoxConstraints(
                                          minWidth: 48, minHeight: 48),
                                      onPressed: busy
                                          ? null
                                          : () => setState(() {
                                                _activities.remove(act);
                                                _syncSuggestedBudgetIfUnedited();
                                              }),
                                      icon: Icon(Icons.close_rounded,
                                          size: 20,
                                          color: scheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    const SizedBox(height: 12),

                    // Checklist
                    StitchSectionHeader(
                      title: 'Checklist perlengkapan',
                      trailingText: '${_checklist.length} item',
                    ),
                    const SizedBox(height: 8),
                    if (_checklist.isEmpty)
                      const EmptyState(
                        icon: Icons.checklist_rounded,
                        title: 'Checklist kosong',
                      )
                    else
                      StitchSegmentedList(
                        children: [
                          for (var i = 0; i < _checklist.length; i++)
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                                child: Row(
                                  children: [
                                    Icon(Icons.check_box_outline_blank_rounded,
                                        size: 20,
                                        color: scheme.onSurfaceVariant),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(_checklist[i],
                                          style: theme.textTheme.bodyLarge),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus item checklist',
                                      constraints: const BoxConstraints(
                                          minWidth: 48, minHeight: 48),
                                      onPressed: busy
                                          ? null
                                          : () => setState(
                                              () => _checklist.removeAt(i)),
                                      icon: Icon(Icons.close_rounded,
                                          size: 20,
                                          color: scheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),

              // e. Bilah aksi bawah: Simpan sebagai trip, Buat ulang, Ubah pilihan
              Container(
                padding: EdgeInsets.fromLTRB(16, 12, 16, pad.bottom + 12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  border: Border(
                    top: BorderSide(color: scheme.outlineVariant, width: 1.5),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ChunkyButton(
                      label: 'Simpan sebagai trip',
                      variant: ChunkyButtonVariant.success,
                      isLoading: _saving,
                      onPressed: busy ? null : _saveAsTrip,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: busy ? null : _regenerate,
                            child: const Text('Buat ulang'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                busy ? null : () => Navigator.pop(context),
                            child: const Text('Ubah pilihan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
