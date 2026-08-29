import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'freezers_pdf.dart';
import 'pick_location_screen.dart';

class FreezersScreen extends StatelessWidget {
  const FreezersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تلاجاتي'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () async {
              final snapshot = await FirebaseFirestore.instance.collection('freezers').orderBy('freezerNumber').get();
              final rows = snapshot.docs.map((d) => d.data()).toList();
              if (context.mounted) printAllFreezersPdf(context, rows);
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('freezers').orderBy('freezerNumber').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('لسه مفيش تلاجات مسجلة\nدوس + عشان تضيف أول تلاجة',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Card(
                  color: const Color(0xFFE0F7FA),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.kitchen, color: Color(0xFF0891B2)),
                        const SizedBox(width: 8),
                        Text('إجمالي التلاجات في السوق: ${docs.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final docId = docs[index].id;
                    final lat = data['latitude'] as double?;
                    final lng = data['longitude'] as double?;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: const Color(0xFF0891B2),
                                  child: Text('${data['freezerNumber']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(data['customerName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                      if ((data['area'] ?? '').toString().isNotEmpty)
                                        Text(data['area'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.print, color: Colors.blueGrey, size: 20),
                                  onPressed: () => printFreezerPdf(context, data),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                  onPressed: () => showDialog(context: context, builder: (_) => _FreezerFormDialog(docId: docId, existingData: data)),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                  onPressed: () => _showDeleteDialog(context, docId),
                                ),
                              ],
                            ),
                            if ((data['address'] ?? '').toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(data['address'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ),
                            if (lat != null && lng != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
                                      if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
                                    },
                                    icon: const Icon(Icons.navigation, size: 16, color: Colors.blue),
                                    label: const Text('خدني للموقع', style: TextStyle(color: Colors.blue)),
                                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.blue)),
                                  ),
                                ),
                              )
                            else
                              const Padding(
                                padding: EdgeInsets.only(top: 6),
                                child: Text('مفيش موقع GPS محفوظ لسه', style: TextStyle(fontSize: 11, color: Colors.orange)),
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
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0891B2),
        onPressed: () => showDialog(context: context, builder: (_) => const _FreezerFormDialog()),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف التلاجة'),
        content: const Text('متأكد عايز تحذف التلاجة دي من الليستة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('freezers').doc(docId).delete();
              Navigator.pop(context);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _FreezerFormDialog extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? existingData;

  const _FreezerFormDialog({this.docId, this.existingData});

  @override
  State<_FreezerFormDialog> createState() => _FreezerFormDialogState();
}

class _FreezerFormDialogState extends State<_FreezerFormDialog> {
  late TextEditingController _customerNameController;
  late TextEditingController _phoneController;
  late TextEditingController _areaController;
  late TextEditingController _addressController;
  late TextEditingController _notesController;
  double? _latitude;
  double? _longitude;
  bool _isSaving = false;
  bool _isFetchingLocation = false;

  @override
  void initState() {
    super.initState();
    final data = widget.existingData;
    _customerNameController = TextEditingController(text: data?['customerName'] ?? '');
    _phoneController = TextEditingController(text: data?['customerPhone'] ?? '');
    _areaController = TextEditingController(text: data?['area'] ?? '');
    _addressController = TextEditingController(text: data?['address'] ?? '');
    _notesController = TextEditingController(text: data?['notes'] ?? '');
    _latitude = data?['latitude'];
    _longitude = data?['longitude'];
  }

  Future<void> _captureLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('لازم تفعّل خدمة الموقع (GPS) في الجهاز الأول');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('لازم توافق على صلاحية الموقع');
        }
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('صلاحية الموقع مرفوضة نهائيًا، فعّلها من إعدادات الجهاز');
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _isFetchingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.docId != null;

    return AlertDialog(
      title: Text(isEdit ? 'تعديل بيانات التلاجة' : 'إضافة تلاجة جديدة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _customerNameController, decoration: const InputDecoration(labelText: 'اسم العميل/المحل')),
            TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'رقم التليفون (اختياري)'), keyboardType: TextInputType.phone),
            TextField(controller: _areaController, decoration: const InputDecoration(labelText: 'المنطقة (مثلاً: حي الزهور)')),
            TextField(controller: _addressController, decoration: const InputDecoration(labelText: 'تفاصيل العنوان')),
            TextField(controller: _notesController, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
            const SizedBox(height: 12),
            if (_latitude != null && _longitude != null)
              Text('الموقع المحفوظ: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 11, color: Colors.green)),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isFetchingLocation ? null : _captureLocation,
                icon: _isFetchingLocation
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location, size: 16),
                label: Text(_latitude == null ? 'احفظ موقعي الحالي' : 'تحديث لموقعي الحالي'),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PickLocationScreen(initialLat: _latitude, initialLng: _longitude),
                    ),
                  );
                  if (result != null) {
                    setState(() {
                      _latitude = result.latitude;
                      _longitude = result.longitude;
                    });
                  }
                },
                icon: const Icon(Icons.map, size: 16),
                label: const Text('حدد الموقع يدويًا على الخريطة'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Text(isEdit ? 'حفظ' : 'إضافة'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final name = _customerNameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final payload = {
        'customerName': name,
        'customerPhone': _phoneController.text.trim(),
        'area': _areaController.text.trim(),
        'address': _addressController.text.trim(),
        'notes': _notesController.text.trim(),
        'latitude': _latitude,
        'longitude': _longitude,
      };

      if (widget.docId != null) {
        await FirebaseFirestore.instance.collection('freezers').doc(widget.docId).update(payload);
      } else {
        final counterRef = FirebaseFirestore.instance.collection('meta').doc('freezerCounter');
        final freezerNumber = await FirebaseFirestore.instance.runTransaction<int>((tx) async {
          final snap = await tx.get(counterRef);
          final current = (snap.data()?['count'] ?? 0) as int;
          final next = current + 1;
          tx.set(counterRef, {'count': next});
          return next;
        });

        await FirebaseFirestore.instance.collection('freezers').add({
          ...payload,
          'freezerNumber': freezerNumber,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حصل خطأ: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}