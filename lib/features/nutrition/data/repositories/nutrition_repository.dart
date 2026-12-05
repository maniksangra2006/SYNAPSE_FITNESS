import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';

class NutritionRepository {
  final Dio _dio;

  NutritionRepository(DioClient dioClient) : _dio = dioClient.dio;

  Future<Map<String, dynamic>> getTodayNutrition() async {
    try {
      final response = await _dio.get('/nutrition/today');
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) throw resData['detail'] ?? 'Failed to fetch nutrition';
      throw 'Failed to fetch nutrition: ${e.message}';
    }
  }

  Future<void> quickLogMeal({
    required String name,
    required String mealType,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    String? portionEstimate,
    double uncertaintyPct = 0.0,
    List<dynamic> foodItems = const [],
    bool imageAnalyzed = false,
    Map<String, dynamic>? originalAiEstimate,
  }) async {
    try {
      await _dio.post('/nutrition/quick-log', data: {
        'name': name,
        'mealType': mealType,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        if (portionEstimate != null) 'portionEstimate': portionEstimate,
        'uncertaintyPct': uncertaintyPct,
        'foodItems': foodItems,
        'imageAnalyzed': imageAnalyzed,
        if (originalAiEstimate != null) 'originalAiEstimate': originalAiEstimate,
      });
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) throw resData['detail'] ?? 'Failed to log meal';
      throw 'Failed to log meal: ${e.message}';
    }
  }

  Future<Map<String, dynamic>> analyzeMealImage(String base64Image, {String? hint}) async {
    try {
      final response = await _dio.post(
        '/nutrition/analyze-image',
        data: {
          'imageBase64': base64Image,
          if (hint != null && hint.isNotEmpty) 'hint': hint,
        },
        options: Options(sendTimeout: const Duration(seconds: 30)),
      );
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      final resData = e.response?.data;
      if (resData is Map) throw resData['detail'] ?? 'Failed to analyze meal';
      throw 'Failed to analyze meal: ${e.message}';
    }
  }

  Future<List<Map<String, dynamic>>> searchFoods(String query) async {
    try {
      final response = await _dio.get('/nutrition/foods/search', queryParameters: {'q': query});
      return List<Map<String, dynamic>>.from(response.data);
    } on DioException catch (e) {
      throw 'Failed to search foods: ${e.message}';
    }
  }

  Future<List<Map<String, dynamic>>> getMealHistory() async {
    try {
      final response = await _dio.get('/nutrition/history');
      return List<Map<String, dynamic>>.from(response.data);
    } on DioException catch (e) {
      throw 'Failed to load history: ${e.message}';
    }
  }
}
