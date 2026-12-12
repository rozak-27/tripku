import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/widgets/logo_mark.dart';
import 'package:travel_planner/widgets/splash_tokens.dart';

/// Mengekspor aset PNG 1152x1152 langsung dari `LogoMarkPainter` yang sama
/// untuk dipakai oleh `flutter_native_splash` dan `flutter_launcher_icons`.
///
/// Jalankan dengan:
/// `flutter test tool/export_brand_assets_test.dart`
Future<void> _renderLogoPng({
  required String outPath,
  required Color logoColor,
  Color? backgroundColor,
  double insetRatio = 0.22,
  int pixelSize = 1152,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final fullSize = Size(pixelSize.toDouble(), pixelSize.toDouble());

  if (backgroundColor != null) {
    canvas.drawRect(
      Offset.zero & fullSize,
      Paint()..color = backgroundColor,
    );
  }

  final inset = pixelSize * insetRatio;
  final markSide = pixelSize - inset * 2;
  canvas.save();
  canvas.translate(inset, inset);
  LogoMarkPainter(color: logoColor).paint(canvas, Size(markSide, markSide));
  canvas.restore();

  final picture = recorder.endRecording();
  final image = await picture.toImage(pixelSize, pixelSize);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  if (byteData == null) {
    throw StateError('Gagal mengonversi gambar ke PNG: $outPath');
  }

  final file = File(outPath);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(byteData.buffer.asUint8List());
  image.dispose();
}

Future<void> _renderWordmarkPng({
  required String outPath,
  required Color color,
}) async {
  // Muat font Figtree-Bold.ttf yang dibundel agar hasil PNG identik dengan widget Flutter.
  final fontBytes = await File('assets/fonts/Figtree-Bold.ttf').readAsBytes();
  final loader = FontLoader(SplashTokens.wordmarkFontFamily)
    ..addFont(Future.value(ByteData.sublistView(fontBytes)));
  await loader.load();

  const scale = 3.0;
  final tp = TextPainter(
    text: TextSpan(
      text: SplashTokens.appWordmark,
      style: TextStyle(
        fontFamily: SplashTokens.wordmarkFontFamily,
        fontWeight: FontWeight.w700,
        fontSize: SplashTokens.wordmarkFontSize * scale,
        height: 1.1,
        letterSpacing: SplashTokens.wordmarkLetterSpacing * scale,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  final width = (tp.width + 48).ceil();
  final height = (tp.height + 24).ceil();

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  tp.paint(canvas, Offset((width - tp.width) / 2, (height - tp.height) / 2));

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  if (byteData == null) {
    throw StateError('Gagal mengonversi wordmark ke PNG: $outPath');
  }

  final file = File(outPath);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(byteData.buffer.asUint8List());
  image.dispose();
}

void main() {
  test('Ekspor PNG 1152x1152 dari LogoMarkPainter & wordmark Figtree Bold',
      () async {
    // 1. Transparan putih 1152x1152 dengan ruang aman adaptive icon & Android 12 (22% tiap sisi -> 56% tengah)
    await _renderLogoPng(
      outPath: 'assets/branding/logo_mark_white.png',
      logoColor: SplashTokens.onBrandBlue,
      insetRatio: 0.22,
    );

    // 2. Transparan biru #0B57D0 1152x1152 untuk latar terang
    await _renderLogoPng(
      outPath: 'assets/branding/logo_mark_blue.png',
      logoColor: SplashTokens.brandBlue,
      insetRatio: 0.10,
    );

    // 3. Ikon aplikasi solid #0B57D0 + LogoMark putih (ruang aman 20%)
    await _renderLogoPng(
      outPath: 'assets/branding/logo_icon_solid.png',
      logoColor: SplashTokens.onBrandBlue,
      backgroundColor: SplashTokens.brandBlue,
      insetRatio: 0.20,
    );
    await File('assets/branding/logo_icon_solid.png')
        .copy('assets/branding/logo.png');

    // 4. Wordmark putih "tripku" untuk branding bawah flutter_native_splash
    await _renderWordmarkPng(
      outPath: 'assets/branding/splash_wordmark_white.png',
      color: SplashTokens.onBrandBlue,
    );

    expect(File('assets/branding/logo_mark_white.png').existsSync(), isTrue);
    expect(File('assets/branding/logo_mark_blue.png').existsSync(), isTrue);
    expect(File('assets/branding/logo_icon_solid.png').existsSync(), isTrue);
    expect(File('assets/branding/splash_wordmark_white.png').existsSync(), isTrue);
  });
}
