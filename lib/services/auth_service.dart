// ============================================================================
// services/auth_service.dart
// ----------------------------------------------------------------------------
// Handles all auth interactions with the backend API (email/password sign-in,
// sign-up, sign-out, session restore) and loads the matching `AppUser` profile
// from the `users` MySQL table. The JWT returned by the API is persisted
// (shared_preferences) so the session survives app restarts. The `role` from
// the user profile drives the UI permission logic.
// ============================================================================

import '../models/app_user.dart';
import 'api_client.dart';

/// A completed sign-in/registration session.
class AuthSession {
  final String token;
  final AppUser user;

  const AuthSession({required this.token, required this.user});
}

/// Talks to the backend auth endpoints.
class AuthService {
  final ApiClient _api;

  AuthService({ApiClient? api}) : _api = api ?? ApiClient.shared;

  /// The currently held token (null when signed out).
  String? get token => _api.token;

  /// Restores a previously persisted session. Returns the profile when the
  /// stored token is still valid, otherwise clears the token and returns null.
  Future<AppUser?> restoreSession() async {
    final token = await _api.restoreToken();
    if (token == null) return null;
    try {
      final data = await _api.get('/api/auth/me') as Map<String, dynamic>;
      return AppUser.fromJson(data['user'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      // Only an invalid/expired token means the session is gone. Network or
      // server errors (e.g. the office machine was briefly unreachable) must
      // NOT wipe the stored token, otherwise a short outage logs everyone out.
      if (e.statusCode == 401) {
        await _api.clearToken();
      }
      return null;
    }
  }

  /// Signs in an existing staff member with email + password.
  ///
  /// Throws an [ApiException] on failure (wrong password, no account, etc.)
  /// which the UI catches to show a friendly message.
  Future<AuthSession> signInWithEmail(String email, String password) async {
    final data =
        await _api.post('/api/auth/login', {
              'email': email.trim(),
              'password': password,
            })
            as Map<String, dynamic>;
    final token = data['token'] as String;
    await _api.saveToken(token);
    return AuthSession(
      token: token,
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  /// Creates a new staff account AND writes their profile to the `users`
  /// table. The first account (checked by whether `users` is empty) is
  /// auto-assigned the `admin` role so someone can bootstrap the system.
  ///
  /// A new `admin` is only allowed while no admin exists yet — once an admin
  /// is in the database, further accounts must pick a non-admin role. The new
  /// account is automatically signed in (a token is returned).
  Future<AuthSession> registerWithEmail({
    required String email,
    required String password,
    required String name,
    required String role,
    required String office,
  }) async {
    final data =
        await _api.post('/api/auth/register', {
              'email': email.trim(),
              'password': password,
              'name': name.trim(),
              'role': role,
              'office': office.trim(),
            })
            as Map<String, dynamic>;
    final token = data['token'] as String;
    await _api.saveToken(token);
    return AuthSession(
      token: token,
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  /// Signs out the current user (clears the persisted token).
  Future<void> signOut() => _api.clearToken();

  /// Sends a password-reset request to the backend.
  Future<void> sendPasswordReset(String email) async {
    await _api.post('/api/auth/reset-password', {'email': email.trim()});
  }

  /// Whether a user with the `admin` role already exists.
  Future<bool> hasAdmin() async {
    final data = await _api.get('/api/auth/has-admin') as Map<String, dynamic>;
    return data['hasAdmin'] as bool? ?? false;
  }
}
