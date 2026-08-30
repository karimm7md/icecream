import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التصنيفات'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('categories').orderBy('name').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('لسه مفيش تصنيفات\nدوس + عشان تضيف أول تصنيف (زي اسم شركة أو نوع)',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final docId = docs[index].id;

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Text(data['icon'] ?? '📦', style: const TextStyle(fontSize: 24)),
                  title: Text(data['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w500)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                        onPressed: () => showDialog(context: context, builder: (_) => _CategoryFormDialog(docId: docId, existingData: data)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        onPressed: () => _showDeleteDialog(context, docId, data['name'] ?? ''),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0891B2),
        onPressed: () => showDialog(context: context, builder: (_) => const _CategoryFormDialog()),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String docId, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف التصنيف'),
        content: Text('متأكد عايز تحذف "$name"؟ (المنتجات اللي تحته مش هتتحذف، بس هتفضل بتصنيفها القديم)'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('categories').doc(docId).delete();
              Navigator.pop(context);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _CategoryFormDialog extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? existingData;

  const _CategoryFormDialog({this.docId, this.existingData});

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  late TextEditingController _nameController;
  late TextEditingController _iconController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingData?['name'] ?? '');
    _iconController = TextEditingController(text: widget.existingData?['icon'] ?? '📦');
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.docId != null;
    return AlertDialog(
      title: Text(isEdit ? 'تعديل التصنيف' : 'تصنيف جديد'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'اسم التصنيف (مثال: فراي داي)')),
          TextField(
            controller: _iconController,
            decoration: const InputDecoration(labelText: 'إيموجي مميز له (اختياري)'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            final name = _nameController.text.trim();
            if (name.isEmpty) return;
            final icon = _iconController.text.trim().isEmpty ? '📦' : _iconController.text.trim();

            if (widget.docId != null) {
              FirebaseFirestore.instance.collection('categories').doc(widget.docId).update({'name': name, 'icon': icon});
            } else {
              FirebaseFirestore.instance.collection('categories').add({'name': name, 'icon': icon, 'createdAt': FieldValue.serverTimestamp()});
            }
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}