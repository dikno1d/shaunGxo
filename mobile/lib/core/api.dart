import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int status;
  final String? code;
  final Map<String, dynamic>? data;

  ApiException(this.message, this.status, {this.code, this.data});

  bool get isAuthError => status == 401 || status == 403;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({String? baseUrl}) : _baseUrl = _clean(baseUrl ?? defaultBaseUrl());

  static const renderBaseUrl = 'https://shaungxo.onrender.com';

  String _baseUrl;
  String? token;
  final http.Client _client = http.Client();

  String get baseUrl => _baseUrl;

  set baseUrl(String value) => _baseUrl = _clean(value);

  static String _clean(String value) {
    var v = value.trim();
    if (v.isEmpty) return defaultBaseUrl();
    if (v.endsWith('/')) v = v.substring(0, v.length - 1);
    if (!v.startsWith('http://') && !v.startsWith('https://')) v = 'http://$v';
    return v;
  }

  static String defaultBaseUrl() {
    const override = String.fromEnvironment('API_BASE');
    if (override.isNotEmpty) return override;
    if (kDebugMode) {
      if (kIsWeb) return 'http://localhost:4000';
      if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:4000';
      return 'http://localhost:4000';
    }
    return renderBaseUrl;
  }

  Map<String, String> _headers({bool auth = true}) {
    final headers = <String, String>{'Content-Type': 'application/json', 'Accept': 'application/json'};
    if (auth && token != null && token!.isNotEmpty) headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: {...uri.queryParameters, ...query});
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) async {
    final uri = _uri(path, query);
    final payload = body == null ? null : jsonEncode(body);
    http.Response res;
    try {
      switch (method) {
        case 'GET':
          res = await _client.get(uri, headers: _headers(auth: auth)).timeout(const Duration(seconds: 40));
        case 'POST':
          res = await _client.post(uri, headers: _headers(auth: auth), body: payload).timeout(const Duration(seconds: 60));
        case 'PATCH':
          res = await _client.patch(uri, headers: _headers(auth: auth), body: payload).timeout(const Duration(seconds: 40));
        case 'PUT':
          res = await _client.put(uri, headers: _headers(auth: auth), body: payload).timeout(const Duration(seconds: 40));
        case 'DELETE':
          res = await _client.delete(uri, headers: _headers(auth: auth)).timeout(const Duration(seconds: 40));
        default:
          throw ApiException('Unsupported method', 0);
      }
    } on TimeoutException {
      throw ApiException('The server took too long to respond. Check your connection and try again.', 0);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Cannot reach the BioPulse server at $_baseUrl. Is it running?', 0);
    }

    dynamic data;
    if (res.body.isNotEmpty) {
      try {
        data = jsonDecode(res.body);
      } catch (_) {
        data = res.body;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    final map = data is Map ? Map<String, dynamic>.from(data) : null;
    final message = map?['error']?.toString() ?? 'Request failed (${res.statusCode})';
    throw ApiException(message, res.statusCode, code: map?['code']?.toString(), data: map);
  }

  Future<dynamic> get(String path, {Map<String, String>? query, bool auth = true}) =>
      _send('GET', path, query: query, auth: auth);

  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _send('PATCH', path, body: body, auth: auth);

  Future<dynamic> put(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _send('PUT', path, body: body, auth: auth);

  Future<dynamic> delete(String path, {bool auth = true}) => _send('DELETE', path, auth: auth);
}
