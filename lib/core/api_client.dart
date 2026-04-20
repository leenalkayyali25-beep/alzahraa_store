import 'dart:convert';
import 'package:http/http.dart' as http;
import 'preference_service.dart';

class ApiConfig {
  // HIDDEN FOR SECURITY: The real URL is stored in environment variables
  // during production builds. For the showcase, we use a placeholder.
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://api.your-store-domain.com/api/v1',
  );
}

class ApiClient {
  static final ApiClient _instance = ApiClient._();
  factory ApiClient() => _instance;

  ApiClient._();

  String get baseUrl => ApiConfig.baseUrl;

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? queryParams}) async {
    final String cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = queryParams != null && queryParams.isNotEmpty
        ? Uri.parse('$baseUrl$cleanPath').replace(queryParameters: queryParams)
        : Uri.parse('$baseUrl$cleanPath');
        
    final headers = await _headers();
    final response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 30));
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) async {
    final String cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$cleanPath');
    
    final headers = await _headers();
    final finalBody = jsonEncode(body ?? {});

    final response = await http.post(
      uri,
      headers: headers,
      body: finalBody,
    ).timeout(const Duration(seconds: 30));
    
    return _handleResponse(response);
  }

  Future<Map<String, String>> _headers() async {
    final token = await PreferenceService.getToken();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (e) {
      decoded = response.body;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is List) return {'data': decoded};
      return {'message': decoded.toString()};
    }
    
    String message = 'حدث خطأ ما (${response.statusCode})';
    if (decoded is Map) {
      message = decoded['message'] ?? decoded['error'] ?? message;
    }
    
    throw ApiException(response.statusCode, message);
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}
