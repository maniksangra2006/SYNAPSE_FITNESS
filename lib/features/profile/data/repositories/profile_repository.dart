import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';

class ProfileRepository {
  final Dio _dio;

  ProfileRepository(DioClient dioClient) : _dio = dioClient.dio;

  Future<Map<String, dynamic>> getProfile() async {
    try {
      final response = await _dio.get('/users/profile');
      return response.data;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) throw data['message'] ?? data['detail'] ?? 'Failed to load profile';
      throw 'Failed to load profile: ${e.message}';
    }
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/users/profile', data: data);
      return response.data;
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) throw resData['message'] ?? resData['detail'] ?? 'Failed to update profile';
      throw 'Failed to update profile: ${e.message}';
    }
  }

  Future<Map<String, dynamic>> getProfileSummary() async {
    try {
      final response = await _dio.get('/users/profile/summary');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) throw data['detail'] ?? 'Failed to load summary';
      throw 'Failed to load profile summary: ${e.message}';
    }
  }

  Future<void> upsertGoals(Map<String, dynamic> goals) async {
    try {
      await _dio.put('/users/goals', data: goals);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) throw data['detail'] ?? 'Failed to update goals';
      throw 'Failed to update goals: ${e.message}';
    }
  }

  Future<Map<String, dynamic>> getFitnessProfile() async {
    try {
      final response = await _dio.get('/users/fitness-profile');
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) throw data['detail'] ?? 'Failed to fetch fitness profile';
      throw 'Failed to fetch fitness profile: ${e.message}';
    }
  }

  Future<Map<String, dynamic>> updateFitnessProfile(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.put('/users/fitness-profile', data: payload);
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) throw data['detail'] ?? 'Failed to update fitness profile';
      throw 'Failed to update fitness profile: ${e.message}';
    }
  }
}
