import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  const ApiException(this.message, this.status);
  @override
  String toString() => message;
}

class ApiClient {
  final http.Client client;
  ApiClient({http.Client? client}) : client = client ?? http.Client();
  String? token;
  Map<String, String> get headers => {
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };
  Uri uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');
  dynamic _decode(http.Response r) {
    dynamic data;
    try {
      data = jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      data = null;
    }
    if (r.statusCode >= 400) {
      final detail = data is Map ? data['detail'] : null;
      final message = detail is String
          ? detail
          : detail is List
          ? detail.map((x) => x is Map ? x['msg'] : x).join('; ')
          : 'Permintaan gagal (${r.statusCode}).';
      throw ApiException(message, r.statusCode);
    }
    return data;
  }

  Future<dynamic> get(String path) async => _decode(
    await client
        .get(uri(path), headers: headers)
        .timeout(const Duration(seconds: 25)),
  );
  Future<dynamic> send(
    String method,
    String path,
    Map<String, dynamic> data,
  ) async {
    final request = http.Request(method, uri(path))
      ..headers.addAll({...headers, 'Content-Type': 'application/json'})
      ..body = jsonEncode(data);
    return _decode(
      await http.Response.fromStream(
        await client.send(request).timeout(const Duration(seconds: 30)),
      ).timeout(const Duration(seconds: 30)),
    );
  }

  Future<dynamic> upload(
    String path,
    Map<String, String> fields,
    String file,
  ) async {
    final req = http.MultipartRequest('POST', uri(path))
      ..headers.addAll(headers)
      ..fields.addAll(fields)
      ..files.add(await http.MultipartFile.fromPath('foto', file));
    return _decode(
      await http.Response.fromStream(
        await client.send(req).timeout(const Duration(seconds: 60)),
      ).timeout(const Duration(seconds: 60)),
    );
  }
}
