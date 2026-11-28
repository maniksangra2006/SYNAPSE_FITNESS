import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/presentation/screens/auth_screen.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/workout/presentation/screens/dashboard_screen.dart';
import '../features/ai_coach/presentation/screens/ai_coach_screen.dart';
import '../features/workout/presentation/screens/workout_tracking_screen.dart';
import '../features/workout/presentation/screens/activity_history_screen.dart';
import '../features/nutrition/presentation/screens/nutrition_screen.dart';
import '../features/profile/presentation/screens/profile_setup_screen.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/computer_vision/presentation/screens/exercise_tutorial_screen.dart';
import '../features/computer_vision/presentation/screens/exercise_picker_screen.dart';
import '../features/computer_vision/presentation/screens/vision_trainer_landing_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    redirect: (context, state) {
      // Login check bypassed for easy presentation
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const AuthScreen(initialIsLogin: true),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const AuthScreen(initialIsLogin: false),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/workout',
        builder: (context, state) => const WorkoutTrackingScreen(),
      ),
      GoRoute(
        path: '/ai-coach',
        builder: (context, state) => const AiCoachScreen(),
      ),
      GoRoute(
        path: '/nutrition',
        builder: (context, state) => const NutritionScreen(),
      ),
      GoRoute(
        path: '/activity-history',
        builder: (context, state) => const ActivityHistoryScreen(),
      ),
      GoRoute(
        path: '/exercise-tutorial',
        builder: (context, state) => const VisionTrainerLandingScreen(),
      ),
      GoRoute(
        path: '/vision-trainer',
        builder: (context, state) => const ExercisePickerScreen(),
      ),
    ],
  );
});
