import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'invoice_pdf.dart';
import 'create_invoice_screen.dart';

class InvoiceDetailScreen extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;

  const InvoiceDetailScreen({super.key, required this.docId, required this.data});

  @override
  Widget build(BuildContext context) {
    final items = (data['items'] as List?) ?? [];
    final remaining = (data['remaining'] ?? 0).toDouble();
    final ts = data['createdAt'] as Timestamp?;
    final date = ts?.toDate();
    final dateStr = date != null
        ? '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'
        : '';
    final timeStr = date != null
        ? '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'
        : '';
    final repName = (data['createdBy'] ?? '').toString().split('@').first;

    return Scaffold(
      appBar: AppBar(
        title: Text('INV-${data['invoiceNumber'].toString().padLeft(3, '0')}'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
        actions: [
                  actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CreateInvoiceScreen(editDocId: docId, editData: data)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => printInvoicePdf(context, data),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('بيانات الفاتورة', style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 10),
                  _infoRow(Icons.calendar_today, 'التاريخ', dateStr),
                  _infoRow(Icons.access_time, 'الساعة', timeStr),
                  _infoRow(Icons.person_outline, 'المندوب', repName),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: remaining > 0 ? Colors.orange.shade50 : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: remaining > 0 ? Colors.orange : Colors.green),
                          ),
                          child: Text(
                            remaining > 0 ? 'متبقي ${remaining.toStringAsFixed(0)} ج.م' : 'مسددة بالكامل',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: remaining > 0 ? Colors.orange.shade800 : Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('بيانات العميل', style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 10),
                  _infoRow(Icons.store, 'الاسم', data['customerName'] ?? ''),
                  if ((data['customerPhone'] ?? '').toString().isNotEmpty)
                    _infoRow(Icons.phone, 'الهاتف', data['customerPhone']),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الأصناف', style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade200),
                    columnWidths: const {
                      0: FlexColumnWidth(3),
                      1: FlexColumnWidth(1),
                      2: FlexColumnWidth(1.3),
                      3: FlexColumnWidth(1.3),
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: Colors.grey.shade100),
                        children: const [
                          Padding(padding: EdgeInsets.all(6), child: Text('الصنف', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(6), child: Text('كمية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(6), child: Text('سعر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(6), child: Text('إجمالي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        ],
                      ),
                      ...items.map((item) => TableRow(
                            children: [
                              Padding(padding: const EdgeInsets.all(6), child: Text('${item['name']}', style: const TextStyle(fontSize: 12))),
                              Padding(padding: const EdgeInsets.all(6), child: Text('${item['quantity']}', style: const TextStyle(fontSize: 12))),
                              Padding(padding: const EdgeInsets.all(6), child: Text('${item['price']}', style: const TextStyle(fontSize: 12))),
                              Padding(padding: const EdgeInsets.all(6), child: Text('${item['total']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
                            ],
                          )),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الحساب', style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 10),
                  _summaryRow('الإجمالي قبل الخصم', data['subtotal']),
                  _summaryRow('الخصم', data['discountAmount']),
                  _summaryRow('الصافي', data['total'], bold: true),
                  const Divider(),
                  _summaryRow('المدفوع', data['paid'], color: Colors.green),
                  _summaryRow('المتبقي (آجل)', data['remaining'], color: remaining > 0 ? Colors.orange : Colors.green, bold: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _sendWhatsApp(context),
                  icon: const Icon(Icons.chat, color: Colors.green),
                  label: const Text('واتساب', style: TextStyle(color: Colors.green)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.green)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('حذف الفاتورة'),
                        content: const Text('متأكد عايز تحذف الفاتورة دي؟'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
                          TextButton(
                            onPressed: () {
                              FirebaseFirestore.instance.collection('invoices').doc(docId).delete();
                              Navigator.pop(context);
                              Navigator.pop(context);
                            },
                            child: const Text('حذف', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('حذف', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(fontSize: 13, color: Colors.grey)),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, dynamic value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: bold ? 14 : 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(
            '${value ?? 0} ج.م',
            style: TextStyle(fontSize: bold ? 15 : 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal, color: color),
          ),
        ],
      ),
    );
  }

  Future<void> _sendWhatsApp(BuildContext context) async {
    String phone = (data['customerPhone'] ?? '').toString().trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مفيش رقم موبايل مسجل للعميل ده')));
      return;
    }
    phone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.startsWith('0')) phone = phone.substring(1);
    if (!phone.startsWith('20')) phone = '20$phone';

    final items = (data['items'] as List?) ?? [];
    final itemsText = items.map((i) => '- ${i['name']} × ${i['quantity']} = ${i['total']} ج.م').join('\n');
    final remaining = (data['remaining'] ?? 0).toDouble();

    final message = '''
فاتورة رقم INV-${data['invoiceNumber'].toString().padLeft(3, '0')}
العميل: ${data['customerName']}

$itemsText

الإجمالي: ${data['total']} ج.م
المدفوع: ${data['paid']} ج.م
${remaining > 0 ? 'المتبقي (آجل): ${remaining.toStringAsFixed(0)} ج.م' : 'الحساب مسدد بالكامل ✅'}

شكرًا لتعاملكم معنا 🙏
''';

    final url = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مش قادر أفتح واتساب')));
      }
    }
  }
}