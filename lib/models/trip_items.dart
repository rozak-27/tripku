import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _date(dynamic v) => (v as Timestamp?)?.toDate() ?? DateTime.now();

/// Satu kegiatan dalam itinerary.
/// Biaya estimasi (`estimatedCost`, `estCostMin`, `estCostMax`) hanya catatan
/// perkiraan dan TIDAK pernah dijumlahkan ke pengeluaran terpakai di tab Anggaran.
class ItineraryItem {
  const ItineraryItem({
    this.id = '',
    required this.dateTime,
    required this.title,
    this.location = '',
    this.notes = '',
    this.category = 'sightseeing',
    this.lat,
    this.lng,
    this.estimatedCost = 0,
    this.durationMin,
    this.estCostMin,
    this.estCostMax,
    this.travelMinFromPrevious,
    this.isAiEstimate = false,
  });

  final String id;
  final DateTime dateTime;
  final String title;
  final String location;
  final String notes;
  final String category;
  final double? lat;
  final double? lng;
  final double estimatedCost;
  final int? durationMin;
  final int? estCostMin;
  final int? estCostMax;
  final int? travelMinFromPrevious;
  final bool isAiEstimate;

  bool get hasCoords => lat != null && lng != null;

  Map<String, dynamic> toMap() => {
        'dateTime': Timestamp.fromDate(dateTime),
        'title': title.trim(),
        'location': location.trim(),
        'notes': notes.trim(),
        'category': category,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (estimatedCost > 0) 'estimatedCost': estimatedCost.round(),
        if (durationMin != null && durationMin! > 0) 'durationMin': durationMin,
        if (estCostMin != null) 'estCostMin': math.max(0, estCostMin!),
        if (estCostMax != null) 'estCostMax': math.max(0, estCostMax!),
        if (travelMinFromPrevious != null && travelMinFromPrevious! >= 0)
          'travelMinFromPrevious': travelMinFromPrevious,
        if (isAiEstimate) 'isAiEstimate': true,
      };

  factory ItineraryItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return ItineraryItem(
      id: doc.id,
      dateTime: _date(d['dateTime']),
      title: d['title'] as String? ?? '',
      location: d['location'] as String? ?? '',
      notes: d['notes'] as String? ?? '',
      category: d['category'] as String? ?? 'other',
      lat: (d['lat'] as num?)?.toDouble(),
      lng: (d['lng'] as num?)?.toDouble(),
      estimatedCost: ((d['estimatedCost'] as num?) ?? 0).round().toDouble(),
      durationMin: (d['durationMin'] as num?)?.toInt(),
      estCostMin: (d['estCostMin'] as num?)?.toInt(),
      estCostMax: (d['estCostMax'] as num?)?.toInt(),
      travelMinFromPrevious: (d['travelMinFromPrevious'] as num?)?.toInt(),
      isAiEstimate: d['isAiEstimate'] as bool? ?? false,
    );
  }
}

/// Satu catatan pengeluaran (disimpan sebagai int Rupiah agar bebas selisih pembulatan).
class Expense {
  const Expense({
    this.id = '',
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.note = '',
    this.paidBy = 'Saya',
    this.splitAmong = const [],
  });

  final String id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  final String note;
  final String paidBy;
  final List<String> splitAmong;

  int get amountInt => math.max(0, amount.round());

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'amount': amountInt,
        'category': category,
        'date': Timestamp.fromDate(date),
        'note': note.trim(),
        'paidBy': paidBy.trim().isEmpty ? 'Saya' : paidBy.trim(),
        'splitAmong': splitAmong,
      };

  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final split = (d['splitAmong'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    return Expense(
      id: doc.id,
      title: d['title'] as String? ?? '',
      amount: ((d['amount'] as num?) ?? 0).round().toDouble(),
      category: d['category'] as String? ?? 'other',
      date: _date(d['date']),
      note: d['note'] as String? ?? '',
      paidBy: (d['paidBy'] as String?)?.trim().isNotEmpty == true
          ? (d['paidBy'] as String).trim()
          : 'Saya',
      splitAmong: split,
    );
  }
}

/// Item checklist (memakai timestamp klien agar urutan tidak melompat saat offline).
class ChecklistItem {
  const ChecklistItem({
    this.id = '',
    required this.title,
    this.done = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final bool done;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'done': done,
        'createdAt': Timestamp.fromDate(createdAt ?? DateTime.now()),
      };

  factory ChecklistItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return ChecklistItem(
      id: doc.id,
      title: d['title'] as String? ?? '',
      done: d['done'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Dokumen & tiket perjalanan (tersimpan di Firestore & bisa diakses offline).
class TripDocument {
  const TripDocument({
    this.id = '',
    required this.title,
    this.category = 'flight',
    this.bookingCode = '',
    this.date,
    this.notes = '',
    this.externalUrl = '',
    this.fileName = '',
    this.fileMime = '',
    this.fileBase64 = '',
  });

  final String id;
  final String title;
  final String category;
  final String bookingCode;
  final DateTime? date;
  final String notes;
  final String externalUrl;
  final String fileName;
  final String fileMime;
  final String fileBase64;

  bool get hasAttachment => fileBase64.isNotEmpty;
  bool get isImage =>
      fileMime.startsWith('image/') ||
      fileName.toLowerCase().endsWith('.png') ||
      fileName.toLowerCase().endsWith('.jpg') ||
      fileName.toLowerCase().endsWith('.jpeg') ||
      fileName.toLowerCase().endsWith('.webp');

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'category': category,
        'bookingCode': bookingCode.trim(),
        if (date != null) 'date': Timestamp.fromDate(date!),
        'notes': notes.trim(),
        'externalUrl': externalUrl.trim(),
        'fileName': fileName,
        'fileMime': fileMime,
        'fileBase64': fileBase64,
        'updatedAt': Timestamp.now(),
      };

  factory TripDocument.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return TripDocument(
      id: doc.id,
      title: d['title'] as String? ?? '',
      category: d['category'] as String? ?? 'other',
      bookingCode: d['bookingCode'] as String? ?? '',
      date: (d['date'] as Timestamp?)?.toDate(),
      notes: d['notes'] as String? ?? '',
      externalUrl: d['externalUrl'] as String? ?? '',
      fileName: d['fileName'] as String? ?? '',
      fileMime: d['fileMime'] as String? ?? '',
      fileBase64: d['fileBase64'] as String? ?? '',
    );
  }
}

/// Catatan jurnal perjalanan harian + foto kenangan.
class JournalEntry {
  const JournalEntry({
    this.id = '',
    required this.date,
    required this.title,
    required this.story,
    this.mood = '😊',
    this.highlight = '',
    this.photoBase64 = '',
    this.photoName = '',
  });

  final String id;
  final DateTime date;
  final String title;
  final String story;
  final String mood;
  final String highlight;
  final String photoBase64;
  final String photoName;

  Map<String, dynamic> toMap() => {
        'date': Timestamp.fromDate(date),
        'title': title.trim(),
        'story': story.trim(),
        'mood': mood,
        'highlight': highlight.trim(),
        'photoBase64': photoBase64,
        'photoName': photoName,
        'updatedAt': Timestamp.now(),
      };

  factory JournalEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return JournalEntry(
      id: doc.id,
      date: _date(d['date']),
      title: d['title'] as String? ?? '',
      story: d['story'] as String? ?? '',
      mood: d['mood'] as String? ?? '😊',
      highlight: d['highlight'] as String? ?? '',
      photoBase64: d['photoBase64'] as String? ?? '',
      photoName: d['photoName'] as String? ?? '',
    );
  }
}

/// Wishlist destinasi dengan target waktu & progres tabungan (int Rupiah).
class WishlistItem {
  const WishlistItem({
    required this.destinationId,
    this.targetDate,
    this.targetBudget = 0,
    this.savedAmount = 0,
    this.note = '',
  });

  final String destinationId;
  final DateTime? targetDate;
  final double targetBudget;
  final double savedAmount;
  final String note;

  double get progress =>
      targetBudget > 0 ? (savedAmount / targetBudget).clamp(0.0, 1.0) : 0.0;

  Map<String, dynamic> toMap() => {
        if (targetDate != null) 'targetDate': Timestamp.fromDate(targetDate!),
        'targetBudget': math.max(0, targetBudget.round()),
        'savedAmount': math.max(0, savedAmount.round()),
        'note': note.trim(),
        'updatedAt': Timestamp.now(),
      };

  factory WishlistItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return WishlistItem(
      destinationId: doc.id,
      targetDate: (d['targetDate'] as Timestamp?)?.toDate(),
      targetBudget: ((d['targetBudget'] as num?) ?? 0).round().toDouble(),
      savedAmount: ((d['savedAmount'] as num?) ?? 0).round().toDouble(),
      note: d['note'] as String? ?? '',
    );
  }
}
