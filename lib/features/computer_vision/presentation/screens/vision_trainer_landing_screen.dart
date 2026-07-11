import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import 'exercise_picker_screen.dart';
import 'exercise_tutorial_screen.dart';

class VisionTrainerLandingScreen extends StatelessWidget {
  const VisionTrainerLandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBg,
        elevation: 0,
        title: Text(
          'AI VISION TRAINER',
          style: GoogleFonts.orbitron(
            color: AppTheme.neonGreen,
            fontSize: 17,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'WHAT DO YOU WANT\nTO DO TODAY?',
              style: GoogleFonts.orbitron(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'AI-powered form coaching and posture learning',
              style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 15),
            ),
            const SizedBox(height: 40),

            // Card 1: Form Analysis
            _ChoiceCard(
              icon: Icons.camera_alt_rounded,
              label: 'ANALYZE FORM',
              description:
                  'Point camera at yourself while exercising. AI detects your pose in real-time and speaks corrections if your form is wrong.',
              badge: 'REAL-TIME AI',
              badgeColor: AppTheme.neonGreen,
              color: AppTheme.neonGreen,
              bullets: const [
                '33-point pose skeleton overlay',
                'Instant voice correction via TTS',
                'Rep counter + Form score',
                '30+ exercises across 6 body parts',
              ],
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ExercisePickerScreen()),
              ),
            ),

            const SizedBox(height: 20),

            // Card 2: Learn Posture
            _ChoiceCard(
              icon: Icons.play_circle_rounded,
              label: 'LEARN POSTURE',
              description:
                  'Search any exercise and get an AI-curated YouTube tutorial so you can learn the right technique before you train.',
              badge: 'VIDEO TUTORIALS',
              badgeColor: Colors.orangeAccent,
              color: Colors.orangeAccent,
              bullets: const [
                'AI finds the best tutorial video',
                'Learn form before you lift',
                'Then jump straight to form analysis',
                'Any exercise — search anything',
              ],
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ExerciseTutorialScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Choice Card ──────────────────────────────────────────────────────────────

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final String badge;
  final Color badgeColor;
  final Color color;
  final List<String> bullets;
  final VoidCallback onTap;

  const _ChoiceCard({
    required this.icon,
    required this.label,
    required this.description,
    required this.badge,
    required this.badgeColor,
    required this.color,
    required this.bullets,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.fieldBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withOpacity(0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.07),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top section
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: GoogleFonts.orbitron(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: badgeColor.withOpacity(0.4)),
                          ),
                          child: Text(
                            badge,
                            style: GoogleFonts.rajdhani(
                              color: badgeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: color, size: 18),
                ],
              ),
            ),

            // Description
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(
                description,
                style: GoogleFonts.rajdhani(
                  color: Colors.white54,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),

            // Divider
            Divider(color: color.withOpacity(0.12), height: 1),

            // Bullet points
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                children: bullets
                    .map(
                      (b) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle,
                                color: color, size: 14),
                            const SizedBox(width: 10),
                            Text(
                              b,
                              style: GoogleFonts.rajdhani(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
