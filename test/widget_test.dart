import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:travel_planner/data/destinations.dart';
import 'package:travel_planner/models/trip.dart';
import 'package:travel_planner/models/trip_items.dart';
import 'package:travel_planner/models/user_preferences.dart';
import 'package:travel_planner/screens/login_screen.dart';
import 'package:travel_planner/screens/splash_screen.dart';
import 'package:travel_planner/screens/trips/tabs/budget_tab.dart';
import 'package:travel_planner/screens/trips/tabs/overview_tab.dart';
import 'package:travel_planner/services/ai_itinerary_service.dart';
import 'package:travel_planner/services/auth_service.dart';
import 'package:travel_planner/services/auto_plan_service.dart';
import 'package:travel_planner/services/split_bill_service.dart';
import 'package:travel_planner/services/theme_controller.dart';
import 'package:travel_planner/services/trip_repository.dart';
import 'package:travel_planner/theme.dart';
import 'package:travel_planner/utils/format.dart';
import 'package:travel_planner/widgets/auth_ui.dart';
import 'package:travel_planner/widgets/budget_estimator_sheet.dart';
import 'package:travel_planner/widgets/chunky_button.dart';
import 'package:travel_planner/widgets/glass_tokens.dart';
import 'package:travel_planner/widgets/logo_mark.dart';
import 'package:travel_planner/widgets/splash_tokens.dart';
import 'package:travel_planner/widgets/stitch_ui.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('Durasi inklusif 12–16 Des = 5 hari & hari terakhir 23:59 tetap ongoing',
      () {
    final trip = Trip(
      title: 'Yogyakarta & Dieng',
      destination: 'Yogyakarta',
      startDate: DateTime(2026, 12, 12, 15, 30),
      endDate: DateTime(2026, 12, 16, 8, 0),
    );
    expect(trip.durationDays, 5);
    expect(fmtRange(trip.startDate, trip.endDate), '12–16 Des 2026');

    expect(
      trip.statusAt(DateTime(2026, 12, 16, 23, 59)),
      TripStatus.ongoing,
    );
    expect(
      trip.statusAt(DateTime(2026, 12, 17, 0, 1)),
      TripStatus.past,
    );
    expect(trip.daysUntilStartAt(DateTime(2026, 12, 11, 23, 0)), 1);
    expect(trip.daysUntilStartAt(DateTime(2026, 12, 12, 6, 0)), 0);
  });

  test('Trip 1 hari & tanggal terbalik aman minimal 1 hari', () {
    final oneDay = Trip(
      title: 'Day Trip',
      destination: 'Bandung',
      startDate: DateTime(2026, 12, 10),
      endDate: DateTime(2026, 12, 9),
    );
    expect(oneDay.durationDays, 1);
  });

  test('parseRupiahInt menangani titik ribuan, desimal sen, dan negatif', () {
    expect(parseRupiahInt('5.000.000'), 5000000);
    expect(parseRupiahInt('Rp 5.000.000,00'), 5000000);
    expect(parseRupiahInt('1500000.50'), 1500000);
    expect(parseRupiahInt('-250000'), 0);
    expect(parseRupiahInt('   '), 0);
  });

  test('Ringkasan itinerary menampilkan kegiatan yang tepat sesuai status trip',
      () {
    final trip = Trip(
      title: 'Jogja',
      destination: 'Yogyakarta',
      startDate: DateTime(2026, 12, 12),
      endDate: DateTime(2026, 12, 13),
    );
    final items = [
      ItineraryItem(
        dateTime: DateTime(2026, 12, 12, 8, 30),
        title: 'Stasiun Tugu',
      ),
      ItineraryItem(
        dateTime: DateTime(2026, 12, 12, 19, 0),
        title: 'Makan malam',
      ),
    ];

    expect(
      OverviewTab.itinerarySummarySubtitle(
          trip, items, DateTime(2026, 12, 1, 10)),
      'Mulai: 08:30 Stasiun Tugu',
    );
    expect(
      OverviewTab.itinerarySummarySubtitle(
          trip, items, DateTime(2026, 12, 12, 12)),
      'Berikutnya: 19:00 Makan malam',
    );
    expect(
      OverviewTab.itinerarySummarySubtitle(
          trip, items, DateTime(2026, 12, 20, 10)),
      '2 agenda selesai',
    );
  });

  test('Multi-kategori destinasi, pencarian spasi, dan migrasi ikon aman', () {
    final bali = destinationById('bali')!;
    expect(bali.hasCategory('Budaya'), isTrue);
    expect(bali.hasCategory('Pantai'), isTrue);
    expect(bali.hasCategory('Alam'), isTrue);
    expect(bali.matches('  UBUD  '), isTrue);

    expect(resolveTripIconData('flight'), Icons.flight_rounded);
    expect(resolveTripIconData('🏝️'), Icons.beach_access_rounded);
    expect(resolveTripIconData('emoji-lama-asing'), Icons.luggage_rounded);
  });

  test('SplitBillService bebas pembagian nol & ID template deterministik', () {
    final emptyReport = SplitBillService.calculate(
      participants: const [],
      expenses: const [],
    );
    expect(emptyReport.totalSpent, 0);
    expect(emptyReport.settlements, isEmpty);

    expect(
      TripRepository.slugifyTemplateId('Paspor (masa berlaku > 6 bulan)'),
      TripRepository.slugifyTemplateId('  paspor (masa berlaku > 6 bulan) '),
    );
  });

  test(
      'AuthService fallback bagian depan email, nama depan sapaan & pesan Indonesia',
      () {
    expect(AuthService.normalizeName('   '), 'Traveler');
    expect(AuthService.normalizeName('  Raka   Pratama '), 'Raka Pratama');

    // Fallback ke bagian depan email saat displayName kosong
    expect(
      AuthService.resolveDisplayName(
          displayName: '  ', email: 'nadia.putri@gmail.com'),
      'nadia.putri',
    );
    expect(
      AuthService.extractFirstName(
          displayName: 'Raka Pratama', email: 'raka@gmail.com'),
      'Raka',
    );
    expect(
      AuthService.extractFirstName(
          displayName: '', email: 'budi@contoh.id'),
      'budi',
    );

    expect(
      AuthService.messageFor(FirebaseAuthException(code: 'invalid-credential')),
      'Email atau kata sandi salah.',
    );
    expect(
      AuthService.messageFor(FirebaseAuthException(
          code: 'account-exists-with-different-credential')),
      contains('metode masuk lain'),
    );
    expect(
      AuthService.messageFor(
          FirebaseAuthException(code: 'network-request-failed')),
      contains('internet'),
    );
    expect(
      AuthService.messageForError(const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
      )),
      contains('Firebase Console'),
    );
  });

  test(
      'GlassTokens menjaga kontras teks >= 4.5:1 di atas seluruh lingkaran ambient (Light & Dark)',
      () {
    const ambientOrbs = [
      GlassTokens.ambientCircleTopLeft,
      GlassTokens.ambientCircleMidRight,
      GlassTokens.ambientCircleBottomLeft,
    ];
    final lightScheme = AppTheme.light.colorScheme;
    final darkScheme = AppTheme.dark.colorScheme;

    for (final orb in ambientOrbs) {
      for (final dense in [false, true]) {
        final lightBg = GlassTokens.worstCaseSurfaceColor(
          isDark: false,
          ambientCircleColor: orb,
          dense: dense,
        );
        expect(
          GlassTokens.contrastRatio(lightScheme.onSurface, lightBg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          GlassTokens.contrastRatio(lightScheme.onSurfaceVariant, lightBg),
          greaterThanOrEqualTo(4.5),
        );

        final darkBg = GlassTokens.worstCaseSurfaceColor(
          isDark: true,
          ambientCircleColor: orb,
          dense: dense,
        );
        expect(
          GlassTokens.contrastRatio(darkScheme.onSurface, darkBg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          GlassTokens.contrastRatio(darkScheme.onSurfaceVariant, darkBg),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  test(
      'AiItineraryService memvalidasi skema JSON, menolak jadwal tumpang tindih & biaya terbalik',
      () {
    final validJson = jsonEncode({
      'days': [
        {
          'day': 1,
          'activities': [
            {
              'name': 'Candi Prambanan',
              'startTime': '08:30',
              'durationMin': 120,
              'category': 'sightseeing',
              'location': 'Sleman',
              'note': 'Datang pagi agar teduh',
              'estCostMin': 50000,
              'estCostMax': 75000,
            },
            {
              'name': 'Makan Siang Gudeg',
              'startTime': '11:00',
              'durationMin': 60,
              'category': 'food',
              'location': 'Wijilan',
              'note': 'Kuliner khas Yogyakarta',
              'estCostMin': 30000,
              'estCostMax': 55000,
            },
          ],
        },
        {
          'day': 2,
          'activities': [
            {
              'name': 'Jalan Malioboro',
              'startTime': '09:00',
              'durationMin': 90,
              'category': 'activity',
              'location': 'Pusat Kota',
              'note': 'Belanja oleh-oleh',
              'estCostMin': 0,
              'estCostMax': 100000,
            },
          ],
        },
      ],
    });

    final parsed = AiItineraryService.parseAndValidateResponse(
      validJson,
      expectedDays: 2,
    );
    expect(parsed.length, 3);
    final firstItem = parsed.first.toItineraryItem(DateTime(2026, 12, 12));
    expect(firstItem.isAiEstimate, isTrue);
    expect(firstItem.estCostMin, 50000);
    expect(firstItem.estCostMax, 75000);
    expect(firstItem.durationMin, 120);

    // Tolak bila tumpang tindih (08:30 + 120m = 10:30, kegiatan kedua mulai 10:00)
    final overlapJson = jsonEncode({
      'days': [
        {
          'day': 1,
          'activities': [
            {
              'name': 'A',
              'startTime': '08:30',
              'durationMin': 120,
              'category': 'sightseeing',
              'location': 'X',
              'note': '',
              'estCostMin': 0,
              'estCostMax': 0,
            },
            {
              'name': 'B',
              'startTime': '10:00',
              'durationMin': 60,
              'category': 'food',
              'location': 'Y',
              'note': '',
              'estCostMin': 10000,
              'estCostMax': 20000,
            },
          ],
        },
      ],
    });
    expect(
      () => AiItineraryService.parseAndValidateResponse(
        overlapJson,
        expectedDays: 1,
      ),
      throwsFormatException,
    );

    // Tolak bila estCostMin > estCostMax
    final badCostJson = jsonEncode({
      'days': [
        {
          'day': 1,
          'activities': [
            {
              'name': 'A',
              'startTime': '09:00',
              'durationMin': 60,
              'category': 'sightseeing',
              'location': 'X',
              'note': '',
              'estCostMin': 100000,
              'estCostMax': 50000,
            },
          ],
        },
      ],
    });
    expect(
      () => AiItineraryService.parseAndValidateResponse(
        badCostJson,
        expectedDays: 1,
      ),
      throwsFormatException,
    );

    // Tolak bila kategori di luar daftar aplikasi
    final badCategoryJson = jsonEncode({
      'days': [
        {
          'day': 1,
          'activities': [
            {
              'name': 'A',
              'startTime': '09:00',
              'durationMin': 60,
              'category': 'unknown_cat',
              'location': 'X',
              'note': '',
              'estCostMin': 0,
              'estCostMax': 0,
            },
          ],
        },
      ],
    });
    expect(
      () => AiItineraryService.parseAndValidateResponse(
        badCategoryJson,
        expectedDays: 1,
      ),
      throwsFormatException,
    );
  });

  test('nearestUpcomingWeekendRange selalu 3 hari (Jumat–Minggu) & UserTravelDefaults',
      () {
    // Senin 7 Des 2026 -> Jumat 11 Des s/d Minggu 13 Des 2026
    final fromMon = nearestUpcomingWeekendRange(DateTime(2026, 12, 7));
    expect(fromMon.start, DateTime(2026, 12, 11));
    expect(fromMon.end, DateTime(2026, 12, 13));
    expect(fromMon.end.difference(fromMon.start).inDays + 1, 3);
    expect(fromMon.start.weekday, DateTime.friday);

    // Jumat 11 Des 2026 -> Jumat berikutnya 18 Des s/d 20 Des 2026
    final fromFri = nearestUpcomingWeekendRange(DateTime(2026, 12, 11));
    expect(fromFri.start, DateTime(2026, 12, 18));
    expect(fromFri.end, DateTime(2026, 12, 20));

    // Minggu 13 Des 2026 -> Jumat berikutnya 18 Des s/d 20 Des 2026
    final fromSun = nearestUpcomingWeekendRange(DateTime(2026, 12, 13));
    expect(fromSun.start, DateTime(2026, 12, 18));
    expect(fromSun.end, DateTime(2026, 12, 20));

    expect(const UserTravelDefaults().isConfigured, isFalse);
    expect(
      const UserTravelDefaults(originCity: 'Jakarta', defaultBudget: 3500000)
          .isConfigured,
      isTrue,
    );
  });

  test(
      'AutoPlanService memvalidasi skema baru, menghitung biaya via CostEstimator, dan menolak confidence tinggi',
      () {
    Map<String, dynamic> buildValidPayload({
      String destination = 'Yogyakarta',
      String confidence = 'sedang',
      int stayMax = 650000,
      List<Map<String, dynamic>>? day1Activities,
    }) {
      return {
        'destination': destination,
        'reason': 'Cocok untuk rencana 2 hari dari Jakarta.',
        'transport': {
          'mode': 'Kereta api',
          'routeSummary': 'Jakarta (Pasar Senen) ke Yogyakarta (Lempuyangan)',
          'perPersonMin': 300000,
          'perPersonMax': 450000,
          'durationHoursOneWay': 7.5,
          'note': 'Termasuk angkutan lokal ke stasiun',
        },
        'stayPerRoomNight': {
          'min': 450000,
          'max': stayMax,
          'type': 'Hotel bintang 3',
        },
        'mealPerPersonPerDay': {
          'min': 120000,
          'max': 180000,
        },
        'localTransportPerDayPerGroup': {
          'min': 150000,
          'max': 250000,
        },
        'days': [
          {
            'day': 1,
            'activities': day1Activities ??
                [
                  {
                    'name': 'Candi Prambanan',
                    'startTime': '08:30',
                    'durationMin': 120,
                    'category': 'sightseeing',
                    'location': 'Sleman',
                    'note': 'Datang pagi',
                    'ticketPerPersonMin': 50000,
                    'ticketPerPersonMax': 75000,
                    'travelMinFromPrevious': 0,
                  },
                  {
                    'name': 'Makan Siang Gudeg',
                    'startTime': '11:30',
                    'durationMin': 60,
                    'category': 'food',
                    'location': 'Wijilan',
                    'note': 'Kuliner lokal',
                    'ticketPerPersonMin': 0,
                    'ticketPerPersonMax': 0,
                    'travelMinFromPrevious': 35,
                  },
                ],
          },
          {
            'day': 2,
            'activities': [
              {
                'name': 'Keraton Yogyakarta',
                'startTime': '09:00',
                'durationMin': 90,
                'category': 'sightseeing',
                'location': 'Pusat Kota',
                'note': 'Wisata sejarah',
                'ticketPerPersonMin': 20000,
                'ticketPerPersonMax': 30000,
                'travelMinFromPrevious': 0,
              },
            ],
          },
        ],
        'checklist': ['KTP', 'Baju ganti 2 hari', 'Obat pribadi'],
        'confidence': confidence,
      };
    }

    final ok = AutoPlanService.parseAndValidateResponse(
      jsonEncode(buildValidPayload()),
      expectedDays: 2,
      travelers: 2,
      tempo: 'Seimbang',
      requireCatalogDestination: true,
    );
    expect(ok.destination, 'Yogyakarta & Dieng');
    expect(ok.activities.length, 3);
    expect(ok.checklist.length, 3);
    expect(ok.confidence, 'sedang');
    // Verifikasi hasil perhitungan CostEstimator:
    // tiket PP: 300k*2 = 600k..900k
    // penginapan (1 malam, 1 kamar): 450k..650k
    // makan (2 hari, 2 org): 480k..720k
    // transport lokal (2 hari): 300k..500k
    // aktivitas ((50k+20k)*2 = 140k .. (75k+30k)*2 = 210k)
    // subtotal = 1.970.000 .. 2.980.000
    // cadangan 10% = 197.000 .. 298.000
    // total = 2.167.000 .. 3.278.000
    expect(ok.costBreakdown.total.min, 2167000);
    expect(ok.costBreakdown.total.max, 3278000);

    // Tolak jika confidence bukan 'rendah' atau 'sedang'
    expect(
      () => AutoPlanService.parseAndValidateResponse(
        jsonEncode(buildValidPayload(confidence: 'tinggi')),
        expectedDays: 2,
        travelers: 2,
        tempo: 'Seimbang',
      ),
      throwsFormatException,
    );

    // Tolak jika rentang max > 10x min
    expect(
      () => AutoPlanService.parseAndValidateResponse(
        jsonEncode(buildValidPayload(stayMax: 5000000)),
        expectedDays: 2,
        travelers: 2,
        tempo: 'Seimbang',
      ),
      throwsFormatException,
    );

    // Tolak jika Kejutkan aku memilih di luar katalog 14 destinasi
    expect(
      () => AutoPlanService.parseAndValidateResponse(
        jsonEncode(buildValidPayload(destination: 'Paris')),
        expectedDays: 2,
        travelers: 2,
        tempo: 'Seimbang',
        requireCatalogDestination: true,
      ),
      throwsFormatException,
    );

    // Tolak jika tempo Santai memiliki 5 kegiatan dalam satu hari (maksimal 4)
    final fiveActivities = List.generate(
      5,
      (i) => {
        'name': 'Aktivitas ${i + 1}',
        'startTime': '${(8 + i * 2).toString().padLeft(2, '0')}:00',
        'durationMin': 60,
        'category': 'activity',
        'location': 'Kota',
        'note': '',
        'ticketPerPersonMin': 10000,
        'ticketPerPersonMax': 20000,
        'travelMinFromPrevious': 15,
      },
    );
    expect(
      () => AutoPlanService.parseAndValidateResponse(
        jsonEncode(buildValidPayload(day1Activities: fiveActivities)),
        expectedDays: 2,
        travelers: 2,
        tempo: 'Santai',
      ),
      throwsFormatException,
    );
  });

  test('SplashTokens sesuai batas durasi <= 1,5 detik & reduced motion 400ms',
      () {
    expect(SplashTokens.totalDuration, const Duration(milliseconds: 1500));
    expect(
        SplashTokens.reducedMotionDuration, const Duration(milliseconds: 400));
    expect(SplashTokens.brandBlue, const Color(0xFF1CB0F6));
    expect(SplashTokens.appWordmark, 'tripku');
    expect(SplashTokens.wordmarkLetterSpacing, -0.5);
    expect(SplashTokens.screenFadeEndMs,
        lessThanOrEqualTo(SplashTokens.totalDuration.inMilliseconds));
  });

  testWidgets('LogoMark merender bersih di ukuran 24px dan 144px',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              LogoMark(size: 24, color: SplashTokens.onLightSurface),
              LogoMark(size: 144, color: SplashTokens.onBrandBlue),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(LogoMark), findsNWidgets(2));
  });

  testWidgets(
      'AnimatedSplashOverlay selesai 1500ms saat login siap & menahan jika belum siap',
      (tester) async {
    var finished = false;
    final authReady = ValueNotifier<bool>(false);

    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: authReady,
          builder: (_, ready, _) => AnimatedSplashOverlay(
            isAuthReady: ready,
            onFinished: () => finished = true,
          ),
        ),
      ),
    );

    // Maju 1200ms saat login belum siap -> splash harus menahan (belum selesai)
    await tester.pump(const Duration(milliseconds: 1200));
    expect(finished, isFalse);

    // Status login siap -> lanjutkan fase fade-out 400ms hingga selesai
    authReady.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(finished, isTrue);
  });

  testWidgets(
      'AnimatedSplashOverlay menghormati disableAnimations (statis 400ms)',
      (tester) async {
    var finished = false;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AnimatedSplashOverlay(
            isAuthReady: true,
            onFinished: () => finished = true,
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 350));
    expect(finished, isFalse);
    await tester.pump(const Duration(milliseconds: 60));
    expect(finished, isTrue);
  });

  test('AuthValidators memberi pesan Indonesia spesifik per isian', () {
    expect(AuthValidators.validateEmail('   '), 'Masukkan alamat email.');
    expect(AuthValidators.validateEmail('bukan-email'),
        'Format email tidak valid.');
    expect(AuthValidators.validateEmail('  raka@contoh.id  '), isNull);
    expect(AuthValidators.validatePassword(''), 'Masukkan kata sandi.');
    expect(AuthValidators.validatePassword('12345'),
        'Kata sandi minimal 6 karakter.');
    expect(AuthValidators.validatePassword('123456'), isNull);
  });

  testWidgets(
      'ChunkyButton mencegah double-tap saat loading & menampilkan indikator di dalam tombol',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ChunkyButton(
                label: 'MULAI',
                onPressed: () => taps++,
              ),
              ChunkyButton(
                label: 'MASUK',
                isLoading: true,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('MULAI'));
    await tester.tap(find.text('MULAI'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(taps, 1);

    await tester.tap(find.text('MASUK'));
    await tester.pump();
    expect(taps, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets(
      'Alur Welcome -> Buat Akun -> Masuk berjalan dengan validasi inline & tanpa crash Hero',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeController(),
        child: MaterialApp(
          home: Stack(
            fit: StackFit.expand,
            children: [
              const LoginScreen(),
              AnimatedSplashOverlay(
                isAuthReady: true,
                onFinished: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1600));

    // Layar Welcome tampil
    expect(find.text('MULAI'), findsOneWidget);
    expect(find.text('SAYA SUDAH PUNYA AKUN'), findsOneWidget);

    // Pindah ke 3 langkah onboarding: Berangkat dari mana? -> Liburan favorit -> Gaya perjalananmu -> Buat Akun
    await tester.tap(find.text('MULAI'));
    await tester.pumpAndSettle();
    expect(find.text('Berangkat dari mana?'), findsOneWidget);

    await tester.tap(find.text('Jakarta'));
    await tester.pumpAndSettle();
    expect(find.text('Liburan seperti apa yang kamu suka?'), findsOneWidget);

    await tester.tap(find.text('Gunung'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('LANJUT'));
    await tester.pumpAndSettle();
    expect(find.text('Gaya perjalananmu'), findsOneWidget);

    await tester.tap(find.text('ATUR GAYA & LANJUT'));
    await tester.pumpAndSettle();
    expect(find.text('Buat profilmu'), findsOneWidget);
    expect(find.text('BUAT AKUN'), findsOneWidget);
    expect(find.text('LANJUT DENGAN GOOGLE'), findsOneWidget);

    // Validasi saat kirim lalu re-validasi saat mengetik
    await tester.tap(find.text('BUAT AKUN'));
    await tester.pump();
    expect(find.text('Masukkan alamat email.'), findsOneWidget);
    expect(find.text('Masukkan kata sandi.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'user@tripku.id');
    await tester.pump();
    expect(find.text('Masukkan alamat email.'), findsNothing);

    // Kembali ke Welcome -> Masuk (4 langkah mundur)
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('SAYA SUDAH PUNYA AKUN'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Lupa kata sandi?'), findsOneWidget);
    expect(find.text('MASUK'), findsOneWidget);
  });

  testWidgets(
      'Komponen Duolingo (ChunkyButton success, StitchFilterChip ikon, StitchModalFieldRow) merender tanpa overflow di layar sempit',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChunkyButton(
                  label: 'Mulai rencanakan trip',
                  variant: ChunkyButtonVariant.success,
                  onPressed: () => tapped++,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    StitchFilterChip(
                      label: 'Makan',
                      icon: Icons.restaurant_rounded,
                      selected: true,
                      onTap: () => tapped++,
                    ),
                    StitchFilterChip(
                      label: 'Transport',
                      icon: Icons.directions_car_rounded,
                      selected: false,
                      onTap: () => tapped++,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                StitchModalFieldRow(
                  label: 'Tanggal',
                  onTap: () => tapped++,
                  child: const Text('12 Des 2026', textAlign: TextAlign.end),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('MULAI RENCANAKAN TRIP'), findsOneWidget);
    expect(find.byIcon(Icons.restaurant_rounded), findsOneWidget);
    expect(find.byIcon(Icons.unfold_more_rounded), findsOneWidget);

    await tester.tap(find.text('MULAI RENCANAKAN TRIP'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.text('Makan'));
    await tester.tap(find.text('Tanggal'));
    expect(tapped, 3);
  });

  testWidgets(
      'BudgetEstimatorSheet mengembalikan double lewat showStitchBottomSheet<double> tanpa TypeError',
      (tester) async {
    double? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (ctx) => FilledButton(
              onPressed: () async {
                result = await showStitchBottomSheet<double>(
                  context: ctx,
                  builder: (_) => const BudgetEstimatorSheet(
                    days: 3,
                    travelers: 2,
                    dailyCostHint: 500000,
                  ),
                );
              },
              child: const Text('Buka kalkulator'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka kalkulator'));
    await tester.pumpAndSettle();
    expect(find.text('Penginapan / mlm (total)'), findsOneWidget);

    await tester.tap(find.text('Pakai'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!, greaterThan(0));
  });

  testWidgets(
      'OverviewTab & BudgetTab merender tanpa overflow di 320px dan skala teks 1.5x',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final trip = Trip(
      id: 't1',
      title: 'Liburan Bali',
      destination: 'Bali',
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 23),
      budget: 5000000,
      travelers: 2,
      participants: const ['Saya', 'Budi'],
    );
    final expenses = [
      Expense(
        id: 'e1',
        title: 'Hotel Seminyak',
        amount: 1000000,
        category: 'hotel',
        date: DateTime(2026, 12, 20),
        paidBy: 'Saya',
        splitAmong: const ['Saya', 'Budi'],
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  OverviewTab(
                    trip: trip,
                    itinerary: const [],
                    expenses: expenses,
                    checklist: const [],
                    documentsStream: Stream.value(const []),
                    journalStream: Stream.value(const []),
                    weatherFuture: Future.value(null),
                    onSelectTab: (_) {},
                    onExportPdf: () {},
                    onDeleteTrip: () {},
                  ),
                  const SizedBox(height: 24),
                  BudgetTab(trip: trip, expenses: expenses),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tiket & Dokumen'), findsOneWidget);
    expect(find.text('Jurnal Kenangan'), findsOneWidget);
    expect(find.text('Budi perlu transfer ke Saya'), findsOneWidget);
  });
}
