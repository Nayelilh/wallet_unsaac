import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/network/api_failure.dart';

/// Cliente GET que devuelve JSON. Aplica timeout, traduce los códigos HTTP a
/// [ApiException] y reintenta una vez los fallos transitorios.
class JsonApiClient {
  JsonApiClient({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  final int maxRetries;

  Future<Map<String, dynamic>> getJson(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    var attempt = 0;
    while (true) {
      try {
        return await _getOnce(uri, headers);
      } on ApiException catch (error) {
        if (!error.reason.isTransient || attempt >= maxRetries) rethrow;
        attempt++;
      }
    }
  }

  Future<Map<String, dynamic>> _getOnce(
    Uri uri,
    Map<String, String> headers,
  ) async {
    final response = await _send(uri, headers);
    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      throw _fromStatus(status, response.body);
    }
    return _decode(response.body);
  }

  Future<http.Response> _send(Uri uri, Map<String, String> headers) async {
    try {
      return await _client
          .get(uri, headers: {'Accept': 'application/json', ...headers})
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException(ApiFailureReason.timeout);
    } on Exception {
      throw const ApiException(ApiFailureReason.network);
    }
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Cae al error de abajo.
    }
    throw const ApiException(ApiFailureReason.invalidResponse);
  }

  ApiException _fromStatus(int status, String body) {
    final reason = switch (status) {
      401 => ApiFailureReason.unauthorized,
      403 => ApiFailureReason.forbidden,
      404 => ApiFailureReason.notFound,
      429 => ApiFailureReason.rateLimited,
      >= 500 => ApiFailureReason.server,
      _ => ApiFailureReason.unexpected,
    };
    return ApiException(reason, statusCode: status, detail: _errorDetail(body));
  }

  String? _errorDetail(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['error-type'] ?? decoded['error'];
        return detail is String ? detail : null;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  void close() => _client.close();
}
