import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, {this.status});

  @override
  String toString() => message;
}

/// Talks to the Laravel API and keeps the login token on the phone.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  /// Android emulator -> your computer. On a real phone use your PC's
  /// network address instead, e.g. http://192.168.1.20:8000/api
  ///static const String baseUrl = 'http://10.0.2.2:8000/api';
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  static const _tokenKey = 'auth_token';
  static const _timeout = Duration(seconds: 30);

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);
  Future<dynamic> post(String path, [Object? body]) =>
      _send('POST', path, body: body);
  Future<dynamic> put(String path, [Object? body]) =>
      _send('PUT', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
      String method,
      String path, {
        Object? body,
        Map<String, String>? query,
      }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final token = await readToken();
    if (token != null) headers['Authorization'] = 'Bearer $token';

    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await request.send().timeout(_timeout);
      final res = await http.Response.fromStream(streamed);
      return _handle(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The server took too long to respond. Try again.');
    } on FormatException {
      throw ApiException('The server sent an unexpected response.');
    } catch (_) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }

  dynamic _handle(http.Response res) {
    final dynamic data = res.body.isEmpty ? null : jsonDecode(res.body);
    final code = res.statusCode;
    if (code >= 200 && code < 300) return data;

    String? message = data is Map ? data['message']?.toString() : null;
    if (code == 422 && data is Map && data['errors'] is Map) {
      final errors = data['errors'] as Map;
      if (errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) message = first.first.toString();
      }
    }
    if (code == 401) message = 'Your session has expired. Please log in again.';
    if (code == 429) message = 'Too many attempts. Please wait a minute.';
    throw ApiException(message ?? 'Something went wrong ($code).', status: code);
  }
}