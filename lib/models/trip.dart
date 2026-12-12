import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/format.dart';

enum TripStatus { upcoming, ongoing, past }

class Trip {
  const Trip({
    this.id = '',
    required this.title,
    required this.destination,
    required this.startDate,
    required this.endDate,
    this.budget = 0,
    this.travelers = 1,
    this.emoji = 'flight',
    this.notes = '',
    this.participants = const ['Saya'],
    this.travelStyle = 'Santai',
    this.lat,
    this.lng,
    this.coverImageUrl = '',
    this.estimate,
  });

  final String id;
  final String title;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final double budget;
  final int travelers;
  final String emoji;
  final String notes;
  final List<String> participants;
  final String travelStyle;
  final double? lat;
  final double? lng;
  final String coverImageUrl;

  /// Estimasi rencana AI tersimpan terpisah dari pengeluaran aktual.
  final Map<String, dynamic>? estimate;

  int get budgetInt => math.max(0, budget.round());

  int get safeTravelers => math.max(1, travelers);

  List<String> get effectiveParticipants =>
      participants.isEmpty ? const ['Saya'] : participants;

  /// Durasi inklusif (cth. 12–16 Des = 5 hari; trip 1 hari = 1 hari).
  int get durationDays {
    final diff = dateOnly(endDate).difference(dateOnly(startDate)).inDays + 1;
    return math.max(1, diff);
  }

  List<DateTime> get days => List.generate(
        durationDays,
        (i) => DateTime(startDate.year, startDate.month, startDate.day + i),
      );

  /// Status berbasis tanggal tanpa jam (hari pulang tetap 'ongoing' sampai lewat tengah malam).
  TripStatus statusAt(DateTime now) {
    final today = dateOnly(now);
    final start = dateOnly(startDate);
    final end = dateOnly(endDate);
    if (today.isBefore(start)) return TripStatus.upcoming;
    if (today.isAfter(end)) return TripStatus.past;
    return TripStatus.ongoing;
  }

  TripStatus get status => statusAt(DateTime.now());

  /// Hari tersisa sebelum berangkat berbasis tanggal murni (0 = berangkat hari ini).
  int daysUntilStartAt(DateTime now) =>
      dateOnly(startDate).difference(dateOnly(now)).inDays;

  int get daysUntilStart => daysUntilStartAt(DateTime.now());

  Trip copyWith({
    String? id,
    String? title,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
    int? travelers,
    String? emoji,
    String? notes,
    List<String>? participants,
    String? travelStyle,
    double? lat,
    double? lng,
    String? coverImageUrl,
    Map<String, dynamic>? estimate,
  }) {
    return Trip(
      id: id ?? this.id,
      title: title ?? this.title,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      budget: budget ?? this.budget,
      travelers: travelers ?? this.travelers,
      emoji: emoji ?? this.emoji,
      notes: notes ?? this.notes,
      participants: participants ?? this.participants,
      travelStyle: travelStyle ?? this.travelStyle,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      estimate: estimate ?? this.estimate,
    );
  }

  Map<String, dynamic> toMap() {
    final cleanStart = dateOnly(startDate);
    final cleanEnd =
        dateOnly(endDate).isBefore(cleanStart) ? cleanStart : dateOnly(endDate);
    return {
      'title': title.trim(),
      'destination': destination.trim(),
      'startDate': Timestamp.fromDate(cleanStart),
      'endDate': Timestamp.fromDate(cleanEnd),
      'budget': budgetInt,
      'travelers': safeTravelers,
      'emoji': emoji,
      'notes': notes,
      'participants': effectiveParticipants,
      'travelStyle': travelStyle,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (coverImageUrl.trim().isNotEmpty) 'coverImageUrl': coverImageUrl.trim(),
      if (estimate != null) 'estimate': estimate,
      'updatedAt': Timestamp.now(),
    };
  }

  factory Trip.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final rawParticipants = (d['participants'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    final sDate =
        dateOnly((d['startDate'] as Timestamp?)?.toDate() ?? DateTime.now());
    final rawEnd =
        dateOnly((d['endDate'] as Timestamp?)?.toDate() ?? sDate);
    final rawEst = d['estimate'] ?? d['aiEstimate'];
    return Trip(
      id: doc.id,
      title: d['title'] as String? ?? '',
      destination: d['destination'] as String? ?? '',
      startDate: sDate,
      endDate: rawEnd.isBefore(sDate) ? sDate : rawEnd,
      budget: ((d['budget'] as num?) ?? 0).round().toDouble(),
      travelers: math.max(1, (d['travelers'] as num?)?.toInt() ?? 1),
      emoji: d['emoji'] as String? ?? 'flight',
      notes: d['notes'] as String? ?? '',
      participants: rawParticipants.isEmpty ? const ['Saya'] : rawParticipants,
      travelStyle: d['travelStyle'] as String? ?? 'Santai',
      lat: (d['lat'] as num?)?.toDouble(),
      lng: (d['lng'] as num?)?.toDouble(),
      coverImageUrl: d['coverImageUrl'] as String? ?? '',
      estimate: rawEst is Map ? Map<String, dynamic>.from(rawEst) : null,
    );
  }
}
