import 'package:firebase_auth/firebase_auth.dart';

// ضيف هنا كل إيميلات الأدمن اللي عايزهم يشوفوا كل حاجة (بينهم فاصلة)
const List<String> kAdminEmails = [
  'mohamed@gmail.com',
  'hany@gmail.com',
];

bool isCurrentUserAdmin() {
  final email = FirebaseAuth.instance.currentUser?.email?.toLowerCase().trim();
  if (email == null) return false;
  return kAdminEmails.map((e) => e.toLowerCase().trim()).contains(email);
}