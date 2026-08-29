import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'create_invoice_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'invoice_pdf.dart';
import 'invoice_detail_screen.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('invoices').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final allDocs = snapshot.data!.docs;

          double totalToday = 0, collectedToday = 0, creditToday = 0;
          final now = DateTime.now();
          for (var doc in allDocs) {
            final data = doc.data() as Map<String, dynamic>;
            final ts = data['createdAt'] as Timestamp?;
            if (ts == null) continue;
            final date = ts.toDate();
            if (date.year == now.year && date.month == now.month && date.day == now.day) {
              totalToday += (data['total'] ?? 0).toDouble();
              collectedToday += (data['paid'] ?? 0).toDouble();
              creditToday += (data['remaining'] ?? 0).toDouble();
            }
          }

          final query = _searchController.text.trim();
          final docs = query.isEmpty
              ? allDocs
              : allDocs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['customerName'] ?? '').toString();
                  final invNum = (data['invoiceNumber'] ?? '').toString();
                  return name.contains(query) || invNum.contains(query);
                }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Row(
                  children: [
                    Expanded(child: _statCard('إجمالي اليوم', '${totalToday.toStringAsFixed(0)} ج.م', Colors.blue)),
                    const SizedBox(width: 8),
                    Expanded(child: _statCard('المحصل نقدًا', '${collectedToday.toStringAsFixed(0)} ج.م', Colors.green)),
                    const SizedBox(width: 8),
                    Expanded(child: _statCard('آجل اليوم', '${creditToday.toStringAsFixed(0)} ج.م', Colors.orange)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 18),
                    hintText: 'ابحث باسم العميل أو رقم الفاتورة...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? Center(
                        child: Text(
                          query.isEmpty ? 'لسه مفيش فواتير\nدوس + عشان تعمل أول فاتورة' : 'مفيش نتائج مطابقة',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final data = docs[index].data() as Map<String, dynamic>;
                          final remaining = (data['remaining'] ?? 0).toDouble();
                          final items = (data['items'] as List?) ?? [];
                          final ts = data['createdAt'] as Timestamp?;
                          final timeStr = ts != null
                              ? '${ts.toDate().hour.toString().padLeft(2, '0')}:${ts.toDate().minute.toString().padLeft(2, '0')}'
                              : '';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => InvoiceDetailScreen(docId: docs[index].id, data: data)),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: remaining > 0 ? Colors.orange.shade50 : Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(color: remaining > 0 ? Colors.orange : Colors.green),
                                          ),
                                          child: Text(
                                            remaining > 0 ? 'متبقي ${remaining.toStringAsFixed(0)} ج.م' : 'مسددة بالكامل',
                                            style: TextStyle(fontSize: 11, color: remaining > 0 ? Colors.orange.shade800 : Colors.green.shade800),
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text('$timeStr  INV-${data['invoiceNumber'].toString().padLeft(3, '0')}',
                                                style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                            if ((data['createdBy'] ?? '').toString().isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 2),
                                                child: Text('👤 ${(data['createdBy'] as String).split('@').first}',
                                                    style: const TextStyle(fontSize: 10, color: Colors.blueGrey)),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(data['customerName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                    if ((data['customerPhone'] ?? '').toString().isNotEmpty)
                                      Text(data['customerPhone'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    const SizedBox(height: 8),
                                    ...items.map((item) => Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 1),
                                          child: Text('${item['name']} × ${item['quantity']}', style: const TextStyle(fontSize: 12)),
                                        )),
                                    const Divider(),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('المدفوع: ${data['paid']} ج.م', style: const TextStyle(fontSize: 12, color: Colors.green)),
                                        Text('الإجمالي: ${data['total']} ج.م', style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                          onPressed: () {
                                            FirebaseFirestore.instance.collection('invoices').doc(docs[index].id).delete();
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.print, color: Colors.blueGrey, size: 20),
                                          onPressed: () => printInvoicePdf(context, data),
                                        ),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: () => _sendWhatsApp(context, data),
                                            icon: const Icon(Icons.chat, color: Colors.green, size: 18),
                                            label: const Text('واتساب', style: TextStyle(color: Colors.green, fontSize: 12)),
                                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.green)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0891B2),
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateInvoiceScreen()));
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('فاتورة جديدة', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  Future<void> _sendWhatsApp(BuildContext context, Map<String, dynamic> data) async {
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