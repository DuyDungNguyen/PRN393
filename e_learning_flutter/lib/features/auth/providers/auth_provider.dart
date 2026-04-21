import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/models/api_models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/app_prefs.dart';

/// Decode a JWT and return its payload as a Map, or null on failure.
Map<String, dynamic>? _decodeJwtPayload(String jwt) {
  try {
    final parts = jwt.split('.');
    if (parts.length != 3) return null;
    // Base64Url → Base64 padding
    var payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
    while (payload.length % 4 != 0) {
      payload += '=';
    }
    final decoded = utf8.decode(base64Decode(payload));
    final data = jsonDecode(decoded);
    if (data is Map<String, dynamic>) return data;
  } catch (_) {}
  return null;
}

class AuthProvider extends ChangeNotifier {
  bool isLoading = false;
  String? token;
  String? errorMessage;

  /// Role extracted from the JWT, e.g. "Admin", "User".
  String? userRole;

  bool get isLoggedIn => token?.isNotEmpty ?? false;

  bool get isAdmin =>
      userRole?.toLowerCase() == 'admin';

  Future<void> loadToken() async {
    token = await AppPrefs.getToken();
    _parseRole();
    notifyListeners();
  }

  Future<bool> restoreSession() async {
    token = await AppPrefs.getToken();
    _parseRole();
    notifyListeners();

    if (!isLoggedIn) {
      return false;
    }

    try {
      await const ApiClient().get('/Auth/me');
      return true;
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await logout();
        return false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Parse the role claim from the current [token].
  void _parseRole() {
    if (token == null || token!.isEmpty) {
      userRole = null;
      return;
    }
    final payload = _decodeJwtPayload(token!);
    if (payload == null) {
      userRole = null;
      return;
    }
    // Common JWT role claim keys
    userRole =
        payload['role']?.toString() ??
        payload['Role']?.toString() ??
        payload['http://schemas.microsoft.com/ws/2008/06/identity/claims/role']
            ?.toString();
  }

  Future<bool> login({
    required String usernameOrEmail,
    required String password,
  }) {
    return _authenticate(
      endpoint: '/Auth/login',
      body: {'usernameOrEmail': usernameOrEmail, 'password': password},
    );
  }

  Future<bool> signup({
    required String username,
    required String email,
    required String password,
  }) {
    return _authenticate(
      endpoint: '/Auth/register',
      body: {'username': username, 'email': email, 'password': password},
    );
  }

  Future<bool> _authenticate({
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      final data = _tryDecodeJson(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final receivedToken = _extractToken(data);

        if (receivedToken.isEmpty) {
          errorMessage =
              'Xac thuc thanh cong nhung khong nhan duoc token tu server.';
          return false;
        }

        token = receivedToken;
        await AppPrefs.saveToken(token!);
        _parseRole();
        return true;
      }

      errorMessage = _extractErrorMessage(data, response.statusCode);
      return false;
    } catch (e) {
      errorMessage = 'Khong ket noi duoc toi server: $e';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Map<String, dynamic>? _tryDecodeJson(String rawBody) {
    if (rawBody.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  String _extractToken(Map<String, dynamic>? data) {
    if (data == null) {
      return '';
    }

    final dynamic receivedToken =
        data['token'] ??
        data['Token'] ??
        data['accessToken'] ??
        data['access_token'];

    return receivedToken?.toString() ?? '';
  }

  String _extractErrorMessage(Map<String, dynamic>? data, int statusCode) {
    final message =
        data?['message']?.toString() ??
        data?['Message']?.toString() ??
        data?['error']?.toString() ??
        data?['Error']?.toString();

    if (message != null && message.trim().isNotEmpty) {
      return message;
    }

    return 'Yeu cau that bai. Ma loi: $statusCode';
  }

  Future<void> logout() async {
    token = null;
    userRole = null;
    errorMessage = null;
    await AppPrefs.clearToken();
    notifyListeners();
  }
}
