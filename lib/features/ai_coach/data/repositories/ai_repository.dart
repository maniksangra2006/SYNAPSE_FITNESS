import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';

class AiRepository {
  final Dio _dio;

  AiRepository(DioClient dioClient) : _dio = dioClient.dio;

  String _extractErr(DioException e, String fallback) {
    final resData = e.response?.data;
    if (resData is Map) {
      return (resData['message'] ?? resData['detail'] ?? fallback).toString();
    }
    return '$fallback: ${e.message}';
  }

  // ── Phase 7: Unified LangGraph Orchestrator Chat + History ─────────────────

  Future<Map<String, dynamic>> sendOrchestratorMessage(
    String message, {
    String threadId = 'default',
  }) async {
    try {
      final response = await _dio.post(
        '/agents/chat',
        data: {'message': message, 'threadId': threadId},
      );
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to communicate with AI orchestrator');
    }
  }

  Future<List<Map<String, dynamic>>> getConversationHistory({
    String threadId = 'default',
  }) async {
    try {
      final response = await _dio.get(
        '/agents/conversations',
        queryParameters: {'threadId': threadId},
      );
      return List<Map<String, dynamic>>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to load conversation history');
    }
  }

  Future<String> sendMessage(String message) async {
    final res = await sendOrchestratorMessage(message);
    return (res['reply'] ?? 'No response').toString();
  }

  // ── Phase 2: Workout Planning Agent + Human Approval ───────────────────────

  Future<Map<String, dynamic>> runWorkoutPlanningAgent(String focus) async {
    try {
      final response = await _dio.post(
        '/agents/workout-plan',
        data: {'focus': focus.isEmpty ? 'Full Program' : focus},
      );
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to run workout planning agent');
    }
  }

  Future<Map<String, dynamic>> approveWorkoutPlan(
    String planId, {
    required String decision, // APPROVED, REJECTED, MODIFIED
    int? feedbackScore,
    String? feedbackNotes,
  }) async {
    try {
      final response = await _dio.post(
        '/workouts/plans/$planId/approve',
        data: {
          'decision': decision,
          if (feedbackScore != null) 'feedbackScore': feedbackScore,
          if (feedbackNotes != null) 'feedbackNotes': feedbackNotes,
        },
      );
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to submit plan decision');
    }
  }

  Future<Map<String, dynamic>> getWorkoutPlan(String bodyPart) async {
    return runWorkoutPlanningAgent(bodyPart);
  }

  // ── Phase 3: Progress Analysis Agent ───────────────────────────────────────

  Future<Map<String, dynamic>> getProgressAnalysis({int days = 7}) async {
    try {
      final response = await _dio.get(
        '/agents/progress-analysis',
        queryParameters: {'days': days},
      );
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to run progress analysis');
    }
  }

  // ── Phase 6: Fitness RAG Knowledge Base ────────────────────────────────────

  Future<Map<String, dynamic>> queryFitnessRag(String question, {String? category}) async {
    try {
      final response = await _dio.post(
        '/rag/query',
        data: {
          'question': question,
          'topK': 3,
          if (category != null) 'category': category,
        },
      );
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to query fitness knowledge base');
    }
  }

  // ── Phase 1 & 4: Workout History & Vision Form Coaching ────────────────────

  Future<Map<String, dynamic>> logWorkoutHistory(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post('/workouts/history', data: payload);
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to log workout history');
    }
  }

  Future<List<Map<String, dynamic>>> getWorkoutHistory() async {
    try {
      final response = await _dio.get('/workouts/history');
      return List<Map<String, dynamic>>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to fetch workout history');
    }
  }

  Future<Map<String, dynamic>> submitFormSession(Map<String, dynamic> structuredCvJson) async {
    try {
      final response = await _dio.post('/vision/form-session', data: structuredCvJson);
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to analyze form session');
    }
  }

  Future<List<Map<String, dynamic>>> getFormHistory() async {
    try {
      final response = await _dio.get('/vision/form-history');
      return List<Map<String, dynamic>>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to load form history');
    }
  }

  // ── Legacy/Direct Endpoints ────────────────────────────────────────────────

  Future<Map<String, dynamic>> getNutritionPlan(
    String preference,
    double cals,
    double pro,
    double carbs,
    double fat,
  ) async {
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
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to generate nutrition plan');
    }
  }

  Future<Map<String, dynamic>> getExerciseTutorial(String exercise) async {
    try {
      final response = await _dio.post(
        '/ai/exercise-video',
        data: {'exercise': exercise},
      );
      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw _extractErr(e, 'Failed to find video tutorial');
    }
  }
}
