import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../models/trip.dart';
import '../models/trip_items.dart';
import '../models/user_preferences.dart';

typedef _Col = CollectionReference<Map<String, dynamic>>;

/// Akses data Firestore milik satu user dengan dukungan penuh mode offline:
/// - ID dokumen baru dibuat di sisi klien (`col.doc()`) tanpa menunggu server.
/// - Operasi tulis dibatasi timeout singkat agar tombol Simpan tidak pernah macet
///   saat sinyal buruk/offline (Firestore otomatis menyinkronkan antrean lokal).
class TripRepository {
  TripRepository(this.uid);

  static const _writeTimeout = Duration(milliseconds: 900);
  static const _subcollections = [
    'itinerary',
    'expenses',
    'checklist',
    'documents',
    'journal',
  ];

  final String uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(uid);
  _Col get _trips => _userDoc.collection('trips');
  _Col get _favorites => _userDoc.collection('favorites');
  _Col _sub(String tripId, String name) =>
      _trips.doc(tripId).collection(name);

  Future<void> _nonBlocking(Future<void> op) async {
    try {
      await op.timeout(_writeTimeout);
    } on TimeoutException {
      // Data sudah masuk ke cache lokal Firestore dan akan disinkronkan di latar belakang.
    }
  }

  /// Menyerap error permission-denied sesaat ketika proses signOut berlangsung.
  Stream<T> _guardAuthStream<T>(Stream<T> source, T emptyFallback) {
    return source.transform(
      StreamTransformer<T, T>.fromHandlers(
        handleData: (data, sink) => sink.add(data),
        handleError: (error, stackTrace, sink) {
          if (error is FirebaseException &&
              error.code == 'permission-denied') {
            sink.add(emptyFallback);
          } else {
            sink.addError(error, stackTrace);
          }
        },
      ),
    );
  }

  Future<String> _save(_Col col, String id, Map<String, dynamic> data) async {
    final docRef = id.isEmpty ? col.doc() : col.doc(id);
    await _nonBlocking(docRef.set(data));
    return docRef.id;
  }

  static String slugifyTemplateId(String title) {
    final slug = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'tpl_${slug.isEmpty ? 'item' : slug}';
  }

  // ---------- Trips ----------
  Stream<List<Trip>> watchTrips() => _guardAuthStream(
        _trips
            .orderBy('startDate')
            .snapshots()
            .map((s) => s.docs.map(Trip.fromDoc).toList()),
        const <Trip>[],
      );

  Stream<Trip?> watchTrip(String id) => _guardAuthStream(
        _trips
            .doc(id)
            .snapshots()
            .map((d) => d.exists ? Trip.fromDoc(d) : null),
        null,
      );

  Future<String> saveTrip(Trip trip) => _save(_trips, trip.id, trip.toMap());

  Future<void> deleteTrip(String id) async {
    final batch = _db.batch();
    for (final name in _subcollections) {
      try {
        final docs = await _sub(id, name)
            .get(const GetOptions(source: Source.serverAndCache))
            .timeout(const Duration(seconds: 2));
        for (final d in docs.docs) {
          batch.delete(d.reference);
        }
      } on TimeoutException {
        final cached =
            await _sub(id, name).get(const GetOptions(source: Source.cache));
        for (final d in cached.docs) {
          batch.delete(d.reference);
        }
      }
    }
    batch.delete(_trips.doc(id));
    await _nonBlocking(batch.commit());
  }

  /// Menghapus seluruh data Firestore milik user sebelum penghapusan akun.
  Future<void> deleteAllUserData() async {
    final tripSnap = await _trips.get();
    for (final t in tripSnap.docs) {
      await deleteTrip(t.id);
    }
    final favSnap = await _favorites.get();
    final batch = _db.batch();
    for (final f in favSnap.docs) {
      batch.delete(f.reference);
    }
    batch.delete(_userDoc);
    await _nonBlocking(batch.commit());
  }

  // ---------- Itinerary ----------
  Stream<List<ItineraryItem>> watchItinerary(String tripId) =>
      _guardAuthStream(
        _sub(tripId, 'itinerary')
            .orderBy('dateTime')
            .snapshots()
            .map((s) => s.docs.map(ItineraryItem.fromDoc).toList()),
        const <ItineraryItem>[],
      );

  Future<String> saveItinerary(String tripId, ItineraryItem item) =>
      _save(_sub(tripId, 'itinerary'), item.id, item.toMap());

  Future<void> addItineraryBatch(String tripId, List<ItineraryItem> items) {
    final batch = _db.batch();
    final col = _sub(tripId, 'itinerary');
    for (final item in items) {
      batch.set(col.doc(), item.toMap());
    }
    return _nonBlocking(batch.commit());
  }

  /// Mengganti seluruh kegiatan itinerary trip dalam satu batch atomik.
  Future<void> replaceAllItinerary(
      String tripId, List<ItineraryItem> items) async {
    final col = _sub(tripId, 'itinerary');
    QuerySnapshot<Map<String, dynamic>> existing;
    try {
      existing = await col
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 3));
    } on TimeoutException {
      existing = await col.get(const GetOptions(source: Source.cache));
    }
    final batch = _db.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    for (final item in items) {
      batch.set(col.doc(), item.toMap());
    }
    await _nonBlocking(batch.commit());
  }

  /// Memeriksa kuota harian AI pengguna di Firestore (`users/{uid}/usage/ai_itinerary`).
  /// Melempar `StateError('quota-exceeded')` bila sudah mencapai `maxPerDay`, atau
  /// `TimeoutException` / `FirebaseException` bila offline.
  Future<int> checkAiDailyQuota({int maxPerDay = 10}) async {
    final now = DateTime.now();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final ref = _userDoc.collection('usage').doc('ai_itinerary');
    final snap = await ref
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 6));
    final data = snap.data();
    final savedDate = data?['date'] as String? ?? '';
    final count = savedDate == todayKey ? ((data?['count'] as num?)?.toInt() ?? 0) : 0;
    if (count >= maxPerDay) {
      throw StateError('quota-exceeded');
    }
    return count;
  }

  /// Memantau sisa kuota pembuatan rencana AI hari ini secara langsung.
  Stream<int> watchAiRemainingQuota({int maxPerDay = 10}) {
    final ref = _userDoc.collection('usage').doc('ai_itinerary');
    return _guardAuthStream(
      ref.snapshots().map((snap) {
        final now = DateTime.now();
        final todayKey =
            '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final data = snap.data();
        final savedDate = data?['date'] as String? ?? '';
        final used = savedDate == todayKey
            ? ((data?['count'] as num?)?.toInt() ?? 0)
            : 0;
        return (maxPerDay - used).clamp(0, maxPerDay);
      }),
      maxPerDay,
    );
  }

  // ---------- Profil Default Pengguna (Kota Asal & Anggaran) ----------
  Stream<UserTravelDefaults> watchUserDefaults() => _guardAuthStream(
        _userDoc.snapshots().map(UserTravelDefaults.fromDoc),
        const UserTravelDefaults(),
      );

  Future<UserTravelDefaults> fetchUserDefaults() async {
    try {
      final snap = await _userDoc
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 3));
      return UserTravelDefaults.fromDoc(snap);
    } on TimeoutException {
      final cached = await _userDoc.get(const GetOptions(source: Source.cache));
      return UserTravelDefaults.fromDoc(cached);
    }
  }

  Future<void> saveUserDefaults(UserTravelDefaults defaults) => _nonBlocking(
        _userDoc.set(defaults.toMap(), SetOptions(merge: true)),
      );

  /// Menyimpan Trip + Itinerary + Checklist + Estimasi AI dalam SATU batch Firestore
  /// yang atomik. Jika gagal atau offline saat commit, tidak ada data setengah jadi.
  Future<String> saveAutoPlanAsTrip({
    required Trip trip,
    required List<ItineraryItem> itinerary,
    required List<String> checklistTitles,
  }) async {
    final tripRef = _trips.doc();
    final batch = _db.batch();
    batch.set(tripRef, trip.toMap());

    final itinCol = tripRef.collection('itinerary');
    for (final item in itinerary) {
      batch.set(itinCol.doc(), item.toMap());
    }

    final checkCol = tripRef.collection('checklist');
    final now = DateTime.now();
    for (var i = 0; i < checklistTitles.length; i++) {
      final clean = checklistTitles[i].trim();
      if (clean.isEmpty) continue;
      final itemRef = checkCol.doc();
      batch.set(
        itemRef,
        ChecklistItem(
          id: itemRef.id,
          title: clean,
          createdAt: now.add(Duration(milliseconds: i)),
        ).toMap(),
      );
    }

    await batch.commit().timeout(const Duration(seconds: 12));
    return tripRef.id;
  }

  /// Mencatat 1 penggunaan kuota AI harian setelah permintaan diproses.
  Future<void> incrementAiDailyQuota(int previousCount) async {
    final now = DateTime.now();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final ref = _userDoc.collection('usage').doc('ai_itinerary');
    await _nonBlocking(
      ref.set(
        {
          'date': todayKey,
          'count': previousCount + 1,
          'updatedAt': Timestamp.now(),
        },
        SetOptions(merge: true),
      ),
    );
  }

  Future<void> deleteItinerary(String tripId, String id) =>
      _nonBlocking(_sub(tripId, 'itinerary').doc(id).delete());

  // ---------- Expenses ----------
  Stream<List<Expense>> watchExpenses(String tripId) => _guardAuthStream(
        _sub(tripId, 'expenses')
            .orderBy('date', descending: true)
            .snapshots()
            .map((s) => s.docs.map(Expense.fromDoc).toList()),
        const <Expense>[],
      );

  Future<String> saveExpense(String tripId, Expense e) =>
      _save(_sub(tripId, 'expenses'), e.id, e.toMap());

  Future<void> deleteExpense(String tripId, String id) =>
      _nonBlocking(_sub(tripId, 'expenses').doc(id).delete());

  Future<Map<String, double>> fetchExpensesTotalByTrip(
      List<String> tripIds) async {
    final result = <String, double>{};
    await Future.wait(tripIds.map((id) async {
      try {
        final snap = await _sub(id, 'expenses')
            .get()
            .timeout(const Duration(seconds: 3));
        double sum = 0;
        for (final doc in snap.docs) {
          sum += (doc.data()['amount'] as num?)?.toDouble() ?? 0;
        }
        result[id] = sum;
      } on TimeoutException {
        final snap = await _sub(id, 'expenses')
            .get(const GetOptions(source: Source.cache));
        double sum = 0;
        for (final doc in snap.docs) {
          sum += (doc.data()['amount'] as num?)?.toDouble() ?? 0;
        }
        result[id] = sum;
      }
    }));
    return result;
  }

  // ---------- Checklist ----------
  Stream<List<ChecklistItem>> watchChecklist(String tripId) =>
      _guardAuthStream(
        _sub(tripId, 'checklist')
            .orderBy('createdAt')
            .snapshots()
            .map((s) => s.docs.map(ChecklistItem.fromDoc).toList()),
        const <ChecklistItem>[],
      );

  /// Menambahkan item checklist. Jika `deterministicIds = true` (untuk template),
  /// memakai ID tetap berbasis judul sehingga ketuk ganda tidak pernah membuat duplikat.
  Future<void> addChecklistItems(
    String tripId,
    List<String> titles, {
    bool deterministicIds = false,
  }) {
    final batch = _db.batch();
    final col = _sub(tripId, 'checklist');
    final now = DateTime.now();
    for (var i = 0; i < titles.length; i++) {
      final clean = titles[i].trim();
      if (clean.isEmpty) continue;
      final ref =
          deterministicIds ? col.doc(slugifyTemplateId(clean)) : col.doc();
      batch.set(
        ref,
        ChecklistItem(
          id: ref.id,
          title: clean,
          createdAt: now.add(Duration(milliseconds: i)),
        ).toMap(),
      );
    }
    return _nonBlocking(batch.commit());
  }

  Future<String> saveChecklistItem(String tripId, ChecklistItem item) =>
      _save(_sub(tripId, 'checklist'), item.id, item.toMap());

  Future<void> toggleChecklist(String tripId, String id, bool done) =>
      _nonBlocking(
          _sub(tripId, 'checklist').doc(id).set({'done': done}, SetOptions(merge: true)));

  Future<void> deleteChecklist(String tripId, String id) =>
      _nonBlocking(_sub(tripId, 'checklist').doc(id).delete());

  // ---------- Dokumen & Tiket ----------
  Stream<List<TripDocument>> watchDocuments(String tripId) =>
      _guardAuthStream(
        _sub(tripId, 'documents')
            .snapshots()
            .map((s) => s.docs.map(TripDocument.fromDoc).toList()),
        const <TripDocument>[],
      );

  Future<String> saveDocument(String tripId, TripDocument doc) =>
      _save(_sub(tripId, 'documents'), doc.id, doc.toMap());

  Future<void> deleteDocument(String tripId, String id) =>
      _nonBlocking(_sub(tripId, 'documents').doc(id).delete());

  // ---------- Jurnal Perjalanan ----------
  Stream<List<JournalEntry>> watchJournal(String tripId) => _guardAuthStream(
        _sub(tripId, 'journal')
            .orderBy('date')
            .snapshots()
            .map((s) => s.docs.map(JournalEntry.fromDoc).toList()),
        const <JournalEntry>[],
      );

  Future<String> saveJournal(String tripId, JournalEntry entry) =>
      _save(_sub(tripId, 'journal'), entry.id, entry.toMap());

  Future<void> deleteJournal(String tripId, String id) =>
      _nonBlocking(_sub(tripId, 'journal').doc(id).delete());

  // ---------- Favorit & Wishlist Destinasi ----------
  Stream<Set<String>> watchFavoriteIds() => _guardAuthStream(
        _favorites.snapshots().map((s) => s.docs.map((d) => d.id).toSet()),
        const <String>{},
      );

  Stream<Map<String, WishlistItem>> watchWishlist() => _guardAuthStream(
        _favorites.snapshots().map((s) => {
              for (final d in s.docs) d.id: WishlistItem.fromDoc(d),
            }),
        const <String, WishlistItem>{},
      );

  Future<void> setFavorite(String destinationId, bool favorite) =>
      _nonBlocking(
        favorite
            ? _favorites.doc(destinationId).set(
                  {'createdAt': Timestamp.now()},
                  SetOptions(merge: true),
                )
            : _favorites.doc(destinationId).delete(),
      );

  Future<void> saveWishlist(WishlistItem item) => _nonBlocking(
        _favorites.doc(item.destinationId).set(
              {
                'createdAt': Timestamp.now(),
                ...item.toMap(),
              },
              SetOptions(merge: true),
            ),
      );
}

extension RepoContext on BuildContext {
  TripRepository get repo => read<TripRepository?>()!;
}
