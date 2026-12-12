import '../models/trip_items.dart';

class ParticipantBalance {
  const ParticipantBalance({
    required this.name,
    required this.paid,
    required this.share,
  });

  final String name;
  final double paid;
  final double share;

  /// Positif = harus menerima uang, negatif = masih berutang.
  double get net => paid - share;
}

class SettlementTransfer {
  const SettlementTransfer({
    required this.from,
    required this.to,
    required this.amount,
  });

  final String from;
  final String to;
  final double amount;
}

class SplitBillReport {
  const SplitBillReport({
    required this.balances,
    required this.settlements,
    required this.totalSpent,
  });

  final List<ParticipantBalance> balances;
  final List<SettlementTransfer> settlements;
  final double totalSpent;
}

class SplitBillService {
  static SplitBillReport calculate({
    required List<String> participants,
    required List<Expense> expenses,
  }) {
    final people = <String>{
      ...participants.where((p) => p.trim().isNotEmpty),
    };
    if (people.isEmpty) people.add('Saya');

    for (final e in expenses) {
      if (e.paidBy.trim().isNotEmpty) people.add(e.paidBy.trim());
      for (final s in e.splitAmong) {
        if (s.trim().isNotEmpty) people.add(s.trim());
      }
    }

    final paid = <String, double>{for (final p in people) p: 0};
    final share = <String, double>{for (final p in people) p: 0};
    double total = 0;

    for (final e in expenses) {
      if (e.amount <= 0) continue;
      total += e.amount;
      final payer =
          e.paidBy.trim().isNotEmpty ? e.paidBy.trim() : people.first;
      paid[payer] = (paid[payer] ?? 0) + e.amount;

      final targets = e.splitAmong
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final effectiveTargets = targets.isEmpty ? people.toList() : targets;
      final each = e.amount / effectiveTargets.length;
      for (final t in effectiveTargets) {
        share[t] = (share[t] ?? 0) + each;
      }
    }

    final balances = people
        .map((p) => ParticipantBalance(
              name: p,
              paid: paid[p] ?? 0,
              share: share[p] ?? 0,
            ))
        .toList()
      ..sort((a, b) => b.net.compareTo(a.net));

    // Greedy settlement untuk jumlah transfer paling sedikit.
    final creditors = <MapEntry<String, double>>[];
    final debtors = <MapEntry<String, double>>[];
    for (final b in balances) {
      if (b.net > 1) {
        creditors.add(MapEntry(b.name, b.net));
      } else if (b.net < -1) {
        debtors.add(MapEntry(b.name, -b.net));
      }
    }

    final settlements = <SettlementTransfer>[];
    var ci = 0;
    var di = 0;
    while (ci < creditors.length && di < debtors.length) {
      final c = creditors[ci];
      final d = debtors[di];
      final pay = c.value < d.value ? c.value : d.value;
      if (pay >= 1) {
        settlements.add(SettlementTransfer(
          from: d.key,
          to: c.key,
          amount: pay,
        ));
      }
      final remC = c.value - pay;
      final remD = d.value - pay;
      if (remC <= 1) {
        ci++;
      } else {
        creditors[ci] = MapEntry(c.key, remC);
      }
      if (remD <= 1) {
        di++;
      } else {
        debtors[di] = MapEntry(d.key, remD);
      }
    }

    return SplitBillReport(
      balances: balances,
      settlements: settlements,
      totalSpent: total,
    );
  }
}
