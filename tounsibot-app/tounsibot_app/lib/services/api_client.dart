import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);

  @override
  String toString() => message;
}

/// Petit client HTTP : ajoute le jeton JWT, décode le JSON et transforme les erreurs en messages lisibles.
class ApiClient {
  static String? token;

  /// Appelé quand le serveur répond 401 à une requête authentifiée (jeton expiré).
  static Future<void> Function()? onUnauthorized;

  static Future<dynamic> get(String path) => _send('GET', path);

  static Future<dynamic> post(String path, Map<String, dynamic> body, {bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);

  static Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);

  static Future<dynamic> delete(String path) => _send('DELETE', path);

  static Future<dynamic> _send(String method, String path,
      {Map<String, dynamic>? body, bool auth = true}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      if (auth && token != null) 'Authorization': 'Bearer $token',
    };

    http.Response res;
    try {
      final encoded = body == null ? null : jsonEncode(body);
      final Future<http.Response> call;
      switch (method) {
        case 'POST':
          call = http.post(uri, headers: headers, body: encoded);
          break;
        case 'PUT':
          call = http.put(uri, headers: headers, body: encoded);
          break;
        case 'DELETE':
          call = http.delete(uri, headers: headers);
          break;
        default:
          call = http.get(uri, headers: headers);
      }
      res = await call.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Le serveur met trop de temps à répondre.');
    } catch (_) {
      throw ApiException('Impossible de joindre le serveur. Vérifiez que le backend est lancé.');
    }

    dynamic data;
    if (res.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(res.bodyBytes));
      } catch (_) {
        data = null;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    if (res.statusCode == 401 && auth) {
      await onUnauthorized?.call();
      throw ApiException('Session expirée. Reconnectez-vous.', 401);
    }
    final msg = (data is Map && data['message'] is String)
        ? data['message'] as String
        : 'Erreur ${res.statusCode}';
    throw ApiException(msg, res.statusCode);
  }
}
