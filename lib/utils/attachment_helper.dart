import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;

class PickedAttachment {
  const PickedAttachment({
    required this.name,
    required this.mime,
    required this.base64Data,
    required this.sizeBytes,
  });

  final String name;
  final String mime;
  final String base64Data;
  final int sizeBytes;
}

class AttachmentHelper {
  static const int maxRawBytes = 500 * 1024; // ~500 KB agar aman di dokumen Firestore (1 MB)

  static Future<PickedAttachment?> pickDocumentOrImage({
    bool imagesOnly = false,
  }) async {
    final files = await FilePicker.pickFiles(
      type: imagesOnly ? FileType.image : FileType.custom,
      allowedExtensions:
          imagesOnly ? null : const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (files.isEmpty) return null;

    final file = files.first;
    Uint8List bytes = await file.xFile.readAsBytes();

    final ext = (file.extension ?? '').toLowerCase();
    final isPdf = ext == 'pdf';
    String mime = isPdf ? 'application/pdf' : 'image/jpeg';
    String outName = file.name;

    // Jika gambar cukup besar, perkecil otomatis agar muat di Firestore Spark Plan & cepat offline.
    if (!isPdf && bytes.lengthInBytes > 260 * 1024) {
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        final resized = decoded.width > 1000
            ? img.copyResize(decoded, width: 1000)
            : decoded;
        bytes = Uint8List.fromList(img.encodeJpg(resized, quality: 72));
        mime = 'image/jpeg';
        if (!outName.toLowerCase().endsWith('.jpg') &&
            !outName.toLowerCase().endsWith('.jpeg')) {
          outName = '$outName.jpg';
        }
      }
    } else if (!isPdf) {
      mime = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
    }

    if (bytes.lengthInBytes > maxRawBytes) {
      throw Exception(
        'Ukuran file terlalu besar (${(bytes.lengthInBytes / 1024).round()} KB). '
        'Maksimal ~500 KB untuk penyimpanan cloud gratis, atau tempelkan link Google Drive di kolom URL.',
      );
    }

    return PickedAttachment(
      name: outName,
      mime: mime,
      base64Data: base64Encode(bytes),
      sizeBytes: bytes.lengthInBytes,
    );
  }
}
