import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/task_model.dart';
import '../models/habit_model.dart';

class FirebaseService {
  static FirebaseAuth? get _auth {
    try {
      if (Firebase.apps.isNotEmpty) return FirebaseAuth.instance;
    } catch (_) {}
    return null;
  }

  static FirebaseFirestore? get _db {
    try {
      if (Firebase.apps.isNotEmpty) return FirebaseFirestore.instance;
    } catch (_) {}
    return null;
  }

  static User? get currentUser => _auth?.currentUser;
  static String? get uid => _auth?.currentUser?.uid;
  static bool get isLoggedIn => Firebase.apps.isNotEmpty && _auth?.currentUser != null;
  static Stream<User?> get authStateChanges =>
      _auth != null ? _auth!.authStateChanges() : const Stream.empty();

  // ── Auth ───────────────────────────────────────────────
  static Future<AuthResult> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    final auth = _auth;
    final db = _db;
    if (auth == null || db == null) return AuthResult.error('Firebase not configured.');
    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password,
      );
      await cred.user?.updateDisplayName(name.trim());
      await db.collection('users').doc(cred.user!.uid).set({
        'name': name.trim(),
        'email': email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return AuthResult.success();
    } on FirebaseAuthException catch (e) {
      debugPrint('signUp error: ${e.code} ${e.message}');
      return AuthResult.error(_authErrorMessage(e.code));
    } catch (e) {
      debugPrint('signUp unknown: $e');
      return AuthResult.error('Something went wrong: $e');
    }
  }

  static Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) return AuthResult.error('Firebase not configured.');
    try {
      await auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return AuthResult.success();
    } on FirebaseAuthException catch (e) {
      debugPrint('signIn error: ${e.code} ${e.message}');
      return AuthResult.error(_authErrorMessage(e.code));
    } catch (e) {
      debugPrint('signIn unknown: $e');
      return AuthResult.error('Something went wrong: $e');
    }
  }

  static Future<void> signOut() async => await _auth?.signOut();

  static Future<AuthResult> resetPassword(String email) async {
    try {
      await _auth?.sendPasswordResetEmail(email: email.trim());
      return AuthResult.success(message: 'Reset email sent! Check your inbox.');
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_authErrorMessage(e.code));
    }
  }

  static Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth?.currentUser;
      if (user == null) return AuthResult.error('Not logged in.');
      final cred = EmailAuthProvider.credential(email: user.email!, password: currentPassword);
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
      return AuthResult.success(message: 'Password updated successfully.');
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_authErrorMessage(e.code));
    }
  }

  // ── Profile ────────────────────────────────────────────
  static Future<Map<String, String>> fetchProfile() async {
    final db = _db;
    final id = uid;
    if (db == null || id == null) return {'name': '', 'email': ''};
    try {
      final doc = await db.collection('users').doc(id).get();
      if (doc.exists) {
        return {
          'name': doc.data()?['name'] ?? '',
          'email': doc.data()?['email'] ?? '',
        };
      }
    } catch (e) {
      debugPrint('fetchProfile error: $e');
    }
    return {'name': currentUser?.displayName ?? '', 'email': currentUser?.email ?? ''};
  }

  static Future<void> updateProfile(Map<String, String> profile) async {
    final db = _db;
    final id = uid;
    if (id == null || db == null) return;
    await _auth?.currentUser?.updateDisplayName(profile['name']);
    await db.collection('users').doc(id).set({
      'name': profile['name'],
      'email': profile['email'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Real-time Task Streams ─────────────────────────────
  static CollectionReference<Map<String, dynamic>>? get _tasksRef {
    final db = _db;
    final id = uid;
    if (db == null || id == null) return null;
    return db.collection('users').doc(id).collection('tasks');
  }

  /// Real-time stream of tasks from Firestore
  static Stream<List<TaskModel>> get tasksStream {
    final ref = _tasksRef;
    if (ref == null) return const Stream.empty();
    return ref.snapshots().map(
      (snap) => snap.docs.map((d) => TaskModel.fromMap(d.data(), d.id)).toList(),
    );
  }

  static Future<void> saveTask(TaskModel task) async {
    try {
      await _tasksRef?.doc(task.id).set(task.toMap());
    } catch (e) {
      debugPrint('saveTask error: $e');
    }
  }

  static Future<void> deleteTask(String id) async {
    try {
      await _tasksRef?.doc(id).delete();
    } catch (e) {
      debugPrint('deleteTask error: $e');
    }
  }

  // ── Real-time Habit Streams ────────────────────────────
  static CollectionReference<Map<String, dynamic>>? get _habitsRef {
    final db = _db;
    final id = uid;
    if (db == null || id == null) return null;
    return db.collection('users').doc(id).collection('habits');
  }

  /// Real-time stream of habits from Firestore
  static Stream<List<HabitModel>> get habitsStream {
    final ref = _habitsRef;
    if (ref == null) return const Stream.empty();
    return ref.snapshots().map(
      (snap) => snap.docs.map((d) => HabitModel.fromMap(d.data())).toList(),
    );
  }

  static Future<void> saveHabit(HabitModel habit) async {
    try {
      await _habitsRef?.doc(habit.id).set(habit.toMap());
    } catch (e) {
      debugPrint('saveHabit error: $e');
    }
  }

  static Future<void> deleteHabit(String id) async {
    try {
      await _habitsRef?.doc(id).delete();
    } catch (e) {
      debugPrint('deleteHabit error: $e');
    }
  }

  static Future<void> saveAllHabits(List<HabitModel> habits) async {
    final ref = _habitsRef;
    final db = _db;
    if (ref == null || db == null) return;
    try {
      final batch = db.batch();
      for (final h in habits) {
        batch.set(ref.doc(h.id), h.toMap());
      }
      await batch.commit();
    } catch (e) {
      debugPrint('saveAllHabits error: $e');
    }
  }

  // ── Error messages ─────────────────────────────────────
  static String _authErrorMessage(String code) {
    switch (code) {
      case 'user-not-found': return 'No account found with this email.';
      case 'wrong-password': return 'Incorrect password.';
      case 'invalid-credential': return 'Incorrect email or password.';
      case 'invalid-email': return 'Please enter a valid email address.';
      case 'email-already-in-use': return 'An account already exists with this email.';
      case 'weak-password': return 'Password must be at least 6 characters.';
      case 'too-many-requests': return 'Too many attempts. Please try again later.';
      case 'network-request-failed': return 'No internet connection.';
      case 'operation-not-allowed': return 'Email/password sign-in is not enabled.';
      case 'user-disabled': return 'This account has been disabled.';
      case 'requires-recent-login': return 'Please sign in again to continue.';
      default: return 'Authentication error ($code). Please try again.';
    }
  }
}

class AuthResult {
  final bool success;
  final String? error;
  final String? message;
  AuthResult._({required this.success, this.error, this.message});
  factory AuthResult.success({String? message}) => AuthResult._(success: true, message: message);
  factory AuthResult.error(String error) => AuthResult._(success: false, error: error);
}
