import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'customer_statement_screen.dart';
import 'credit_list_pdf.dart';

const int kOverdueDays = 15;

class CreditListScreen extends StatefulWidget {
  const CreditListScreen({super.key});

  @override
  State<CreditListScreen> createState() => _CreditListScreenState();
}

class _CreditListScreenState extends State<CreditListScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  List<Map<String, dynamic>> _lastRows = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف المديونيات'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              printCreditListPdf(context, rows: _lastRows, fromDate: _fromDate, toDate: _toDate);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildDateFilterBar(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('customers').orderBy('name').snapshots(),
              builder: (context, customerSnap) {
                if (!customerSnap.hasData) return const Center(child: CircularProgressIndicator());
                final customerDocs = customerSnap.data!.docs;

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('invoices').snapshots(),
                  builder: (context, invSnap) {
                    if (!invSnap.hasData) return const Center(child: CircularProgressIndicator());

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('payments').snapshots(),
                      builder: (context, paySnap) {
                        if (!paySnap.hasData) return const Center(child: CircularProgressIndicator());

                        final Map<String, double> debitInPeriod = {};
                        final Map<String, double> creditInPeriod = {};
                        final Map<String, DateTime> lastActivity = {};

                        for (var doc in invSnap.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          final ts = data['createdAt'] as Timestamp?;
                          if (ts == null) continue;
                          final date = ts.toDate();
                          final cid = data['customerId'] as String?;
                          if (cid == null) continue;

                          if (lastActivity[cid] == null || date.isAfter(lastActivity[cid]!)) {
                            lastActivity[cid] = date;
                          }

                          if (_fromDate != null && date.isBefore(_fromDate!)) continue;
                          if (_toDate != null && date.isAfter(_toDate!.add(const Duration(days: 1)))) continue;
                          debitInPeriod[cid] = (debitInPeriod[cid] ?? 0) + (data['total'] ?? 0).toDouble();
                          final paidAtInvoice = (data['paid'] ?? 0).toDouble();
                          if (paidAtInvoice > 0) {
                            creditInPeriod[cid] = (creditInPeriod[cid] ?? 0) + paidAtInvoice;
                          }
                        }

                        for (var doc in paySnap.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          final ts = data['createdAt'] as Timestamp?;
                          if (ts == null) continue;
                          final date = ts.toDate();
                          final cid = data['customerId'] as String?;
                          if (cid == null) continue;

                          if (lastActivity[cid] == null || date.isAfter(lastActivity[cid]!)) {
                            lastActivity[cid] = date;
                          }

                          if (_fromDate != null && date.isBefore(_fromDate!)) continue;
                          if (_toDate != null && date.isAfter(_toDate!.add(const Duration(days: 1)))) continue;
                          creditInPeriod[cid] = (creditInPeriod[cid] ?? 0) + (data['amount'] ?? 0).toDouble();
                        }

                        final now = DateTime.now();
                        final rows = customerDocs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final last = lastActivity[doc.id];
                          final daysSince = last != null ? now.difference(last).inDays : null;
                          return {
                            'id': doc.id,
                            'name': data['name'] ?? '',
                            'currentDebt': (data['totalDebt'] ?? 0).toDouble(),
                            'debitPeriod': debitInPeriod[doc.id] ?? 0,
                            'creditPeriod': creditInPeriod[doc.id] ?? 0,
                            'daysSinceActivity': daysSince,
                          };
                        }).toList()
                          ..sort((a, b) => (b['currentDebt'] as double).compareTo(a['currentDebt'] as double));

                        _lastRows = rows;

                        final overdueRows = rows.where((r) {
                          final debt = r['currentDebt'] as double;
                          final days = r['daysSinceActivity'] as int?;
                          return debt > 0 && (days == null || days >= kOverdueDays);
                        }).toList();

                        double totalDebt = 0, totalDebitPeriod = 0, totalCreditPeriod = 0;
                        for (var r in rows) {
                          totalDebt += r['currentDebt'] as double;
                          totalDebitPeriod += r['debitPeriod'] as double;
                          totalCreditPeriod += r['creditPeriod'] as double;
                        }

                        return ListView(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              color: const Color(0xFFF0FBFC),
                              child: Row(
                                children: [
                                  Expanded(child: _summaryBox('إجمالي الديون الآن', totalDebt, Colors.red)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _summaryBox('فواتير الفترة', totalDebitPeriod, Colors.blue)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _summaryBox('محصل الفترة', totalCreditPeriod, Colors.green)),
                                ],
                              ),
                            ),
                            if (overdueRows.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.warning_amber, color: Colors.red, size: 18),
                                    const SizedBox(width: 6),
                                    Text('متأخرين في السداد (أكتر من $kOverdueDays يوم)',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red)),
                                  ],
                                ),
                              ),
                              ...overdueRows.map((r) => _customerCard(context, r, urgent: true)),
                              const Padding(
                                padding: EdgeInsets.fromLTRB(12, 16, 12, 8),
                                child: Text('باقي العملاء', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                              ),
                            ],
                            if (rows.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(child: Text('لسه مفيش عملاء مسجلين', style: TextStyle(color: Colors.grey))),
                              )
                            else
                              ...rows.where((r) => !overdueRows.contains(r)).map((r) => _customerCard(context, r, urgent: false)),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _customerCard(BuildContext context, Map<String, dynamic> r, {required bool urgent}) {
    final debt = r['currentDebt'] as double;
    final days = r['daysSinceActivity'] as int?;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      color: urgent ? Colors.red.shade50 : null,
      child: ListTile(
        title: Text(r['name'], style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(
          urgent
              ? (days != null ? 'من غير سداد من $days يوم' : 'لسه ملوش أي سداد مسجل')
              : 'فواتير الفترة: ${(r['debitPeriod'] as double).toStringAsFixed(0)}  •  محصل الفترة: ${(r['creditPeriod'] as double).toStringAsFixed(0)}',
          style: TextStyle(fontSize: 11, color: urgent ? Colors.red.shade700 : null),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: debt > 0 ? Colors.red.shade50 : Colors.green.shade50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: debt > 0 ? Colors.red : Colors.green),
          ),
          child: Text(
            debt > 0 ? '${debt.toStringAsFixed(0)} ج.م' : 'خالص',
            style: TextStyle(fontSize: 12, color: debt > 0 ? Colors.red.shade800 : Colors.green.shade800),
          ),
        ),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerStatementScreen(customerId: r['id'], customerName: r['name'])));
        },
      ),
    );
  }

  Widget _summaryBox(String label, double value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey), textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text(value.toStringAsFixed(0), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildDateFilterBar() {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(context: context, initialDate: _fromDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (picked != null) setState(() => _fromDate = picked);
              },
              icon: const Icon(Icons.calendar_today, size: 14),
              label: Text(_fromDate == null ? 'من تاريخ' : '${_fromDate!.year}-${_fromDate!.month.toString().padLeft(2, '0')}-${_fromDate!.day.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(context: context, initialDate: _toDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (picked != null) setState(() => _toDate = picked);
              },
              icon: const Icon(Icons.calendar_today, size: 14),
              label: Text(_toDate == null ? 'إلى تاريخ' : '${_toDate!.year}-${_toDate!.month.toString().padLeft(2, '0')}-${_toDate!.day.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 12)),
            ),
          ),
          if (_fromDate != null || _toDate != null)
            IconButton(icon: const Icon(Icons.clear, size: 18, color: Colors.red), onPressed: () => setState(() { _fromDate = null; _toDate = null; })),
        ],
      ),
    );
  }
}