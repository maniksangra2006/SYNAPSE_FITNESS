import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/activity_repository.dart';

final dioClientActivityProvider = Provider<DioClient>((ref) => DioClient());

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  final dioClient = ref.watch(dioClientActivityProvider);
  return ActivityRepository(dioClient);
});

class ActivityState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic>? activityData;

  ActivityState({
    this.isLoading = false,
    this.error,
    this.activityData,
  });

  ActivityState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? activityData,
  }) {
    return ActivityState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      activityData: activityData ?? this.activityData,
    );
  }
}

class ActivityNotifier extends StateNotifier<ActivityState> {
  final ActivityRepository _repository;
  StreamSubscription<StepCount>? _stepCountSubscription;
  int? _previousRawSteps;
  
  // Timer to batch backend updates so we don't spam the API on every single step
  Timer? _syncTimer;

  ActivityNotifier(this._repository) : super(ActivityState()) {
    fetchTodayActivity().then((_) {
      _initPedometer();
    });
  }

  @override
  void dispose() {
    _stepCountSubscription?.cancel();
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchTodayActivity() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _repository.getTodayActivity();
      state = state.copyWith(isLoading: false, activityData: data);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> _initPedometer() async {
    // Request permission for activity recognition
    if (await Permission.activityRecognition.request().isGranted) {
      _stepCountSubscription = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: _onStepCountError,
      );
      
      // Setup a periodic timer to sync live stats to the backend every 30 seconds
      _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _syncToBackend();
      });
    } else {
      print("Permission for Activity Recognition denied.");
    }
  }

  void _onStepCount(StepCount event) {
    if (state.activityData == null) return;
    
    // The pedometer package returns total steps since device boot.
    // We calculate the delta since the last event.
    if (_previousRawSteps == null) {
      _previousRawSteps = event.steps;
      return;
    }

    final delta = event.steps - _previousRawSteps!;
    if (delta <= 0) return;
    
    _previousRawSteps = event.steps;

    final currentData = Map<String, dynamic>.from(state.activityData!);
    
    // Parse current values
    final currentSteps = (currentData['steps'] ?? 0) as int;
    final currentDistance = (currentData['distance'] ?? 0.0) as double;
    final currentActiveCalories = (currentData['activeCalories'] ?? 0.0) as double;
    
    // Update logic:
    // Distance: ~0.762 meters per step (converted to km)
    // Calories: ~0.04 active kcal per step
    currentData['steps'] = currentSteps + delta;
    currentData['distance'] = currentDistance + ((delta * 0.762) / 1000.0);
    currentData['activeCalories'] = currentActiveCalories + (delta * 0.04);
    
    // Format floats to 2 decimal places to avoid long trailing digits
    currentData['distance'] = double.parse((currentData['distance'] as double).toStringAsFixed(2));
    currentData['activeCalories'] = double.parse((currentData['activeCalories'] as double).toStringAsFixed(2));

    state = state.copyWith(activityData: currentData);
  }

  void _onStepCountError(error) {
    print("Pedometer error: $error");
  }

  Future<void> _syncToBackend() async {
    if (state.activityData == null) return;
    // We update without setting isLoading to true, to keep UI smooth
    try {
      await _repository.updateTodayActivity(state.activityData!);
    } catch (e) {
      print("Failed to sync steps to backend: $e");
    }
  }

  Future<bool> updateTodayActivity(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final updatedData = await _repository.updateTodayActivity(data);
      state = state.copyWith(isLoading: false, activityData: updatedData);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> addWater(double amount) async {
    print("addWater called with amount $amount");
    if (state.activityData == null) {
      print("state.activityData is null! Returning early.");
      return;
    }
    
    final currentData = Map<String, dynamic>.from(state.activityData!);
    final waterRaw = currentData['waterIntake'];
    final currentWater = waterRaw != null ? (waterRaw as num).toDouble() : 0.0;
    
    currentData['waterIntake'] = currentWater + amount;
    
    // Format to 2 decimal places
    currentData['waterIntake'] = double.parse((currentData['waterIntake'] as double).toStringAsFixed(2));
    
    // Update local state instantly for UI responsiveness
    state = state.copyWith(activityData: currentData);
    
    // Sync to backend
    await _syncToBackend();
  }

  Future<void> addNutrition(double cals, double protein, double carbs, double fat) async {
    print("addNutrition called with cals: $cals, pro: $protein, carbs: $carbs, fat: $fat");
    if (state.activityData == null) {
      print("state.activityData is null! Returning early.");
      return;
    }
    
    final currentData = Map<String, dynamic>.from(state.activityData!);
    
    double _parse(dynamic val) {
      if (val == null) return 0.0;
      return (val as num).toDouble();
    }
    
    final currentCals = _parse(currentData['consumedCalories']);
    final currentPro = _parse(currentData['consumedProtein']);
    final currentCarbs = _parse(currentData['consumedCarbs']);
    final currentFat = _parse(currentData['consumedFat']);
    
    currentData['consumedCalories'] = double.parse((currentCals + cals).toStringAsFixed(1));
    currentData['consumedProtein'] = double.parse((currentPro + protein).toStringAsFixed(1));
    currentData['consumedCarbs'] = double.parse((currentCarbs + carbs).toStringAsFixed(1));
    currentData['consumedFat'] = double.parse((currentFat + fat).toStringAsFixed(1));
    
    // Update local state instantly for UI responsiveness
    state = state.copyWith(activityData: currentData);
    
    // Sync to backend
    await _syncToBackend();
  }
}

final activityNotifierProvider = StateNotifierProvider<ActivityNotifier, ActivityState>((ref) {
  return ActivityNotifier(ref.watch(activityRepositoryProvider));
});
