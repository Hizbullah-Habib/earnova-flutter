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
      detectedRole = parts[0].trim().toLowerCase();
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
      final cleanRole = role.trim().toLowerCase();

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

  Future<void> signOut() async {
    try {
      await _auth.signOut().timeout(const Duration(seconds: 5));
    } catch (_) {}
  }
}