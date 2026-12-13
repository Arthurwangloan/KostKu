import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> _headers({String? token}) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> get(String url, {String? token}) async {
    final response = await _client.get(
      Uri.parse(url),
      headers: _headers(token: token),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(
    String url, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await _client.post(
      Uri.parse(url),
      headers: _headers(token: token),
      body: jsonEncode(body ?? {}),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> postMultipart(
    String url, {
    required Map<String, String> fields,
    required String fileField,
    required List<int> fileBytes,
    required String fileName,
    String? token,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(url));

    request.headers['Accept'] = 'application/json';

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields.addAll(fields);

    request.files.add(
      http.MultipartFile.fromBytes(fileField, fileBytes, filename: fileName),
    );

    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> put(
    String url, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await _client.put(
      Uri.parse(url),
      headers: _headers(token: token),
      body: jsonEncode(body ?? {}),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> delete(String url, {String? token}) async {
    final response = await _client.delete(
      Uri.parse(url),
      headers: _headers(token: token),
    );

    return _handleResponse(response);
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    dynamic decoded;

    try {
      decoded = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : <String, dynamic>{};
    } on FormatException {
      final preview = response.body.replaceAll(RegExp(r'\s+'), ' ').trim();
      final shortened = preview.length > 300
          ? '${preview.substring(0, 300)}...'
          : preview;

      throw ApiException(
        message:
            'Respons server bukan JSON. '
            'HTTP ${response.statusCode}. '
            'Isi respons: $shortened',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      return {'data': decoded};
    }

    final message = decoded is Map
        ? decoded['message']?.toString() ?? 'Terjadi kesalahan.'
        : 'Terjadi kesalahan.';

    throw ApiException(message: message, statusCode: response.statusCode);
  }

  void dispose() {
    _client.close();
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException({required this.message, required this.statusCode});

  @override
  String toString() => message;
}
