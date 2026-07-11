import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/activity_history_provider.dart';

class ActivityHistoryScreen extends ConsumerWidget {
  const ActivityHistoryScreen({Key? key}) : super(key: key);

  Widget _buildStatItem(IconData icon, String value, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.rajdhani(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.orbitron(
            color: Colors.grey,
            fontSize: 8,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsyncValue = ref.watch(activityHistoryProvider);

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: Text('ACTIVITY_HISTORY', style: GoogleFonts.orbitron()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.refresh(activityHistoryProvider),
          ),
        ],
      ),
      body: historyAsyncValue.when(
        data: (history) {
          if (history.isEmpty) {
            return Center(
              child: Text(
                'NO_DATA_FOUND',
                style: GoogleFonts.orbitron(color: Colors.grey, letterSpacing: 2),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: history.length,
            itemBuilder: (context, index) {
              final item = history[index];
              
              // Parse date
              DateTime date;
              try {
                date = DateTime.parse(item['date']);
              } catch (e) {
                date = DateTime.now();
              }
              final dateStr = DateFormat('MMM dd, yyyy').format(date);
              
              // Parse values safely
              final steps = item['steps']?.toString() ?? '0';
              final distance = item['distance']?.toString() ?? '0.0';
              final activeCalories = item['activeCalories']?.toString() ?? '0.0';
              final water = item['waterIntake']?.toString() ?? '0.0';

              final calories = item['consumedCalories']?.toString() ?? '0.0';
              final protein = item['consumedProtein']?.toString() ?? '0.0';
              final carbs = item['consumedCarbs']?.toString() ?? '0.0';
              final fat = item['consumedFat']?.toString() ?? '0.0';

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.fieldBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.neonGreen.withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.neonGreen.withOpacity(0.05),
                      blurRadius: 8,
                      spreadRadius: 1,
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateStr.toUpperCase(),
                      style: GoogleFonts.orbitron(
                        color: AppTheme.neonGreen,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(Icons.directions_walk, steps, 'STEPS', Colors.blueAccent),
                        _buildStatItem(Icons.route, distance, 'KM', Colors.orangeAccent),
                        _buildStatItem(Icons.local_fire_department, activeCalories, 'KCAL', Colors.redAccent),
                        _buildStatItem(Icons.water_drop, water, 'WATER (L)', Colors.cyanAccent),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: AppTheme.fieldBorder),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(Icons.restaurant, calories, 'CALORIES', AppTheme.neonGreen),
                        _buildStatItem(Icons.fitness_center, protein, 'PROTEIN (g)', Colors.redAccent),
                        _buildStatItem(Icons.grain, carbs, 'CARBS (g)', Colors.amberAccent),
                        _buildStatItem(Icons.opacity, fat, 'FATS (g)', Colors.purpleAccent),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.neonGreen),
        ),
        error: (error, stackTrace) => Center(
          child: Text(
            'ERROR: $error',
            style: const TextStyle(color: Colors.redAccent),
          ),
        ),
      ),
    );
  }
}
