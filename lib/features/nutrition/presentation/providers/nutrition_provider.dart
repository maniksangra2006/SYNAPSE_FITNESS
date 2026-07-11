import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/nutrition_repository.dart';

final dioClientProvider = Provider<DioClient>((ref) => DioClient());

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return NutritionRepository(dioClient);
});

// Today's nutrition state
class TodayNutrition {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const TodayNutrition({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  factory TodayNutrition.fromMap(Map<String, dynamic> map) => TodayNutrition(
        calories: (map['calories'] as num?)?.toDouble() ?? 0,
        protein: (map['protein'] as num?)?.toDouble() ?? 0,
        carbs: (map['carbs'] as num?)?.toDouble() ?? 0,
        fat: (map['fat'] as num?)?.toDouble() ?? 0,
      );
}

class TodayNutritionNotifier extends AsyncNotifier<TodayNutrition> {
  @override
  Future<TodayNutrition> build() => _fetch();

  Future<TodayNutrition> _fetch() async {
    try {
      final repo = ref.read(nutritionRepositoryProvider);
      final data = await repo.getTodayNutrition();
      return TodayNutrition.fromMap(data);
    } catch (_) {
      // Return zeros if backend unreachable — UI will show empty state
      return const TodayNutrition();
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

final todayNutritionProvider =
    AsyncNotifierProvider<TodayNutritionNotifier, TodayNutrition>(
        TodayNutritionNotifier.new);
