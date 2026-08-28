import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class _LedgerEntry {
  final DateTime date;
  final String type;
  final double debit;
  final double credit;

  _LedgerEntry({
    required this.date,
    required this.type,
    required this.debit,
    required this.credit,
  });
}

class SupplierStatementScreen extends StatefulWidget {
  final String supplierId;
  final String supplierName;

  const SupplierStatementScreen({
    super.key,
    required this.supplierId,
    required this.supplierName,
  });

  @override
  State<SupplierStatementScreen> createState() => _SupplierStatementScreenState();
}

class _SupplierStatementScreenState extends State<SupplierStatementScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('كشف حساب: ${widget.supplierName}'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildDateFilterBar(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('shipments')
                  .where('supplierId', isEqualTo: widget.supplierId)
                  .snapshots(),
              builder: (context, shipmentSnap) {
                if (!shipmentSnap.hasData) return const Center(child: CircularProgressIndicator());

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('supplier_payments')
                      .where('supplierId', isEqualTo: widget.supplierId)
                      .snapshots(),
                  builder: (context, paymentSnap) {
                    if (!paymentSnap.hasData) return const Center(child: CircularProgressIndicator());

                    final entries = <_LedgerEntry>[];

                    for (var doc in shipmentSnap.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final ts = data['createdAt'] as Timestamp?;
                      if (ts == null) continue;
                      final date = ts.toDate();
                      final total = (data['total'] ?? 0).toDouble();
                      final paidAtShipment = (data['paid'] ?? 0).toDouble();

                      entries.add(_LedgerEntry(
                        date: date,
                        type: 'استلام شحنة',
                        debit: total,
                        credit: 0,
                      ));

                      if (paidAtShipment > 0) {
                        entries.add(_LedgerEntry(
                          date: date,
                          type: 'دفعة (وقت الاستلام)',
                          debit: 0,
                          credit: paidAtShipment,
                        ));
                      }
                    }

                    for (var doc in paymentSnap.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final ts = data['createdAt'] as Timestamp?;
                      if (ts == null) continue;
                      entries.add(_LedgerEntry(
                        date: ts.toDate(),
                        type: 'تسديد دفعة',
                        debit: 0,
                        credit: (data['amount'] ?? 0).toDouble(),
                      ));
                    }

                    entries.sort((a, b) => a.date.compareTo(b.date));

                    final filtered = entries.where((e) {
                      if (_fromDate != null && e.date.isBefore(_fromDate!)) return false;
                      if (_toDate != null && e.date.isAfter(_toDate!.add(const Duration(days: 1)))) return false;
                      return true;
                    }).toList();

                    double runningBalance = 0;
                    for (var e in entries) {
                      if (_fromDate != null && e.date.isBefore(_fromDate!)) {
                        runningBalance += e.debit - e.credit;
                      }
                    }
                    final openingBalance = runningBalance;

                    double totalDebit = 0, totalCredit = 0;
                    final rows = <Map<String, dynamic>>[];
                    for (var e in filtered) {
                      runningBalance += e.debit - e.credit;
                      totalDebit += e.debit;
                      totalCredit += e.credit;
                      rows.add({'entry': e, 'balance': runningBalance});
                    }

                    return Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          color: const Color(0xFFF0FBFC),
                          child: Row(
                            children: [
                              Expanded(child: _summaryBox('الرصيد الافتتاحي', openingBalance, Colors.grey)),
                              const SizedBox(width: 8),
                              Expanded(child: _summaryBox('إجمالي مدين', totalDebit, Colors.blue)),
                              const SizedBox(width: 8),
                              Expanded(child: _summaryBox('إجمالي دائن', totalCredit, Colors.green)),
                              const SizedBox(width: 8),
                              Expanded(child: _summaryBox('المديونية الحالية', runningBalance, runningBalance > 0 ? Colors.red : Colors.green)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: rows.isEmpty
                              ? const Center(child: Text('لا توجد حركات في الفترة المحددة', style: TextStyle(color: Colors.grey)))
                              : ListView.builder(
                                  padding: const EdgeInsets.all(8),
                                  itemCount: rows.length,
                                  itemBuilder: (context, index) {
                                    final entry = rows[index]['entry'] as _LedgerEntry;
                                    final balance = rows[index]['balance'] as double;
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 6),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(entry.type, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                                  Text(
                                                    '${entry.date.year}-${entry.date.month.toString().padLeft(2, '0')}-${entry.date.day.toString().padLeft(2, '0')}',
                                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                children: [
                                                  if (entry.debit > 0)
                                                    Text('${entry.debit.toStringAsFixed(0)} م',
                                                        style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w500)),
                                                  if (entry.credit > 0)
                                                    Text('${entry.credit.toStringAsFixed(0)} د',
                                                        style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w500)),
                                                  Text(
                                                    'الرصيد: ${balance.toStringAsFixed(0)}',
                                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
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

  Widget _summaryBox(String label, double value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey), textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text('${value.toStringAsFixed(0)}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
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
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _fromDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _fromDate = picked);
              },
              icon: const Icon(Icons.calendar_today, size: 14),
              label: Text(_fromDate == null
                  ? 'من تاريخ'
                  : '${_fromDate!.year}-${_fromDate!.month.toString().padLeft(2, '0')}-${_fromDate!.day.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _toDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _toDate = picked);
              },
              icon: const Icon(Icons.calendar_today, size: 14),
              label: Text(_toDate == null
                  ? 'إلى تاريخ'
                  : '${_toDate!.year}-${_toDate!.month.toString().padLeft(2, '0')}-${_toDate!.day.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
          if (_fromDate != null || _toDate != null)
            IconButton(
              icon: const Icon(Icons.clear, size: 18, color: Colors.red),
              onPressed: () => setState(() {
                _fromDate = null;
                _toDate = null;
              }),
            ),
        ],
      ),
    );
  }
}