import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

Future<void> printStatementPdf(
  BuildContext context, {
  required String name,
  required List<Map<String, dynamic>> rows,
  required double openingBalance,
  required double totalDebit,
  required double totalCredit,
  DateTime? fromDate,
  DateTime? toDate,
}) async {
  final arabicFont = await PdfGoogleFonts.cairoRegular();
  final arabicBold = await PdfGoogleFonts.cairoBold();

  String fmtDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  final doc = pw.Document();
  final currentBalance = rows.isNotEmpty ? rows.last['balance'] as double : openingBalance;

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
                pw.Text('كشف حساب: $name', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
                pw.SizedBox(height: 4),
                pw.Text(
                  'من ${fromDate != null ? fmtDate(fromDate) : "البداية"}  إلى ${toDate != null ? fmtDate(toDate) : "اليوم"}',
                  style: const pw.TextStyle(fontSize: 12),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 12),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('الرصيد السابق: ${openingBalance.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('إجمالي مدين: ${totalDebit.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('إجمالي دائن: ${totalCredit.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('الرصيد الحالي: ${currentBalance.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(1.5),
                    1: pw.FlexColumnWidth(2),
                    2: pw.FlexColumnWidth(1.5),
                    3: pw.FlexColumnWidth(1.3),
                    4: pw.FlexColumnWidth(1.3),
                    5: pw.FlexColumnWidth(1.5),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('التاريخ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('نوع العملية', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('رقم', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('مدين', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('دائن', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('الرصيد', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                      ],
                    ),
                    ...rows.map((r) {
                      final entry = r['entry'];
                      final balance = r['balance'] as double;
                      return pw.TableRow(
                        children: [
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(fmtDate(entry.date), style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(entry.type, style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(entry.refNumber, style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(entry.debit > 0 ? entry.debit.toStringAsFixed(2) : '', style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(entry.credit > 0 ? entry.credit.toStringAsFixed(2) : '', style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(balance.toStringAsFixed(2), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
                        ],
                      );
                    }),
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