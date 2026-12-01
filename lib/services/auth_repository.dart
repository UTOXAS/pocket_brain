// ADDED: Auth repository
import 'package:dio/dio.dart';
import 'api_client.dart';
import '../utils/api_config.dart';

class AuthRepository {
  final ApiClient _client;

  AuthRepository(this._client);

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    String? fullName,
  }) async {
    final response = await _client.dio.post(
      ApiConfig.authRegister,
      data: {
        'email': email,
        'password': password,
        if (fullName != null) 'full_name': fullName,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final formData = FormData.fromMap({
      'username': email,
      'password': password,
    });
    final response = await _client.dio.post(
      ApiConfig.authLogin,
      data: formData,
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    final token = response.data['access_token'] as String;
    await _client.saveToken(token);
    return token;
  }

  Future<Map<String, dynamic>> me() async {
    final response = await _client.dio.get(ApiConfig.authMe);
    return response.data as Map<String, dynamic>;
  }

  Future<void> logout() async {
    await _client.clearToken();
  }

  Future<bool> get isLoggedIn => _client.isLoggedIn;
}
