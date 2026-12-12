import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/cost_estimator.dart';

void main() {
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
  });
}
