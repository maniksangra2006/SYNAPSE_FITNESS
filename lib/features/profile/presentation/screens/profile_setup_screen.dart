import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Controllers for Edit Profile
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  String _selectedGoal = 'HYPERTROPHY';

  // Controllers for Custom Goals
  final _goalCalsController = TextEditingController();
  final _goalProteinController = TextEditingController();
  final _goalWorkoutsController = TextEditingController();
  final _goalWeightController = TextEditingController();

  bool _isSavingProfile = false;
  bool _isSavingGoals = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileSummaryProvider.notifier).fetch();
      _loadInitialData();
    });
  }

  void _loadInitialData() {
    final basicState = ref.read(profileNotifierProvider);
    if (basicState.profileData != null) {
      final data = basicState.profileData!;
      if (data['age'] != null) _ageController.text = data['age'].toString();
      if (data['weight'] != null) _weightController.text = data['weight'].toString();
      if (data['height'] != null) _heightController.text = data['height'].toString();
      if (data['fitnessGoal'] != null) _selectedGoal = data['fitnessGoal'];
    }

    final summaryState = ref.read(profileSummaryProvider);
    if (summaryState.data != null) {
      final goals = summaryState.data!['goals'] ?? {};
      if (goals['dailyCalories'] != null) _goalCalsController.text = goals['dailyCalories'].toString();
      if (goals['dailyProtein'] != null) _goalProteinController.text = goals['dailyProtein'].toString();
      if (goals['weeklyWorkouts'] != null) _goalWorkoutsController.text = goals['weeklyWorkouts'].toString();
      if (goals['targetWeight'] != null) _goalWeightController.text = goals['targetWeight'].toString();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _goalCalsController.dispose();
    _goalProteinController.dispose();
    _goalWorkoutsController.dispose();
    _goalWeightController.dispose();
    super.dispose();
  }

  Future<void> _updateProfileStats() async {
    final age = int.tryParse(_ageController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());
    final height = double.tryParse(_heightController.text.trim());

    if (age == null || weight == null || height == null) {
      _showSnackbar('Please enter valid profile details.', isError: true);
      return;
    }

    setState(() => _isSavingProfile = true);
    final data = {
      'age': age,
      'weight': weight,
      'height': height,
      'fitnessGoal': _selectedGoal,
    };

    final success = await ref.read(profileNotifierProvider.notifier).updateProfile(data);
    if (success) {
      // Refresh the summary statistics too
      await ref.read(profileSummaryProvider.notifier).fetch();
      _showSnackbar('Profile configuration updated successfully!');
    } else {
      final err = ref.read(profileNotifierProvider).error ?? 'Failed to update profile';
      _showSnackbar(err, isError: true);
    }
    setState(() => _isSavingProfile = false);
  }

  Future<void> _updateNutritionGoals() async {
    final cals = double.tryParse(_goalCalsController.text.trim());
    final protein = double.tryParse(_goalProteinController.text.trim());
    final workouts = int.tryParse(_goalWorkoutsController.text.trim());
    final targetW = double.tryParse(_goalWeightController.text.trim());

    setState(() => _isSavingGoals = true);
    final success = await ref.read(profileSummaryProvider.notifier).upsertGoals({
      if (cals != null) 'dailyCalories': cals,
      if (protein != null) 'dailyProtein': protein,
      if (workouts != null) 'weeklyWorkouts': workouts,
      if (targetW != null) 'targetWeight': targetW,
    });

    if (success) {
      _showSnackbar('Custom fitness objectives saved!');
    } else {
      final err = ref.read(profileSummaryProvider).error ?? 'Failed to update goals';
      _showSnackbar(err, isError: true);
    }
    setState(() => _isSavingGoals = false);
  }

  void _showSnackbar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.rajdhani(color: isError ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: isError ? Colors.redAccent : AppTheme.neonGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Listen to load updates
    ref.listen<ProfileSummaryState>(profileSummaryProvider, (prev, next) {
      if (prev?.data == null && next.data != null) {
        _loadInitialData();
      }
    });

    final summaryState = ref.watch(profileSummaryProvider);
    final basicState = ref.watch(profileNotifierProvider);

    final isLoading = summaryState.isLoading || basicState.isLoading;

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBg,
        elevation: 0,
        title: Text(
          'USER_METRICS',
          style: GoogleFonts.orbitron(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.neonGreen),
            onPressed: () {
              ref.read(profileNotifierProvider.notifier).fetchProfile();
              ref.read(profileSummaryProvider.notifier).fetch();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.neonGreen,
          labelColor: AppTheme.neonGreen,
          unselectedLabelColor: Colors.white38,
          indicatorSize: TabBarIndicatorSize.tab,
          labelStyle: GoogleFonts.orbitron(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
          tabs: const [
            Tab(icon: Icon(Icons.analytics_outlined), text: 'STATS'),
            Tab(icon: Icon(Icons.track_changes), text: 'GOALS'),
            Tab(icon: Icon(Icons.emoji_events_outlined), text: 'BADGES'),
            Tab(icon: Icon(Icons.manage_accounts_outlined), text: 'EDIT'),
          ],
        ),
      ),
      body: isLoading && summaryState.data == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildStatsTab(summaryState.data ?? {}),
                _buildGoalsTab(),
                _buildBadgesTab(summaryState.data ?? {}),
                _buildEditProfileTab(),
              ],
            ),
    );
  }

  // ─── Tab 1: Stats & Insights ────────────────────────────────────────────────

  Widget _buildStatsTab(Map<String, dynamic> data) {
    final profile = data['profile'] ?? {};
    final streak = data['streak'] ?? {'current': 0, 'best': 0};
    final progress = data['goalProgress'] as List? ?? [];
    final recentMeals = data['recentMeals'] as List? ?? [];

    final bmi = profile['bmi']?.toString() ?? 'N/A';
    final bmiCat = profile['bmiCategory'] ?? 'Set age/height/weight';
    final tdee = profile['tdee']?.toString() ?? 'N/A';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // BMI & TDEE Header Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricDashboardCard(
                  'BODY MASS INDEX',
                  bmi,
                  bmiCat,
                  Icons.scale_rounded,
                  Colors.blueAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricDashboardCard(
                  'DAILY TDEE EST.',
                  tdee == 'N/A' ? 'N/A' : '$tdee kcal',
                  'Total Energy Needs',
                  Icons.bolt_rounded,
                  Colors.orangeAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Streak Panel
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.fieldBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.local_fire_department, color: Colors.redAccent, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NUTRITION STREAK',
                        style: GoogleFonts.orbitron(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${streak['current']} Day Streak',
                        style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Text(
                  'BEST: ${streak['best']}d',
                  style: GoogleFonts.orbitron(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Goal Progress
          Text(
            'TODAY\'S METRIC COMPLIANCE',
            style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
          ),
          const SizedBox(height: 12),
          if (progress.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Log meals in the Nutrition Matrix to see progress metrics.',
                style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            )
          else
            ...progress.map((p) {
              final current = (p['current'] as num?)?.toDouble() ?? 0.0;
              final target = (p['target'] as num?)?.toDouble() ?? 1.0;
              final pct = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
              final color = p['key'] == 'calories'
                  ? AppTheme.neonGreen
                  : p['key'] == 'protein'
                      ? Colors.blueAccent
                      : p['key'] == 'carbs'
                          ? Colors.orangeAccent
                          : Colors.redAccent;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.fieldBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.fieldBorder),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            p['label'].toString().toUpperCase(),
                            style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${current.toStringAsFixed(0)} / ${target.toStringAsFixed(0)} ${p['unit']}',
                            style: GoogleFonts.rajdhani(color: color, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: AppTheme.darkBg,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),

          const SizedBox(height: 24),

          // Recent Meals List
          Text(
            'RECENT MEAL INVENTORY',
            style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
          ),
          const SizedBox(height: 12),
          if (recentMeals.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppTheme.fieldBg, borderRadius: BorderRadius.circular(14)),
              child: Text(
                'No meal records detected.',
                style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            )
          else
            ...recentMeals.map((m) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.fieldBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.fieldBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.darkBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.restaurant, color: AppTheme.neonGreen, size: 18),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m['name'] ?? 'Meal',
                            style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            m['mealType'] ?? 'Snack',
                            style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '+${(m['calories'] as num?)?.toStringAsFixed(0)} kcal',
                          style: GoogleFonts.rajdhani(color: AppTheme.neonGreen, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'P: ${(m['protein'] as num?)?.toStringAsFixed(0)}g',
                          style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Widget _buildMetricDashboardCard(String title, String value, String subtitle, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.fieldBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 14),
          Text(
            title,
            style: GoogleFonts.orbitron(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.rajdhani(color: color, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ─── Tab 2: Custom Goals Override ───────────────────────────────────────────

  Widget _buildGoalsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CUSTOM TARGET OBJECTIVES',
            style: GoogleFonts.orbitron(
              color: AppTheme.neonGreen,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Override calculated guidelines with your own targets',
            style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 14),
          ),
          const SizedBox(height: 28),

          _buildInputField('DAILY CALORIES TARGET', 'kcal', _goalCalsController),
          const SizedBox(height: 20),
          _buildInputField('DAILY PROTEIN TARGET', 'g', _goalProteinController),
          const SizedBox(height: 20),
          _buildInputField('WEEKLY WORKOUT OBJECTIVE', 'times', _goalWorkoutsController),
          const SizedBox(height: 20),
          _buildInputField('TARGET BODY WEIGHT', 'kg', _goalWeightController),
          const SizedBox(height: 36),

          GestureDetector(
            onTap: _isSavingGoals ? null : _updateNutritionGoals,
            child: Container(
              height: 55,
              decoration: BoxDecoration(
                color: _isSavingGoals ? Colors.grey : AppTheme.neonGreen,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  if (!_isSavingGoals)
                    BoxShadow(
                      color: AppTheme.neonGreen.withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    )
                ],
              ),
              child: Center(
                child: _isSavingGoals
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                    : Text(
                        'SAVE OBJECTIVES',
                        style: GoogleFonts.orbitron(
                          color: Colors.black,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Tab 3: Gamified Badges ────────────────────────────────────────────────

  Widget _buildBadgesTab(Map<String, dynamic> data) {
    final achievements = data['achievements'] as List? ?? [];
    final activeIds = achievements.map((a) => a['id'] as String).toSet();

    // Static list of badges so unearned badges display locked
    final staticBadges = [
      {'id': 'first_meal', 'title': 'First Meal', 'icon': '🍽️', 'desc': 'Log your first meal to start tracking'},
      {'id': 'protein_pro', 'title': 'Protein Pro', 'icon': '💪', 'desc': 'Meet protein goal 3 consecutive days'},
      {'id': 'week_warrior', 'title': 'Week Warrior', 'icon': '🏆', 'desc': 'Maintain calorie goal 7 consecutive days'},
      {'id': 'calorie_sharp', 'title': 'Calorie Sharp', 'icon': '🎯', 'desc': 'Log daily intake within ±50 kcal of target'},
      {'id': 'clean_eater', 'title': 'Clean Eater', 'icon': '🥦', 'desc': 'Split intake into 5 logged meals in one day'},
      {'id': 'consistent', 'title': 'Consistent', 'icon': '⚡', 'desc': 'Reach a 30-day consistent nutrition streak'},
      {'id': 'heavy_lifter', 'title': 'Heavy Lifter', 'icon': '🏋️', 'desc': 'Select Hypertrophy and log for 14 days'},
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.85,
      ),
      itemCount: staticBadges.length,
      itemBuilder: (context, idx) {
        final b = staticBadges[idx];
        final isEarned = activeIds.contains(b['id']);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.fieldBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isEarned ? AppTheme.neonGreen.withOpacity(0.4) : AppTheme.fieldBorder,
              width: isEarned ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon Badge
              Container(
                width: 60, height: 60,
                decoration: BoxDecoration(
                  color: isEarned ? AppTheme.neonGreen.withOpacity(0.12) : Colors.white10,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: isEarned
                      ? Text(b['icon']!, style: const TextStyle(fontSize: 30))
                      : const Icon(Icons.lock, color: Colors.white24, size: 24),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                b['title']!,
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  color: isEarned ? Colors.white : Colors.white30,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                b['desc']!,
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(
                  color: isEarned ? Colors.white54 : Colors.white24,
                  fontSize: 11,
                  height: 1.2,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Tab 4: Profile Configuration (Age/Height/Weight/Goal) ──────────────────

  Widget _buildEditProfileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CALIBRATING PARAMETERS',
            style: GoogleFonts.orbitron(
              color: AppTheme.neonGreen,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 32),

          _buildInputField('AGE PARAMETER', 'Years', _ageController),
          const SizedBox(height: 24),
          _buildInputField('MASS PARAMETER', 'KG', _weightController),
          const SizedBox(height: 24),
          _buildInputField('HEIGHT PARAMETER', 'CM', _heightController),
          const SizedBox(height: 32),

          Text(
            'PRIMARY OBJECTIVE',
            style: GoogleFonts.orbitron(
              color: AppTheme.neonGreen,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          _buildGoalSelector('HYPERTROPHY'),
          const SizedBox(height: 12),
          _buildGoalSelector('FAT_LOSS'),
          const SizedBox(height: 12),
          _buildGoalSelector('STRENGTH_ENDURANCE'),

          const SizedBox(height: 48),
          GestureDetector(
            onTap: _isSavingProfile ? null : _updateProfileStats,
            child: Container(
              height: 55,
              decoration: BoxDecoration(
                color: _isSavingProfile ? Colors.grey : AppTheme.neonGreen,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  if (!_isSavingProfile)
                    BoxShadow(
                      color: AppTheme.neonGreen.withOpacity(0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    )
                ],
              ),
              child: Center(
                child: _isSavingProfile
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                    : Text(
                        'UPDATE PROFILE',
                        style: GoogleFonts.orbitron(
                          color: Colors.black,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Input Fields & Widgets ────────────────────────────────────────────────

  Widget _buildInputField(String label, String suffix, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.orbitron(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.fieldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.fieldBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  suffix,
                  style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGoalSelector(String goal) {
    final isSelected = _selectedGoal == goal;
    return GestureDetector(
      onTap: () => setState(() => _selectedGoal = goal),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.neonGreen.withOpacity(0.1) : AppTheme.fieldBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.neonGreen : AppTheme.fieldBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSelected ? AppTheme.neonGreen : Colors.grey,
            ),
            const SizedBox(width: 16),
            Text(
              goal.replaceAll('_', ' '),
              style: GoogleFonts.orbitron(
                color: isSelected ? AppTheme.neonGreen : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
