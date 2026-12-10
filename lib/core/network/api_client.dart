import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latihan_009_aplikasi_mobile/core/config/api_config.dart';
import 'package:latihan_009_aplikasi_mobile/core/errors/api_exception.dart';

/// HTTP client terpusat yang menyertakan Firebase ID Token sebagai Bearer token.
class ApiClient {
  final http.Client _httpClient;
  final Future<String?> Function()? tokenProvider;

  ApiClient({
    http.Client? httpClient,
    this.tokenProvider,
  }) : _httpClient = httpClient ?? http.Client();

  Future<Map<String, String>> _headers() async {
    String? idToken;
    if (tokenProvider != null) {
      idToken = await tokenProvider!();
    } else {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw const ApiException('Anda belum login', statusCode: 401);
      }
      idToken = await user.getIdToken();
    }

    if (idToken == null || idToken.isEmpty) {
      throw const ApiException('Token autentikasi tidak tersedia', statusCode: 401);
    }

    return {
      'Authorization': 'Bearer $idToken',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
  }

  /// Mengirim request ke [path] dan mengembalikan JSON respons terdekode.
  /// Melempar [ApiException] jika gagal atau respons `success != true`.
  Future<Map<String, dynamic>> send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = await _headers();
    final encoded = body == null ? null : jsonEncode(body);

    http.Response response;
    try {
      final Future<http.Response> request = switch (method) {
        'GET' => _httpClient.get(url, headers: headers),
        'POST' => _httpClient.post(url, headers: headers, body: encoded),
        'PUT' => _httpClient.put(url, headers: headers, body: encoded),
        'PATCH' => _httpClient.patch(url, headers: headers, body: encoded),
        'DELETE' => _httpClient.delete(url, headers: headers, body: encoded),
        _ => throw ArgumentError('Method tidak dikenal: $method'),
      };
      response = await request.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi nanti.');
    } on http.ClientException catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server (${ApiConfig.baseUrl}).\n${e.message}',
      );
    }

    debugPrint('[API] $method $path -> ${response.statusCode}');

    Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw ApiException(
        'Respons server bukan JSON (status ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (json['success'] != true) {
      final errors = (json['errors'] as Map?)?.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          ) ??
          const <String, String>{};
      throw ApiException(
        json['message']?.toString() ?? 'Terjadi kesalahan',
        statusCode: response.statusCode,
        fieldErrors: errors,
      );
    }

    return json;
  }
}
