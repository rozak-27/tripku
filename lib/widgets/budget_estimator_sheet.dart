import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/format.dart';
import 'common.dart';
import 'glass_tokens.dart';
import 'stitch_ui.dart';

class BudgetEstimatorSheet extends StatefulWidget {
  const BudgetEstimatorSheet({
    super.key,
    required this.days,
    required this.travelers,
    this.dailyCostHint,
  });

  final int days;
  final int travelers;
  final double? dailyCostHint;

  @override
  State<BudgetEstimatorSheet> createState() => _BudgetEstimatorSheetState();
}

class _BudgetEstimatorSheetState extends State<BudgetEstimatorSheet> {
  final _transport = TextEditingController();
  final _hotel = TextEditingController();
  final _food = TextEditingController();
  final _activity = TextEditingController();

  int get _safeDays => math.max(1, widget.days);
  int get _safeTravelers => math.max(1, widget.travelers);

  /// Jumlah malam = hari - 1 (0 malam untuk perjalanan 1 hari pulang-pergi).
  int get _nights => math.max(0, _safeDays - 1);

  @override
  void initState() {
    super.initState();
    final hint = widget.dailyCostHint;
    if (hint != null && hint > 0) {
      int roundThousand(double v) => ((v / 1000).round() * 1000);
      // Penginapan dihitung per malam total rombongan (tidak dikali travelers lagi di _total)
      if (_nights > 0) {
        _hotel.text = formatThousands(roundThousand(hint * 0.4 * _safeTravelers));
      }
      // Makan & wisata dihitung per orang per hari
      _food.text = formatThousands(roundThousand(hint * 0.35));
      _activity.text = formatThousands(roundThousand(hint * 0.25));
    }
  }

  @override
  void dispose() {
    for (final c in [_transport, _hotel, _food, _activity]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _total =>
      parseRupiahInt(_transport.text) * _safeTravelers +
      parseRupiahInt(_hotel.text) * _nights +
      parseRupiahInt(_food.text) * _safeTravelers * _safeDays +
      parseRupiahInt(_activity.text) * _safeTravelers * _safeDays;

  Widget _row(
      BuildContext context, String label, TextEditingController c, String hint,
      {bool enabled = true}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return StitchModalFieldRow(
      label: label,
      child: TextField(
        controller: c,
        enabled: enabled,
        textAlign: TextAlign.end,
        keyboardType: TextInputType.number,
        inputFormatters: const [RupiahInputFormatter()],
        onChanged: (_) => setState(() {}),
        style: theme.textTheme.bodyLarge,
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
          hintText: hint,
          hintStyle:
              theme.textTheme.bodyLarge?.copyWith(color: scheme.outline),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SheetScaffold(
      title: 'Kalkulator anggaran',
      children: [
        Text(
          '$_safeDays hari · $_nights malam · $_safeTravelers peserta',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        StitchSegmentedList(
          children: [
            _row(context, 'Transport PP / peserta', _transport, '0'),
            if (_nights > 0)
              _row(context, 'Penginapan / mlm (total)', _hotel, '0'),
            _row(context, 'Makan / peserta / hr', _food, '0'),
            _row(context, 'Wisata / peserta / hr', _activity, '0'),
          ],
        ),
        const SizedBox(height: 16),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(28),
          dense: true,
          enableBlur: false,
          showShadow: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estimasi total', style: theme.textTheme.bodyLarge),
                    Text(
                      '${rupiah(_total ~/ _safeTravelers)} / peserta',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  rupiah(_total),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _total > 0
                  ? () => Navigator.pop(context, _total.toDouble())
                  : null,
              child: const Text('Pakai'),
            ),
          ],
        ),
      ],
    );
  }
}
