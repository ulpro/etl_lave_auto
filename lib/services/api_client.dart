import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({
    http.Client? httpClient,
    ApiTokenStore? tokenStore,
    String? baseUrl,
  })  : _httpClient = httpClient ?? http.Client(),
        _tokenStore = tokenStore ?? SecureApiTokenStore(),
        _baseUrl = (baseUrl ?? apiBaseUrl).replaceFirst(RegExp(r'/$'), '');

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://foothill-unit-dares.ngrok-free.dev',
  );
  static const _accessTokenKey = 'elt_access_token';
  static const _refreshTokenKey = 'elt_refresh_token';
  static final ApiClient instance = ApiClient();

  final http.Client _httpClient;
  final ApiTokenStore _tokenStore;
  final String _baseUrl;

  String get baseUrl => _baseUrl;

  Map<String, String> get _ngrokHeaders {
    final host = Uri.parse(_baseUrl).host;
    if (host.endsWith('.ngrok-free.dev') || host.endsWith('.ngrok.io')) {
      return const {'ngrok-skip-browser-warning': '1'};
    }
    return const {};
  }

  Future<String?> getAccessToken() => _tokenStore.read(_accessTokenKey);

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      'POST',
      '/api/v1/auth/token/',
      body: {'email': email, 'password': password},
      requiresAuth: false,
      retryAfterRefresh: false,
    );
    final payload = _decodeResponse(response);
    final access = _stringField(payload, 'access');
    final refresh = _stringField(payload, 'refresh');
    if (access == null || refresh == null) {
      throw const ApiException(
        'Le serveur n’a pas renvoyé les jetons d’authentification attendus.',
      );
    }

    await _tokenStore.write(_accessTokenKey, access);
    await _tokenStore.write(_refreshTokenKey, refresh);
  }

  Future<void> signOut() async {
    final refresh = await _tokenStore.read(_refreshTokenKey);
    if (refresh != null && refresh.isNotEmpty) {
      try {
        await _send(
          'POST',
          '/api/v1/auth/logout/',
          body: {'refresh': refresh},
          retryAfterRefresh: false,
        );
      } catch (_) {
        // On nettoie la session locale même si le réseau est indisponible.
      }
    }
    await _tokenStore.delete(_accessTokenKey);
    await _tokenStore.delete(_refreshTokenKey);
  }

  Future<Object?> requestPasswordReset({required String email}) async {
    final response = await _send(
      'POST',
      '/api/v1/auth/password-reset/',
      body: {'email': email},
      requiresAuth: false,
      retryAfterRefresh: false,
    );
    return _decodeResponse(response);
  }

  Future<Object?> getJson(String path) async {
    final response = await _send('GET', path);
    return _decodeResponse(response);
  }

  Future<Object?> postJson(String path, {Object? body}) async {
    final response = await _send('POST', path, body: body);
    return _decodeResponse(response);
  }

  Future<Object?> patchJson(String path, {Object? body}) async {
    final response = await _send('PATCH', path, body: body);
    return _decodeResponse(response);
  }

  Future<Object?> deleteJson(String path) async {
    final response = await _send('DELETE', path);
    return _decodeResponse(response);
  }

  Future<bool> refreshAccessToken() => _refreshSession();

  Future<Object?> postMultipart(
    String path, {
    Map<String, String>? fields,
    required List<http.MultipartFile> files,
    bool retryAfterRefresh = true,
  }) async {
    final token = await _tokenStore.read(_accessTokenKey);
    if (token == null) {
      throw const ApiException('La session a expiré. Reconnecte-toi.');
    }

    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl$path'))
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer $token'
      ..headers.addAll(_ngrokHeaders);
    if (fields != null) request.fields.addAll(fields);
    request.files.addAll(files);

    late final http.Response response;
    try {
      response =
          await http.Response.fromStream(await _httpClient.send(request));
    } on http.ClientException catch (error) {
      throw ApiException(
        'Impossible de joindre le serveur API à $_baseUrl.',
        cause: error,
      );
    }

    if (response.statusCode == 401 && retryAfterRefresh) {
      final refreshed = await _refreshSession();
      if (refreshed) {
        return postMultipart(
          path,
          fields: fields,
          files: files,
          retryAfterRefresh: false,
        );
      }
      await clearSession();
      throw const ApiException('La session a expiré. Reconnecte-toi.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _responseError(response),
        statusCode: response.statusCode,
      );
    }
    return _decodeResponse(response);
  }

  Future<void> signOut() async {
    final refresh = await _tokenStore.read(_refreshTokenKey);
    try {
      if (refresh != null) {
        await _send(
          'POST',
          '/api/v1/auth/logout/',
          body: {'refresh': refresh},
        );
      }
    } finally {
      await clearSession();
    }
  }

  Future<void> clearSession() async {
    await _tokenStore.delete(_accessTokenKey);
    await _tokenStore.delete(_refreshTokenKey);
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Object? body,
    bool requiresAuth = true,
    bool retryAfterRefresh = true,
  }) async {
    final token = requiresAuth ? await _tokenStore.read(_accessTokenKey) : null;
    if (requiresAuth && token == null) {
      throw const ApiException('La session a expiré. Reconnecte-toi.');
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      ..._ngrokHeaders,
    };
    if (body != null) headers['Content-Type'] = 'application/json';
    if (token != null) headers['Authorization'] = 'Bearer $token';

    final request = http.Request(method, Uri.parse('$_baseUrl$path'))
      ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    late final http.Response response;
    try {
      response =
          await http.Response.fromStream(await _httpClient.send(request));
    } on http.ClientException catch (error) {
      throw ApiException(
        'Impossible de joindre le serveur API à $_baseUrl.',
        cause: error,
      );
    }

    if (response.statusCode == 401 && requiresAuth && retryAfterRefresh) {
      final refreshed = await _refreshSession();
      if (refreshed) {
        return _send(
          method,
          path,
          body: body,
          requiresAuth: requiresAuth,
          retryAfterRefresh: false,
        );
      }
      await clearSession();
      throw const ApiException('La session a expiré. Reconnecte-toi.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _responseError(response),
        statusCode: response.statusCode,
      );
    }
    return response;
  }

  Future<bool> _refreshSession() async {
    final refresh = await _tokenStore.read(_refreshTokenKey);
    if (refresh == null) return false;

    final request = http.Request(
      'POST',
      Uri.parse('$_baseUrl/api/v1/auth/token/refresh/'),
    )
      ..headers['Accept'] = 'application/json'
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({'refresh': refresh});
    request.headers.addAll(_ngrokHeaders);

    late final http.Response response;
    try {
      response =
          await http.Response.fromStream(await _httpClient.send(request));
    } on http.ClientException catch (error) {
      throw ApiException(
        'Impossible de renouveler la session auprès de $_baseUrl.',
        cause: error,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) return false;

    final payload = _decodeResponse(response);
    final access = _stringField(payload, 'access');
    final nextRefresh = _stringField(payload, 'refresh');
    if (access == null || nextRefresh == null) return false;

    await _tokenStore.write(_accessTokenKey, access);
    await _tokenStore.write(_refreshTokenKey, nextRefresh);
    return true;
  }

  Object? _decodeResponse(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (error) {
      throw ApiException(
        'Le serveur a renvoyé une réponse JSON invalide.',
        statusCode: response.statusCode,
        cause: error,
      );
    }
  }

  String _responseError(http.Response response) {
    final payload = _decodeResponse(response);
    if (payload is Map<String, dynamic>) {
      for (final key in ['detail', 'message', 'error']) {
        final value = payload[key];
        if (value is String && value.isNotEmpty) return value;
      }
    }
    return 'La requête a échoué (HTTP ${response.statusCode}).';
  }

  String? _stringField(Object? payload, String field) {
    if (payload is! Map<String, dynamic>) return null;
    final value = payload[field];
    return value is String && value.isNotEmpty ? value : null;
  }
}

abstract interface class ApiTokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureApiTokenStore implements ApiTokenStore {
  SecureApiTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => message;
}
