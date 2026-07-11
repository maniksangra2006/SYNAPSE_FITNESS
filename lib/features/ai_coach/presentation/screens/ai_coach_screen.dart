import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/ai_provider.dart';

class AiCoachScreen extends ConsumerStatefulWidget {
  const AiCoachScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends ConsumerState<AiCoachScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        appBar: AppBar(
          title: Text(
            'AI_COACH',
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          bottom: TabBar(
            indicatorColor: AppTheme.neonGreen,
            labelColor: AppTheme.neonGreen,
            unselectedLabelColor: Colors.grey,
            labelStyle: GoogleFonts.orbitron(fontWeight: FontWeight.bold, fontSize: 12),
            tabs: const [
              Tab(text: "WORKOUT PLANNER"),
              Tab(text: "NUTRITION COACH"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _WorkoutPlannerTab(),
            _NutritionCoachTab(),
          ],
        ),
      ),
    );
  }
}

class _WorkoutPlannerTab extends ConsumerStatefulWidget {
  const _WorkoutPlannerTab({Key? key}) : super(key: key);

  @override
  ConsumerState<_WorkoutPlannerTab> createState() => _WorkoutPlannerTabState();
}

class _WorkoutPlannerTabState extends ConsumerState<_WorkoutPlannerTab> {
  bool _isLoading = false;
  Map<String, dynamic>? _plan;
  String? _error;
  final TextEditingController _bodyPartController = TextEditingController();

  Future<void> _generatePlan() async {
    final bodyPart = _bodyPartController.text.trim();
    if (bodyPart.isEmpty) {
      setState(() => _error = 'Please enter a body part.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _plan = null;
    });

    try {
      final repository = ref.read(aiRepositoryProvider);
      final plan = await repository.getWorkoutPlan(bodyPart);
      setState(() {
        _plan = plan;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to generate plan: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Get a personalized workout plan generated instantly by Gemini AI based on your profile.',
            style: GoogleFonts.rajdhani(color: Colors.grey, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _bodyPartController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Which body part to train?',
              labelStyle: const TextStyle(color: Colors.grey),
              hintText: 'e.g. Chest, Legs, Full Body',
              hintStyle: const TextStyle(color: Colors.white38),
              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.fieldBorder)),
              focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppTheme.neonGreen)),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _generatePlan,
            icon: _isLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                : const Icon(Icons.fitness_center, color: Colors.black),
            label: Text(
              _isLoading ? 'GENERATING...' : 'GENERATE WORKOUT PLAN',
              style: GoogleFonts.orbitron(color: Colors.black, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.neonGreen,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 24),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          if (_plan != null)
            _buildPlanCard(),
        ],
      ),
    );
  }

  Widget _buildPlanCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.fieldBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.neonGreen.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'WORKOUT PLAN',
                style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (_plan!['estimatedDuration'] != null)
                Text(
                  _plan!['estimatedDuration'],
                  style: GoogleFonts.rajdhani(color: Colors.grey, fontSize: 16),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_plan!['focusAreas'] != null) ...[
            Text('FOCUS AREAS:', style: GoogleFonts.rajdhani(color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (_plan!['focusAreas'] as List).map((area) => Chip(
                label: Text(area.toString().toUpperCase(), style: const TextStyle(fontSize: 12, color: Colors.black)),
                backgroundColor: AppTheme.neonGreen,
              )).toList(),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            _plan!['content'] ?? 'No content',
            style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _NutritionCoachTab extends ConsumerStatefulWidget {
  const _NutritionCoachTab({Key? key}) : super(key: key);

  @override
  ConsumerState<_NutritionCoachTab> createState() => _NutritionCoachTabState();
}

class _NutritionCoachTabState extends ConsumerState<_NutritionCoachTab> {
  bool _isLoading = false;
  Map<String, dynamic>? _plan;
  String? _error;

  String _preference = 'Non-Veg';
  final TextEditingController _calsController = TextEditingController();
  final TextEditingController _proController = TextEditingController();
  final TextEditingController _carbsController = TextEditingController();
  final TextEditingController _fatController = TextEditingController();

  Future<void> _generatePlan() async {
    final cals = double.tryParse(_calsController.text);
    final pro = double.tryParse(_proController.text);
    final carbs = double.tryParse(_carbsController.text);
    final fat = double.tryParse(_fatController.text);

    if (cals == null || pro == null || carbs == null || fat == null) {
      setState(() => _error = 'Please enter valid numbers for all macros.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _plan = null;
    });

    try {
      final repository = ref.read(aiRepositoryProvider);
      final plan = await repository.getNutritionPlan(_preference, cals, pro, carbs, fat);
      setState(() {
        _plan = plan;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to generate plan: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Get daily macro targets and a meal suggestion powered by Gemini AI.',
            style: GoogleFonts.rajdhani(color: Colors.grey, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            value: _preference,
            dropdownColor: AppTheme.darkBg,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Dietary Preference',
              labelStyle: const TextStyle(color: Colors.grey),
              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.fieldBorder)),
              focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppTheme.neonGreen)),
            ),
            items: ['Veg', 'Non-Veg'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (val) => setState(() => _preference = val!),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _calsController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Calories (kcal)',
                    labelStyle: const TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.fieldBorder)),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppTheme.neonGreen)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _proController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Protein (g)',
                    labelStyle: const TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.fieldBorder)),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppTheme.neonGreen)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _carbsController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Carbs (g)',
                    labelStyle: const TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.fieldBorder)),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppTheme.neonGreen)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _fatController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Fats (g)',
                    labelStyle: const TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.fieldBorder)),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppTheme.neonGreen)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _generatePlan,
            icon: _isLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                : const Icon(Icons.restaurant, color: Colors.black),
            label: Text(
              _isLoading ? 'GENERATING...' : 'GENERATE NUTRITION PLAN',
              style: GoogleFonts.orbitron(color: Colors.black, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.neonGreen,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 24),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          if (_plan != null)
            _buildPlanCard(),
        ],
      ),
    );
  }

  Widget _buildPlanCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.fieldBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.neonGreen.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DAILY TARGETS',
            style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMacroItem('CALORIES', _plan!['calories'].toString(), AppTheme.neonGreen),
              _buildMacroItem('PROTEIN', '${_plan!['protein']}g', Colors.redAccent),
              _buildMacroItem('CARBS', '${_plan!['carbs']}g', Colors.amberAccent),
              _buildMacroItem('FAT', '${_plan!['fat']}g', Colors.purpleAccent),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'MEAL SUGGESTION',
            style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            _plan!['mealSuggestion'] ?? 'No suggestion provided.',
            style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildMacroItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.orbitron(color: color, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.rajdhani(color: Colors.grey, fontSize: 12),
        ),
      ],
    );
  }
}
