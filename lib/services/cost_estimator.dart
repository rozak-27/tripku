import 'dart:math' as math;

/// Rentang biaya minimum dan maksimum dalam Rupiah (bilangan bulat).
class CostRange {
  const CostRange({required this.min, required this.max});

  final int min;
  final int max;

  int get midpoint => ((min + max) / 2).round();

  Map<String, dynamic> toMap() => {
        'min': min,
        'max': max,
      };

  static CostRange? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final minVal = (raw['min'] as num?)?.round();
    final maxVal = (raw['max'] as num?)?.round();
    if (minVal == null || maxVal == null) return null;
    return CostRange(min: minVal, max: maxVal);
  }

  @override
  bool operator ==(Object other) =>
      other is CostRange && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);
}

/// Harga tiket PP asli yang diisi langsung oleh pengguna.
class TransportPriceOverride {
  const TransportPriceOverride({
    required this.perPerson,
    required this.enteredAt,
  });

  final int perPerson;
  final DateTime enteredAt;

  Map<String, dynamic> toMap() => {
        'perPerson': perPerson,
        'enteredAt': enteredAt.toIso8601String(),
      };

  static TransportPriceOverride? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final pp = (raw['perPerson'] as num?)?.round();
    if (pp == null || pp <= 0) return null;
    final enteredRaw = raw['enteredAt'] as String?;
    final enteredAt =
        enteredRaw != null ? DateTime.tryParse(enteredRaw) : null;
    return TransportPriceOverride(
      perPerson: pp,
      enteredAt: enteredAt ?? DateTime.now(),
    );
  }
}

/// Masukan komponen biaya satuan dari respons AI untuk dihitung oleh [CostEstimator].
class CostEstimateInput {
  const CostEstimateInput({
    required this.travelers,
    required this.days,
    required this.nights,
    required this.transportPerPerson,
    required this.stayPerRoomNight,
    required this.mealPerPersonPerDay,
    required this.localTransportPerDayPerGroup,
    required this.activityTicketsPerPerson,
    this.transportOverride,
  });

  final int travelers;
  final int days;
  final int nights;
  final CostRange transportPerPerson;
  final CostRange stayPerRoomNight;
  final CostRange mealPerPersonPerDay;
  final CostRange localTransportPerDayPerGroup;
  final List<CostRange> activityTicketsPerPerson;
  final TransportPriceOverride? transportOverride;
}

/// Rincian komponen biaya hasil perhitungan [CostEstimator].
class CostBreakdown {
  const CostBreakdown({
    required this.travelers,
    required this.days,
    required this.nights,
    required this.rooms,
    required this.transportPerPerson,
    required this.stayPerRoomNight,
    required this.mealPerPersonPerDay,
    required this.localTransportPerDayPerGroup,
    required this.activityTicketSumPerPerson,
    required this.roundTripTicket,
    required this.accommodation,
    required this.meals,
    required this.localTransport,
    required this.activities,
    required this.contingency,
    required this.subtotal,
    required this.total,
    required this.perPerson,
  });

  final int travelers;
  final int days;
  final int nights;
  final int rooms;

  final CostRange transportPerPerson;
  final CostRange stayPerRoomNight;
  final CostRange mealPerPersonPerDay;
  final CostRange localTransportPerDayPerGroup;
  final CostRange activityTicketSumPerPerson;

  final CostRange roundTripTicket;
  final CostRange accommodation;
  final CostRange meals;
  final CostRange localTransport;
  final CostRange activities;
  final CostRange contingency;
  final CostRange subtotal;
  final CostRange total;
  final CostRange perPerson;

  /// Titik tengah total estimasi dibulatkan ke atas ke kelipatan 50.000.
  int get suggestedBudget => CostEstimator.roundUpToStep(total.midpoint, 50000);

  /// Pemetaan komponen ke kunci kategori anggaran yang sudah ada di aplikasi:
  /// - `transport`: tiket PP + transport lokal
  /// - `accommodation`: penginapan
  /// - `food`: makan
  /// - `activity`: aktivitas
  /// - `other`: cadangan
  Map<String, CostRange> get byBudgetCategory => {
        'transport': CostRange(
          min: roundTripTicket.min + localTransport.min,
          max: roundTripTicket.max + localTransport.max,
        ),
        'accommodation': accommodation,
        'food': meals,
        'activity': activities,
        'other': contingency,
      };

  Map<String, dynamic> toMap() => {
        'label': 'perkiraan AI',
        'travelers': travelers,
        'days': days,
        'nights': nights,
        'rooms': rooms,
        'activityTicketSumPerPerson': activityTicketSumPerPerson.toMap(),
        'components': {
          'roundTripTicket': roundTripTicket.toMap(),
          'accommodation': accommodation.toMap(),
          'meals': meals.toMap(),
          'localTransport': localTransport.toMap(),
          'activities': activities.toMap(),
          'contingency': contingency.toMap(),
        },
        'byCategory': {
          for (final entry in byBudgetCategory.entries)
            entry.key: entry.value.toMap(),
        },
        'subtotal': subtotal.toMap(),
        'total': total.toMap(),
        'perPerson': perPerson.toMap(),
      };
}

/// Kalkulator biaya perjalanan murni tanpa dependensi UI.
abstract final class CostEstimator {
  static int roomsForTravelers(int travelers) {
    final safeN = math.max(1, travelers);
    return (safeN + 1) ~/ 2;
  }

  static int roundUpToStep(int value, int step) {
    if (value <= 0 || step <= 0) return 0;
    return ((value + step - 1) ~/ step) * step;
  }

  /// Validasi rentang biaya: min > 0, min <= max, dan max <= 10 * min.
  static void validatePositiveRange(String label, CostRange range) {
    if (range.min <= 0 || range.max <= 0) {
      throw FormatException('Rentang $label harus lebih dari 0.');
    }
    if (range.min > range.max) {
      throw FormatException('Rentang $label tidak valid.');
    }
    if (range.max > range.min * 10) {
      throw FormatException('Rentang $label terlalu lebar.');
    }
  }

  /// Validasi rentang tiket kegiatan: boleh 0-0 (gratis), atau min > 0 dengan max <= 10 * min.
  static void validateActivityTicketRange(String label, CostRange range) {
    if (range.min == 0 && range.max == 0) return;
    validatePositiveRange(label, range);
  }

  /// Menghitung seluruh komponen biaya, cadangan 10%, total, dan biaya per orang.
  static CostBreakdown calculate(CostEstimateInput input) {
    if (input.travelers < 1) {
      throw const FormatException('Jumlah traveler minimal 1.');
    }
    if (input.days < 1) {
      throw const FormatException('Durasi perjalanan minimal 1 hari.');
    }
    if (input.nights < 0) {
      throw const FormatException('Jumlah malam tidak valid.');
    }

    final n = input.travelers;
    final d = input.days;
    final m = input.nights;
    final r = roomsForTravelers(n);

    final override = input.transportOverride;
    if (override != null && override.perPerson <= 0) {
      throw const FormatException('Harga tiket PP harus lebih dari 0.');
    }
    final effectiveTransportPerPerson = override != null
        ? CostRange(min: override.perPerson, max: override.perPerson)
        : input.transportPerPerson;

    final ticketPP = CostRange(
      min: effectiveTransportPerPerson.min * n,
      max: effectiveTransportPerPerson.max * n,
    );
    final stay = CostRange(
      min: input.stayPerRoomNight.min * m * r,
      max: input.stayPerRoomNight.max * m * r,
    );
    final meal = CostRange(
      min: input.mealPerPersonPerDay.min * d * n,
      max: input.mealPerPersonPerDay.max * d * n,
    );
    final local = CostRange(
      min: input.localTransportPerDayPerGroup.min * d,
      max: input.localTransportPerDayPerGroup.max * d,
    );

    var actUnitMin = 0;
    var actUnitMax = 0;
    for (final t in input.activityTicketsPerPerson) {
      actUnitMin += t.min;
      actUnitMax += t.max;
    }
    final actUnitSum = CostRange(min: actUnitMin, max: actUnitMax);
    final activities = CostRange(
      min: actUnitMin * n,
      max: actUnitMax * n,
    );

    final subtotalMin =
        ticketPP.min + stay.min + meal.min + local.min + activities.min;
    final subtotalMax =
        ticketPP.max + stay.max + meal.max + local.max + activities.max;
    final subtotal = CostRange(min: subtotalMin, max: subtotalMax);

    final contingency = CostRange(
      min: (subtotalMin * 0.10).round(),
      max: (subtotalMax * 0.10).round(),
    );

    final total = CostRange(
      min: subtotalMin + contingency.min,
      max: subtotalMax + contingency.max,
    );
    final perPerson = CostRange(
      min: (total.min / n).round(),
      max: (total.max / n).round(),
    );

    return CostBreakdown(
      travelers: n,
      days: d,
      nights: m,
      rooms: r,
      transportPerPerson: effectiveTransportPerPerson,
      stayPerRoomNight: input.stayPerRoomNight,
      mealPerPersonPerDay: input.mealPerPersonPerDay,
      localTransportPerDayPerGroup: input.localTransportPerDayPerGroup,
      activityTicketSumPerPerson: actUnitSum,
      roundTripTicket: ticketPP,
      accommodation: stay,
      meals: meal,
      localTransport: local,
      activities: activities,
      contingency: contingency,
      subtotal: subtotal,
      total: total,
      perPerson: perPerson,
    );
  }

  /// Menghitung ulang map `estimate` yang tersimpan di Firestore saat pengguna
  /// mengisi atau menghapus `estimate.transport.override`.
  static Map<String, dynamic> applyTransportOverrideToEstimateMap(
    Map<String, dynamic> estimate, {
    required TransportPriceOverride? override,
  }) {
    final next = Map<String, dynamic>.from(estimate);
    final rawTransport = estimate['transport'];
    final transport = rawTransport is Map
        ? Map<String, dynamic>.from(rawTransport)
        : <String, dynamic>{};

    if (override != null) {
      transport['override'] = override.toMap();
    } else {
      transport.remove('override');
    }
    next['transport'] = transport;

    final travelers = math.max(1, (estimate['travelers'] as num?)?.round() ?? 1);
    final days = math.max(1, (estimate['days'] as num?)?.round() ?? 1);
    final nights = math.max(0, (estimate['nights'] as num?)?.round() ?? (days - 1));

    final aiTransportMin = (transport['perPersonMin'] as num?)?.round() ?? 0;
    final aiTransportMax = (transport['perPersonMax'] as num?)?.round() ?? 0;
    final stayRange = CostRange.fromMap(estimate['stayPerRoomNight']) ??
        const CostRange(min: 0, max: 0);
    final mealRange = CostRange.fromMap(estimate['mealPerPersonPerDay']) ??
        const CostRange(min: 0, max: 0);
    final localRange =
        CostRange.fromMap(estimate['localTransportPerDayPerGroup']) ??
            const CostRange(min: 0, max: 0);

    var actUnit = CostRange.fromMap(estimate['activityTicketSumPerPerson']);
    if (actUnit == null) {
      final components = estimate['components'];
      final actTotal = components is Map
          ? CostRange.fromMap(components['activities'])
          : null;
      actUnit = actTotal != null
          ? CostRange(
              min: (actTotal.min / travelers).round(),
              max: (actTotal.max / travelers).round(),
            )
          : const CostRange(min: 0, max: 0);
    }

    final recalculated = calculate(
      CostEstimateInput(
        travelers: travelers,
        days: days,
        nights: nights,
        transportPerPerson: CostRange(min: aiTransportMin, max: aiTransportMax),
        stayPerRoomNight: stayRange,
        mealPerPersonPerDay: mealRange,
        localTransportPerDayPerGroup: localRange,
        activityTicketsPerPerson: [actUnit],
        transportOverride: override,
      ),
    );

    next.addAll(recalculated.toMap());
    next['transport'] = transport;
    return next;
  }
}
