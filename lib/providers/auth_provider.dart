// ============================================================================
// providers/auth_provider.dart
// ----------------------------------------------------------------------------
// A ChangeNotifier that exposes the current auth state and the logged-in
// user's profile to the whole widget tree (via Provider). On startup it tries
// to restore the persisted JWT session; screens call `signIn`/`signOut` here
// and rebuild automatically.
// ============================================================================

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  AppUser? _profile;
  String? _token;
  bool _isLoading = true;
  String? _error;

  AppUser? get profile => _profile;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _token != null && _profile != null;

  /// Convenience getters for the UI permission logic.
  bool get isAdmin => _profile?.role == 'admin';
  bool get canEdit => _profile?.canEdit ?? false;

  AuthProvider() {
    _init();
  }

  /// Restores a previously persisted session (if the token is still valid).
  Future<void> _init() async {
    _profile = await _service.restoreSession();
    _token = _service.token;
    _isLoading = false;
    notifyListeners();
  }

  /// Signs in with email + password.
  Future<void> signIn(String email, String password) async {
    _error = null;
    _isLoading = true;
    notifyListeners();
    try {
      final session = await _service.signInWithEmail(email, password);
      _token = session.token;
      _profile = session.user;
    } on ApiException catch (e) {
      _error = _friendlyMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Registers a new staff account. First user becomes admin. On success the
  /// new account is signed in automatically.
  Future<void> register({
    required String email,
    required String password,
    required String name,
    required String role,
    required String office,
  }) async {
    _error = null;
    _isLoading = true;
    notifyListeners();
    try {
      final session = await _service.registerWithEmail(
        email: email,
        password: password,
        name: name,
        role: role,
        office: office,
      );
      _token = session.token;
      _profile = session.user;
    } on ApiException catch (e) {
      _error = _friendlyMessage(e);
    } catch (_) {
      _error = 'Account created but the profile could not be saved. '
          'Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Signs out.
  Future<void> signOut() async {
    _error = null;
    await _service.signOut();
    _token = null;
    _profile = null;
    notifyListeners();
  }

  /// Sends a password-reset request. Returns true if it was accepted.
  Future<bool> sendPasswordReset(String email) async {
    _error = null;
    try {
      await _service.sendPasswordReset(email.trim());
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Could not send reset email. Try again later.';
      return false;
    }
  }

  /// Maps an [ApiException] code to a friendly message.
  String _friendlyMessage(ApiException e) {
    switch (e.code) {
      case 'invalid-credential':
        return 'No account found with that email or the password is incorrect.';
      case 'email-already-in-use':
        return 'An account with that email already exists.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'admin-exists':
        return 'An admin account already exists. '
            'Only the first account can be an admin.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'network':
        return 'Could not reach the server. Check your connection and try again.';
      default:
        return e.message;
    }
  }
}
