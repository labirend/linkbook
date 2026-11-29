import 'dart:async';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// API'den dönen iş hatası. `code` sunucudaki hata kodudur (ör. `user_not_found`).
class ApiException implements Exception {
  const ApiException(this.code, this.message, this.statusCode);

  final String code;
  final String message;
  final int statusCode;

  @override
  String toString() => 'ApiException($code, HTTP $statusCode): $message';
}

/// Bulut REST API istemcisi.
///
/// Kimlik Supabase oturumundan gelir; her istek `Authorization: Bearer ...`
/// ve `X-App-Id: linkbox` başlıklarını taşır. Firestore'a doğrudan erişim yok.
class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl})
      : _http = httpClient ?? http.Client(),
        _baseUrlOverride = baseUrl;

  static const String appId = 'linkbox';
  static const Duration _timeout = Duration(seconds: 20);

  final http.Client _http;
  final String? _baseUrlOverride;

  /// Base URL: `.env` yoksa (`dotenv` yüklenmediyse) varsayılana düşer.
  String get _baseUrl {
    final url = _baseUrlOverride ??
        (dotenv.isInitialized ? dotenv.env['API_BASE_URL'] : null) ??
        'https://api.labirend.com';
    return url.replaceFirst(RegExp(r'/+$'), '');
  }

  /// Kimliksiz uçlar (public paylaşım) için: yalnızca `X-App-Id`.
  Future<Map<String, dynamic>?> getPublic(String path) =>
      _send('GET', path, authenticated: false);

  Future<Map<String, dynamic>?> get(String path) => _send('GET', path);

  Future<Map<String, dynamic>?> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>?> patch(String path, {Map<String, dynamic>? body}) =>
      _send('PATCH', path, body: body);

  Future<Map<String, dynamic>?> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>?> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final headers = <String, String>{
      'x-app-id': appId,
      'accept': 'application/json',
      if (body != null) 'content-type': 'application/json',
    };

    if (authenticated) {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (token == null) {
        throw const ApiException('unauthorized', 'Oturum bulunamadı', 401);
      }
      headers['authorization'] = 'Bearer $token';
    }

    final uri = Uri.parse('$_baseUrl$path');
    final encoded = body == null ? null : jsonEncode(body);

    late final http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _http.get(uri, headers: headers).timeout(_timeout);
        case 'POST':
          response = await _http
              .post(uri, headers: headers, body: encoded)
              .timeout(_timeout);
        case 'PATCH':
          response = await _http
              .patch(uri, headers: headers, body: encoded)
              .timeout(_timeout);
        case 'DELETE':
          response = await _http.delete(uri, headers: headers).timeout(_timeout);
        default:
          throw ArgumentError('Desteklenmeyen HTTP metodu: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        'network_timeout',
        'Sunucu yanıt vermedi, lütfen tekrar deneyin',
        504,
      );
    } on http.ClientException {
      throw const ApiException(
        'network_error',
        'Bağlantı kurulamadı, internetinizi kontrol edin',
        503,
      );
    }

    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic>) decoded = parsed;
      } on FormatException {
        decoded = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final error = decoded?['error'];
    final code = error is Map && error['code'] is String
        ? error['code'] as String
        : 'http_${response.statusCode}';
    final message = error is Map && error['message'] is String
        ? error['message'] as String
        : 'Sunucu hatası (HTTP ${response.statusCode})';
    throw ApiException(code, message, response.statusCode);
  }
}

/// Uygulama genelinde tek istemci.
final ApiClient apiClient = ApiClient();
