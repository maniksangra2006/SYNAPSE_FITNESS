import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';

class AiRepository {
  final Dio _dio;

  AiRepository(DioClient dioClient) : _dio = dioClient.dio;

  Future<String> sendMessage(String message) async {
    try {
      final response = await _dio.post(
        '/ai/chat',
        data: {'message': message},
      );
      
      return response.data['reply'] ?? 'Failed to get a response.';
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) {
        throw resData['message'] ?? resData['detail'] ?? 'Failed to communicate with AI';
      }
      throw 'Failed to communicate with AI: ${e.message}';
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  Future<Map<String, dynamic>> getWorkoutPlan(String bodyPart) async {
    try {
      final response = await _dio.post(
        '/ai/recommend-workout',
        data: {'bodyPart': bodyPart},
      );
      return response.data;
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) {
        throw resData['message'] ?? resData['detail'] ?? 'Failed to generate workout plan';
      }
      throw 'Failed to generate workout plan: ${e.message}';
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  Future<Map<String, dynamic>> getNutritionPlan(String preference, double cals, double pro, double carbs, double fat) async {
    try {
      final response = await _dio.post(
        '/ai/recommend-nutrition',
        data: {
          'preference': preference,
          'calories': cals,
          'protein': pro,
          'carbs': carbs,
          'fat': fat,
        },
      );
      return response.data;
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) {
        throw resData['message'] ?? resData['detail'] ?? 'Failed to generate nutrition plan';
      }
      throw 'Failed to generate nutrition plan: ${e.message}';
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  Future<Map<String, dynamic>> getExerciseTutorial(String exercise) async {
    try {
      final response = await _dio.post(
        '/ai/exercise-video',
        data: {'exercise': exercise},
      );
      return response.data;
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) {
        throw resData['message'] ?? resData['detail'] ?? 'Failed to find video tutorial';
      }
      throw 'Failed to find video tutorial: ${e.message}';
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }
}
