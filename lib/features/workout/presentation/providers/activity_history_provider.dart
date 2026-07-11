import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'activity_provider.dart';

final activityHistoryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(activityRepositoryProvider);
  return repository.getActivityHistory();
});
