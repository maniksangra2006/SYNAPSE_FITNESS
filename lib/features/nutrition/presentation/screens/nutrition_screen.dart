import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/nutrition_provider.dart';
import 'add_meal_screen.dart';
import 'meal_log_choice_sheet.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({Key? key}) : super(key: key);

  Widget _buildMacroBar(String label, double current, double goal, Color color) {
    final percent = goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.orbitron(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
            Text('${current.toStringAsFixed(0)}g', style: GoogleFonts.rajdhani(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(color: AppTheme.darkBg, borderRadius: BorderRadius.circular(4)),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: percent,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
                boxShadow: [BoxShadow(color: color.withOpacity(0.5), blurRadius: 5)],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nutritionAsync = ref.watch(todayNutritionProvider);

    // Approximate daily goals (can be personalized later)
    const double calGoal = 2200;
    const double proteinGoal = 150;
    const double carbGoal = 260;
    const double fatGoal = 75;

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBg,
        title: Text(
          'NUTRITION_MATRIX',
          style: GoogleFonts.orbitron(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.neonGreen),
            onPressed: () => ref.read(todayNutritionProvider.notifier).refresh(),
          ),
        ],
      ),
      body: nutritionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen)),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, color: Colors.white38, size: 48),
              const SizedBox(height: 12),
              Text('Could not load nutrition data', style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 16)),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.read(todayNutritionProvider.notifier).refresh(),
                child: Text('RETRY', style: GoogleFonts.orbitron(color: AppTheme.neonGreen)),
              ),
            ],
          ),
        ),
        data: (nutrition) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Calorie ring
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.fieldBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.fieldBorder),
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 160,
                          height: 160,
                          child: CircularProgressIndicator(
                            value: (nutrition.calories / calGoal).clamp(0.0, 1.0),
                            strokeWidth: 14,
                            backgroundColor: AppTheme.darkBg,
                            color: AppTheme.neonGreen,
                          ),
                        ),
                        Column(
                          children: [
                            Text(
                              nutrition.calories.toStringAsFixed(0),
                              style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold),
                            ),
                            Text('KCAL TODAY', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 10, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('/ ${calGoal.toInt()} goal', style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 13)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _buildMacroBar('PROTEIN', nutrition.protein, proteinGoal, Colors.blueAccent),
                    _buildMacroBar('CARBS', nutrition.carbs, carbGoal, Colors.orangeAccent),
                    _buildMacroBar('FATS', nutrition.fat, fatGoal, Colors.redAccent),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Quick summary row
              Row(
                children: [
                  _buildStatCard('PROTEIN', '${nutrition.protein.toStringAsFixed(0)}g', Colors.blueAccent),
                  const SizedBox(width: 12),
                  _buildStatCard('CARBS', '${nutrition.carbs.toStringAsFixed(0)}g', Colors.orangeAccent),
                  const SizedBox(width: 12),
                  _buildStatCard('FAT', '${nutrition.fat.toStringAsFixed(0)}g', Colors.redAccent),
                ],
              ),

              const SizedBox(height: 32),
              Text('AI_INSIGHT', style: GoogleFonts.orbitron(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.fieldBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.neonGreen.withOpacity(0.3)),
                  boxShadow: [BoxShadow(color: AppTheme.neonGreen.withOpacity(0.05), blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: AppTheme.neonGreen),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        nutrition.calories == 0
                            ? 'No meals logged today. Tap + to log your first meal!'
                            : 'You\'ve consumed ${nutrition.calories.toStringAsFixed(0)} kcal with ${nutrition.protein.toStringAsFixed(0)}g protein today. Keep it up!',
                        style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMealChoice(context, ref),
        backgroundColor: AppTheme.neonGreen,
        icon: const Icon(Icons.add, color: Colors.black),
        label: Text('LOG MEAL', style: GoogleFonts.orbitron(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }

  void _showAddMealChoice(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (modalCtx) => MealLogChoiceSheet(
        onChoice: (int tab) async {
          Navigator.of(modalCtx).pop();
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProviderScope(
                parent: ProviderScope.containerOf(context),
                child: AddMealScreen(initialTab: tab),
              ),
            ),
          );
          ref.read(todayNutritionProvider.notifier).refresh();
        },
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: AppTheme.fieldBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(value, style: GoogleFonts.rajdhani(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.orbitron(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
