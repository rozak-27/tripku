import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/theme_controller.dart';
import 'services/trip_repository.dart';
import 'theme.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await initializeDateFormatting('id_ID');

  Object? initError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Aktifkan Firebase App Check bila diaktifkan lewat --dart-define=ENABLE_APP_CHECK=true
    // (mencegah token debug yang belum didaftarkan di Console memicu error 401).
    const enableAppCheck =
        bool.fromEnvironment('ENABLE_APP_CHECK', defaultValue: false);
    if (enableAppCheck) {
      try {
        const webSiteKey = String.fromEnvironment('APP_CHECK_WEB_SITE_KEY');
        if (!kIsWeb) {
          await FirebaseAppCheck.instance.activate(
            providerAndroid: kDebugMode
                ? const AndroidDebugProvider()
                : const AndroidPlayIntegrityProvider(),
            providerApple: kDebugMode
                ? const AppleDebugProvider()
                : const AppleAppAttestWithDeviceCheckFallbackProvider(),
          );
        } else if (webSiteKey.isNotEmpty) {
          await FirebaseAppCheck.instance.activate(
            providerWeb: ReCaptchaV3Provider(webSiteKey),
          );
        } else if (kDebugMode) {
          await FirebaseAppCheck.instance.activate(
            providerWeb: WebDebugProvider(),
          );
        }
      } catch (_) {
        // Jangan blokir startup bila App Check belum dikonfigurasi di Console.
      }
    }

    // Aktifkan cache offline di semua platform termasuk Web.
    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    } catch (_) {
      // Abaikan jika tab ganda di browser sudah mengunci IndexedDB.
    }
  } catch (e) {
    initError = e;
    FlutterNativeSplash.remove();
  }

  runApp(initError == null
      ? const TravelApp()
      : FirebaseSetupErrorApp(error: initError));
}

class TravelApp extends StatelessWidget {
  const TravelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeController()),
        ChangeNotifierProvider(create: (_) => AuthService()),
        ProxyProvider<AuthService, TripRepository?>(
          update: (_, auth, previous) {
            final uid = auth.user?.uid;
            if (uid == null) return null;
            if (previous != null && previous.uid == uid) return previous;
            return TripRepository(uid);
          },
        ),
      ],
      child: Consumer<ThemeController>(
        builder: (context, themeCtrl, _) => MaterialApp(
          title: 'Perencana Perjalanan',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeCtrl.mode,
          locale: const Locale('id', 'ID'),
          supportedLocales: const [
            Locale('id', 'ID'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const AuthGate(),
        ),
      ),
    );
  }
}

class FirebaseSetupErrorApp extends StatelessWidget {
  const FirebaseSetupErrorApp({super.key, required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Firebase belum dikonfigurasi',
                  style: TextStyle(fontSize: 22),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Jalankan perintah berikut di folder proyek:\n\n'
                  'dart pub global activate flutterfire_cli\n'
                  'dart pub global run flutterfire_cli:flutterfire configure',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text('$error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
