import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'database_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseService _dbService = DatabaseService();

  User? get currentFirebaseUser => _auth.currentUser;

  String _readableAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please Sign In instead.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-not-found':
      case 'invalid-credential':
      case 'wrong-password':
        return 'Invalid email or password.';
      case 'requires-recent-login':
        return 'Please enter your current password to confirm account deletion.';
      case 'network-request-failed':
        return 'Network issue detected. Check Wi-Fi or mobile data.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }

  AppUser _fallbackFromFirebase(User firebaseUser, String fallbackEmail) {
    final cleanEmail = (firebaseUser.email ?? fallbackEmail).trim().toLowerCase();
    String detectedRole = 'student';
    String detectedName = '';
    final rawDisplay = firebaseUser.displayName ?? '';

    if (rawDisplay.contains('|')) {
      final parts = rawDisplay.split('|');
      final parsedRole = parts[0].trim().toLowerCase();
      detectedRole = (parsedRole == 'client' || parsedRole == 'admin')
          ? parsedRole
          : 'student';
      detectedName = parts.sublist(1).join('|').trim();
    } else {
      detectedName = rawDisplay.trim();
      if (cleanEmail.contains('client')) {
        detectedRole = 'client';
      }
    }

    if (detectedName.isEmpty) {
      detectedName = cleanEmail.split('@').first;
    }

    return AppUser(
      uid: firebaseUser.uid,
      name: detectedName,
      email: cleanEmail,
      role: detectedRole,
    );
  }

  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
    String university = '',
    String skills = '',
  }) async {
    try {
      final cleanName = name.trim();
      final cleanEmail = email.trim().toLowerCase();
      final cleanPassword = password.trim();
      final requestedRole = role.trim().toLowerCase();

      // Security: Never allow self-registration as 'admin'
      final cleanRole = (requestedRole == 'client') ? 'client' : 'student';

      final cred = await _auth
          .createUserWithEmailAndPassword(
        email: cleanEmail,
        password: cleanPassword,
      )
          .timeout(const Duration(seconds: 22));

      final firebaseUser = cred.user;
      if (firebaseUser == null) return null;

      try {
        await firebaseUser
            .updateDisplayName('$cleanRole|$cleanName')
            .timeout(const Duration(seconds: 6));
      } catch (_) {}

      final user = AppUser(
        uid: firebaseUser.uid,
        name: cleanName,
        email: cleanEmail,
        role: cleanRole,
        university: university.trim(),
        skills: skills.trim(),
      );

      try {
        await _dbService.saveUser(user).timeout(const Duration(seconds: 8));
      } catch (_) {}

      return user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_readableAuthError(e));
    }
  }

  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final cleanPassword = password.trim();

      final cred = await _auth
          .signInWithEmailAndPassword(
        email: cleanEmail,
        password: cleanPassword,
      )
          .timeout(const Duration(seconds: 22));

      final firebaseUser = cred.user;
      if (firebaseUser == null) return null;

      try {
        final existingUser = await _dbService
            .getUser(firebaseUser.uid)
            .timeout(const Duration(seconds: 8));
        if (existingUser != null && existingUser.name.isNotEmpty) {
          return existingUser;
        }
      } catch (_) {}

      final fallback = _fallbackFromFirebase(firebaseUser, cleanEmail);
      try {
        await _dbService.saveUser(fallback).timeout(const Duration(seconds: 6));
      } catch (_) {}
      return fallback;
    } on FirebaseAuthException catch (e) {
      throw Exception(_readableAuthError(e));
    }
  }

  Future<AppUser?> getCurrentAppUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    try {
      final existingUser = await _dbService
          .getUser(firebaseUser.uid)
          .timeout(const Duration(seconds: 6));
      if (existingUser != null) return existingUser;
    } catch (_) {}

    return _fallbackFromFirebase(firebaseUser, firebaseUser.email ?? '');
  }

  /// Play Store Mandatory: Permanently deletes user Firestore record & Auth account
  Future<void> deleteAccount({required String password}) async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null || firebaseUser.email == null) {
      throw Exception('No active user session found.');
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: password.trim(),
      );

      await firebaseUser
          .reauthenticateWithCredential(credential)
          .timeout(const Duration(seconds: 15));

      final uid = firebaseUser.uid;

      // Delete Firestore user profile document
      await _dbService.deleteUser(uid).timeout(const Duration(seconds: 8));

      // Delete Firebase Authentication user
      await firebaseUser.delete().timeout(const Duration(seconds: 15));
    } on FirebaseAuthException catch (e) {
      throw Exception(_readableAuthError(e));
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut().timeout(const Duration(seconds: 5));
    } catch (_) {}
  }
}