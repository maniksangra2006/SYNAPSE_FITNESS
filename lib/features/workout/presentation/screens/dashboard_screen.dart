import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/activity_provider.dart';
import '../../../nutrition/presentation/screens/add_meal_screen.dart';
import '../../../nutrition/presentation/screens/meal_log_choice_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(activityNotifierProvider.notifier).fetchTodayActivity();
    });
  }

  Widget _buildStatCard(String title, String value, IconData icon, {Color color = AppTheme.neonGreen, VoidCallback? onAdd}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.fieldBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: GoogleFonts.orbitron(
                      color: Colors.grey,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              if (onAdd != null)
                SizedBox(
                  width: 32,
                  height: 32,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      print("Add button tapped for $title");
                      onAdd();
                    },
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.add, color: color, size: 16),
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.rajdhani(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, String title, IconData icon, String route) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.neonGreen),
      title: Text(
        title,
        style: GoogleFonts.orbitron(color: Colors.white, fontSize: 14),
      ),
      onTap: () {
        Navigator.pop(context); // close drawer
        if (title == 'LOGOUT') {
          ref.read(authNotifierProvider.notifier).logout();
          context.go('/login');
        } else if (route.isNotEmpty) {
          context.push(route);
        }
      },
    );
  }

  void _showAddMealChoice(BuildContext context) {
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
          // Refresh dashboard nutrition data
          ref.read(activityNotifierProvider.notifier).fetchTodayActivity();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activityState = ref.watch(activityNotifierProvider);
    final data = activityState.activityData ?? {};
    
    // Fallbacks or real data
    final steps = data['steps']?.toString() ?? '0';
    final distance = data['distance']?.toString() ?? '0.0';
    final activeCalories = data['activeCalories']?.toString() ?? '0';
    final water = data['waterIntake']?.toString() ?? '0.0';
    
    final calories = data['consumedCalories']?.toString() ?? '0';
    final protein = data['consumedProtein']?.toString() ?? '0';
    final carbs = data['consumedCarbs']?.toString() ?? '0';
    final fat = data['consumedFat']?.toString() ?? '0';

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      drawer: Drawer(
        backgroundColor: AppTheme.darkBg,
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: AppTheme.fieldBg,
                border: const Border(bottom: BorderSide(color: AppTheme.fieldBorder)),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.neonGreen.withOpacity(0.4), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.neonGreen.withOpacity(0.1),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('SYNAPSE_SYSTEM', style: GoogleFonts.orbitron(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            _buildDrawerItem(context, 'DASHBOARD', Icons.dashboard, ''),
            _buildDrawerItem(context, 'ACTIVITY_HISTORY', Icons.history, '/activity-history'),
            _buildDrawerItem(context, 'USER_PROFILE', Icons.person, '/profile-setup'),
            _buildDrawerItem(context, 'AI_COACH', Icons.psychology, '/ai-coach'),
            _buildDrawerItem(context, 'AI_VISION_TRAINER', Icons.videocam, '/exercise-tutorial'),
            _buildDrawerItem(context, 'NEURAL_TRACKER', Icons.fitness_center, '/workout'),
            _buildDrawerItem(context, 'NUTRITION_MATRIX', Icons.monitor_weight, '/nutrition'),
            const Spacer(),
            _buildDrawerItem(context, 'LOGOUT', Icons.logout, '/login'),
            const SizedBox(height: 24),
          ],
        ),
      ),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.fitness_center, color: AppTheme.neonGreen),
            const SizedBox(width: 8),
            Text('SYNAPSE', style: GoogleFonts.orbitron()),
          ],
        ),
        iconTheme: const IconThemeData(color: AppTheme.neonGreen),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.neonGreen),
            onPressed: () {
              ref.read(activityNotifierProvider.notifier).fetchTodayActivity();
            },
          )
        ],
      ),
      body: SafeArea(
        child: activityState.isLoading && activityState.activityData == null 
            ? const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SYSTEM_STATUS: OPTIMAL',
                      style: GoogleFonts.orbitron(
                        color: AppTheme.neonGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DAILY_OVERVIEW',
                          style: GoogleFonts.orbitron(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => context.push('/activity-history'),
                          icon: const Icon(Icons.history, color: AppTheme.neonGreen, size: 16),
                          label: Text(
                            'HISTORY',
                            style: GoogleFonts.orbitron(
                              color: AppTheme.neonGreen,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      ],
                    ),
                    if (activityState.error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'API ERROR: ${activityState.error}',
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 32),
                    
                    Text(
                      'ACTIVITY_METRICS',
                      style: GoogleFonts.orbitron(
                        color: Colors.grey,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.5,
                      children: [
                        _buildStatCard('STEPS', steps, Icons.directions_walk, color: Colors.blueAccent),
                        _buildStatCard('DISTANCE (KM)', distance, Icons.route, color: Colors.orangeAccent),
                        _buildStatCard('ACTIVE KCAL', activeCalories, Icons.local_fire_department, color: Colors.redAccent),
                        _buildStatCard('WATER (L)', water, Icons.water_drop, color: Colors.cyanAccent, onAdd: () {
                          ref.read(activityNotifierProvider.notifier).addWater(0.25);
                        }),
                      ],
                    ),
                    
                    const SizedBox(height: 40),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'NUTRITION_MACROS',
                          style: GoogleFonts.orbitron(
                            color: Colors.grey,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showAddMealChoice(context),
                          icon: const Icon(Icons.add, color: AppTheme.neonGreen, size: 16),
                          label: Text(
                            'ADD MEAL',
                            style: GoogleFonts.orbitron(
                              color: AppTheme.neonGreen,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.5,
                      children: [
                        _buildStatCard('CALORIES', calories, Icons.restaurant, color: AppTheme.neonGreen),
                        _buildStatCard('PROTEIN (g)', protein, Icons.fitness_center, color: Colors.redAccent),
                        _buildStatCard('CARBS (g)', carbs, Icons.grain, color: Colors.amberAccent),
                        _buildStatCard('FATS (g)', fat, Icons.opacity, color: Colors.purpleAccent),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
