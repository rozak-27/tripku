import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/trip.dart';
import '../models/trip_items.dart';
import '../utils/categories.dart';
import '../utils/format.dart';
import 'split_bill_service.dart';

class PdfExportService {
  /// Menghapus karakter emoji/non-Latin1 agar font standar PDF tidak menampilkan kotak kosong.
  static String _clean(String input) {
    return input
        .replaceAll('–', '-')
        .replaceAll('•', '|')
        .replaceAll(RegExp(r'[^\x00-\x7F\u00A0-\u00FF]'), '')
        .trim();
  }

  static Future<void> exportAndShareTrip({
    required Trip trip,
    required List<ItineraryItem> itinerary,
    required List<Expense> expenses,
    required List<ChecklistItem> checklist,
  }) async {
    final doc = pw.Document(title: _clean(trip.title), author: 'TripKu');
    final timeFmt = DateFormat('HH:mm');
    final spent = expenses.fold<double>(0, (s, e) => s + e.amount);
    final splitReport = SplitBillService.calculate(
      participants: trip.effectiveParticipants,
      expenses: expenses,
    );

    final byDay = <DateTime, List<ItineraryItem>>{};
    for (final i in itinerary) {
      byDay.putIfAbsent(dateOnly(i.dateTime), () => []).add(i);
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColors.teal700,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  _clean(trip.title),
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${_clean(trip.destination)}  |  ${_clean(fmtRange(trip.startDate, trip.endDate))} (${trip.durationDays} hari)',
                  style: const pw.TextStyle(
                      color: PdfColors.white, fontSize: 11),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Peserta (${trip.travelers} orang): ${_clean(trip.effectiveParticipants.join(', '))}',
                  style: const pw.TextStyle(
                      color: PdfColors.teal100, fontSize: 10),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Ringkasan Anggaran
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _statCol('Anggaran Total',
                    trip.budget > 0 ? rupiah(trip.budget) : '-'),
                _statCol('Total Pengeluaran', rupiah(spent)),
                _statCol(
                  'Sisa Anggaran',
                  trip.budget > 0 ? rupiah(trip.budget - spent) : '-',
                ),
              ],
            ),
          ),

          if (trip.notes.trim().isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('Catatan: ${_clean(trip.notes)}',
                style: const pw.TextStyle(fontSize: 10)),
          ],

          pw.SizedBox(height: 18),
          pw.Text('Jadwal Itinerary Harian',
              style:
                  pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
          pw.Divider(color: PdfColors.teal700),

          for (var d = 0; d < trip.days.length; d++) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Hari ${d + 1} - ${_clean(fmtDay(trip.days[d]))}',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.teal900,
              ),
            ),
            pw.SizedBox(height: 4),
            if ((byDay[trip.days[d]] ?? const []).isEmpty)
              pw.Text('  Belum ada jadwal.',
                  style: const pw.TextStyle(
                      fontSize: 10, color: PdfColors.grey600))
            else
              pw.TableHelper.fromTextArray(
                cellAlignment: pw.Alignment.centerLeft,
                headerStyle: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, fontSize: 9),
                cellStyle: const pw.TextStyle(fontSize: 9),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                columnWidths: {
                  0: const pw.FixedColumnWidth(45),
                  1: const pw.FlexColumnWidth(2.2),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.8),
                },
                headers: const ['Jam', 'Kegiatan', 'Lokasi', 'Catatan'],
                data: [
                  for (final item in byDay[trip.days[d]]!)
                    [
                      timeFmt.format(item.dateTime),
                      '${_clean(item.title)} (${categoryOf(itineraryCategories, item.category).label})',
                      _clean(item.location),
                      _clean(item.notes),
                    ],
                ],
              ),
          ],

          if (splitReport.settlements.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text('Rekap Patungan (Split Bill)',
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Divider(color: PdfColors.teal700),
            for (final s in splitReport.settlements)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Text(
                  '- ${_clean(s.from)} membayar ke ${_clean(s.to)}: ${rupiah(s.amount)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
          ],

          if (checklist.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text('Checklist Barang Bawaan',
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Divider(color: PdfColors.teal700),
            pw.Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (final c in checklist)
                  pw.Text(
                    '[${c.done ? 'x' : ' '}] ${_clean(c.title)}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    final safeName = _clean(trip.title)
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .toLowerCase();
    await Printing.layoutPdf(
      name: 'itinerary_${safeName.isEmpty ? 'tripku' : safeName}.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  static pw.Widget _statCol(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text(value,
            style:
                pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }
}
