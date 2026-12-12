import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/destinations.dart';
import '../../models/user_preferences.dart';
import '../../services/auto_plan_service.dart';
import '../../services/trip_repository.dart';
import '../../utils/format.dart';
import '../../widgets/chunky_button.dart';
import '../../widgets/common.dart';
import '../../widgets/flat_icons.dart';
import '../../widgets/glass_tokens.dart';
import '../../widgets/stitch_ui.dart';
import 'auto_plan_flow_screen.dart';

/// Wizard 4 langkah pembuatan rencana perjalanan:
/// 1. Tujuan & kota asal (jika belum di profil)
/// 2. Tanggal (1-14 hari) & jumlah traveler (1-10)
/// 3. Gaya liburan (tempo, level biaya, minat opsional)
/// 4. Estimasi dan rencana (ringkasan + proses AI 1 panggilan)
class PlanTripWizardScreen extends StatefulWidget {
  const PlanTripWizardScreen({
    super.key,
    this.initialDestination,
    this.initialDestinationText,
    this.initialStep = 0,
  });

  final Destination? initialDestination;
  final String? initialDestinationText;
  final int initialStep;

  @override
  State<PlanTripWizardScreen> createState() => _PlanTripWizardScreenState();
}

class _PlanTripWizardScreenState extends State<PlanTripWizardScreen> {
  static const int _totalSteps = 4;

  late final Stream<UserTravelDefaults> _defaultsStream;
  late final Stream<int> _quotaStream;

  final _destCtrl = TextEditingController();
  final _originCtrl = TextEditingController();

  int _step = 0;
  bool _surpriseMe = false;
  late DateTimeRange _dateRange;
  int _travelers = 1;
  String _tempo = 'Seimbang';
  String _budgetLevel = 'Standar';
  final Set<String> _interests = {};
  bool _showInterests = false;

  bool _defaultsLoaded = false;
  bool _hasProfileOrigin = false;
  bool _generating = false;
  String _stageText = '';
  String? _stepError;
  AutoPlanCancelToken? _cancelToken;
  final List<String> _excludedSurprise = [];

  @override
  void initState() {
    super.initState();
    final repo = context.repo;
    _defaultsStream = repo.watchUserDefaults();
    _quotaStream = repo.watchAiRemainingQuota(
      maxPerDay: AutoPlanService.maxDailyRequests,
    );
    _dateRange = nearestUpcomingWeekendRange(DateTime.now());

    final prefill =
        (widget.initialDestination?.name ?? widget.initialDestinationText ?? '')
            .trim();
    if (prefill.isNotEmpty) {
      _destCtrl.text = prefill;
      _step = widget.initialStep.clamp(0, _totalSteps - 1);
      if (widget.initialStep == 0 && widget.initialDestination != null) {
        _step = 1;
      }
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _destCtrl.dispose();
    _originCtrl.dispose();
    super.dispose();
  }

  void _syncDefaultsOnce(UserTravelDefaults defs) {
    if (_defaultsLoaded) return;
    _defaultsLoaded = true;
    final savedOrigin = defs.originCity.trim();
    if (savedOrigin.isNotEmpty) {
      _hasProfileOrigin = true;
      _originCtrl.text = savedOrigin;
    }
  }

  int get _durationDays => math.max(
        1,
        dateOnly(_dateRange.end).difference(dateOnly(_dateRange.start)).inDays +
            1,
      );

  int get _nights => math.max(0, _durationDays - 1);

  String get _effectiveOrigin => _originCtrl.text.trim();

  bool get _isStepValid {
    switch (_step) {
      case 0:
        final destOk = _surpriseMe || _destCtrl.text.trim().isNotEmpty;
        final originOk = _hasProfileOrigin || _effectiveOrigin.isNotEmpty;
        return destOk && originOk;
      case 1:
        return _durationDays >= 1 &&
            _durationDays <= 14 &&
            _travelers >= 1 &&
            _travelers <= 10;
      case 2:
        return _tempo.isNotEmpty && _budgetLevel.isNotEmpty;
      default:
        return !_generating && _effectiveOrigin.isNotEmpty;
    }
  }

  Future<bool> _confirmExit() async {
    if (_generating) {
      _cancelToken?.cancel();
      setState(() => _generating = false);
    }
    final ok = await confirmDialog(
      context,
      title: 'Keluar dari rencana?',
      message: 'Pilihan yang sudah diisi tidak akan disimpan.',
      confirmText: 'Keluar',
    );
    return ok;
  }

  Future<void> _handleBackPressed() async {
    if (_generating) {
      _cancelToken?.cancel();
      setState(() => _generating = false);
      return;
    }
    if (_step > 0) {
      setState(() {
        _step--;
        _stepError = null;
      });
      return;
    }
    final ok = await _confirmExit();
    if (ok && mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _nextStep(UserTravelDefaults savedDefaults) async {
    if (!_isStepValid) return;

    if (_step == 0 && !_hasProfileOrigin && _effectiveOrigin.isNotEmpty) {
      await context.repo.saveUserDefaults(
        UserTravelDefaults(
          originCity: _effectiveOrigin,
          defaultBudget: savedDefaults.defaultBudget,
          defaultTravelers: savedDefaults.safeTravelers,
        ),
      );
      _hasProfileOrigin = true;
    }

    if (!mounted) return;
    if (_step < _totalSteps - 1) {
      setState(() {
        _step++;
        _stepError = null;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      locale: const Locale('id', 'ID'),
      firstDate: today,
      lastDate: DateTime(today.year + 3),
      initialDateRange: _dateRange.start.isBefore(today)
          ? DateTimeRange(start: today, end: today.add(const Duration(days: 2)))
          : _dateRange,
      helpText: 'Pilih rentang tanggal',
      saveText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    final start = dateOnly(picked.start);
    final end = dateOnly(picked.end);
    final days = end.difference(start).inDays + 1;
    if (days < 1 || days > 14) {
      setState(() {
        _stepError = 'Durasi perjalanan harus 1 sampai 14 hari.';
      });
      return;
    }
    setState(() {
      _dateRange = DateTimeRange(start: start, end: end);
      _stepError = null;
    });
  }

  Future<void> _generatePlan(
    int remainingQuota,
    UserTravelDefaults savedDefaults,
  ) async {
    if (_generating) return;
    if (remainingQuota <= 0) {
      setState(() {
        _stepError =
            'Batas 10 pembuatan rencana hari ini sudah tercapai. Coba lagi besok.';
      });
      return;
    }
    if (_effectiveOrigin.isEmpty) {
      setState(() {
        _stepError = 'Isi kota asal terlebih dahulu.';
      });
      return;
    }
    final repo = context.repo;
    if (!_hasProfileOrigin) {
      await repo.saveUserDefaults(
        UserTravelDefaults(
          originCity: _effectiveOrigin,
          defaultBudget: savedDefaults.defaultBudget,
          defaultTravelers: savedDefaults.safeTravelers,
        ),
      );
      if (!mounted) return;
      _hasProfileOrigin = true;
    }

    _cancelToken?.cancel();
    final token = AutoPlanCancelToken();
    _cancelToken = token;

    setState(() {
      _generating = true;
      _stepError = null;
      _stageText = 'Memperkirakan tiket dan biaya';
    });

    try {
      final result = await AutoPlanService.generatePlan(
        repo: repo,
        destination: _surpriseMe ? '' : _destCtrl.text.trim(),
        surpriseMe: _surpriseMe,
        originCity: _effectiveOrigin,
        startDate: _dateRange.start,
        endDate: _dateRange.end,
        travelers: _travelers,
        tempo: _tempo,
        budgetLevel: _budgetLevel,
        interests: _interests.toList(),
        excludeDestinations: _excludedSurprise,
        cancelToken: token,
        onStageChanged: (stage) {
          if (mounted) setState(() => _stageText = stage);
        },
      );
      if (!mounted || token.isCanceled) return;
      if (_surpriseMe && !_excludedSurprise.contains(result.destination)) {
        _excludedSurprise.add(result.destination);
      }
      setState(() => _generating = false);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AutoPlanPreviewScreen(
            initialPlan: result,
            originCity: _effectiveOrigin,
            dateRange: _dateRange,
            travelers: _travelers,
            tempo: _tempo,
            budgetLevel: _budgetLevel,
            interests: _interests.toList(),
            surpriseMe: _surpriseMe,
            excludeDestinations: _excludedSurprise,
          ),
        ),
      );
    } on AutoPlanException catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        if (!e.isCanceled) _stepError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _stepError = 'Gagal membuat rencana. Periksa koneksi internet.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pad = MediaQuery.paddingOf(context);

    final stepTitle = switch (_step) {
      0 => 'Tujuan perjalanan',
      1 => 'Tanggal dan traveler',
      2 => 'Gaya liburan',
      _ => 'Estimasi dan rencana',
    };

    return StreamBuilder<UserTravelDefaults>(
      stream: _defaultsStream,
      builder: (context, defSnap) {
        final savedDefaults = defSnap.data ?? const UserTravelDefaults();
        if (defSnap.hasData) {
          _syncDefaultsOnce(savedDefaults);
        }

        return StreamBuilder<int>(
          stream: _quotaStream,
          builder: (context, quotaSnap) {
            final remainingQuota =
                quotaSnap.data ?? AutoPlanService.maxDailyRequests;

            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) _handleBackPressed();
              },
              child: Scaffold(
                body: AmbientBackground(
                  child: MobileFrame(
                    child: Column(
                      children: [
                        // Header 4 segmen progres + tombol kembali + tombol keluar
                        Padding(
                          padding: EdgeInsets.fromLTRB(8, pad.top + 8, 8, 8),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: _step == 0 ? 'Keluar' : 'Kembali',
                                constraints: const BoxConstraints(
                                    minWidth: 48, minHeight: 48),
                                onPressed: _handleBackPressed,
                                icon: Icon(
                                  _step == 0
                                      ? Icons.close_rounded
                                      : Icons.arrow_back_rounded,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Row(
                                  children: [
                                    for (var i = 0; i < _totalSteps; i++) ...[
                                      if (i > 0) const SizedBox(width: 6),
                                      Expanded(
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: i <= _step
                                                ? scheme.primary
                                                : scheme
                                                    .surfaceContainerHighest,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: 'Tutup',
                                constraints: const BoxConstraints(
                                    minWidth: 48, minHeight: 48),
                                onPressed: () async {
                                  final ok = await _confirmExit();
                                  if (ok && context.mounted) {
                                    Navigator.pop(context);
                                  }
                                },
                                icon: Icon(Icons.close_rounded,
                                    color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),

                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            children: [
                              Text(
                                'Langkah ${_step + 1} dari $_totalSteps',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                stepTitle,
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 16),

                              if (_stepError != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: scheme.errorContainer,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    _stepError!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onErrorContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              switch (_step) {
                                0 => _buildStep1Destination(theme, scheme),
                                1 => _buildStep2Dates(theme, scheme),
                                2 => _buildStep3Style(theme, scheme),
                                _ => _buildStep4Summary(
                                    theme, scheme, remainingQuota),
                              },
                            ],
                          ),
                        ),

                        // Bilah bawah
                        Container(
                          padding:
                              EdgeInsets.fromLTRB(16, 12, 16, pad.bottom + 14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainer,
                            border: Border(
                              top: BorderSide(
                                  color: scheme.outlineVariant, width: 1.5),
                            ),
                          ),
                          child: _step < _totalSteps - 1
                              ? ChunkyButton(
                                  label: 'Lanjut',
                                  onPressed: _isStepValid
                                      ? () => _nextStep(savedDefaults)
                                      : null,
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ChunkyButton(
                                      label: 'Buat rencana',
                                      variant: ChunkyButtonVariant.primary,
                                      isLoading: _generating,
                                      onPressed: (_isStepValid &&
                                              remainingQuota > 0)
                                          ? () => _generatePlan(
                                              remainingQuota, savedDefaults)
                                          : null,
                                    ),
                                    if (_generating) ...[
                                      const SizedBox(height: 8),
                                      OutlinedButton(
                                        onPressed: () {
                                          _cancelToken?.cancel();
                                          setState(() => _generating = false);
                                        },
                                        child: const Text('Batal'),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Text(
                                      'Sisa kuota hari ini: $remainingQuota dari ${AutoPlanService.maxDailyRequests}',
                                      textAlign: TextAlign.center,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStep1Destination(ThemeData theme, ColorScheme scheme) {
    final query = _destCtrl.text.trim();
    final filtered = query.isEmpty
        ? destinations
        : destinations.where((d) => d.matches(query)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Pencarian tujuan
        GlassContainer(
          borderRadius: BorderRadius.circular(14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _destCtrl,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {
                    _surpriseMe = false;
                    _stepError = null;
                  }),
                  style: theme.textTheme.bodyLarge,
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    hintText: 'Mau ke mana?',
                    hintStyle: theme.textTheme.bodyLarge
                        ?.copyWith(color: scheme.outline),
                  ),
                ),
              ),
              if (query.isNotEmpty)
                IconButton(
                  tooltip: 'Hapus tujuan',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () {
                    _destCtrl.clear();
                    setState(() {});
                  },
                  icon: Icon(Icons.close_rounded,
                      size: 20, color: scheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Opsi Kejutkan aku
        _SelectableCard(
          selected: _surpriseMe,
          onTap: () => setState(() {
            _surpriseMe = true;
            _destCtrl.clear();
            _stepError = null;
          }),
          leading: const FlatIconBadge(
            FlatIconType.compass,
            tone: FlatIconTone.amber,
            boxSize: 42,
            iconSize: 22,
            radius: 12,
          ),
          title: 'Kejutkan aku',
          subtitle:
              'AI memilih satu destinasi dari katalog sesuai pilihanmu.',
        ),

        // Kota asal sekali saja jika profil belum memilikinya
        if (!_hasProfileOrigin) ...[
          const SizedBox(height: 16),
          Text('Kota asal', style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          GlassContainer(
            borderRadius: BorderRadius.circular(14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: TextField(
              controller: _originCtrl,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() => _stepError = null),
              style: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                hintText: 'Contoh: Jakarta',
                hintStyle:
                    theme.textTheme.bodyLarge?.copyWith(color: scheme.outline),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4),
            child: Text(
              'Disimpan ke profil untuk perkiraan tiket PP.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],

        const SizedBox(height: 18),
        StitchSectionHeader(
          title: 'Katalog destinasi',
          trailingText: '${filtered.length} destinasi',
        ),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          Text(
            'Tujuan "$query" akan digunakan sebagai destinasi kustom.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          )
        else
          StitchSegmentedList(
            children: [
              for (final d in filtered)
                InkWell(
                  onTap: () => setState(() {
                    _surpriseMe = false;
                    _destCtrl.text = d.name;
                    _stepError = null;
                  }),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 60),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(color: scheme.primaryContainer),
                                  if (d.imageUrl.isNotEmpty)
                                    Image.network(
                                      d.imageUrl,
                                      fit: BoxFit.cover,
                                      cacheWidth: 160,
                                      errorBuilder: (_, _, _) => Icon(
                                        resolveTripIconData(d.iconKey),
                                        color: scheme.primary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.name, style: theme.textTheme.labelLarge),
                                Text(
                                  '${d.region} · ${d.category}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          if (!_surpriseMe &&
                              _destCtrl.text.trim().toLowerCase() ==
                                  d.name.toLowerCase())
                            Icon(Icons.check_circle_rounded,
                                color: scheme.primary),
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

  Widget _buildStep2Dates(ThemeData theme, ColorScheme scheme) {
    final rangeSummary =
        '${fmtRange(_dateRange.start, _dateRange.end)} · $_durationDays hari $_nights malam';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Rentang tanggal',
              onTap: _pickDateRange,
              child: Text(
                rangeSummary,
                textAlign: TextAlign.end,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Jumlah traveler',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Kurangi traveler',
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: _travelers > 1
                        ? () => setState(() => _travelers--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text(
                    '$_travelers',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tambah traveler',
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: _travelers < 10
                        ? () => setState(() => _travelers++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 8),
          child: Text(
            'Durasi 1 sampai 14 hari. Jumlah traveler 1 sampai 10 orang.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _buildStep3Style(ThemeData theme, ColorScheme scheme) {
    const tempos = <(String key, String desc, FlatIconType icon, FlatIconTone tone)>[
      ('Santai', '3-4 kegiatan/hari, mulai siang', FlatIconType.sun, FlatIconTone.green),
      ('Seimbang', '4-5 kegiatan/hari', FlatIconType.sliders, FlatIconTone.blue),
      ('Explore', '5-6 kegiatan/hari, mulai pagi', FlatIconType.explore, FlatIconTone.orange),
    ];

    const levels = <(String key, String desc)>[
      ('Hemat', 'Penginapan sederhana, tiket ekonomi'),
      ('Standar', 'Hotel bintang 2-3, tiket ekonomi'),
      ('Nyaman', 'Hotel bintang 4, transportasi fleksibel'),
      ('Mewah', 'Hotel bintang 5 atau resor, kelas lebih tinggi'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tempo', style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        for (var i = 0; i < tempos.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _SelectableCard(
            selected: _tempo == tempos[i].$1,
            onTap: () => setState(() => _tempo = tempos[i].$1),
            leading: FlatIconBadge(
              tempos[i].$3,
              tone: tempos[i].$4,
              boxSize: 40,
              iconSize: 21,
              radius: 12,
            ),
            title: tempos[i].$1,
            subtitle: tempos[i].$2,
          ),
        ],
        const SizedBox(height: 18),

        Text('Level biaya', style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        for (var i = 0; i < levels.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _SelectableCard(
            selected: _budgetLevel == levels[i].$1,
            onTap: () => setState(() => _budgetLevel = levels[i].$1),
            title: levels[i].$1,
            subtitle: levels[i].$2,
          ),
        ],
        const SizedBox(height: 18),

        // Minat opsional, dilipat secara default
        GlassContainer(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => setState(() => _showInterests = !_showInterests),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _interests.isEmpty
                                ? 'Minat (opsional)'
                                : 'Minat (${_interests.length} dipilih)',
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        Icon(
                          _showInterests
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_showInterests)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final interest in AutoPlanService.interestOptions)
                        StitchFilterChip(
                          label: interest,
                          selected: _interests.contains(interest),
                          onTap: () => setState(() {
                            if (_interests.contains(interest)) {
                              _interests.remove(interest);
                            } else {
                              _interests.add(interest);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Bisa diubah lagi sebelum disimpan.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildStep4Summary(
    ThemeData theme,
    ColorScheme scheme,
    int remainingQuota,
  ) {
    final destText =
        _surpriseMe ? 'Kejutkan aku (dipilih dari katalog)' : _destCtrl.text.trim();
    final dateText =
        '${fmtRange(_dateRange.start, _dateRange.end)} · $_durationDays hari $_nights malam';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_hasProfileOrigin && _effectiveOrigin.isEmpty) ...[
          Text('Kota asal', style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          GlassContainer(
            borderRadius: BorderRadius.circular(14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: TextField(
              controller: _originCtrl,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() => _stepError = null),
              style: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                hintText: 'Contoh: Jakarta',
                hintStyle:
                    theme.textTheme.bodyLarge?.copyWith(color: scheme.outline),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        StitchSegmentedList(
          children: [
            _SummaryRow(label: 'Tujuan', value: destText),
            _SummaryRow(
                label: 'Kota asal',
                value: _effectiveOrigin.isEmpty ? 'Belum diisi' : _effectiveOrigin),
            _SummaryRow(label: 'Tanggal', value: dateText),
            _SummaryRow(label: 'Traveler', value: '$_travelers orang'),
            _SummaryRow(label: 'Tempo', value: _tempo),
            _SummaryRow(label: 'Level biaya', value: _budgetLevel),
            if (_interests.isNotEmpty)
              _SummaryRow(label: 'Minat', value: _interests.join(', ')),
          ],
        ),

        if (_generating) ...[
          const SizedBox(height: 16),
          GlassContainer(
            borderRadius: BorderRadius.circular(18),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _stageText.isEmpty
                            ? 'Memperkirakan tiket dan biaya'
                            : _stageText,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Batas waktu 45 detik.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.selected,
    required this.onTap,
    required this.title,
    required this.subtitle,
    this.leading,
  });

  final bool selected;
  final VoidCallback onTap;
  final String title;
  final String subtitle;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: selected ? scheme.primaryContainer : scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: selected
                              ? scheme.onPrimaryContainer
                              : scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? scheme.primary : scheme.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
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
