import '../core/api_client.dart';
import '../core/preference_service.dart';

class AuthService {
  final _api = ApiClient();

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api.post('/login', body: {
        'email': email,
        'password': password,
      });
      
      final String? token = response['token'] ?? response['data']?['token'] ?? response['access_token'] ?? response['data']?['access_token'];
      if (token != null) {
        await PreferenceService.setToken(token);
      }
      
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    return await _api.get('/profile');
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
    required String phone,
    required String userType,
    String? password,
    String? passwordConfirmation,
  }) async {
    final body = {
      'name': name,
      'email': email,
      'phone': phone,
      'user_type': userType,
    };
    if (password != null && password.isNotEmpty) {
      body['password'] = password;
      body['password_confirmation'] = passwordConfirmation ?? '';
    }
    return await _api.post('/profile', body: body);
  }

  Future<void> logout() async {
    try {
      await _api.post('/logout');
    } catch (e) {
      print("Logout server error: $e");
    } finally {
      await PreferenceService.clearAuth();
    }
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String userType,
  }) async {
    try {
      final response = await _api.post('/register', body: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'user_type': userType,
        'terms': true,
      });
      
      final String? token = response['token'] ?? response['data']?['token'];
      if (token != null) {
        await PreferenceService.setToken(token);
      }
      
      return response;
    } catch (e) {
      rethrow;
    }
  }
}
