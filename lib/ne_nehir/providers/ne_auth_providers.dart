import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/ne_auth_services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  Future<void> signIn(String email, String password) async {
  await _authService.signIn(email, password);

  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lastEmail', email);
  } catch (e) {
    debugPrint('Could not save email: $e');
  }
}

  Future<void> signUp(String email, String password) async {
  await _authService.signUp(email, password);
  }

  Future<void> signOut() async {
  await _authService.signOut();
  }
  
  final AuthService _authService = AuthService();

  User? _user;
  bool _isLoading = true;

  User? get user => _user;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _authService.authStateChanges().listen((User? user) {
      _user = user;
      _isLoading = false;

      notifyListeners();
    });
  }
}