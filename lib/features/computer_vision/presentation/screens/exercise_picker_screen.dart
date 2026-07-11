import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import 'ai_vision_trainer_screen.dart';
import 'exercise_tutorial_screen.dart';

// ─── Data Models ─────────────────────────────────────────────────────────────

class BodyPartOption {
  final String name;
  final IconData icon;
  final Color color;
  final List<ExerciseOption> exercises;

  const BodyPartOption({
    required this.name,
    required this.icon,
    required this.color,
    required this.exercises,
  });
}

class ExerciseOption {
  final String name;
  final String description;
  final IconData icon;

  const ExerciseOption({
    required this.name,
    required this.description,
    required this.icon,
  });
}

// ─── Data ─────────────────────────────────────────────────────────────────────

const _bodyParts = [
  BodyPartOption(
    name: 'Legs',
    icon: Icons.directions_walk,
    color: Color(0xFF00FF87),
    exercises: [
      ExerciseOption(name: 'Squat',        description: 'Knee tracking & depth',        icon: Icons.accessibility_new),
      ExerciseOption(name: 'Lunge',        description: 'Torso & knee alignment',       icon: Icons.directions_walk),
      ExerciseOption(name: 'Deadlift',     description: 'Hip hinge & spine neutral',    icon: Icons.vertical_align_bottom),
      ExerciseOption(name: 'Calf Raise',   description: 'Full range of motion',         icon: Icons.arrow_upward),
      ExerciseOption(name: 'Sumo Squat',   description: 'Wide stance knee alignment',   icon: Icons.open_in_full),
    ],
  ),
  BodyPartOption(
    name: 'Chest',
    icon: Icons.fitness_center,
    color: Color(0xFF60EFFF),
    exercises: [
      ExerciseOption(name: 'Flat Bench Press',    description: 'Bar path & elbow angle',       icon: Icons.fitness_center),
      ExerciseOption(name: 'Incline Bench Press', description: 'Upper chest & shoulder safe',  icon: Icons.trending_up),
      ExerciseOption(name: 'Decline Bench Press', description: 'Lower chest activation',       icon: Icons.trending_down),
      ExerciseOption(name: 'Cable Fly',           description: 'Arm arc & chest squeeze',      icon: Icons.cable),
      ExerciseOption(name: 'Pec Deck Fly',        description: 'Elbow height & squeeze',       icon: Icons.open_in_full),
    ],
  ),
  BodyPartOption(
    name: 'Back',
    icon: Icons.flip,
    color: Color(0xFFFF4060),
    exercises: [
      ExerciseOption(name: 'Deadlift',      description: 'Hip hinge & back neutral',        icon: Icons.vertical_align_bottom),
      ExerciseOption(name: 'Bent-Over Row', description: 'Horizontal pull — back flat',     icon: Icons.rowing),
      ExerciseOption(name: 'Pull-Up',       description: 'Vertical pull — chin over bar',   icon: Icons.expand_less),
      ExerciseOption(name: 'Lat Pulldown',  description: 'Vertical pull — bar to chest',   icon: Icons.vertical_align_bottom),
      ExerciseOption(name: 'Cable Row',     description: 'Horizontal pull — elbow drive',  icon: Icons.cable),
    ],
  ),
  BodyPartOption(
    name: 'Shoulders',
    icon: Icons.sports_gymnastics,
    color: Color(0xFFFFAA00),
    exercises: [
      ExerciseOption(name: 'Overhead Press',  description: 'Lockout & bar path',         icon: Icons.arrow_upward),
      ExerciseOption(name: 'Lateral Raise',   description: 'Elbow height & control',     icon: Icons.open_in_full),
      ExerciseOption(name: 'Front Raise',     description: 'Shoulder stability',         icon: Icons.arrow_forward),
      ExerciseOption(name: 'Arnold Press',    description: 'Rotation & overhead path',   icon: Icons.rotate_right),
      ExerciseOption(name: 'Face Pull',       description: 'Rear delt activation',       icon: Icons.close),
      ExerciseOption(name: 'Shrugs',           description: 'Trap elevation & hold',      icon: Icons.expand_less),
    ],
  ),
  BodyPartOption(
    name: 'Arms',
    icon: Icons.sports_martial_arts,
    color: Color(0xFFBB86FC),
    exercises: [
      ExerciseOption(name: 'Bicep Curl',     description: 'No shoulder swing',          icon: Icons.sports_martial_arts),
      ExerciseOption(name: 'Hammer Curl',    description: 'Neutral grip control',       icon: Icons.hardware),
      ExerciseOption(name: 'Tricep Dip',     description: 'Elbow path & depth',        icon: Icons.arrow_downward),
      ExerciseOption(name: 'Skull Crusher',  description: 'Elbow lockout range',        icon: Icons.dangerous_outlined),
      ExerciseOption(name: 'Concentration Curl', description: 'Full range & peak',     icon: Icons.center_focus_strong),
    ],
  ),
  BodyPartOption(
    name: 'Core',
    icon: Icons.radio_button_checked,
    color: Color(0xFF03DAC6),
    exercises: [
      ExerciseOption(name: 'Plank',            description: 'Hip level & core tight',    icon: Icons.horizontal_rule),
      ExerciseOption(name: 'Crunch',           description: 'Neck neutral & range',      icon: Icons.keyboard_arrow_up),
      ExerciseOption(name: 'Mountain Climber', description: 'Hip level & pace',          icon: Icons.terrain),
      ExerciseOption(name: 'Leg Raise',        description: 'Lower back pressed down',   icon: Icons.vertical_align_top),
      ExerciseOption(name: 'Russian Twist',    description: 'Rotation & balance',        icon: Icons.sync),
    ],
  ),
];

// ─── Main Picker Screen ───────────────────────────────────────────────────────

class ExercisePickerScreen extends StatefulWidget {
  const ExercisePickerScreen({super.key});

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  BodyPartOption? _selectedBodyPart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBg,
        elevation: 0,
        leading: _selectedBodyPart != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => setState(() => _selectedBodyPart = null),
              )
            : null,
        title: Text(
          _selectedBodyPart != null
              ? _selectedBodyPart!.name.toUpperCase()
              : 'AI FORM COACH',
          style: GoogleFonts.orbitron(
            color: _selectedBodyPart?.color ?? AppTheme.neonGreen,
            fontSize: 17,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: _selectedBodyPart == null
            ? _BodyPartGrid(
                key: const ValueKey('bodyparts'),
                onSelect: (bp) => setState(() => _selectedBodyPart = bp),
              )
            : _ExerciseList(
                key: ValueKey(_selectedBodyPart!.name),
                bodyPart: _selectedBodyPart!,
              ),
      ),
    );
  }
}

// ─── Step 1: Body Part Grid ───────────────────────────────────────────────────

class _BodyPartGrid extends StatelessWidget {
  final ValueChanged<BodyPartOption> onSelect;

  const _BodyPartGrid({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SELECT BODY PART',
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'AI will analyze your form and speak corrections in real-time',
                style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 14),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.15,
            ),
            itemCount: _bodyParts.length,
            itemBuilder: (_, i) => _BodyPartCard(
              bodyPart: _bodyParts[i],
              onTap: () => onSelect(_bodyParts[i]),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _BodyPartCard extends StatelessWidget {
  final BodyPartOption bodyPart;
  final VoidCallback onTap;

  const _BodyPartCard({required this.bodyPart, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.fieldBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: bodyPart.color.withOpacity(0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: bodyPart.color.withOpacity(0.1),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: bodyPart.color.withOpacity(0.13),
                shape: BoxShape.circle,
              ),
              child: Icon(bodyPart.icon, color: bodyPart.color, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              bodyPart.name.toUpperCase(),
              style: GoogleFonts.orbitron(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${bodyPart.exercises.length} exercises',
              style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Step 2: Exercise List ────────────────────────────────────────────────────

class _ExerciseList extends StatelessWidget {
  final BodyPartOption bodyPart;

  const _ExerciseList({super.key, required this.bodyPart});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Text(
            'CHOOSE EXERCISE',
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: bodyPart.exercises.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _ExerciseCard(
              exercise: bodyPart.exercises[i],
              color: bodyPart.color,
              index: i + 1,
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final ExerciseOption exercise;
  final Color color;
  final int index;

  const _ExerciseCard({
    required this.exercise,
    required this.color,
    required this.index,
  });

  void _showModeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ModeSelectionSheet(exercise: exercise, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showModeSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: AppTheme.fieldBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25), width: 1.2),
        ),
        child: Row(
          children: [
            // Index badge
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$index',
                  style: GoogleFonts.orbitron(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Icon
            Icon(exercise.icon, color: color, size: 24),
            const SizedBox(width: 14),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: GoogleFonts.rajdhani(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    exercise.description,
                    style: GoogleFonts.rajdhani(
                      color: Colors.white38,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color.withOpacity(0.6)),
          ],
        ),
      ),
    );
  }
}

// ─── Mode Selection Bottom Sheet ──────────────────────────────────────────────

class _ModeSelectionSheet extends StatelessWidget {
  final ExerciseOption exercise;
  final Color color;

  const _ModeSelectionSheet({required this.exercise, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.darkBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: color.withOpacity(0.3), width: 1.5)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Exercise name
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(exercise.icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      exercise.description,
                      style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Option 1: Analyze Form
          _ModeButton(
            icon: Icons.camera_alt_rounded,
            title: 'Analyze My Form',
            subtitle: 'AI watches you in real-time and corrects your form',
            color: color,
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => AiVisionTrainerScreen(exercise: exercise.name),
              ));
            },
          ),
          const SizedBox(height: 14),

          // Option 2: Learn Form
          _ModeButton(
            icon: Icons.play_circle_rounded,
            title: 'Learn the Form First',
            subtitle: 'Watch an AI-curated tutorial before you train',
            color: Colors.orangeAccent,
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ExerciseTutorialScreen(exercise: exercise.name),
              ));
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ModeButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.35), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.rajdhani(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}
