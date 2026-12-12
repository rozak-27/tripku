import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/trip.dart';

/// Menyimpan trip terdekat ke SharedPreferences & memperbarui Home Screen Widget Android.
class CountdownWidgetService {
  static const _channel = MethodChannel('com.tripku.travel_planner/widget');

  static Trip? findNextUpcoming(List<Trip> trips) {
    final active = trips
        .where(
            (t) => t.status == TripStatus.upcoming || t.status == TripStatus.ongoing)
        .toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    return active.isEmpty ? null : active.first;
  }

  static Future<void> syncNextTrip(List<Trip> trips) async {
    final next = findNextUpcoming(trips);
    final prefs = await SharedPreferences.getInstance();
    if (next == null) {
      await prefs.remove('next_trip_title');
      await prefs.remove('next_trip_dest');
      await prefs.remove('next_trip_start_ms');
      await prefs.remove('next_trip_days');
    } else {
      await prefs.setString('next_trip_title', next.title);
      await prefs.setString('next_trip_dest', next.destination);
      await prefs.setInt(
          'next_trip_start_ms', next.startDate.millisecondsSinceEpoch);
      await prefs.setInt('next_trip_days', next.daysUntilStart);
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod('updateCountdown');
      } catch (_) {
        // Abaikan jika widget belum dipasang di layar utama.
      }
    }
  }
}
