import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

Future<void> printCreditListPdf(
  BuildContext context, {
  required List<Map<String, dynamic>> rows,
  DateTime? fromDate,
  DateTime? toDate,
}) async {
  final arabicFont = await PdfGoogleFonts.cairoRegular();
  final arabicBold = await PdfGoogleFonts.cairoBold();
  String fmtDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  final doc = pw.Document();

  doc.addPage(
    pw.MultiPage(
      theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicBold),
      build: (context) {
        return [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text('كشف المديونيات', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
                pw.SizedBox(height: 4),
                pw.Text(
                  'من ${fromDate != null ? fmtDate(fromDate) : "البداية"}  إلى ${toDate != null ? fmtDate(toDate) : "اليوم"}',
                  style: const pw.TextStyle(fontSize: 12),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 12),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  columnWidths: const {0: pw.FlexColumnWidth(2.5), 1: pw.FlexColumnWidth(1.5), 2: pw.FlexColumnWidth(1.5), 3: pw.FlexColumnWidth(1.5)},
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('العميل', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('فواتير الفترة', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('محصل الفترة', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('الدين الحالي', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                      ],
                    ),
                    ...rows.map((r) => pw.TableRow(children: [
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(r['name'], style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text((r['debitPeriod'] as double).toStringAsFixed(2), style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text((r['creditPeriod'] as double).toStringAsFixed(2), style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text((r['currentDebt'] as double).toStringAsFixed(2), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
                        ])),
                  ],
                ),
              ],
            ),
          ),
        ];
      },
    ),
  );

  await Printing.layoutPdf(onLayout: (format) async => doc.save());
}