import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/services.dart' show rootBundle;

import '../data/destinations.dart';
import '../models/trip_items.dart';
import '../utils/categories.dart';
import '../utils/format.dart';
import 'ai_itinerary_service.dart';
import 'cost_estimator.dart';
import 'trip_repository.dart';

class AutoPlanException implements Exception {
  const AutoPlanException(this.message, {this.isCanceled = false});
  final String message;
  final bool isCanceled;

  @override
  String toString() => message;
}

class AutoPlanCancelToken {
  bool _canceled = false;
  bool get isCanceled => _canceled;
  void cancel() => _canceled = true;
}

class AutoPlanActivity {
  const AutoPlanActivity({
    required this.day,
    required this.name,
    required this.startTime,
    required this.hour,
    required this.minute,
    required this.durationMin,
    required this.category,
    required this.location,
    required this.note,
    required this.ticketPerPersonMin,
    required this.ticketPerPersonMax,
    required this.travelMinFromPrevious,
  });

  final int day;
  final String name;
  final String startTime;
  final int hour;
  final int minute;
  final int durationMin;
  final String category;
  final String location;
  final String note;
  final int ticketPerPersonMin;
  final int ticketPerPersonMax;
  final int travelMinFromPrevious;

  CostRange get ticketRange =>
      CostRange(min: ticketPerPersonMin, max: ticketPerPersonMax);

  ItineraryItem toItineraryItem(DateTime tripStartDate) {
    final base = dateOnly(tripStartDate);
    return ItineraryItem(
      dateTime: DateTime(
        base.year,
        base.month,
        base.day + (day - 1),
        hour,
        minute,
      ),
      title: name,
      location: location,
      notes: note,
      category: category,
      durationMin: durationMin,
      estCostMin: ticketPerPersonMin,
      estCostMax: ticketPerPersonMax,
      travelMinFromPrevious: travelMinFromPrevious,
      estimatedCost:
          ((ticketPerPersonMin + ticketPerPersonMax) / 2).roundToDouble(),
      isAiEstimate: true,
    );
  }
}

class ReferenceTicketPrice {
  const ReferenceTicketPrice({
    required this.perPersonMin,
    required this.perPersonMax,
    required this.mode,
    this.checkedAt,
  });

  final int perPersonMin;
  final int perPersonMax;
  final String mode;
  final String? checkedAt;
}

class AutoPlanTransport {
  const AutoPlanTransport({
    required this.mode,
    required this.routeSummary,
    required this.perPersonMin,
    required this.perPersonMax,
    required this.durationHoursOneWay,
    required this.note,
    this.override,
    this.referenceCheckedAt,
    this.isReference = false,
  });

  final String mode;
  final String routeSummary;
  final int perPersonMin;
  final int perPersonMax;
  final double durationHoursOneWay;
  final String note;
  final TransportPriceOverride? override;
  final String? referenceCheckedAt;
  final bool isReference;

  CostRange get perPersonRange =>
      CostRange(min: perPersonMin, max: perPersonMax);

  AutoPlanTransport copyWith({
    TransportPriceOverride? override,
    bool clearOverride = false,
    String? referenceCheckedAt,
    bool? isReference,
  }) =>
      AutoPlanTransport(
        mode: mode,
        routeSummary: routeSummary,
        perPersonMin: perPersonMin,
        perPersonMax: perPersonMax,
        durationHoursOneWay: durationHoursOneWay,
        note: note,
        override: clearOverride ? null : (override ?? this.override),
        referenceCheckedAt: referenceCheckedAt ?? this.referenceCheckedAt,
        isReference: isReference ?? this.isReference,
      );

  Map<String, dynamic> toMap({TransportPriceOverride? overrideValue}) {
    final activeOverride = overrideValue ?? override;
    return {
      'mode': mode,
      'routeSummary': routeSummary,
      'perPersonMin': perPersonMin,
      'perPersonMax': perPersonMax,
      'durationHoursOneWay': durationHoursOneWay,
      'note': note,
      if (activeOverride != null) 'override': activeOverride.toMap(),
      if (isReference) 'isReference': true,
      if (referenceCheckedAt != null && referenceCheckedAt!.isNotEmpty)
        'referenceCheckedAt': referenceCheckedAt,
    };
  }
}

class AutoPlanStayRate {
  const AutoPlanStayRate({
    required this.min,
    required this.max,
    required this.type,
  });

  final int min;
  final int max;
  final String type;

  CostRange get range => CostRange(min: min, max: max);

  Map<String, dynamic> toMap() => {
        'min': min,
        'max': max,
        'type': type,
      };
}

class AutoPlanResult {
  const AutoPlanResult({
    required this.destination,
    required this.reason,
    required this.confidence,
    required this.transport,
    required this.stayPerRoomNight,
    required this.mealPerPersonPerDay,
    required this.localTransportPerDayPerGroup,
    required this.activities,
    required this.checklist,
    required this.costBreakdown,
  });

  final String destination;
  final String reason;
  final String confidence;
  final AutoPlanTransport transport;
  final AutoPlanStayRate stayPerRoomNight;
  final CostRange mealPerPersonPerDay;
  final CostRange localTransportPerDayPerGroup;
  final List<AutoPlanActivity> activities;
  final List<String> checklist;
  final CostBreakdown costBreakdown;

  /// Menghitung ulang estimasi bila pengguna menghapus kegiatan atau mengisi harga tiket asli.
  CostBreakdown recalculateCost(
    List<AutoPlanActivity> currentActivities, {
    TransportPriceOverride? transportOverride,
  }) {
    return CostEstimator.calculate(
      CostEstimateInput(
        travelers: costBreakdown.travelers,
        days: costBreakdown.days,
        nights: costBreakdown.nights,
        transportPerPerson: transport.perPersonRange,
        stayPerRoomNight: stayPerRoomNight.range,
        mealPerPersonPerDay: mealPerPersonPerDay,
        localTransportPerDayPerGroup: localTransportPerDayPerGroup,
        activityTicketsPerPerson: [
          for (final a in currentActivities) a.ticketRange,
        ],
        transportOverride: transportOverride,
      ),
    );
  }

  Map<String, dynamic> toEstimateMap({
    CostBreakdown? overrideBreakdown,
    TransportPriceOverride? transportOverride,
    String? originCity,
  }) {
    final cb = overrideBreakdown ?? costBreakdown;
    return {
      ...cb.toMap(),
      if (originCity != null && originCity.trim().isNotEmpty)
        'originCity': originCity.trim(),
      'confidence': confidence,
      'reason': reason,
      'transport': transport.toMap(overrideValue: transportOverride),
      'stayPerRoomNight': stayPerRoomNight.toMap(),
      'mealPerPersonPerDay': mealPerPersonPerDay.toMap(),
      'localTransportPerDayPerGroup': localTransportPerDayPerGroup.toMap(),
    };
  }
}

/// Layanan rencana perjalanan 1 panggilan terstruktur menggunakan `firebase_ai`.
class AutoPlanService {
  static const String modelName = AiItineraryService.modelName;
  static const int maxDailyRequests = AiItineraryService.maxDailyRequests;
  static const Duration requestTimeout = Duration(seconds: 45);

  static const List<String> tempoOptions = ['Santai', 'Seimbang', 'Explore'];
  static const List<String> budgetLevelOptions = [
    'Hemat',
    'Standar',
    'Nyaman',
    'Mewah',
  ];
  static const List<String> interestOptions = [
    'Pantai',
    'Gunung',
    'Alam',
    'Budaya',
    'Kota',
    'Kuliner',
  ];

  static List<String> get validCategories =>
      itineraryCategories.map((c) => c.key).toList(growable: false);

  static bool rangeIncludesWeekend(DateTime start, DateTime end) {
    final s = dateOnly(start);
    final e = dateOnly(end);
    for (var d = s; !d.isAfter(e); d = d.add(const Duration(days: 1))) {
      if (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
        return true;
      }
    }
    return false;
  }

  static String _isoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static bool _isFlightMode(String mode) {
    final m = mode.toLowerCase();
    return m.contains('pesawat') ||
        m.contains('flight') ||
        m.contains('udara') ||
        m.contains('penerbangan');
  }

  /// Tautan cek harga tiket PP tanpa API berbayar:
  /// - Pesawat: Google Travel Flights dengan nama kota dan tanggal YYYY-MM-DD.
  /// - Moda lain: pencarian Google "tiket {moda} {kotaAsal} ke {kotaTujuan} {tanggal}".
  static Uri ticketSearchUri({
    required String mode,
    required String originCity,
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final origin = originCity.trim().isNotEmpty ? originCity.trim() : 'Jakarta';
    final dest = destination.trim();
    if (_isFlightMode(mode)) {
      final q =
          'Flights%20from%20${Uri.encodeComponent(origin)}%20to%20${Uri.encodeComponent(dest)}%20on%20${_isoDate(startDate)}%20through%20${_isoDate(endDate)}';
      return Uri.parse('https://www.google.com/travel/flights?q=$q');
    }
    final cleanMode = mode.trim().isNotEmpty ? mode.trim() : 'transportasi';
    final query =
        'tiket $cleanMode $origin ke $dest ${fmtRange(startDate, endDate)}';
    return Uri.https('www.google.com', '/search', {'q': query});
  }

  /// Tepat satu dari tiga label sumber angka tiket PP:
  /// 1. "Harga dari kamu - {tanggal}" (override)
  /// 2. "Acuan - dicek {tanggal}" (dari assets/reference_prices.json)
  /// 3. "Perkiraan AI" (atau "Perkiraan kasar" bila confidence == "rendah")
  static String ticketSourceLabel({
    required TransportPriceOverride? override,
    required bool isReference,
    required String? referenceCheckedAt,
    required String confidence,
  }) {
    if (override != null) {
      return 'Harga dari kamu - ${fmtDate(override.enteredAt)}';
    }
    if (isReference) {
      final rawChecked = referenceCheckedAt?.trim() ?? '';
      if (rawChecked.isNotEmpty) {
        final parsed = DateTime.tryParse(rawChecked);
        final formatted = parsed != null ? fmtDate(parsed) : rawChecked;
        return 'Acuan - dicek $formatted';
      }
      return 'Acuan';
    }
    if (confidence.toLowerCase() == 'rendah') {
      return 'Perkiraan kasar';
    }
    return 'Perkiraan AI';
  }

  static ReferenceTicketPrice? parseReferencePriceFromJson(
    String rawJson, {
    required String originCity,
    required String destination,
  }) {
    if (rawJson.trim().isEmpty) return null;
    final dynamic decoded = jsonDecode(rawJson);
    if (decoded is! Map) return null;

    final origNorm = originCity.trim().toLowerCase();
    final destNorm = destination.trim().toLowerCase();
    final catalogMatch = findDestinationByText(destination);
    final catalogNorm = catalogMatch?.name.trim().toLowerCase();

    for (final entry in decoded.entries) {
      final key = entry.key.toString();
      final parts = key.split('->');
      if (parts.length != 2) continue;
      final kOrig = parts[0].trim().toLowerCase();
      final kDest = parts[1].trim().toLowerCase();
      final destMatches =
          kDest == destNorm || (catalogNorm != null && kDest == catalogNorm);
      if (kOrig != origNorm || !destMatches) continue;

      final val = entry.value;
      if (val is! Map) return null;
      final minVal = (val['perPersonMin'] as num?)?.round();
      final maxVal = (val['perPersonMax'] as num?)?.round();
      if (minVal == null || maxVal == null || minVal <= 0 || maxVal < minVal) {
        return null;
      }
      final mode = (val['mode'] as String? ?? 'pesawat').trim();
      final checkedAt = (val['checkedAt'] as String?)?.trim();
      return ReferenceTicketPrice(
        perPersonMin: minVal,
        perPersonMax: maxVal,
        mode: mode.isEmpty ? 'pesawat' : mode,
        checkedAt: checkedAt,
      );
    }
    return null;
  }

  static Future<ReferenceTicketPrice?> loadReferencePrice({
    required String originCity,
    required String destination,
  }) async {
    try {
      final raw = await rootBundle.loadString('assets/reference_prices.json');
      return parseReferencePriceFromJson(
        raw,
        originCity: originCity,
        destination: destination,
      );
    } catch (_) {
      return null;
    }
  }

  static String iconKeyForDestination(String destinationText) {
    final matched = findDestinationByText(destinationText);
    if (matched != null) return matched.iconKey;
    final lower = destinationText.toLowerCase();
    if (lower.contains('pantai') ||
        lower.contains('pulau') ||
        lower.contains('island') ||
        lower.contains('beach')) {
      return 'beach_access';
    }
    if (lower.contains('gunung') ||
        lower.contains('bukit') ||
        lower.contains('dieng') ||
        lower.contains('bromo')) {
      return 'landscape';
    }
    return 'flight';
  }

  static Schema buildResponseSchema() {
    return Schema.object(
      properties: {
        'destination': Schema.string(),
        'reason': Schema.string(),
        'transport': Schema.object(
          properties: {
            'mode': Schema.string(),
            'routeSummary': Schema.string(),
            'perPersonMin': Schema.integer(),
            'perPersonMax': Schema.integer(),
            'durationHoursOneWay': Schema.number(),
            'note': Schema.string(),
          },
        ),
        'stayPerRoomNight': Schema.object(
          properties: {
            'min': Schema.integer(),
            'max': Schema.integer(),
            'type': Schema.string(),
          },
        ),
        'mealPerPersonPerDay': Schema.object(
          properties: {
            'min': Schema.integer(),
            'max': Schema.integer(),
          },
        ),
        'localTransportPerDayPerGroup': Schema.object(
          properties: {
            'min': Schema.integer(),
            'max': Schema.integer(),
          },
        ),
        'days': Schema.array(
          items: Schema.object(
            properties: {
              'day': Schema.integer(),
              'activities': Schema.array(
                items: Schema.object(
                  properties: {
                    'name': Schema.string(),
                    'startTime': Schema.string(),
                    'durationMin': Schema.integer(),
                    'category': Schema.enumString(enumValues: validCategories),
                    'location': Schema.string(),
                    'note': Schema.string(),
                    'ticketPerPersonMin': Schema.integer(),
                    'ticketPerPersonMax': Schema.integer(),
                    'travelMinFromPrevious': Schema.integer(),
                  },
                ),
              ),
            },
          ),
        ),
        'checklist': Schema.array(items: Schema.string()),
        'confidence': Schema.enumString(enumValues: const ['rendah', 'sedang']),
      },
    );
  }

  static int _maxActivitiesForTempo(String tempo) {
    return switch (tempo) {
      'Santai' => 4,
      'Explore' => 6,
      _ => 5,
    };
  }

  static String _systemInstruction({
    required int days,
    required String tempo,
    required String budgetLevel,
    required bool surpriseMe,
  }) {
    final tempoRule = switch (tempo) {
      'Santai' => '3 sampai 4 kegiatan per hari, dimulai sekitar siang hari',
      'Explore' => '5 sampai 6 kegiatan per hari, dimulai sejak pagi hari',
      _ => '4 sampai 5 kegiatan per hari dengan jeda cukup',
    };
    final catalogRule = surpriseMe
        ? 'PILIH TEPAT SATU destinasi hanya dari daftar katalog 14 destinasi yang diberikan. Jelaskan alasannya dalam satu kalimat di field reason.'
        : 'Gunakan destinasi yang diminta pengguna dan tulis satu kalimat ringkas di field reason.';

    return '''
Kamu adalah penyusun rencana perjalanan berbahasa Indonesia yang faktual, ringkas, dan literal (tanpa slogan dan tanpa tanda seru).
Patuhi seluruh aturan berikut:
1. $catalogRule
2. Semua uang dalam IDR sebagai rentang min-max bilangan bulat positif (min > 0, min <= max, max <= 10 x min). Untuk tiket kegiatan yang benar-benar gratis, isi 0 dan 0.
3. transport.perPersonMin dan transport.perPersonMax adalah perkiraan biaya pulang-pergi per orang dari kota asal ke destinasi, termasuk perjalanan darat sambungan bila diperlukan, dengan moda sesuai level biaya ($budgetLevel: Hemat pakai ekonomi/kereta/bus; Mewah pakai kelas lebih tinggi bila tersedia). Berikan rentang yang realistis dan cukup lebar; naikkan sekitar 20 sampai 30 persen bila rentang tanggal mencakup akhir pekan. Tulis di transport.note bahwa angka hanya perkiraan.
4. Jumlah hari pada days WAJIB tepat $days hari (day bernomor urut 1 sampai $days).
5. Jumlah kegiatan setiap hari sesuai tempo $tempo: $tempoRule.
6. Jadwal dalam satu hari TIDAK BOLEH tumpang tindih. Beri jeda travelMinFromPrevious yang wajar (0 untuk kegiatan pertama setiap hari). Format startTime WAJIB HH:mm 24 jam.
7. category WAJIB salah satu dari: ${validCategories.join(', ')}.
8. Jangan mengarang biaya pasti atau jam buka pasti. Semua angka hanyalah perkiraan. Jika tidak yakin atau rute tidak umum, perlebar rentangnya dan set confidence "rendah". Nilai confidence hanya boleh "rendah" atau "sedang" (tidak boleh "tinggi").
9. Sertakan 6 sampai 12 item checklist relevan dengan destinasi dan durasi.
''';
  }

  static String _userPrompt({
    required String destination,
    required bool surpriseMe,
    required List<String> excludeDestinations,
    required String originCity,
    required DateTime startDate,
    required DateTime endDate,
    required int days,
    required int nights,
    required int travelers,
    required String tempo,
    required String budgetLevel,
    required List<String> interests,
    required bool includesWeekend,
    ReferenceTicketPrice? referencePrice,
  }) {
    final buffer = StringBuffer()
      ..writeln('Susun rencana perjalanan untuk:')
      ..writeln('- Kota asal: $originCity')
      ..writeln('- Tanggal: ${fmtDate(startDate)} sampai ${fmtDate(endDate)}')
      ..writeln('- Durasi: $days hari $nights malam')
      ..writeln('- Mencakup akhir pekan: ${includesWeekend ? 'ya' : 'tidak'}')
      ..writeln('- Jumlah traveler: $travelers orang')
      ..writeln('- Tempo: $tempo')
      ..writeln('- Level biaya: $budgetLevel');

    if (interests.isNotEmpty) {
      buffer.writeln('- Minat: ${interests.join(', ')}');
    }

    if (referencePrice != null) {
      buffer.writeln(
        '- Fakta acuan tiket PP (${referencePrice.mode}): '
        'perPersonMin = ${referencePrice.perPersonMin}, '
        'perPersonMax = ${referencePrice.perPersonMax} IDR. '
        'Gunakan rentang ini apa adanya untuk tiket PP.',
      );
    }

    if (surpriseMe) {
      buffer.writeln(
          '- Mode: Kejutkan aku (pilih tepat 1 destinasi dari katalog 14 destinasi di bawah)');
      if (excludeDestinations.isNotEmpty) {
        buffer.writeln(
            '- Hindari destinasi berikut: ${excludeDestinations.join(', ')}');
      }
      buffer.writeln('\nKatalog 14 destinasi:');
      for (final d in destinations) {
        buffer.writeln(
            '- ${d.name} (${d.region}, ${d.country}) | Kategori: ${d.category} | Cocok: ${d.durationHint}');
      }
    } else {
      buffer.writeln('- Tujuan: $destination');
    }

    return buffer.toString();
  }

  static int _reqInt(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is! num) {
      throw FormatException('Field "$key" tidak valid.');
    }
    return v.round();
  }

  /// Validasi ketat respons JSON AI lalu menghitung total biaya dengan [CostEstimator].
  static AutoPlanResult parseAndValidateResponse(
    String rawJson, {
    required int expectedDays,
    required int travelers,
    required String tempo,
    bool requireCatalogDestination = false,
    ReferenceTicketPrice? referencePrice,
  }) {
    final dynamic decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Root JSON bukan objek.');
    }

    final rawDestination = (decoded['destination'] as String? ?? '').trim();
    if (rawDestination.isEmpty) {
      throw const FormatException('Destinasi kosong.');
    }

    String resolvedDestination = rawDestination;
    if (requireCatalogDestination) {
      final catalogMatch = findDestinationByText(rawDestination);
      if (catalogMatch == null) {
        throw FormatException(
          'Destinasi "$rawDestination" tidak ada di katalog.',
        );
      }
      resolvedDestination = catalogMatch.name;
    }

    final reason = (decoded['reason'] as String? ?? '').trim();
    final confidence = (decoded['confidence'] as String? ?? '').trim();
    if (confidence != 'rendah' && confidence != 'sedang') {
      throw FormatException('Nilai confidence "$confidence" tidak valid.');
    }

    // 1. Validasi transport
    final rawTr = decoded['transport'];
    if (rawTr is! Map) {
      throw const FormatException('Objek transport tidak ditemukan.');
    }
    final tr = Map<String, dynamic>.from(rawTr);
    final mode = (tr['mode'] as String? ?? '').trim();
    final routeSummary = (tr['routeSummary'] as String? ?? '').trim();
    if (mode.isEmpty || routeSummary.isEmpty) {
      throw const FormatException('Moda atau rute transport kosong.');
    }
    final trMin = referencePrice?.perPersonMin ?? _reqInt(tr, 'perPersonMin');
    final trMax = referencePrice?.perPersonMax ?? _reqInt(tr, 'perPersonMax');
    CostEstimator.validatePositiveRange(
      'transport',
      CostRange(min: trMin, max: trMax),
    );
    final durationHours = (tr['durationHoursOneWay'] as num?)?.toDouble() ?? -1;
    if (durationHours <= 0 || durationHours > 96) {
      throw const FormatException('Durasi transport tidak valid.');
    }
    final transport = AutoPlanTransport(
      mode: mode,
      routeSummary: routeSummary,
      perPersonMin: trMin,
      perPersonMax: trMax,
      durationHoursOneWay: durationHours,
      note: (tr['note'] as String? ?? '').trim(),
      isReference: referencePrice != null,
      referenceCheckedAt: referencePrice?.checkedAt,
    );

    // 2. Validasi stayPerRoomNight, mealPerPersonPerDay, localTransportPerDayPerGroup
    final rawStay = decoded['stayPerRoomNight'];
    if (rawStay is! Map) {
      throw const FormatException('Objek stayPerRoomNight tidak ditemukan.');
    }
    final stayMap = Map<String, dynamic>.from(rawStay);
    final stayMin = _reqInt(stayMap, 'min');
    final stayMax = _reqInt(stayMap, 'max');
    CostEstimator.validatePositiveRange(
      'penginapan',
      CostRange(min: stayMin, max: stayMax),
    );
    final stayRate = AutoPlanStayRate(
      min: stayMin,
      max: stayMax,
      type: (stayMap['type'] as String? ?? '').trim(),
    );

    final rawMeal = decoded['mealPerPersonPerDay'];
    if (rawMeal is! Map) {
      throw const FormatException('Objek mealPerPersonPerDay tidak ditemukan.');
    }
    final mealMap = Map<String, dynamic>.from(rawMeal);
    final mealRange = CostRange(
      min: _reqInt(mealMap, 'min'),
      max: _reqInt(mealMap, 'max'),
    );
    CostEstimator.validatePositiveRange('makan', mealRange);

    final rawLocal = decoded['localTransportPerDayPerGroup'];
    if (rawLocal is! Map) {
      throw const FormatException(
          'Objek localTransportPerDayPerGroup tidak ditemukan.');
    }
    final localMap = Map<String, dynamic>.from(rawLocal);
    final localRange = CostRange(
      min: _reqInt(localMap, 'min'),
      max: _reqInt(localMap, 'max'),
    );
    CostEstimator.validatePositiveRange('transport lokal', localRange);

    // 3. Validasi days & activities
    final rawDays = decoded['days'];
    if (rawDays is! List || rawDays.length != expectedDays) {
      throw FormatException(
        'Jumlah hari tidak sama dengan $expectedDays.',
      );
    }

    final allowedCats = validCategories.toSet();
    final maxPerDay = _maxActivitiesForTempo(tempo);
    final timeRegex = RegExp(r'^(\d{2}):(\d{2})$');
    final seenDays = <int>{};
    final activities = <AutoPlanActivity>[];

    final sortedDayMaps = rawDays.map((e) {
      if (e is! Map) throw const FormatException('Elemen hari tidak valid.');
      return Map<String, dynamic>.from(e);
    }).toList()
      ..sort((a, b) => ((a['day'] as num?)?.toInt() ?? 0)
          .compareTo((b['day'] as num?)?.toInt() ?? 0));

    for (final dayMap in sortedDayMaps) {
      final dayNum = (dayMap['day'] as num?)?.toInt();
      if (dayNum == null || dayNum < 1 || dayNum > expectedDays) {
        throw FormatException('Nomor hari di luar 1..$expectedDays.');
      }
      if (!seenDays.add(dayNum)) {
        throw FormatException('Hari ke-$dayNum duplikat.');
      }

      final rawActs = dayMap['activities'];
      if (rawActs is! List || rawActs.isEmpty || rawActs.length > maxPerDay) {
        throw FormatException(
          'Jumlah kegiatan hari ke-$dayNum tidak sesuai tempo.',
        );
      }

      final dayList = <AutoPlanActivity>[];
      for (final rawAct in rawActs) {
        if (rawAct is! Map) {
          throw const FormatException('Objek kegiatan tidak valid.');
        }
        final m = Map<String, dynamic>.from(rawAct);
        final name = (m['name'] as String? ?? '').trim();
        if (name.isEmpty) {
          throw const FormatException('Nama kegiatan kosong.');
        }

        final startTime = (m['startTime'] as String? ?? '').trim();
        final match = timeRegex.firstMatch(startTime);
        if (match == null) {
          throw FormatException('Format jam "$startTime" tidak valid.');
        }
        final hour = int.parse(match.group(1)!);
        final minute = int.parse(match.group(2)!);
        if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
          throw FormatException('Jam "$startTime" di luar batas.');
        }

        final durationMin = _reqInt(m, 'durationMin');
        if (durationMin < 10 || durationMin > 720) {
          throw FormatException('Durasi $durationMin menit tidak wajar.');
        }

        final category = (m['category'] as String? ?? '').trim();
        if (!allowedCats.contains(category)) {
          throw FormatException('Kategori "$category" tidak dikenal.');
        }

        final ticketMin = _reqInt(m, 'ticketPerPersonMin');
        final ticketMax = _reqInt(m, 'ticketPerPersonMax');
        CostEstimator.validateActivityTicketRange(
          'tiket kegiatan',
          CostRange(min: ticketMin, max: ticketMax),
        );

        final travelMin = (m['travelMinFromPrevious'] as num?)?.round() ?? 0;
        if (travelMin < 0 || travelMin > 720) {
          throw FormatException('Jeda perjalanan tidak wajar.');
        }

        dayList.add(
          AutoPlanActivity(
            day: dayNum,
            name: name,
            startTime: startTime,
            hour: hour,
            minute: minute,
            durationMin: durationMin,
            category: category,
            location: (m['location'] as String? ?? '').trim(),
            note: (m['note'] as String? ?? '').trim(),
            ticketPerPersonMin: ticketMin,
            ticketPerPersonMax: ticketMax,
            travelMinFromPrevious: travelMin,
          ),
        );
      }

      dayList.sort(
        (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
      );
      for (var i = 1; i < dayList.length; i++) {
        final prev = dayList[i - 1];
        final curr = dayList[i];
        final prevEnd = prev.hour * 60 + prev.minute + prev.durationMin;
        final currStart = curr.hour * 60 + curr.minute;
        if (currStart < prevEnd) {
          throw FormatException('Jadwal hari ke-$dayNum tumpang tindih.');
        }
      }
      activities.addAll(dayList);
    }

    // 4. Validasi checklist
    final rawChecklist = decoded['checklist'];
    if (rawChecklist is! List) {
      throw const FormatException('Daftar checklist tidak ditemukan.');
    }
    final checklist = rawChecklist
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (checklist.isEmpty) {
      throw const FormatException('Daftar checklist kosong.');
    }

    // 5. Hitung biaya di kode aplikasi menggunakan CostEstimator
    final nights = math.max(0, expectedDays - 1);
    final breakdown = CostEstimator.calculate(
      CostEstimateInput(
        travelers: travelers,
        days: expectedDays,
        nights: nights,
        transportPerPerson: transport.perPersonRange,
        stayPerRoomNight: stayRate.range,
        mealPerPersonPerDay: mealRange,
        localTransportPerDayPerGroup: localRange,
        activityTicketsPerPerson: [for (final a in activities) a.ticketRange],
      ),
    );

    return AutoPlanResult(
      destination: resolvedDestination,
      reason: reason,
      confidence: confidence,
      transport: transport,
      stayPerRoomNight: stayRate,
      mealPerPersonPerDay: mealRange,
      localTransportPerDayPerGroup: localRange,
      activities: activities,
      checklist: checklist,
      costBreakdown: breakdown,
    );
  }

  /// Menghasilkan rencana lengkap dalam satu panggilan AI terstruktur.
  static Future<AutoPlanResult> generatePlan({
    required TripRepository repo,
    required String destination,
    required bool surpriseMe,
    required String originCity,
    required DateTime startDate,
    required DateTime endDate,
    required int travelers,
    required String tempo,
    required String budgetLevel,
    List<String> interests = const [],
    List<String> excludeDestinations = const [],
    AutoPlanCancelToken? cancelToken,
    void Function(String stage)? onStageChanged,
  }) async {
    final safeDays = math
        .max(1, dateOnly(endDate).difference(dateOnly(startDate)).inDays + 1)
        .clamp(1, 14);
    final nights = math.max(0, safeDays - 1);
    final safeTravelers = travelers.clamp(1, 10);
    final includesWeekend = rangeIncludesWeekend(startDate, endDate);
    final deadline = DateTime.now().add(requestTimeout);

    void checkCanceled() {
      if (cancelToken?.isCanceled == true) {
        throw const AutoPlanException(
          'Pembuatan rencana dibatalkan.',
          isCanceled: true,
        );
      }
    }

    checkCanceled();
    onStageChanged?.call('Memperkirakan tiket dan biaya');

    int usedQuota;
    try {
      usedQuota = await repo.checkAiDailyQuota(maxPerDay: maxDailyRequests);
    } on StateError catch (e) {
      if (e.message == 'quota-exceeded') {
        throw const AutoPlanException(
          'Batas 10 pembuatan rencana hari ini sudah tercapai. Coba lagi besok.',
        );
      }
      rethrow;
    } on TimeoutException {
      throw const AutoPlanException(
        'Tidak ada koneksi internet. Tidak ada data yang berubah.',
      );
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'network-request-failed') {
        throw const AutoPlanException(
          'Tidak ada koneksi internet. Tidak ada data yang berubah.',
        );
      }
      throw const AutoPlanException(
        'Gagal memeriksa kuota harian. Coba lagi nanti.',
      );
    }

    checkCanceled();

    final model = FirebaseAI.googleAI().generativeModel(
      model: modelName,
      systemInstruction: Content.system(
        _systemInstruction(
          days: safeDays,
          tempo: tempo,
          budgetLevel: budgetLevel,
          surpriseMe: surpriseMe,
        ),
      ),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: buildResponseSchema(),
      ),
    );

    final referencePrice = surpriseMe
        ? null
        : await loadReferencePrice(
            originCity: originCity,
            destination: destination,
          );

    final basePrompt = _userPrompt(
      destination: destination,
      surpriseMe: surpriseMe,
      excludeDestinations: excludeDestinations,
      originCity: originCity,
      startDate: startDate,
      endDate: endDate,
      days: safeDays,
      nights: nights,
      travelers: safeTravelers,
      tempo: tempo,
      budgetLevel: budgetLevel,
      interests: interests,
      includesWeekend: includesWeekend,
      referencePrice: referencePrice,
    );

    String? lastValidationError;

    for (var attempt = 0; attempt < 2; attempt++) {
      checkCanceled();
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= const Duration(seconds: 1)) {
        throw const AutoPlanException(
          'Waktu permintaan habis (45 detik). Tidak ada data yang berubah.',
        );
      }

      final prompt = attempt == 0
          ? basePrompt
          : '$basePrompt\nPerbaikan wajib: respons sebelumnya gagal validasi ($lastValidationError). Pastikan semua rentang min > 0, min <= max, max <= 10x min, tepat $safeDays hari, jam HH:mm tanpa tumpang tindih, dan confidence hanya "rendah" atau "sedang".';

      try {
        final response = await model
            .generateContent([Content.text(prompt)])
            .timeout(remaining);
        checkCanceled();
        onStageChanged?.call('Menyusun jadwal');

        final rawText = response.text?.trim() ?? '';
        if (rawText.isEmpty) {
          lastValidationError = 'Respons kosong';
          continue;
        }
        final parsed = parseAndValidateResponse(
          rawText,
          expectedDays: safeDays,
          travelers: safeTravelers,
          tempo: tempo,
          requireCatalogDestination: surpriseMe,
          referencePrice: referencePrice,
        );
        await repo.incrementAiDailyQuota(usedQuota);
        return parsed;
      } on AutoPlanException {
        rethrow;
      } on FormatException catch (e) {
        debugPrint('[AutoPlanService] FormatException (attempt ${attempt + 1}): ${e.message}');
        lastValidationError = e.message;
        if (attempt == 1) {
          throw const AutoPlanException(
            'Hasil rencana dari AI belum sesuai format. Coba buat ulang.',
          );
        }
      } on TimeoutException {
        throw const AutoPlanException(
          'Waktu permintaan habis (45 detik). Tidak ada data yang berubah.',
        );
      } on QuotaExceeded catch (e) {
        debugPrint('[AutoPlanService] QuotaExceeded: ${e.message}');
        throw const AutoPlanException(
          'Kuota layanan AI sedang penuh. Coba lagi nanti.',
        );
      } on ServiceApiNotEnabled catch (e) {
        debugPrint('[AutoPlanService] ServiceApiNotEnabled: ${e.message}');
        throw const AutoPlanException(
          'Firebase AI Logic belum aktif di Firebase Console.',
        );
      } on FirebaseAIException catch (e) {
        debugPrint('[AutoPlanService] FirebaseAIException: ${e.message}');
        final msg = e.message.toLowerCase();
        if (msg.contains('app check') || msg.contains('appcheck')) {
          throw const AutoPlanException(
            'Verifikasi App Check ditolak. Periksa pengaturan di Firebase Console.',
          );
        }
        if (msg.contains('has not been used') ||
            msg.contains('service_disabled') ||
            msg.contains('firebasevertexai.googleapis.com') ||
            msg.contains('ailogic') ||
            msg.contains('generativelanguage')) {
          throw const AutoPlanException(
            'Firebase AI Logic belum aktif di Firebase Console.',
          );
        }
        if (msg.contains('quota') ||
            msg.contains('resource_exhausted') ||
            msg.contains('429')) {
          throw const AutoPlanException(
            'Kuota layanan AI sedang penuh. Coba lagi nanti.',
          );
        }
        if (msg.contains('api_key') ||
            msg.contains('api key') ||
            msg.contains('permission_denied') ||
            msg.contains('403') ||
            msg.contains('blocked')) {
          throw const AutoPlanException(
            'Akses layanan AI ditolak (403). Periksa izin API key di Firebase Console.',
          );
        }
        if (msg.contains('not found') ||
            msg.contains('404') ||
            msg.contains('is not supported')) {
          throw const AutoPlanException(
            'Model AI ($modelName) tidak ditemukan untuk proyek ini.',
          );
        }
        if (msg.contains('user location is not supported')) {
          throw const AutoPlanException(
            'Layanan AI belum tersedia di wilayah jaringan saat ini.',
          );
        }
        throw AutoPlanException(
          kDebugMode && e.message.trim().isNotEmpty
              ? 'Gagal menyusun rencana (${e.message.trim()}).'
              : 'Gagal menyusun rencana. Periksa koneksi lalu coba lagi.',
        );
      } on FirebaseException catch (e) {
        debugPrint('[AutoPlanService] FirebaseException (${e.code}): ${e.message}');
        if (e.code == 'unavailable' || e.code == 'network-request-failed') {
          throw const AutoPlanException(
            'Koneksi internet terputus. Tidak ada data yang berubah.',
          );
        }
        throw const AutoPlanException(
          'Gagal menghubungi layanan AI. Coba lagi nanti.',
        );
      } catch (e) {
        debugPrint('[AutoPlanService] Unexpected error: $e');
        throw const AutoPlanException(
          'Gagal menyusun rencana. Periksa koneksi internet.',
        );
      }
    }

    throw const AutoPlanException(
      'Gagal menyusun rencana. Coba lagi.',
    );
  }
}
