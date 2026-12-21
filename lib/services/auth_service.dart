import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config.dart';

class AuthService {
  AuthService._();

  static Stream<User?> get authChanges => FirebaseAuth.instance.authStateChanges();

  /// Creates the member's profile the first time they sign in.
  /// Role is main_admin only when the number is in mainAdminPhones (config.dart).
  static Future<void> ensureProfile(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;

    final phone = user.phoneNumber ?? '';
    final isMain = mainAdminPhones.contains(phone);
    await ref.set({
      'phone': phone,
      'name': '',
      'role': isMain ? 'main_admin' : 'member',
      'blocked': false,
      'subPerms': {permModeratePosts: false, permManageChannels: false},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> signOut() => FirebaseAuth.instance.signOut();
}
