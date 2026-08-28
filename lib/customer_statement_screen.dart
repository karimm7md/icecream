import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'statement_pdf.dart';
import 'invoice_detail_screen.dart';

class _LedgerEntry {
  final DateTime date;
  final String type;
  final String refNumber;
  final double debit;
  final double credit;
  final String? invoiceDocId;
  final Map<String, dynamic>? invoiceData;

  _LedgerEntry({
    required this.date,
    required this.type,
    required this.refNumber,
    required this.debit,
    required this.credit,
    this.invoiceDocId,
    this.invoiceData,
  });
}

class CustomerStatementScreen extends StatefulWidget {
  final String customerId;
  final String customerName;

  const CustomerStatementScreen({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  @override
  State<CustomerStatementScreen> createState() => _CustomerStatementScreenState();
}

class _CustomerStatementScreenState extends State<CustomerStatementScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _lastRows = [];
  double _lastOpening = 0;
  double _lastTotalDebit = 0;
  double _lastTotalCredit = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('كشف حساب: ${widget.customerName}'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              printStatementPdf(
                context,
                name: widget.customerName,
                rows: _lastRows,
                openingBalance: _lastOpening,
                totalDebit: _lastTotalDebit,
                totalCredit: _lastTotalCredit,
                fromDate: _fromDate,
                toDate: _toDate,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('invoices')
                  .where('customerId', isEqualTo: widget.customerId)
                  .snapshots(),
              builder: (context, invoiceSnap) {
                if (invoiceSnap.hasError) {
                  return Center(child: Text('خطأ: ${invoiceSnap.error}'));
                }
                if (!invoiceSnap.hasData) return const Center(child: CircularProgressIndicator());

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('payments')
                      .where('customerId', isEqualTo: widget.customerId)
                      .snapshots(),
                  builder: (context, paymentSnap) {
                    if (!paymentSnap.hasData) return const Center(child: CircularProgressIndicator());

                    final invoiceDocs = invoiceSnap.data!.docs;
                    final paymentDocs = paymentSnap.data!.docs;

                    final allEntries = <_LedgerEntry>[];

                    for (var doc in invoiceDocs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final ts = data['createdAt'] as Timestamp?;
                      if (ts == null) continue;
                      final date = ts.toDate();
                      final invoiceNumber = data['invoiceNumber']?.toString() ?? '';
                      final total = (data['total'] ?? 0).toDouble();
                      final paidAtInvoice = (data['paid'] ?? 0).toDouble();

                      allEntries.add(_LedgerEntry(
                        date: date,
                        type: 'فاتورة مبيعات',
                        refNumber: invoiceNumber,
                        debit: total,
                        credit: 0,
                        invoiceDocId: doc.id,
                        invoiceData: data,
                      ));

                      if (paidAtInvoice > 0) {
                        allEntries.add(_LedgerEntry(
                          date: date,
                          type: 'مدفوع (وقت الفاتورة)',
                          refNumber: invoiceNumber,
                          debit: 0,
                          credit: paidAtInvoice,
                          invoiceDocId: doc.id,
                          invoiceData: data,
                        ));
                      }
                    }

                    for (var doc in paymentDocs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final ts = data['createdAt'] as Timestamp?;
                      if (ts == null) continue;
                      allEntries.add(_LedgerEntry(
                        date: ts.toDate(),
                        type: 'مدفوع',
                        refNumber: '',
                        debit: 0,
                        credit: (data['amount'] ?? 0).toDouble(),
                      ));
                    }

                    allEntries.sort((a, b) => a.date.compareTo(b.date));

                    double overallBalance = 0;
                    for (var e in allEntries) {
                      overallBalance += e.debit - e.credit;
                    }

                    double openingBalance = 0;
                    for (var e in allEntries) {
                      if (_fromDate != null && e.date.isBefore(_fromDate!)) {
                        openingBalance += e.debit - e.credit;
                      }
                    }

                    final periodEntries = allEntries.where((e) {
                      if (_fromDate != null && e.date.isBefore(_fromDate!)) return false;
                      if (_toDate != null && e.date.isAfter(_toDate!.add(const Duration(days: 1)))) return false;
                      return true;
                    }).toList();

                    double runningBalance = openingBalance;
                    double totalDebit = 0, totalCredit = 0;
                    final rows = <Map<String, dynamic>>[];
                    for (var e in periodEntries) {
                      runningBalance += e.debit - e.credit;
                      totalDebit += e.debit;
                      totalCredit += e.credit;
                      rows.add({'entry': e, 'balance': runningBalance});
                    }

                    final searchQuery = _searchController.text.trim();
                    final displayRows = searchQuery.isEmpty
                        ? rows
                        : rows.where((r) {
                            final e = r['entry'] as _LedgerEntry;
                            return e.refNumber.contains(searchQuery);
                          }).toList();

                    _lastRows = rows;
                    _lastOpening = openingBalance;
                    _lastTotalDebit = totalDebit;
                    _lastTotalCredit = totalCredit;

                    return Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          color: const Color(0xFFF0FBFC),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: _summaryBox('الرصيد الحالي', overallBalance, overallBalance > 0 ? Colors.orange : Colors.green)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _summaryBox('الرصيد السابق', openingBalance, Colors.grey)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(child: _summaryBox('إجمالي مدين', totalDebit, Colors.blue)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _summaryBox('إجمالي دائن', totalCredit, Colors.green)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _summaryBox('صافي الحركة', totalDebit - totalCredit, Colors.purple)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'عدد الفواتير: ${invoiceDocs.length}  •  عدد الدفعات: ${paymentDocs.length}',
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: displayRows.isEmpty
                              ? Center(
                                  child: Text(
                                    invoiceDocs.isEmpty && paymentDocs.isEmpty
                                        ? 'مفيش أي فواتير أو دفعات مسجلة لهذا العميل لسه'
                                        : 'لا توجد حركات مطابقة',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.all(8),
                                  itemCount: displayRows.length,
                                  itemBuilder: (context, index) {
                                    final entry = displayRows[index]['entry'] as _LedgerEntry;
                                    final balance = displayRows[index]['balance'] as double;
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 6),
                                      child: InkWell(
                                        onTap: entry.invoiceDocId != null
                                            ? () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => InvoiceDetailScreen(
                                                      docId: entry.invoiceDocId!,
                                                      data: entry.invoiceData!,
                                                    ),
                                                  ),
                                                );
                                              }
                                            : null,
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
                                                      '${entry.date.year}-${entry.date.month.toString().padLeft(2, '0')}-${entry.date.day.toString().padLeft(2, '0')}  '
                                                      '${entry.date.hour.toString().padLeft(2, '0')}:${entry.date.minute.toString().padLeft(2, '0')}'
                                                      '${entry.refNumber.isNotEmpty ? '  •  رقم ${entry.refNumber}' : ''}',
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
                                                      Text('${entry.debit.toStringAsFixed(2)} م',
                                                          style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w500)),
                                                    if (entry.credit > 0)
                                                      Text('${entry.credit.toStringAsFixed(2)} د',
                                                          style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w500)),
                                                    Text('الرصيد: ${balance.toStringAsFixed(2)}',
                                                        style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                                  ],
                                                ),
                                              ),
                                              if (entry.invoiceDocId != null)
                                                const Icon(Icons.chevron_left, color: Colors.grey, size: 18),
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
        Text(value.toStringAsFixed(0), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Column(
        children: [
          Row(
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
                  label: Text(
                    _fromDate == null
                        ? 'من تاريخ'
                        : '${_fromDate!.year}-${_fromDate!.month.toString().padLeft(2, '0')}-${_fromDate!.day.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 12),
                  ),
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
                  label: Text(
                    _toDate == null
                        ? 'إلى تاريخ'
                        : '${_toDate!.year}-${_toDate!.month.toString().padLeft(2, '0')}-${_toDate!.day.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 12),
                  ),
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
          const SizedBox(height: 6),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, size: 18),
              hintText: 'ابحث برقم الفاتورة...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}