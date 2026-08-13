// ============================================================================
// services/api_client.dart
// ----------------------------------------------------------------------------
// Thin HTTP wrapper around the RSPN backend API (Express + MySQL). It handles
// base-URL resolution, JSON encoding/decoding, attaching the JWT bearer token,
// and surfacing server error messages as [ApiException]. The auth token is
// persisted to shared_preferences so the session survives app restarts.
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// Raised for any non-2xx API response (or network failure).
class ApiException implements Exception {
  final int? statusCode;
  final String code;
  final String message;

  const ApiException({
    this.statusCode,
    this.code = 'server-error',
    required this.message,
  });

  @override
  String toString() => message;
}

class ApiClient {
  static const _tokenKey = 'auth_token';

  /// The app-wide shared client. All services default to this instance so the
  /// bearer token set during sign-in is visible to every request.
  static final ApiClient shared = ApiClient();

  final String baseUrl;
  String? token;

  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? ApiConfig.baseUrl;

  /// Restores a previously persisted token (returns null when none exists).
  Future<String?> restoreToken() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(_tokenKey);
    return token;
  }

  /// Persists the token for future app launches.
  Future<void> saveToken(String token) async {
    this.token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Clears the persisted token (sign-out).
  Future<void> clearToken() async {
    token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // --------------------------------------------------------------------------
  // HTTP verbs
  // --------------------------------------------------------------------------

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path, [Map<String, dynamic>? body]) =>
      _send('DELETE', path, body: body);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers);
        case 'POST':
          response = await http.post(uri, headers: headers, body: jsonEncode(body ?? {}));
        case 'PUT':
          response = await http.put(uri, headers: headers, body: jsonEncode(body ?? {}));
        case 'PATCH':
          response = await http.patch(uri, headers: headers, body: jsonEncode(body ?? {}));
        case 'DELETE':
          response = await http.delete(uri, headers: headers, body: jsonEncode(body ?? {}));
        default:
          throw ApiException(message: 'Unsupported method $method');
      }
    } on SocketException {
      throw const ApiException(
        code: 'network',
        message: 'Could not reach the server. Check your connection and that '
            'the backend is running.',
      );
    } on http.ClientException {
      throw const ApiException(
        code: 'network',
        message: 'Could not reach the server. Check your connection and that '
            'the backend is running.',
      );
    }

    final status = response.statusCode;
    final decoded = _decode(response);

    if (status >= 200 && status < 300) return decoded;

    final err = decoded is Map<String, dynamic>
        ? decoded
        : const <String, dynamic>{};
    throw ApiException(
      statusCode: status,
      code: (err['code'] as String?) ?? 'server-error',
      message: (err['message'] as String?) ?? 'Request failed ($status).',
    );
  }

  dynamic _decode(http.Response response) {
    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } catch (_) {
      return response.body;
    }
  }
}
