import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/profile_repository.dart';

final dioClientProvider = Provider<DioClient>((ref) => DioClient());

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return ProfileRepository(dioClient);
});

// ─── Basic Profile State ──────────────────────────────────────────────────────

class ProfileState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic>? profileData;

  ProfileState({this.isLoading = false, this.error, this.profileData});

  ProfileState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? profileData,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      profileData: profileData ?? this.profileData,
    );
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  final ProfileRepository _repository;

  ProfileNotifier(this._repository) : super(ProfileState()) {
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _repository.getProfile();
      state = state.copyWith(isLoading: false, profileData: data);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final updatedData = await _repository.updateProfile(data);
      state = state.copyWith(isLoading: false, profileData: updatedData);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final profileNotifierProvider =
    StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier(ref.watch(profileRepositoryProvider));
});

// ─── Profile Summary State ────────────────────────────────────────────────────

class ProfileSummaryState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic>? data;

  ProfileSummaryState({this.isLoading = false, this.error, this.data});

  ProfileSummaryState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? data,
  }) {
    return ProfileSummaryState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      data: data ?? this.data,
    );
  }
}

class ProfileSummaryNotifier extends StateNotifier<ProfileSummaryState> {
  final ProfileRepository _repository;

  ProfileSummaryNotifier(this._repository) : super(ProfileSummaryState()) {
    fetch();
  }

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _repository.getProfileSummary();
      state = state.copyWith(isLoading: false, data: data);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> upsertGoals(Map<String, dynamic> goals) async {
    try {
      await _repository.upsertGoals(goals);
      await fetch(); // refresh after saving
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}

final profileSummaryProvider =
    StateNotifierProvider<ProfileSummaryNotifier, ProfileSummaryState>((ref) {
  return ProfileSummaryNotifier(ref.watch(profileRepositoryProvider));
});
