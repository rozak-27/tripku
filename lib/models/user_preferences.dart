import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../utils/format.dart';

/// Preferensi bawaan pengguna untuk Beranda (disimpan di dokumen `users/{uid}`).
class UserTravelDefaults {
  const UserTravelDefaults({
    this.originCity = '',
    this.defaultBudget = 0,
    this.defaultTravelers = 1,
  });

  final String originCity;
  final int defaultBudget;
  final int defaultTravelers;

  int get safeTravelers => math.max(1, defaultTravelers);
  bool get isConfigured => originCity.trim().isNotEmpty && defaultBudget > 0;

  UserTravelDefaults copyWith({
    String? originCity,
    int? defaultBudget,
    int? defaultTravelers,
  }) {
    return UserTravelDefaults(
      originCity: originCity ?? this.originCity,
      defaultBudget: defaultBudget ?? this.defaultBudget,
      defaultTravelers: defaultTravelers ?? this.defaultTravelers,
    );
  }

  Map<String, dynamic> toMap() => {
        'originCity': originCity.trim(),
        'defaultBudget': math.max(0, defaultBudget),
        'defaultTravelers': safeTravelers,
        'updatedAt': Timestamp.now(),
      };

  factory UserTravelDefaults.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return UserTravelDefaults(
      originCity: (d['originCity'] as String? ?? '').trim(),
      defaultBudget: math.max(0, (d['defaultBudget'] as num?)?.round() ?? 0),
      defaultTravelers:
          math.max(1, (d['defaultTravelers'] as num?)?.toInt() ?? 1),
    );
  }
}

/// Menghitung rentang akhir pekan terdekat berdurasi tepat 3 hari inklusif
/// (Jumat sampai Minggu). Jika hari ini sudah Jumat/Sabtu/Minggu, pilih
/// Jumat pekan berikutnya agar selalu berupa rencana mendatang.
DateTimeRange nearestUpcomingWeekendRange(DateTime now) {
  final today = dateOnly(now);
  var daysUntilFriday = (DateTime.friday - today.weekday) % 7;
  if (daysUntilFriday <= 0) {
    daysUntilFriday += 7;
  }
  final start = today.add(Duration(days: daysUntilFriday));
  final end = start.add(const Duration(days: 2));
  return DateTimeRange(start: start, end: end);
}
