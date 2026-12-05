import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/neu_widgets.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Controllers for Edit Profile
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _injuriesController = TextEditingController();
  final _splitController = TextEditingController();
  String _selectedGoal = 'HYPERTROPHY';
  String _selectedGender = 'male';
  String _selectedActivity = 'moderate';
  String _selectedExperience = 'intermediate';
  String _selectedDiet = 'Non-Veg';
  List<String> _selectedEquipment = ['bodyweight', 'dumbbells', 'barbell'];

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
    _tabController = TabController(length: 5, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileSummaryProvider.notifier).fetch();
      ref.read(fitnessProfileProvider.notifier).fetch();
      _loadInitialData();
    });
  }

  void _loadInitialData() {
    final basicState = ref.read(profileNotifierProvider);
    if (basicState.profileData != null) {
      final data = basicState.profileData!;
      if (data['firstName'] != null) _firstNameController.text = data['firstName'].toString();
      if (data['lastName'] != null) _lastNameController.text = data['lastName'].toString();
      if (data['age'] != null) _ageController.text = data['age'].toString();
      if (data['weight'] != null) _weightController.text = data['weight'].toString();
      if (data['height'] != null) _heightController.text = data['height'].toString();
      if (data['fitnessGoal'] != null) _selectedGoal = data['fitnessGoal'];
      if (data['gender'] != null) _selectedGender = data['gender'].toString().toLowerCase();
      if (data['activityLevel'] != null) _selectedActivity = data['activityLevel'].toString().toLowerCase();
      if (data['experienceLevel'] != null) _selectedExperience = data['experienceLevel'].toString().toLowerCase();
      if (data['injuries'] != null) _injuriesController.text = data['injuries'].toString();
    }

    final fpData = ref.read(fitnessProfileProvider).valueOrNull;
    if (fpData != null) {
      if (fpData['experienceLevel'] != null) _selectedExperience = fpData['experienceLevel'].toString().toLowerCase();
      if (fpData['dietaryPreference'] != null) _selectedDiet = fpData['dietaryPreference'].toString();
      if (fpData['preferredSplit'] != null) _splitController.text = fpData['preferredSplit'].toString();
      if (fpData['injuriesNotes'] != null) _injuriesController.text = fpData['injuriesNotes'].toString();
      if (fpData['availableEquipment'] is List) {
        _selectedEquipment = (fpData['availableEquipment'] as List).map((e) => e.toString()).toList();
      }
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
    _firstNameController.dispose();
    _lastNameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _injuriesController.dispose();
    _splitController.dispose();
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
      if (_firstNameController.text.trim().isNotEmpty) 'firstName': _firstNameController.text.trim(),
      if (_lastNameController.text.trim().isNotEmpty) 'lastName': _lastNameController.text.trim(),
      'age': age,
      'weight': weight,
      'height': height,
      'gender': _selectedGender,
      'activityLevel': _selectedActivity,
      'fitnessGoal': _selectedGoal,
      'experienceLevel': _selectedExperience,
      'injuries': _injuriesController.text.trim(),
      'availableEquip': _selectedEquipment.join(', '),
    };

    final success = await ref.read(profileNotifierProvider.notifier).updateProfile(data);
    await ref.read(fitnessProfileProvider.notifier).update({
      'fitnessGoal': _selectedGoal,
      'experienceLevel': _selectedExperience,
      'availableEquipment': _selectedEquipment,
      'injuriesNotes': _injuriesController.text.trim(),
      if (_splitController.text.trim().isNotEmpty) 'preferredSplit': _splitController.text.trim(),
      'dietaryPreference': _selectedDiet,
    });
    if (success) {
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
    final fitnessState = ref.watch(fitnessProfileProvider);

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
              ref.read(fitnessProfileProvider.notifier).fetch();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.neonGreen,
          labelColor: AppTheme.neonGreen,
          unselectedLabelColor: Colors.white38,
          labelStyle: GoogleFonts.orbitron(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
          tabs: const [
            Tab(icon: Icon(Icons.person_outline), text: 'PROFILE'),
            Tab(icon: Icon(Icons.analytics_outlined), text: 'STATS'),
            Tab(icon: Icon(Icons.track_changes), text: 'GOALS'),
            Tab(icon: Icon(Icons.emoji_events_outlined), text: 'BADGES'),
            Tab(icon: Icon(Icons.manage_accounts_outlined), text: 'EDIT'),
          ],
        ),
      ),
      body: isLoading && summaryState.data == null && basicState.profileData == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildProfileInfoTab(
                  basicState.profileData ?? {},
                  summaryState.data ?? {},
                  fitnessState.valueOrNull ?? {},
                ),
                _buildStatsTab(summaryState.data ?? {}),
                _buildGoalsTab(),
                _buildBadgesTab(summaryState.data ?? {}),
                _buildEditProfileTab(),
              ],
            ),
    );
  }

  // ─── Tab 0: Complete User Profile Info ──────────────────────────────────────

  Widget _buildProfileInfoTab(
    Map<String, dynamic> user,
    Map<String, dynamic> summary,
    Map<String, dynamic> fitness,
  ) {
    final summaryProfile = (summary['profile'] as Map<String, dynamic>?) ?? {};
    final firstName = (user['firstName'] ?? summaryProfile['firstName'] ?? 'Athlete').toString();
    final lastName = (user['lastName'] ?? summaryProfile['lastName'] ?? '').toString();
    final fullName = '$firstName $lastName'.trim();
    final initials = '${firstName.isNotEmpty ? firstName[0] : 'S'}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();
    final email = (user['email'] ?? summaryProfile['email'] ?? 'demo@synapse.ai').toString();
    final isVerified = user['isEmailVerified'] == true;
    final userId = (user['id'] ?? fitness['userId'] ?? '-').toString();

    final age = (user['age'] ?? summaryProfile['age'])?.toString() ?? '-';
    final gender = (user['gender'] ?? summaryProfile['gender'] ?? '-').toString().toUpperCase();
    final weight = (user['weight'] ?? summaryProfile['weight'])?.toString() ?? '-';
    final height = (user['height'] ?? summaryProfile['height'])?.toString() ?? '-';
    final activityLevel = (user['activityLevel'] ?? summaryProfile['activityLevel'] ?? '-').toString().toUpperCase();
    final bmi = summaryProfile['bmi']?.toString() ?? '-';
    final bmiCategory = (summaryProfile['bmiCategory'] ?? '').toString();
    final tdee = summaryProfile['tdee']?.toString() ?? '-';

    final goal = (fitness['fitnessGoal'] ?? user['fitnessGoal'] ?? summaryProfile['fitnessGoal'] ?? 'HYPERTROPHY').toString().replaceAll('_', ' ');
    final experience = (fitness['experienceLevel'] ?? user['experienceLevel'] ?? 'intermediate').toString().toUpperCase();
    final split = (fitness['preferredSplit'] ?? 'Upper Lower').toString();
    final weeklyDays = (fitness['weeklyTargetDays'] ?? 4).toString();
    final sessionMins = (fitness['sessionDurationMinutes'] ?? 45).toString();
    final diet = (fitness['dietaryPreference'] ?? 'Non-Veg').toString();
    final tone = (fitness['coachingTone'] ?? 'encouraging_technical').toString().replaceAll('_', ' ');
    final injuries = (fitness['injuriesNotes'] ?? user['injuries'] ?? '').toString();
    final equipList = (fitness['availableEquipment'] is List)
        ? (fitness['availableEquipment'] as List).map((e) => e.toString()).toList()
        : (user['availableEquip'] ?? 'bodyweight, dumbbells, barbell')
            .toString()
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Identity Card
          NeuContainer(
            padding: const EdgeInsets.all(20),
            accentColor: AppTheme.neonGreen,
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.neonGreen.withValues(alpha: 0.14),
                    border: Border.all(color: AppTheme.neonGreen, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: GoogleFonts.orbitron(
                        color: AppTheme.neonGreen,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName.isEmpty ? 'SYNAPSE ATHLETE' : fullName.toUpperCase(),
                        style: GoogleFonts.orbitron(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(email, style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 15)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: (isVerified ? AppTheme.neonGreen : Colors.amberAccent).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: (isVerified ? AppTheme.neonGreen : Colors.amberAccent).withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              isVerified ? 'VERIFIED' : 'UNVERIFIED',
                              style: GoogleFonts.orbitron(
                                color: isVerified ? AppTheme.neonGreen : Colors.amberAccent,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ID: $userId',
                              style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text('BIOMETRICS & BODY STATS', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 10),
          NeuContainer(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _profileInfoRow('Age', '$age yrs'),
                _profileInfoRow('Gender', gender),
                _profileInfoRow('Weight', '$weight kg'),
                _profileInfoRow('Height', '$height cm'),
                _profileInfoRow('Activity Level', activityLevel),
                _profileInfoRow('BMI', bmiCategory.isNotEmpty ? '$bmi ($bmiCategory)' : bmi),
                _profileInfoRow('Estimated TDEE', tdee == '-' ? '-' : '$tdee kcal/day', isLast: true),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text('AI TRAINING & PREFERENCES', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 10),
          NeuContainer(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _profileInfoRow('Fitness Goal', goal),
                _profileInfoRow('Experience Level', experience),
                _profileInfoRow('Preferred Split', split),
                _profileInfoRow('Schedule Target', '$weeklyDays days/wk • $sessionMins min'),
                _profileInfoRow('Dietary Preference', diet),
                _profileInfoRow('Coach Tone', tone.toUpperCase()),
                _profileInfoRow('Injuries / Notes', injuries.isEmpty ? 'None reported' : injuries, isLast: true),
                const SizedBox(height: 12),
                Text('AVAILABLE EQUIPMENT', style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: equipList.map((eq) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.neonGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      eq.toUpperCase(),
                      style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  )).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          NeuButton(
            isAccentFilled: true,
            height: 50,
            onTap: () => _tabController.animateTo(4),
            child: Text('EDIT USER INFO', style: GoogleFonts.orbitron(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _profileInfoRow(String label, String value, {bool isLast = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: AppTheme.fieldBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 15)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.bold),
            ),
          ),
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

          // Streak Panel (Neumorphic)
          NeuContainer(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            borderRadius: 18,
            accentColor: Colors.redAccent.withValues(alpha: 0.45),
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
                child: NeuContainer(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 14,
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
                      NeuProgressBar(value: pct, color: color, height: 8),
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
    return NeuContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      accentColor: color.withValues(alpha: 0.45),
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

          NeuButton(
            height: 55,
            isAccentFilled: true,
            onTap: _isSavingGoals ? null : _updateNutritionGoals,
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

        return NeuContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
          isConcave: !isEarned,
          accentColor: isEarned ? AppTheme.neonGreen : null,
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

          Row(
            children: [
              Expanded(child: NeuTextField(controller: _firstNameController, label: 'FIRST NAME', icon: Icons.badge_outlined)),
              const SizedBox(width: 12),
              Expanded(child: NeuTextField(controller: _lastNameController, label: 'LAST NAME')),
            ],
          ),
          const SizedBox(height: 20),

          _buildInputField('AGE PARAMETER', 'Years', _ageController),
          const SizedBox(height: 20),
          _buildInputField('MASS PARAMETER', 'KG', _weightController),
          const SizedBox(height: 20),
          _buildInputField('HEIGHT PARAMETER', 'CM', _heightController),
          const SizedBox(height: 24),

          Text('GENDER & EXPERIENCE', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 10),
          Row(
            children: ['male', 'female'].map((g) {
              final sel = _selectedGender == g;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: NeuButton(
                    isAccentFilled: sel,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    onTap: () => setState(() => _selectedGender = g),
                    child: Text(g.toUpperCase(), style: GoogleFonts.orbitron(color: sel ? Colors.black : Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: ['beginner', 'intermediate', 'advanced'].map((lvl) {
              final sel = _selectedExperience == lvl;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: NeuButton(
                    isAccentFilled: sel,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    onTap: () => setState(() => _selectedExperience = lvl),
                    child: Text(lvl.toUpperCase(), style: GoogleFonts.orbitron(color: sel ? Colors.black : Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          Text('AVAILABLE EQUIPMENT', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['bodyweight', 'dumbbells', 'barbell', 'cables', 'pullup_bar', 'kettlebell'].map((eq) {
              final sel = _selectedEquipment.contains(eq);
              return GestureDetector(
                onTap: () => setState(() {
                  if (sel && _selectedEquipment.length > 1) {
                    _selectedEquipment.remove(eq);
                  } else if (!sel) {
                    _selectedEquipment.add(eq);
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.neonGreen.withValues(alpha: 0.16) : AppTheme.fieldBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: sel ? AppTheme.neonGreen : AppTheme.fieldBorder),
                  ),
                  child: Text(eq.toUpperCase(), style: GoogleFonts.orbitron(color: sel ? AppTheme.neonGreen : Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          NeuTextField(controller: _splitController, label: 'PREFERRED SPLIT', hint: 'e.g. Push Pull Legs / Upper Lower', icon: Icons.calendar_view_week),
          const SizedBox(height: 16),
          NeuTextField(controller: _injuriesController, label: 'INJURIES / LIMITATIONS', hint: 'e.g. None, mild knee sensitivity', icon: Icons.healing),
          const SizedBox(height: 24),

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
          NeuButton(
            height: 55,
            isAccentFilled: true,
            onTap: _isSavingProfile ? null : _updateProfileStats,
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
        NeuContainer(
          isConcave: true,
          borderRadius: 12,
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
      child: NeuContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: 14,
        isConcave: isSelected,
        accentColor: isSelected ? AppTheme.neonGreen : null,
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
