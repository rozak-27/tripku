import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/trip.dart';
import '../../../models/trip_items.dart';
import '../../../services/auto_plan_service.dart';
import '../../../services/cost_estimator.dart';
import '../../../services/split_bill_service.dart';
import '../../../services/trip_repository.dart';
import '../../../theme.dart';
import '../../../utils/categories.dart';
import '../../../utils/format.dart';
import '../../../widgets/common.dart';
import '../../../widgets/glass_tokens.dart';
import '../../../widgets/add_trip_sheet.dart';
import '../../../widgets/stitch_ui.dart';
import '../../home/auto_plan_flow_screen.dart';

Future<void> openExpenseFormSheet(
  BuildContext context, {
  required Trip trip,
  Expense? expense,
}) {
  return showStitchBottomSheet<void>(
    context: context,
    builder: (_) => ExpenseFormSheet(trip: trip, expense: expense),
  );
}

class BudgetTab extends StatelessWidget {
  const BudgetTab({
    super.key,
    required this.trip,
    required this.expenses,
  });

  final Trip trip;
  final List<Expense> expenses;

  Future<void> _manageParticipants(BuildContext context) async {
    final current = List<String>.from(trip.effectiveParticipants);
    final controller = TextEditingController();
    try {
      final updated = await showDialog<List<String>>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('Peserta patungan'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in current)
                      InputChip(
                        label: Text(p),
                        onDeleted: current.length > 1
                            ? () => setLocal(() => current.remove(p))
                            : null,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Tambah nama peserta',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        final name = controller.text.trim();
                        if (name.isEmpty) return;
                        if (!current
                            .any((e) => e.toLowerCase() == name.toLowerCase())) {
                          setLocal(() {
                            current.add(name);
                            controller.clear();
                          });
                        }
                      },
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal')),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, current),
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      );
      if (updated != null && context.mounted) {
        await context.repo.saveTrip(
          trip.copyWith(
            participants: updated,
            travelers: math.max(trip.safeTravelers, updated.length),
          ),
        );
      }
    } finally {
      controller.dispose();
    }
  }

  Future<void> _deleteWithUndo(BuildContext context, Expense expense) async {
    final repo = context.repo;
    await repo.deleteExpense(trip.id, expense.id);
    if (!context.mounted) return;
    showUndoSnack(
      context,
      message: '"${expense.title}" dihapus',
      onUndo: () => repo.saveExpense(trip.id, expense),
    );
  }

  @override
  Widget build(BuildContext context) {
    final splitReport = SplitBillService.calculate(
      participants: trip.effectiveParticipants,
      expenses: expenses,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StitchSectionHeader(title: 'Status anggaran'),
        const SizedBox(height: 8),
        _StitchBudgetStatusCard(trip: trip, expenses: expenses),
        if (_hasCategoryEstimates(trip)) ...[
          const SizedBox(height: 12),
          _CategoryEstimateList(trip: trip),
        ],
        const SizedBox(height: 24),

        StitchSectionHeader(
          title: 'Pengeluaran',
          trailingText: '${expenses.length} catatan',
        ),
        const SizedBox(height: 8),
        if (expenses.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada catatan pengeluaran',
            action: FilledButton(
              onPressed: () => openExpenseFormSheet(context, trip: trip),
              child: const Text('Catat pengeluaran'),
            ),
          )
        else
          StitchSegmentedList(
            enableBlur: false,
            children: [
              for (final e in expenses)
                _StitchExpenseRow(
                  expense: e,
                  onTap: () =>
                      openExpenseFormSheet(context, trip: trip, expense: e),
                  onDismissed: () => _deleteWithUndo(context, e),
                ),
            ],
          ),

        const SizedBox(height: 24),

        StitchSectionHeader(
          title: 'Patungan',
          trailing: TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: () => _manageParticipants(context),
            child: Text(
              '${trip.effectiveParticipants.length} peserta · Atur',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ),
        const SizedBox(height: 8),
        StitchSegmentedList(
          enableBlur: false,
          children: splitReport.balances.length <= 1
              ? [
                  InkWell(
                    onTap: () => _manageParticipants(context),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(Icons.group_add_outlined,
                              size: 24,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Tambahkan peserta untuk menghitung patungan',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                ]
              : splitReport.settlements.isEmpty
                  ? [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Semua pembayaran antar ${trip.effectiveParticipants.join(', ')} sudah impas.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ]
                  : [
                      for (final s in splitReport.settlements)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${s.from} perlu transfer ke ${s.to}',
                                  style:
                                      Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                rupiah(s.amount),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      color:
                                          Theme.of(context).colorScheme.primary,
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
      ],
    );
  }
}

bool _hasCategoryEstimates(Trip trip) {
  final byCat = trip.estimate?['byCategory'];
  return byCat is Map && byCat.isNotEmpty;
}

class _CategoryEstimateList extends StatelessWidget {
  const _CategoryEstimateList({required this.trip});
  final Trip trip;

  static const _orderedKeys = <String>[
    'transport',
    'accommodation',
    'food',
    'activity',
    'other',
  ];

  String _rangeLabel(CostRange range) {
    if (range.min == range.max) return rupiah(range.min);
    return '${rupiah(range.min)} - ${rupiah(range.max)}';
  }

  Future<void> _editTicketOverride(
    BuildContext context,
    Map<String, dynamic> estimate,
    TransportPriceOverride? currentOverride,
  ) async {
    final action = await showTicketPriceOverrideSheet(
      context,
      initialPerPerson: currentOverride?.perPerson,
    );
    if (!context.mounted || action == null) return;

    final nextOverride = action.isDelete
        ? null
        : (action.perPerson != null && action.perPerson! > 0
            ? TransportPriceOverride(
                perPerson: action.perPerson!,
                enteredAt: DateTime.now(),
              )
            : currentOverride);

    final updatedEstimate = CostEstimator.applyTransportOverrideToEstimateMap(
      estimate,
      override: nextOverride,
    );
    try {
      await context.repo.saveTrip(trip.copyWith(estimate: updatedEstimate));
    } catch (_) {
      if (context.mounted) {
        showSnack(context, 'Gagal menyimpan harga tiket. Coba lagi.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final estimate = trip.estimate;
    final raw = estimate?['byCategory'];
    if (estimate == null || raw is! Map) return const SizedBox.shrink();

    final rawTransport = estimate['transport'];
    final transportMap = rawTransport is Map
        ? Map<String, dynamic>.from(rawTransport)
        : null;
    final transportOverride = transportMap != null
        ? TransportPriceOverride.fromMap(transportMap['override'])
        : null;
    final isReference = transportMap?['isReference'] == true;
    final referenceCheckedAt = transportMap?['referenceCheckedAt'] as String?;
    final confidence = (estimate['confidence'] as String? ?? 'sedang').trim();
    final transportMode =
        (transportMap?['mode'] as String? ?? 'pesawat').trim();
    final originCity = (estimate['originCity'] as String? ?? '').trim();

    final ticketSource = AutoPlanService.ticketSourceLabel(
      override: transportOverride,
      isReference: isReference,
      referenceCheckedAt: referenceCheckedAt,
      confidence: confidence,
    );

    final rows = <Widget>[];
    for (final key in _orderedKeys) {
      final entry = raw[key];
      if (entry is! Map) continue;
      final range = CostRange.fromMap(Map<String, dynamic>.from(entry));
      if (range == null || range.max <= 0) continue;
      final cat = categoryOf(expenseCategories, key);
      final isTransportRow = key == 'transport' && transportMap != null;

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(cat.icon, size: 18, color: cat.color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cat.label,
                          style: theme.textTheme.labelMedium,
                        ),
                        Text(
                          isTransportRow
                              ? 'Estimasi ${_rangeLabel(range)} ($ticketSource)'
                              : 'Estimasi ${_rangeLabel(range)} (Perkiraan AI)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isTransportRow) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => launchTicketSearch(
                        context,
                        mode: transportMode,
                        originCity: originCity,
                        destination: trip.destination,
                        startDate: trip.startDate,
                        endDate: trip.endDate,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Cek harga'),
                    ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => _editTicketOverride(
                        context,
                        estimate,
                        transportOverride,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Isi harga asli'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Harga tiket berubah dan biasanya naik mendekati tanggal berangkat.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return StitchSegmentedList(
      enableBlur: false,
      children: rows,
    );
  }
}

class _StitchBudgetStatusCard extends StatelessWidget {
  const _StitchBudgetStatusCard({required this.trip, required this.expenses});
  final Trip trip;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final spent = expenses.fold<int>(0, (s, e) => s + e.amountInt);

    final budget = trip.budgetInt;
    final hasBudget = budget > 0;
    final remaining = budget - spent;
    final rawRatio = hasBudget ? spent / budget : 0.0;
    final pctRound = hasBudget ? (rawRatio * 100).round() : 0;

    final isOver = hasBudget && remaining < 0;
    final barColor = isOver
        ? scheme.error
        : rawRatio > 0.8
            ? semantic.statusWarning
            : semantic.statusSafe;

    // Saran jatah harian aman dari pembagian nol
    String? dailyAdvice;
    if (hasBudget) {
      final now = DateTime.now();
      switch (trip.statusAt(now)) {
        case TripStatus.upcoming:
          dailyAdvice =
              'Jatah harian ${rupiah(budget ~/ trip.durationDays)} / hari';
        case TripStatus.ongoing:
          final daysLeft = math.max(
              1, dateOnly(trip.endDate).difference(dateOnly(now)).inDays + 1);
          if (remaining > 0) {
            dailyAdvice =
                'Sisa jatah ${rupiah(remaining ~/ daysLeft)} / hari ($daysLeft hari tersisa)';
          }
        case TripStatus.past:
          break;
      }
    }

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(28),
      enableBlur: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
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
              Text(
                hasBudget ? '$pctRound% terpakai' : 'Anggaran belum diatur',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isOver ? scheme.error : scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: hasBudget ? rawRatio.clamp(0.0, 1.0) : 0.0,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHighest,
              color: barColor,
            ),
          ),
          const SizedBox(height: 12),
          if (hasBudget)
            Text(
              '${rupiah(spent)} dari ${rupiah(budget)}'
              '${dailyAdvice != null ? ' · $dailyAdvice' : ''}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total anggaran belum diatur.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => showAddOrEditTripSheet(context, trip: trip),
                  child: const Text('Atur anggaran'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StitchExpenseRow extends StatelessWidget {
  const _StitchExpenseRow({
    required this.expense,
    required this.onTap,
    required this.onDismissed,
  });
  final Expense expense;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cat = categoryOf(expenseCategories, expense.category);

    return Dismissible(
      key: ValueKey(expense.id),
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
                Icon(cat.icon, size: 24, color: scheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge,
                      ),
                      Text(
                        '${cat.label} · ${fmtShortDate(expense.date)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    rupiah(expense.amountInt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExpenseFormSheet extends StatefulWidget {
  const ExpenseFormSheet({super.key, required this.trip, this.expense});
  final Trip trip;
  final Expense? expense;

  @override
  State<ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<ExpenseFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late String _category;
  late DateTime _date;
  late String _paidBy;
  late Set<String> _splitAmong;
  bool _saving = false;
  String? _inlineError;

  bool get _isEdit => widget.expense != null;

  List<String> get _members {
    final list = List<String>.from(widget.trip.effectiveParticipants);
    final e = widget.expense;
    if (e != null) {
      if (!list.contains(e.paidBy)) list.add(e.paidBy);
      for (final s in e.splitAmong) {
        if (!list.contains(s)) list.add(s);
      }
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    final people = _members;
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(
      text: e != null && e.amountInt > 0 ? formatThousands(e.amountInt) : '',
    );
    _category = e?.category ?? 'transport';
    _date = e?.date ?? dateOnly(DateTime.now());
    _paidBy = e?.paidBy ?? people.first;
    _splitAmong = (e != null && e.splitAmong.isNotEmpty)
        ? e.splitAmong.toSet()
        : people.toSet();
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _title.text.trim();
    final amt = parseRupiahInt(_amount.text);
    if (title.isEmpty) {
      setState(() => _inlineError = 'Masukkan keterangan pengeluaran.');
      return;
    }
    if (amt <= 0) {
      setState(() => _inlineError = 'Masukkan nominal lebih dari Rp 0.');
      return;
    }
    if (_splitAmong.isEmpty) _splitAmong.add(_paidBy);

    setState(() => _saving = true);
    try {
      await context.repo.saveExpense(
        widget.trip.id,
        Expense(
          id: widget.expense?.id ?? '',
          title: title,
          amount: amt.toDouble(),
          category: _category,
          date: _date,
          paidBy: _paidBy,
          splitAmong: _splitAmong.toList(),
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
    final members = _members;
    final amt = parseRupiahInt(_amount.text);
    final perPerson =
        _splitAmong.isNotEmpty && amt > 0 ? amt ~/ _splitAmong.length : 0;

    return SheetScaffold(
      title: _isEdit ? 'Edit pengeluaran' : 'Catat pengeluaran',
      children: [
        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Keterangan',
              child: TextField(
                controller: _title,
                autofocus: !_isEdit,
                textAlign: TextAlign.end,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_inlineError != null) setState(() => _inlineError = null);
                },
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Contoh: Oleh-oleh',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Nominal',
              child: TextField(
                controller: _amount,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                onChanged: (_) => setState(() => _inlineError = null),
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: '150.000',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Tanggal',
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _date = picked);
              },
              child: Text(
                fmtDate(_date),
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Kategori',
          style: theme.textTheme.labelMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in expenseCategories) ...[
                StitchFilterChip(
                  label: c.label,
                  icon: c.icon,
                  selected: _category == c.key,
                  onTap: () => setState(() => _category = c.key),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),

        if (members.length > 1) ...[
          const SizedBox(height: 14),
          Text(
            'Dibayar oleh',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final m in members) ...[
                  StitchFilterChip(
                    label: m,
                    selected: _paidBy == m,
                    onTap: () => setState(() => _paidBy = m),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Dibagi rata untuk:',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              if (perPerson > 0)
                Text(
                  '${rupiah(perPerson)} / peserta (${_splitAmong.length} peserta)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final m in members) ...[
                  StitchFilterChip(
                    label: m,
                    selected: _splitAmong.contains(m),
                    onTap: () => setState(() {
                      if (_splitAmong.contains(m) && _splitAmong.length > 1) {
                        _splitAmong.remove(m);
                      } else {
                        _splitAmong.add(m);
                      }
                    }),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
        if (_inlineError != null) ...[
          const SizedBox(height: 10),
          Text(
            _inlineError!,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],

        const SizedBox(height: 16),
        Row(
          children: [
            if (_isEdit)
              IconButton(
                tooltip: 'Hapus pengeluaran',
                onPressed: () async {
                  final repo = context.repo;
                  final backup = widget.expense!;
                  final tripId = widget.trip.id;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  await repo.deleteExpense(tripId, backup.id);
                  messenger
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('"${backup.title}" dihapus'),
                        action: SnackBarAction(
                          label: 'Urungkan',
                          onPressed: () => repo.saveExpense(tripId, backup),
                        ),
                      ),
                    );
                },
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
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
              child: const Text('Simpan'),
            ),
          ],
        ),
      ],
    );
  }
}
