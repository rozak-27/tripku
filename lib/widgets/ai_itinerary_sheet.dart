import 'package:flutter/material.dart';

import '../models/trip.dart';
import '../services/ai_itinerary_service.dart';
import '../services/trip_repository.dart';
import '../utils/categories.dart';
import '../utils/format.dart';
import 'common.dart';
import 'glass_tokens.dart';
import 'stitch_ui.dart';

enum _ExistingMergeChoice { append, replaceAll }

/// Membuka bottom sheet "Buat jadwal dengan AI" beserta pratinjau per hari
/// dan konfirmasi sebelum menyimpan ke subcollection `itinerary`.
Future<bool> openAiItinerarySheet(
  BuildContext context, {
  required Trip trip,
  required int existingCount,
}) async {
  final applied = await showStitchBottomSheet<bool>(
    context: context,
    builder: (_) => AiItinerarySheet(
      trip: trip,
      existingCount: existingCount,
    ),
  );
  return applied ?? false;
}

class AiItinerarySheet extends StatefulWidget {
  const AiItinerarySheet({
    super.key,
    required this.trip,
    required this.existingCount,
  });

  final Trip trip;
  final int existingCount;

  @override
  State<AiItinerarySheet> createState() => _AiItinerarySheetState();
}

class _AiItinerarySheetState extends State<AiItinerarySheet> {
  late String _style;
  final Set<String> _interests = {'Wisata', 'Kuliner'};
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 30);
  final _noteCtrl = TextEditingController();

  bool _loading = false;
  bool _applying = false;
  String? _errorText;
  List<AiGeneratedActivity>? _draft;

  @override
  void initState() {
    super.initState();
    final initial = widget.trip.travelStyle;
    if (AiItineraryService.styleOptions.contains(initial)) {
      _style = initial;
    } else if (initial.toLowerCase().contains('padat')) {
      _style = 'Padat';
    } else if (initial == 'Santai') {
      _style = 'Santai';
    } else {
      _style = 'Seimbang';
    }
    if (initial == 'Kuliner') {
      _interests
        ..clear()
        ..add('Kuliner');
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String get _formattedStartTime =>
      '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}';

  Future<void> _generate() async {
    if (_loading || _applying) return;
    setState(() {
      _loading = true;
      _errorText = null;
    });

    final repo = context.repo;
    final t = widget.trip;

    try {
      final items = await AiItineraryService.generateDraft(
        repo: repo,
        destination: t.destination,
        days: t.durationDays,
        travelers: t.safeTravelers,
        budget: t.budget,
        style: _style,
        interests: _interests.toList(),
        dailyStartTime: _formattedStartTime,
        note: _noteCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _draft = items;
        _loading = false;
      });
    } on AiItineraryException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Gagal menyusun jadwal AI. Periksa koneksi internetmu.';
        _loading = false;
      });
    }
  }

  Future<_ExistingMergeChoice?> _askExistingConfirmation() {
    return showDialog<_ExistingMergeChoice>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jadwal sudah berisi kegiatan'),
        content: Text(
          'Trip ini sudah memiliki ${widget.existingCount} kegiatan. Pilih cara menerapkan draf AI:',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, _ExistingMergeChoice.append),
            child: const Text('Tambahkan'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, _ExistingMergeChoice.replaceAll),
            child: const Text('Ganti semua'),
          ),
        ],
      ),
    );
  }

  Future<void> _applyDraft() async {
    final currentDraft = _draft;
    if (currentDraft == null || currentDraft.isEmpty || _loading || _applying) {
      return;
    }

    final repo = context.repo;
    _ExistingMergeChoice mode = _ExistingMergeChoice.append;

    if (widget.existingCount > 0) {
      final chosen = await _askExistingConfirmation();
      if (chosen == null || !mounted) return;
      mode = chosen;
    }

    setState(() => _applying = true);
    try {
      final toSave = [
        for (final act in currentDraft)
          act.toItineraryItem(widget.trip.startDate),
      ];
      if (mode == _ExistingMergeChoice.replaceAll) {
        await repo.replaceAllItinerary(widget.trip.id, toSave);
      } else {
        await repo.addItineraryBatch(widget.trip.id, toSave);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
      showSnack(context, '${toSave.length} kegiatan diterapkan');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _applying = false;
        _errorText = 'Gagal menyimpan jadwal. Data yang ada tidak berubah.';
      });
    }
  }

  String _formatCostRange(AiGeneratedActivity act) {
    if (act.estCostMin == 0 && act.estCostMax == 0) {
      return 'Perkiraan AI: Gratis';
    }
    if (act.estCostMin == act.estCostMax) {
      return 'Perkiraan AI: ${rupiah(act.estCostMin)}/org';
    }
    return 'Perkiraan AI: ${rupiah(act.estCostMin)}–${rupiah(act.estCostMax)}/org';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = widget.trip;
    final busy = _loading || _applying;

    final grouped = <int, List<AiGeneratedActivity>>{};
    if (_draft != null) {
      for (final a in _draft!) {
        grouped.putIfAbsent(a.day, () => []).add(a);
      }
    }

    return SheetScaffold(
      title: 'Buat jadwal dengan AI',
      children: [
        Text(
          '${t.destination} · ${t.durationDays} hari · ${t.safeTravelers} orang'
          '${t.budgetInt > 0 ? ' · ${rupiah(t.budgetInt)}' : ''}',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),

        Text('Gaya perjalanan', style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final s in AiItineraryService.styleOptions) ...[
                StitchFilterChip(
                  label: s,
                  selected: _style == s,
                  onTap: busy ? () {} : () => setState(() => _style = s),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        Text('Minat', style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final interest in AiItineraryService.interestOptions) ...[
                StitchFilterChip(
                  label: interest,
                  selected: _interests.contains(interest),
                  onTap: busy
                      ? () {}
                      : () => setState(() {
                            if (_interests.contains(interest) &&
                                _interests.length > 1) {
                              _interests.remove(interest);
                            } else {
                              _interests.add(interest);
                            }
                          }),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Jam mulai',
              onTap: busy
                  ? null
                  : () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _startTime,
                      );
                      if (picked != null) setState(() => _startTime = picked);
                    },
              child: Text(
                _formattedStartTime,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Catatan',
              child: TextField(
                controller: _noteCtrl,
                enabled: !busy,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Opsional (mis. ramah anak, halal)',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ],
        ),

        if (_errorText != null) ...[
          const SizedBox(height: 12),
          GlassContainer(
            borderRadius: BorderRadius.circular(20),
            dense: true,
            enableBlur: false,
            showShadow: false,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded,
                    size: 20, color: scheme.error),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorText!,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurface),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_draft == null) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: busy ? null : _generate,
                child: _loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onPrimary,
                        ),
                      )
                    : const Text('Buat jadwal'),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: 16),
          StitchSectionHeader(
            title: 'Pratinjau draf',
            trailingText: '${_draft!.length} kegiatan',
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in grouped.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, left: 4),
                      child: Text(
                        'Hari ${entry.key}',
                        style: theme.textTheme.labelMedium
                            ?.copyWith(color: scheme.primary),
                      ),
                    ),
                    StitchSegmentedList(
                      children: [
                        for (final act in entry.value)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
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
                                        '${act.durationMin}m',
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
                                          style: theme.textTheme.labelLarge),
                                      Text(
                                        [
                                          categoryOf(itineraryCategories,
                                                  act.category)
                                              .label,
                                          if (act.location.isNotEmpty)
                                            act.location,
                                        ].join(' · '),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                                color: scheme.onSurfaceVariant),
                                      ),
                                      if (act.note.isNotEmpty)
                                        Text(
                                          act.note,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant),
                                        ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _formatCostRange(act),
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
                                  onPressed: busy
                                      ? null
                                      : () => setState(() {
                                            _draft!.remove(act);
                                          }),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton(
                onPressed: busy ? null : _generate,
                child: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Buat ulang'),
              ),
              const Spacer(),
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: (busy || _draft!.isEmpty) ? null : _applyDraft,
                child: _applying
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onPrimary,
                        ),
                      )
                    : const Text('Terapkan'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
