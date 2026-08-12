import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// Exposes authentication state & actions to the widget tree.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _authService.currentUser != null;
  String? get uid => _authService.currentUser?.uid;

  Stream get authStateChanges => _authService.authStateChanges;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _currentUser = await _authService.signUp(
        name: name,
        email: email,
        password: password,
      );
      return null; // null = success
    } catch (e) {
      return _authService.mapAuthError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> login(
      {required String email, required String password}) async {
    _setLoading(true);
    try {
      _currentUser = await _authService.login(email: email, password: password);
      return null;
    } catch (e) {
      return _authService.mapAuthError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Google Sign-In: delegates to AuthService and updates [_currentUser]
  /// on success. Returns a friendly error string or `null` on success.
  ///
  /// This is the method that fixes the "stuck on loading" problem:
  /// it always toggles `_isLoading` back to false in the `finally` block,
  /// and on success the [authStateChanges] stream in `AuthWrapper` will
  /// navigate away from the login/signup screen automatically.
  Future<String?> signInWithGoogle() async {
    _setLoading(true);
    try {
      _currentUser = await _authService.signInWithGoogle();
      return null;
    } catch (e) {
      return _authService.mapAuthError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    _setLoading(true);
    try {
      await _authService.sendPasswordResetEmail(email);
      return null;
    } catch (e) {
      return _authService.mapAuthError(e);
    } finally {
      _setLoading(false);
    }
  }

  void updateLocalUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    notifyListeners();
  }
}
