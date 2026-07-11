import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/ai_repository.dart';

final dioClientAiProvider = Provider<DioClient>((ref) => DioClient());

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  final dioClient = ref.watch(dioClientAiProvider);
  return AiRepository(dioClient);
});
