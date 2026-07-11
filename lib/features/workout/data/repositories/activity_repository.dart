import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';

class ActivityRepository {
  final Dio _dio;

  ActivityRepository(DioClient dioClient) : _dio = dioClient.dio;

  Future<Map<String, dynamic>> getTodayActivity() async {
    try {
      final response = await _dio.get('/activity/today');
      return response.data;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        throw data['message'] ?? data['detail'] ?? 'Failed to load activity';
      }
      throw 'Failed to load activity: ${e.message}';
    }
  }

  Future<Map<String, dynamic>> updateTodayActivity(Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/activity/today', data: data);
      return response.data;
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) {
        throw resData['message'] ?? resData['detail'] ?? 'Failed to update activity';
      }
      throw 'Failed to update activity: ${e.message}';
    }
  }

  Future<List<Map<String, dynamic>>> getActivityHistory() async {
    try {
      final response = await _dio.get('/activity/history');
      final data = response.data as List;
      return data.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) {
        throw resData['message'] ?? resData['detail'] ?? 'Failed to load history';
      }
      throw 'Failed to load history: ${e.message}';
    }
  }
}
