import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthRepository {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  AuthRepository(DioClient dioClient, this._storage) : _dio = dioClient.dio;

  Future<bool> hasToken() async {
    final token = await _storage.read(key: 'accessToken');
    return token != null && token.isNotEmpty;
  }

  Future<bool> login(String email, String password) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final requiresOtp = response.data['requiresOtp'] ?? true;
      
      if (!requiresOtp) {
        final accessToken = response.data['tokens']['accessToken'];
        final refreshToken = response.data['tokens']['refreshToken'];

        await _storage.write(key: 'accessToken', value: accessToken);
        await _storage.write(key: 'refreshToken', value: refreshToken);
      }

      return requiresOtp;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        throw data['message'] ?? data['detail'] ?? 'Login failed';
      }
      throw 'Login failed: ${e.message}';
    }
  }

  Future<String> signup(String email, String password, String firstName, String lastName) async {
    try {
      final response = await _dio.post('/auth/signup', data: {
        'email': email,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
      });

      return response.data['message'];
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        throw data['message'] ?? data['detail'] ?? 'Signup failed';
      }
      throw 'Signup failed: ${e.message}';
    }
  }

  Future<void> verifyOtp(String email, String otp) async {
    try {
      final response = await _dio.post('/auth/verify-otp', data: {
        'email': email,
        'otp': otp,
      });

      final accessToken = response.data['tokens']['accessToken'];
      final refreshToken = response.data['tokens']['refreshToken'];

      await _storage.write(key: 'accessToken', value: accessToken);
      await _storage.write(key: 'refreshToken', value: refreshToken);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        throw data['message'] ?? data['detail'] ?? 'OTP verification failed';
      }
      throw 'OTP verification failed: ${e.message}';
    }
  }

  Future<void> saveTokens(String accessToken, String refreshToken) async {
    await _storage.write(key: 'accessToken', value: accessToken);
    await _storage.write(key: 'refreshToken', value: refreshToken);
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout').timeout(const Duration(seconds: 2));
    } catch (_) {}
    await _storage.deleteAll();
  }

  Future<String> forgotPassword(String email) async {
    try {
      final response = await _dio.post('/auth/forgot-password', data: {
        'email': email,
      });
      return response.data['message'];
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        throw data['message'] ?? data['detail'] ?? 'Failed to send recovery email';
      }
      throw 'Failed to send recovery email: ${e.message}';
    }
  }

  Future<String> resetPassword(String email, String otp, String newPassword) async {
    try {
      final response = await _dio.post('/auth/reset-password', data: {
        'email': email,
        'otp': otp,
        'newPassword': newPassword,
      });
      return response.data['message'];
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        throw data['message'] ?? data['detail'] ?? 'Failed to reset password';
      }
      throw 'Failed to reset password: ${e.message}';
    }
  }
}
