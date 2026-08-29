import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> exportBackup() async {
  final collections = [
    'products',
    'customers',
    'suppliers',
    'reps',
    'invoices',
    'payments',
    'supplier_payments',
    'shipments',
    'expenses',
  ];

  final backupData = <String, dynamic>{};

  for (final collectionName in collections) {
    final snapshot = await FirebaseFirestore.instance.collection(collectionName).get();
    backupData[collectionName] = snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data.forEach((key, value) {
        if (value is Timestamp) {
          data[key] = value.toDate().toIso8601String();
        }
      });
      return {'id': doc.id, ...data};
    }).toList();
  }

  final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);

  final dir = await getTemporaryDirectory();
  final now = DateTime.now();
  final fileName = 'backup_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.json';
  final file = File('${dir.path}/$fileName');
  await file.writeAsString(jsonString);

  await Share.shareXFiles([XFile(file.path)], text: 'نسخة احتياطية من بيانات برنامج الآيسكريم بتاريخ ${now.year}-${now.month}-${now.day}');
}