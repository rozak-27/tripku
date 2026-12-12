import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService extends ChangeNotifier {
  AuthService() {
    _user = _auth.currentUser;
    // userChanges() memancarkan event saat sign-in, sign-out, MAUPUN updateDisplayName.
    _sub = _auth.userChanges().listen(
      (u) {
        _user = u;
        _isInitialized = true;
        notifyListeners();
      },
      onError: (_) {
        _isInitialized = true;
        notifyListeners();
      },
    );
    // Pengaman apabila stream belum memancarkan event pada kondisi ekstrem.
    _initFallbackTimer = Timer(const Duration(seconds: 2), () {
      if (!_isInitialized) {
        _isInitialized = true;
        notifyListeners();
      }
    });
  }

  static Future<void>? _googleInitFuture;
  static Future<void> _ensureGoogleInitialized() {
    return _googleInitFuture ??= GoogleSignIn.instance.initialize();
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final StreamSubscription<User?> _sub;
  Timer? _initFallbackTimer;
  User? _user;
  bool _isInitialized = false;

  User? get user => _user;
  bool get isInitialized => _isInitialized;

  static String normalizeName(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    return cleaned.isEmpty ? 'Traveler' : cleaned;
  }

  /// Jika `displayName` kosong, gunakan bagian depan `email` sebelum `@`.
  static String resolveDisplayName({String? displayName, String? email}) {
    final cleaned = (displayName ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isNotEmpty) return cleaned;
    final cleanEmail = (email ?? '').trim();
    if (cleanEmail.isNotEmpty) {
      final prefix = cleanEmail.split('@').first.trim();
      if (prefix.isNotEmpty) return prefix;
    }
    return 'Traveler';
  }

  /// Nama depan untuk sapaan di tab Perjalanan.
  static String extractFirstName({String? displayName, String? email}) {
    final full = resolveDisplayName(displayName: displayName, email: email);
    return full.split(' ').first;
  }

  String get safeDisplayName => resolveDisplayName(
        displayName: _user?.displayName,
        email: _user?.email,
      );

  String get firstName => extractFirstName(
        displayName: _user?.displayName,
        email: _user?.email,
      );

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

  Future<void> register(String name, String email, String password) async {
    final cleanName = normalizeName(name);
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await cred.user?.updateDisplayName(cleanName);
      await cred.user?.reload();
    } catch (_) {
      // Jangan gagalkan pendaftaran bila langkah kedua (set nama) terkendala jaringan.
    }
    _user = _auth.currentUser;
    notifyListeners();
  }

  /// Login dengan Google:
  /// - Web memakai popup Firebase Auth (`signInWithPopup`).
  /// - Mobile memakai `google_sign_in` v7 -> credential Firebase -> `signInWithCredential`.
  /// Mengembalikan `false` tanpa melempar error bila pengguna membatalkan dialog.
  Future<bool> signInWithGoogle() async {
    if (kIsWeb) {
      try {
        final provider = GoogleAuthProvider();
        final cred = await _auth.signInWithPopup(provider);
        _user = cred.user ?? _auth.currentUser;
        notifyListeners();
        return _user != null;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request' ||
            e.code == 'user-cancelled') {
          return false;
        }
        rethrow;
      }
    }

    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'google-missing-id-token',
          message: 'Token Google tidak tersedia.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final cred = await _auth.signInWithCredential(credential);
      _user = cred.user ?? _auth.currentUser;
      notifyListeners();
      return _user != null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return false;
      }
      rethrow;
    }
  }

  Future<void> updateName(String name) async {
    final cleanName = normalizeName(name);
    await _auth.currentUser?.updateDisplayName(cleanName);
    await _auth.currentUser?.reload();
    _user = _auth.currentUser;
    notifyListeners();
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  /// Keluar dari Firebase DAN Google, serta langsung melepas state user agar
  /// seluruh listener Firestore pada HomeShell otomatis dibatalkan seketika.
  Future<void> signOut() async {
    _user = null;
    notifyListeners();
    await _auth.signOut();
    if (!kIsWeb) {
      try {
        await _ensureGoogleInitialized();
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Abaikan bila sesi Google memang tidak aktif.
      }
    }
  }

  /// Menghapus seluruh data pengguna lalu menghapus akun Firebase Auth.
  Future<void> deleteAccount({
    String? passwordForReauth,
    Future<void> Function()? onDeleteUserData,
  }) async {
    final current = _auth.currentUser;
    if (current == null) return;

    if (passwordForReauth != null &&
        passwordForReauth.isNotEmpty &&
        (current.email?.isNotEmpty ?? false)) {
      final cred = EmailAuthProvider.credential(
        email: current.email!.trim(),
        password: passwordForReauth,
      );
      await current.reauthenticateWithCredential(cred);
    }

    if (onDeleteUserData != null) {
      await onDeleteUserData();
    }
    await current.delete();
    if (!kIsWeb) {
      try {
        await _ensureGoogleInitialized();
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  static String messageFor(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan metode masuk lain. Masuk dengan metode sebelumnya terlebih dahulu.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'operation-not-allowed':
        return 'Metode masuk ini (Google / Email) belum diaktifkan di Firebase Console (Authentication -> Sign-in method).';
      case 'unauthorized-domain':
        return 'Domain browser ini belum diizinkan di Firebase Auth. Gunakan http://localhost:8080 atau tambahkan domain di Firebase Console.';
      case 'popup-blocked':
        return 'Popup login diblokir oleh browser. Izinkan popup lalu coba lagi.';
      case 'google-missing-id-token':
        return 'Gagal memperoleh token Google. Periksa konfigurasi OAuth proyek.';
      case 'requires-recent-login':
        return 'Demi keamanan, silakan masuk ulang sebelum menghapus akun.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringanmu.';
      default:
        return 'Proses masuk gagal. Silakan coba beberapa saat lagi.';
    }
  }

  static String messageForError(Object error) {
    if (error is FirebaseAuthException) {
      return messageFor(error);
    }
    if (error is GoogleSignInException) {
      switch (error.code) {
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          return 'Konfigurasi Google Sign-In belum lengkap di Firebase Console.';
        case GoogleSignInExceptionCode.uiUnavailable:
          return 'Layanan Google Play tidak tersedia di perangkat ini.';
        case GoogleSignInExceptionCode.userMismatch:
          return 'Akun Google tidak sesuai dengan sesi aktif. Silakan keluar lalu coba lagi.';
        default:
          final desc = (error.description ?? '').toLowerCase();
          if (desc.contains('network') || desc.contains('internet')) {
            return 'Koneksi internet bermasalah. Periksa jaringanmu.';
          }
          return 'Gagal masuk dengan Google. Silakan coba lagi.';
      }
    }
    return 'Gagal memproses permintaan masuk. Periksa koneksi lalu coba lagi.';
  }

  @override
  void dispose() {
    _initFallbackTimer?.cancel();
    _sub.cancel();
    super.dispose();
  }
}
