import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:travel_planner/services/auto_plan_service.dart';
import 'package:travel_planner/services/cost_estimator.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('CostEstimator', () {
    test('menghitung jumlah kamar ceil(N / 2) untuk 1..10 traveler', () {
      expect(CostEstimator.roomsForTravelers(1), 1);
      expect(CostEstimator.roomsForTravelers(2), 1);
      expect(CostEstimator.roomsForTravelers(3), 2);
      expect(CostEstimator.roomsForTravelers(4), 2);
      expect(CostEstimator.roomsForTravelers(5), 3);
      expect(CostEstimator.roomsForTravelers(10), 5);
    });

    test('menghitung seluruh komponen, cadangan 10%, total, dan per orang dengan tepat', () {
      final result = CostEstimator.calculate(
        const CostEstimateInput(
          travelers: 3,
          days: 4,
          nights: 3,
          transportPerPerson: CostRange(min: 1000000, max: 1500000),
          stayPerRoomNight: CostRange(min: 500000, max: 800000),
          mealPerPersonPerDay: CostRange(min: 150000, max: 250000),
          localTransportPerDayPerGroup: CostRange(min: 200000, max: 300000),
          activityTicketsPerPerson: [
            CostRange(min: 50000, max: 100000),
            CostRange(min: 100000, max: 150000),
          ],
        ),
      );

      // R = ceil(3 / 2) = 2 kamar
      expect(result.rooms, 2);
      // tiket PP = 1.000.000 x 3 .. 1.500.000 x 3
      expect(result.roundTripTicket, const CostRange(min: 3000000, max: 4500000));
      // penginapan = 500.000 x 3 malam x 2 kamar .. 800.000 x 3 x 2
      expect(result.accommodation, const CostRange(min: 3000000, max: 4800000));
      // makan = 150.000 x 4 hari x 3 orang .. 250.000 x 4 x 3
      expect(result.meals, const CostRange(min: 1800000, max: 3000000));
      // transport lokal = 200.000 x 4 hari .. 300.000 x 4 hari
      expect(result.localTransport, const CostRange(min: 800000, max: 1200000));
      // aktivitas = (50.000 + 100.000) x 3 .. (100.000 + 150.000) x 3
      expect(result.activities, const CostRange(min: 450000, max: 750000));

      // subtotal = 9.050.000 .. 14.250.000
      expect(result.subtotal, const CostRange(min: 9050000, max: 14250000));
      // cadangan 10% = 905.000 .. 1.425.000
      expect(result.contingency, const CostRange(min: 905000, max: 1425000));
      // total = 9.955.000 .. 15.675.000
      expect(result.total, const CostRange(min: 9955000, max: 15675000));
      // per orang = round(9.955.000 / 3) .. round(15.675.000 / 3)
      expect(result.perPerson, const CostRange(min: 3318333, max: 5225000));

      // titik tengah = (9.955.000 + 15.675.000) / 2 = 12.815.000 -> dibulatkan ke atas kelipatan 50.000 = 12.850.000
      expect(result.suggestedBudget, 12850000);
    });

    test('perjalanan 1 hari (0 malam) menghasilkan penginapan 0', () {
      final result = CostEstimator.calculate(
        const CostEstimateInput(
          travelers: 2,
          days: 1,
          nights: 0,
          transportPerPerson: CostRange(min: 200000, max: 300000),
          stayPerRoomNight: CostRange(min: 400000, max: 600000),
          mealPerPersonPerDay: CostRange(min: 100000, max: 150000),
          localTransportPerDayPerGroup: CostRange(min: 150000, max: 200000),
          activityTicketsPerPerson: [],
        ),
      );

      expect(result.rooms, 1);
      expect(result.accommodation, const CostRange(min: 0, max: 0));
      expect(result.subtotal, const CostRange(min: 750000, max: 1100000));
      expect(result.contingency, const CostRange(min: 75000, max: 110000));
      expect(result.total, const CostRange(min: 825000, max: 1210000));
    });

    test('pemetaan kategori anggaran menggabungkan tiket PP dan transport lokal', () {
      final result = CostEstimator.calculate(
        const CostEstimateInput(
          travelers: 1,
          days: 2,
          nights: 1,
          transportPerPerson: CostRange(min: 500000, max: 700000),
          stayPerRoomNight: CostRange(min: 400000, max: 600000),
          mealPerPersonPerDay: CostRange(min: 100000, max: 150000),
          localTransportPerDayPerGroup: CostRange(min: 100000, max: 200000),
          activityTicketsPerPerson: [CostRange(min: 50000, max: 80000)],
        ),
      );

      final cats = result.byBudgetCategory;
      expect(cats['transport'], const CostRange(min: 700000, max: 1100000));
      expect(cats['accommodation'], const CostRange(min: 400000, max: 600000));
      expect(cats['food'], const CostRange(min: 200000, max: 300000));
      expect(cats['activity'], const CostRange(min: 50000, max: 80000));
      expect(cats['other'], result.contingency);
    });

    test('validasi menolak rentang <= 0, terbalik, atau max > 10x min', () {
      expect(
        () => CostEstimator.validatePositiveRange(
            'makan', const CostRange(min: 0, max: 100000)),
        throwsFormatException,
      );
      expect(
        () => CostEstimator.validatePositiveRange(
            'makan', const CostRange(min: 200000, max: 100000)),
        throwsFormatException,
      );
      expect(
        () => CostEstimator.validatePositiveRange(
            'makan', const CostRange(min: 10000, max: 100001)),
        throwsFormatException,
      );
      expect(
        () => CostEstimator.validatePositiveRange(
            'makan', const CostRange(min: 10000, max: 100000)),
        returnsNormally,
      );
      expect(
        () => CostEstimator.validateActivityTicketRange(
            'tiket', const CostRange(min: 0, max: 0)),
        returnsNormally,
      );
    });

    test('override harga tiket PP mengganti rentang AI dan mengubah seluruh total', () {
      const baseInput = CostEstimateInput(
        travelers: 2,
        days: 3,
        nights: 2,
        transportPerPerson: CostRange(min: 1000000, max: 1600000),
        stayPerRoomNight: CostRange(min: 500000, max: 700000),
        mealPerPersonPerDay: CostRange(min: 150000, max: 200000),
        localTransportPerDayPerGroup: CostRange(min: 150000, max: 250000),
        activityTicketsPerPerson: [CostRange(min: 50000, max: 100000)],
      );

      final withoutOverride = CostEstimator.calculate(baseInput);
      // Tanpa override:
      // tiket PP = 2.000.000..3.200.000
      // stay = 1.000.000..1.400.000
      // meal = 900.000..1.200.000
      // local = 450.000..750.000
      // act = 100.000..200.000
      // subtotal = 4.450.000..6.750.000, cadangan = 445.000..675.000
      // total = 4.895.000..7.425.000
      expect(withoutOverride.roundTripTicket,
          const CostRange(min: 2000000, max: 3200000));
      expect(withoutOverride.total, const CostRange(min: 4895000, max: 7425000));

      final override = TransportPriceOverride(
        perPerson: 1250000,
        enteredAt: DateTime(2026, 12, 12),
      );
      final withOverride = CostEstimator.calculate(
        CostEstimateInput(
          travelers: baseInput.travelers,
          days: baseInput.days,
          nights: baseInput.nights,
          transportPerPerson: baseInput.transportPerPerson,
          stayPerRoomNight: baseInput.stayPerRoomNight,
          mealPerPersonPerDay: baseInput.mealPerPersonPerDay,
          localTransportPerDayPerGroup: baseInput.localTransportPerDayPerGroup,
          activityTicketsPerPerson: baseInput.activityTicketsPerPerson,
          transportOverride: override,
        ),
      );

      // Dengan override Rp 1.250.000 / orang (min = max):
      // tiket PP = 2.500.000..2.500.000
      // subtotal = 4.950.000..6.050.000, cadangan = 495.000..605.000
      // total = 5.445.000..6.655.000, per orang = 2.722.500..3.327.500
      expect(withOverride.transportPerPerson,
          const CostRange(min: 1250000, max: 1250000));
      expect(withOverride.roundTripTicket,
          const CostRange(min: 2500000, max: 2500000));
      expect(withOverride.subtotal, const CostRange(min: 4950000, max: 6050000));
      expect(withOverride.contingency, const CostRange(min: 495000, max: 605000));
      expect(withOverride.total, const CostRange(min: 5445000, max: 6655000));
      expect(withOverride.perPerson, const CostRange(min: 2722500, max: 3327500));
      expect(
        withOverride.byBudgetCategory['transport'],
        const CostRange(min: 2950000, max: 3250000),
      );

      // Uji applyTransportOverrideToEstimateMap (simpan lalu hapus override)
      final savedMap = <String, dynamic>{
        ...withoutOverride.toMap(),
        'transport': {
          'mode': 'Pesawat',
          'perPersonMin': 1000000,
          'perPersonMax': 1600000,
        },
        'stayPerRoomNight': const CostRange(min: 500000, max: 700000).toMap(),
        'mealPerPersonPerDay': const CostRange(min: 150000, max: 200000).toMap(),
        'localTransportPerDayPerGroup':
            const CostRange(min: 150000, max: 250000).toMap(),
      };

      final applied = CostEstimator.applyTransportOverrideToEstimateMap(
        savedMap,
        override: override,
      );
      expect(
        CostRange.fromMap(applied['total']),
        const CostRange(min: 5445000, max: 6655000),
      );
      expect((applied['transport'] as Map)['override']['perPerson'], 1250000);

      final reverted = CostEstimator.applyTransportOverrideToEstimateMap(
        applied,
        override: null,
      );
      expect(
        CostRange.fromMap(reverted['total']),
        const CostRange(min: 4895000, max: 7425000),
      );
      expect((reverted['transport'] as Map).containsKey('override'), isFalse);
    });

    test('tautan cek harga, label sumber tiket, dan pembacaan acuan JSON', () {
      final flightUri = AutoPlanService.ticketSearchUri(
        mode: 'Pesawat ekonomi',
        originCity: 'Jakarta',
        destination: 'Raja Ampat',
        startDate: DateTime(2026, 12, 13),
        endDate: DateTime(2026, 12, 17),
      );
      expect(
        flightUri.toString(),
        'https://www.google.com/travel/flights?q=Flights%20from%20Jakarta%20to%20Raja%20Ampat%20on%202026-12-13%20through%202026-12-17',
      );

      final trainUri = AutoPlanService.ticketSearchUri(
        mode: 'Kereta api',
        originCity: 'Jakarta',
        destination: 'Yogyakarta',
        startDate: DateTime(2026, 12, 13),
        endDate: DateTime(2026, 12, 17),
      );
      expect(trainUri.host, 'www.google.com');
      expect(trainUri.path, '/search');
      expect(trainUri.queryParameters['q'], contains('tiket Kereta api Jakarta ke Yogyakarta'));

      expect(
        AutoPlanService.ticketSourceLabel(
          override: TransportPriceOverride(
            perPerson: 1500000,
            enteredAt: DateTime(2026, 12, 12),
          ),
          isReference: true,
          referenceCheckedAt: '2026-12-01',
          confidence: 'rendah',
        ),
        'Harga dari kamu - 12 Des 2026',
      );
      expect(
        AutoPlanService.ticketSourceLabel(
          override: null,
          isReference: true,
          referenceCheckedAt: '2026-12-01',
          confidence: 'rendah',
        ),
        'Acuan - dicek 1 Des 2026',
      );
      expect(
        AutoPlanService.ticketSourceLabel(
          override: null,
          isReference: false,
          referenceCheckedAt: null,
          confidence: 'sedang',
        ),
        'Perkiraan AI',
      );
      expect(
        AutoPlanService.ticketSourceLabel(
          override: null,
          isReference: false,
          referenceCheckedAt: null,
          confidence: 'rendah',
        ),
        'Perkiraan kasar',
      );

      const sampleRef = '''
      {
        "Jakarta->Raja Ampat": {
          "perPersonMin": null,
          "perPersonMax": null,
          "mode": "pesawat",
          "checkedAt": null
        },
        "Jakarta->Bandung": {
          "perPersonMin": 300000,
          "perPersonMax": 500000,
          "mode": "kereta",
          "checkedAt": "2026-12-10"
        }
      }
      ''';
      expect(
        AutoPlanService.parseReferencePriceFromJson(
          sampleRef,
          originCity: 'Jakarta',
          destination: 'Raja Ampat',
        ),
        isNull,
      );
      final bdg = AutoPlanService.parseReferencePriceFromJson(
        sampleRef,
        originCity: 'jakarta',
        destination: 'Bandung',
      );
      expect(bdg, isNotNull);
      expect(bdg!.perPersonMin, 300000);
      expect(bdg.perPersonMax, 500000);
      expect(bdg.checkedAt, '2026-12-10');
    });
  });
}
