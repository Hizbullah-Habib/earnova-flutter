import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/auth_service.dart';
import '../../../shared/enums/user_role.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthService _authService;

  AuthViewModel({AuthService? authService})
      : _authService = authService ?? AuthService();

  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  UserRole _selectedRole = UserRole.student;
  String? _errorMessage;

  bool get isLogin => _isLogin;
  bool get isLoading => _isLoading;
  bool get obscurePassword => _obscurePassword;
  UserRole get selectedRole => _selectedRole;
  String? get errorMessage => _errorMessage;
  bool get hasActiveFirebaseSession => _authService.currentFirebaseUser != null;

  void toggleAuthMode() {
    _isLogin = !_isLogin;
    _errorMessage = null;
    notifyListeners();
  }

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void selectRole(UserRole role) {
    if (_selectedRole == role) return;
    _selectedRole = role;
    notifyListeners();
  }

  Future<AppUser?> getCurrentAppUser() async {
    return _authService.getCurrentAppUser();
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  Future<AppUser?> authenticate({
    required String email,
    required String password,
    String name = '',
    String university = '',
    String skills = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final AppUser? user;
      if (_isLogin) {
        user = await _authService
            .signIn(email: email.trim(), password: password)
            .timeout(const Duration(seconds: 25));
      } else {
        user = await _authService
            .signUp(
          name: name.trim(),
          email: email.trim(),
          password: password,
          role: _selectedRole.value,
          university: university.trim(),
          skills: skills.trim(),
        )
            .timeout(const Duration(seconds: 25));
      }

      if (user == null) {
        _errorMessage = 'Could not load user profile.';
        return null;
      }

      if (user.accountStatus.toLowerCase() == 'suspended') {
        await _authService.signOut();
        _errorMessage = 'Your account has been suspended by Admin.';
        return null;
      }

      return user;
    } on TimeoutException {
      _errorMessage = 'Connection took too long. Switch Wi-Fi/4G or retry.';
      return null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}