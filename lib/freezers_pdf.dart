import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

Future<void> printFreezerPdf(BuildContext context, Map<String, dynamic> data) async {
  final arabicFont = await PdfGoogleFonts.cairoRegular();
  final arabicBold = await PdfGoogleFonts.cairoBold();
  final doc = pw.Document();

  doc.addPage(
    pw.Page(
      theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicBold),
      build: (context) {
        return pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text('بيانات التلاجة رقم ${data['freezerNumber']}', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
              pw.SizedBox(height: 16),
              pw.Divider(),
              _pdfRow('العميل', data['customerName'] ?? ''),
              if ((data['customerPhone'] ?? '').toString().isNotEmpty) _pdfRow('التليفون', data['customerPhone']),
              if ((data['area'] ?? '').toString().isNotEmpty) _pdfRow('المنطقة', data['area']),
              if ((data['address'] ?? '').toString().isNotEmpty) _pdfRow('العنوان', data['address']),
              if (data['latitude'] != null) _pdfRow('الموقع (GPS)', '${data['latitude']}, ${data['longitude']}'),
              if ((data['notes'] ?? '').toString().isNotEmpty) _pdfRow('ملاحظات', data['notes']),
            ],
          ),
        );
      },
    ),
  );

  await Printing.layoutPdf(onLayout: (format) async => doc.save());
}

Future<void> printAllFreezersPdf(BuildContext context, List<Map<String, dynamic>> rows) async {
  final arabicFont = await PdfGoogleFonts.cairoRegular();
  final arabicBold = await PdfGoogleFonts.cairoBold();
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
                pw.Text('تقرير التلاجات', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
                pw.SizedBox(height: 4),
                pw.Text('إجمالي عدد التلاجات: ${rows.length}', style: const pw.TextStyle(fontSize: 12), textAlign: pw.TextAlign.center),
                pw.SizedBox(height: 12),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  columnWidths: const {0: pw.FlexColumnWidth(0.7), 1: pw.FlexColumnWidth(2), 2: pw.FlexColumnWidth(2), 3: pw.FlexColumnWidth(2)},
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('رقم', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('العميل', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('المنطقة', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('التليفون', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                      ],
                    ),
                    ...rows.map((r) => pw.TableRow(children: [
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${r['freezerNumber']}', style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${r['customerName'] ?? ''}', style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${r['area'] ?? ''}', style: const pw.TextStyle(fontSize: 9))),
                          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${r['customerPhone'] ?? ''}', style: const pw.TextStyle(fontSize: 9))),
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

pw.Widget _pdfRow(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      ],
    ),
  );
}