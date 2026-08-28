import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

Future<void> printInvoicePdf(BuildContext context, Map<String, dynamic> data) async {
  final arabicFont = await PdfGoogleFonts.cairoRegular();
  final arabicBold = await PdfGoogleFonts.cairoBold();

  final items = (data['items'] as List?) ?? [];
  final repName = (data['createdBy'] ?? '').toString().split('@').first;
  final invoiceNumber = 'فاتورة رقم ${data['invoiceNumber']}';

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
              pw.Text('آيس كريم الياسمين', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
              pw.SizedBox(height: 4),
              pw.Text('المندوب: $repName', style: const pw.TextStyle(fontSize: 12), textAlign: pw.TextAlign.center),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(invoiceNumber, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('العميل: ${data['customerName'] ?? ''}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: const {
                  0: pw.FlexColumnWidth(3),
                  1: pw.FlexColumnWidth(1),
                  2: pw.FlexColumnWidth(1.5),
                  3: pw.FlexColumnWidth(1.5),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('الصنف', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('الكمية', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('السعر', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('الإجمالي', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    ],
                  ),
                  ...items.map((item) => pw.TableRow(
                        children: [
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${item['name']}')),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${item['quantity']}')),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${item['price']}')),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${item['total']}')),
                        ],
                      )),
                ],
              ),
              pw.SizedBox(height: 14),
              pw.Divider(),
              _pdfSummaryRow('الإجمالي', '${data['total']} ج.م', bold: true),
              _pdfSummaryRow('المدفوع نقدًا', '${data['paid']} ج.م', color: PdfColors.green),
              _pdfSummaryRow('المتبقي (آجل)', '${data['remaining']} ج.م', color: PdfColors.orange),
              pw.SizedBox(height: 20),
              pw.Center(child: pw.Text('شكرًا لتعاملكم معنا', style: const pw.TextStyle(fontSize: 12))),
            ],
          ),
        );
      },
    ),
  );

  await Printing.layoutPdf(onLayout: (format) async => doc.save());
}

pw.Widget _pdfSummaryRow(String label, String value, {bool bold = false, PdfColor? color}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(value, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color)),
      ],
    ),
  );
}