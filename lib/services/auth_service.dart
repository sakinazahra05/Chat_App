import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  // ============================================================
  // REGISTER
  // ============================================================

  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    final cleanName = name.trim();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    final uid = credential.user!.uid;

    await _firestore.collection('users').doc(uid).set({
      'uid': uid,
      'name': cleanName,
      'email': cleanEmail,
      'about': 'Hey there! I am using ChatApp',
      'photoUrl': '',
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
      'fcmToken': '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final uid = credential.user!.uid;

    await _firestore.collection('users').doc(uid).set(
      {
        'isOnline': true,
        'lastSeen': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    return credential;
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logout() async {
    final uid = _auth.currentUser?.uid;

    if (uid != null) {
      await _firestore.collection('users').doc(uid).set(
        {
          'isOnline': false,
          'lastSeen': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await _auth.signOut();
  }

  // ============================================================
  // DELETE ACCOUNT
  // ============================================================

  Future<void> deleteAccount({
    required String password,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('No user is currently signed in.');
    }

    final email = user.email;

    if (email == null || email.isEmpty) {
      throw Exception('Unable to verify account email.');
    }

    // Firebase requires recent authentication before
    // permanently deleting an account.
    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );

    await user.reauthenticateWithCredential(credential);

    final uid = user.uid;

    // Mark offline first.
    try {
      await _firestore.collection('users').doc(uid).set(
        {
          'isOnline': false,
          'lastSeen': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}

    // Delete Firestore user profile.
    await _firestore.collection('users').doc(uid).delete();

    // Permanently delete Firebase Authentication account.
    await user.delete();
  }

  // ============================================================
  // PASSWORD RESET
  // ============================================================

  Future<void> resetPassword(String email) {
    return _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }
}