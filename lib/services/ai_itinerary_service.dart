import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/trip_items.dart';
import '../utils/categories.dart';
import '../utils/format.dart';
import 'trip_repository.dart';

class AiItineraryException implements Exception {
  const AiItineraryException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AiGeneratedActivity {
  const AiGeneratedActivity({
    required this.day,
    required this.name,
    required this.startTime,
    required this.hour,
    required this.minute,
    required this.durationMin,
    required this.category,
    required this.location,
    required this.note,
    required this.estCostMin,
    required this.estCostMax,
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
  final int estCostMin;
  final int estCostMax;

  ItineraryItem toItineraryItem(DateTime tripStartDate) {
    final base = dateOnly(tripStartDate);
    return ItineraryItem(
      dateTime: DateTime(base.year, base.month, base.day + (day - 1), hour, minute),
      title: name,
      location: location,
      notes: note,
      category: category,
      durationMin: durationMin,
      estCostMin: estCostMin,
      estCostMax: estCostMax,
      estimatedCost: ((estCostMin + estCostMax) / 2).roundToDouble(),
      isAiEstimate: true,
    );
  }
}

/// Layanan penyusun jadwal AI memakai `firebase_ai` (Firebase AI Logic) tanpa
/// menyimpan API key atau token apa pun di kode aplikasi, aset, maupun repo.
class AiItineraryService {
  /// Model Gemini terbaru yang aktif di Firebase AI Logic untuk keluaran JSON
  /// terstruktur yang cepat dan stabil.
  static const String modelName = 'gemini-3.5-flash-lite';
  static const int maxDailyRequests = 10;
  static const Duration requestTimeout = Duration(seconds: 30);

  static const List<String> styleOptions = ['Santai', 'Seimbang', 'Padat'];
  static const List<String> interestOptions = [
    'Wisata',
    'Kuliner',
    'Alam',
    'Budaya',
    'Belanja',
  ];

  static List<String> get validCategories =>
      itineraryCategories.map((c) => c.key).toList(growable: false);

  static Schema buildResponseSchema(int totalDays) {
    return Schema.object(
      description: 'Jadwal perjalanan $totalDays hari berurutan (1..$totalDays)',
      properties: {
        'days': Schema.array(
          description: 'Daftar tepat $totalDays hari (day 1 sampai $totalDays)',
          items: Schema.object(
            properties: {
              'day': Schema.integer(
                description: 'Nomor hari 1 sampai $totalDays',
              ),
              'activities': Schema.array(
                description: '1 sampai 5 kegiatan berurutan tanpa tumpang tindih',
                items: Schema.object(
                  properties: {
                    'name': Schema.string(),
                    'startTime': Schema.string(
                      description: 'Jam mulai format 24 jam HH:mm, mis. 09:00',
                    ),
                    'durationMin': Schema.integer(
                      description: 'Durasi dalam menit (15..720)',
                    ),
                    'category': Schema.enumString(enumValues: validCategories),
                    'location': Schema.string(),
                    'note': Schema.string(),
                    'estCostMin': Schema.integer(
                      description: 'Perkiraan biaya minimum IDR per orang (>= 0)',
                    ),
                    'estCostMax': Schema.integer(
                      description: 'Perkiraan biaya maksimum IDR per orang (>= estCostMin)',
                    ),
                  },
                ),
              ),
            },
          ),
        ),
      },
    );
  }

  static String _systemInstruction({
    required int days,
    required String style,
  }) {
    final maxAct = style == 'Santai' ? '3 sampai 4' : 'maksimal 5';
    return '''
Kamu adalah penyusun rencana perjalanan berbahasa Indonesia yang ringkas dan realistis.
Patuhi seluruh aturan ini secara ketat:
1. Jumlah hari pada array `days` WAJIB tepat $days hari (day bernomor urut 1 sampai $days).
2. Setiap hari berisi $maxAct kegiatan (tidak boleh lebih dari 5 kegiatan per hari).
3. Jadwal dalam satu hari TIDAK BOLEH tumpang tindih: `startTime` kegiatan berikutnya harus sesudah `startTime + durationMin` kegiatan sebelumnya, ditambah jeda perjalanan wajar antar lokasi (minimal 15–30 menit).
4. Format `startTime` WAJIB `HH:mm` 24 jam (contoh: "08:30", "13:00").
5. `category` WAJIB salah satu dari: ${validCategories.join(', ')}.
6. JANGAN mengarang jam operasional pasti atau harga tiket pasti. `note` cukup berisi tips singkat yang faktual tanpa klaim jam buka spesifik.
7. `estCostMin` dan `estCostMax` adalah perkiraan rentang biaya dalam Rupiah (IDR) per orang (bilangan bulat >= 0, `estCostMin <= estCostMax`, isi 0 bila tanpa biaya).
''';
  }

  static String _userPrompt({
    required String destination,
    required int days,
    required int travelers,
    required double budget,
    required String style,
    required List<String> interests,
    required String dailyStartTime,
    required String note,
  }) {
    final budgetLine = budget > 0
        ? '${rupiah(budget)} total (~${rupiah(budget / travelers)} per orang)'
        : 'fleksibel';
    final interestLine =
        interests.isEmpty ? 'Umum' : interests.join(', ');
    return '''
Susun jadwal perjalanan untuk:
- Destinasi: $destination
- Durasi: $days hari (wajib hari 1..$days)
- Jumlah peserta: $travelers orang
- Anggaran trip: $budgetLine
- Gaya perjalanan: $style
- Minat: $interestLine
- Jam mulai harian: mulai sekitar pukul $dailyStartTime
${note.trim().isNotEmpty ? '- Catatan tambahan: ${note.trim()}' : ''}
''';
  }

  /// Memvalidasi keluaran JSON model secara ketat sesuai skema dan aturan waktu.
  /// Melempar [FormatException] bila ada pelanggaran agar pemanggil bisa mencoba ulang.
  static List<AiGeneratedActivity> parseAndValidateResponse(
    String rawJson, {
    required int expectedDays,
  }) {
    final dynamic decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Root JSON bukan objek.');
    }
    final rawDays = decoded['days'];
    if (rawDays is! List || rawDays.length != expectedDays) {
      throw FormatException(
        'Jumlah hari (${rawDays is List ? rawDays.length : 0}) tidak sama dengan $expectedDays.',
      );
    }

    final allowedCats = validCategories.toSet();
    final seenDays = <int>{};
    final result = <AiGeneratedActivity>[];
    final timeRegex = RegExp(r'^(\d{2}):(\d{2})$');

    final sortedDayMaps = rawDays.map((e) {
      if (e is! Map) throw const FormatException('Elemen hari tidak valid.');
      return Map<String, dynamic>.from(e);
    }).toList()
      ..sort((a, b) =>
          ((a['day'] as num?)?.toInt() ?? 0)
              .compareTo((b['day'] as num?)?.toInt() ?? 0));

    for (final dayMap in sortedDayMaps) {
      final dayNum = (dayMap['day'] as num?)?.toInt();
      if (dayNum == null || dayNum < 1 || dayNum > expectedDays) {
        throw FormatException('Nomor hari di luar batas 1..$expectedDays.');
      }
      if (!seenDays.add(dayNum)) {
        throw FormatException('Hari ke-$dayNum duplikat.');
      }

      final rawActs = dayMap['activities'];
      if (rawActs is! List || rawActs.isEmpty || rawActs.length > 5) {
        throw FormatException('Jumlah kegiatan hari ke-$dayNum tidak valid.');
      }

      final dayActivities = <AiGeneratedActivity>[];
      for (final rawAct in rawActs) {
        if (rawAct is! Map) {
          throw const FormatException('Data kegiatan tidak valid.');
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
          throw FormatException('Nilai jam "$startTime" di luar 00:00..23:59.');
        }

        final durationMin = (m['durationMin'] as num?)?.toInt() ?? 0;
        if (durationMin < 10 || durationMin > 720) {
          throw FormatException('Durasi kegiatan ($durationMin mnt) tidak wajar.');
        }

        final category = (m['category'] as String? ?? '').trim();
        if (!allowedCats.contains(category)) {
          throw FormatException('Kategori "$category" tidak dikenal.');
        }

        final costMin = (m['estCostMin'] as num?)?.toInt();
        final costMax = (m['estCostMax'] as num?)?.toInt();
        if (costMin == null ||
            costMax == null ||
            costMin < 0 ||
            costMax < 0 ||
            costMin > costMax) {
          throw const FormatException('Rentang perkiraan biaya tidak valid.');
        }

        dayActivities.add(
          AiGeneratedActivity(
            day: dayNum,
            name: name,
            startTime: startTime,
            hour: hour,
            minute: minute,
            durationMin: durationMin,
            category: category,
            location: (m['location'] as String? ?? '').trim(),
            note: (m['note'] as String? ?? '').trim(),
            estCostMin: costMin,
            estCostMax: costMax,
          ),
        );
      }

      // Urutkan kegiatan berdasarkan jam mulai lalu pastikan tidak ada tumpang tindih.
      dayActivities.sort(
        (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
      );
      for (var i = 1; i < dayActivities.length; i++) {
        final prev = dayActivities[i - 1];
        final curr = dayActivities[i];
        final prevEnd = prev.hour * 60 + prev.minute + prev.durationMin;
        final currStart = curr.hour * 60 + curr.minute;
        if (currStart < prevEnd) {
          throw FormatException(
            'Jadwal hari ke-$dayNum tumpang tindih antara "${prev.name}" dan "${curr.name}".',
          );
        }
      }

      result.addAll(dayActivities);
    }

    return result;
  }

  /// Menghasilkan daftar draf kegiatan tervalidasi melalui Firebase AI Logic.
  /// - Memeriksa kuota maksimal 10 permintaan/pengguna/hari di Firestore.
  /// - Timeout total 30 detik.
  /// - Otomatis mencoba ulang 1 kali jika respons pertama gagal validasi skema.
  static Future<List<AiGeneratedActivity>> generateDraft({
    required TripRepository repo,
    required String destination,
    required int days,
    required int travelers,
    required double budget,
    required String style,
    required List<String> interests,
    required String dailyStartTime,
    String note = '',
  }) async {
    final safeDays = days.clamp(1, 14);
    final deadline = DateTime.now().add(requestTimeout);

    int usedQuota;
    try {
      usedQuota = await repo.checkAiDailyQuota(maxPerDay: maxDailyRequests);
    } on StateError catch (e) {
      if (e.message == 'quota-exceeded') {
        throw const AiItineraryException(
          'Batas 10 permintaan AI per hari telah tercapai. Coba lagi besok.',
        );
      }
      rethrow;
    } on TimeoutException {
      throw const AiItineraryException(
        'Koneksi internet lambat atau terputus. Periksa jaringan lalu coba lagi.',
      );
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'network-request-failed') {
        throw const AiItineraryException(
          'Tidak ada koneksi internet. Jadwal yang ada tidak berubah.',
        );
      }
      throw const AiItineraryException(
        'Gagal memeriksa kuota layanan AI. Coba beberapa saat lagi.',
      );
    }

    // Catat penggunaan 1 kuota permintaan harian pengguna.
    await repo.incrementAiDailyQuota(usedQuota);

    final model = FirebaseAI.googleAI().generativeModel(
      model: modelName,
      systemInstruction: Content.system(
        _systemInstruction(days: safeDays, style: style),
      ),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: buildResponseSchema(safeDays),
      ),
    );

    final basePrompt = _userPrompt(
      destination: destination,
      days: safeDays,
      travelers: travelers,
      budget: budget,
      style: style,
      interests: interests,
      dailyStartTime: dailyStartTime,
      note: note,
    );

    String? lastValidationError;

    for (var attempt = 0; attempt < 2; attempt++) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= const Duration(seconds: 1)) {
        throw const AiItineraryException(
          'Waktu permintaan habis (30 detik). Coba lagi saat koneksi stabil.',
        );
      }

      final prompt = attempt == 0
          ? basePrompt
          : '$basePrompt\nPerbaikan wajib: keluaran sebelumnya tidak lolos validasi ($lastValidationError). Pastikan tepat $safeDays hari, jam HH:mm berurutan tanpa tumpang tindih, dan estCostMin <= estCostMax.';

      try {
        final response = await model
            .generateContent([Content.text(prompt)])
            .timeout(remaining);
        final rawText = response.text?.trim() ?? '';
        if (rawText.isEmpty) {
          lastValidationError = 'Respons kosong';
          continue;
        }
        return parseAndValidateResponse(rawText, expectedDays: safeDays);
      } on FormatException catch (e) {
        lastValidationError = e.message;
        if (attempt == 1) {
          throw const AiItineraryException(
            'Format jadwal AI belum sesuai. Silakan tekan coba lagi.',
          );
        }
      } on TimeoutException {
        throw const AiItineraryException(
          'Waktu permintaan habis (30 detik). Data yang ada tidak berubah.',
        );
      } on QuotaExceeded {
        throw const AiItineraryException(
          'Kuota layanan AI proyek sedang penuh. Coba beberapa saat lagi.',
        );
      } on ServiceApiNotEnabled {
        throw const AiItineraryException(
          'Firebase AI Logic belum diaktifkan di Firebase Console (menu AI Logic -> Get started).',
        );
      } on FirebaseAIException catch (e) {
        final msg = e.message.toLowerCase();
        if (msg.contains('has not been used') ||
            msg.contains('service_disabled') ||
            msg.contains('firebasevertexai.googleapis.com') ||
            msg.contains('ailogic')) {
          throw const AiItineraryException(
            'Firebase AI Logic belum diaktifkan di Firebase Console (menu AI Logic -> Get started).',
          );
        }
        if (msg.contains('quota') || msg.contains('resource_exhausted')) {
          throw const AiItineraryException(
            'Kuota layanan AI proyek sedang penuh. Coba beberapa saat lagi.',
          );
        }
        if (msg.contains('app check') || msg.contains('appcheck')) {
          throw const AiItineraryException(
            'Verifikasi App Check ditolak. Periksa pengaturan App Check di Firebase Console.',
          );
        }
        throw const AiItineraryException(
          'Layanan AI gagal memproses jadwal. Pastikan AI Logic sudah aktif di Firebase Console.',
        );
      } on FirebaseException catch (e) {
        if (e.code == 'unavailable' || e.code == 'network-request-failed') {
          throw const AiItineraryException(
            'Koneksi internet terputus. Data yang ada tidak berubah.',
          );
        }
        throw const AiItineraryException(
          'Gagal menghubungi layanan AI. Coba lagi nanti.',
        );
      } catch (_) {
        throw const AiItineraryException(
          'Gagal membuat jadwal AI. Periksa koneksi internetmu.',
        );
      }
    }

    throw const AiItineraryException(
      'Gagal menyusun jadwal AI. Silakan coba lagi.',
    );
  }
}
