import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import 'add_meal_screen.dart';

class MealLogChoiceSheet extends StatelessWidget {
  final ValueChanged<int> onChoice;

  const MealLogChoiceSheet({super.key, required this.onChoice});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (modalCtx) => MealLogChoiceSheet(
        onChoice: (int tab) async {
          Navigator.of(modalCtx).pop();
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AddMealScreen(initialTab: tab),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0D0D0D),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 22),

          Text(
            'HOW DO YOU WANT\nTO LOG THIS MEAL?',
            textAlign: TextAlign.center,
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose a method to track your nutrition',
            style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 14),
          ),
          const SizedBox(height: 28),

          // Option 1: AI Scan
          _ChoiceOptionCard(
            icon: Icons.camera_alt_rounded,
            title: 'AI PHOTO SCAN',
            subtitle: 'Snap a photo — Gemini AI identifies food and estimates macros instantly.',
            badge: 'POWERED BY GEMINI',
            badgeColor: AppTheme.neonGreen,
            color: AppTheme.neonGreen,
            bullets: const [
              'Instant macro estimation',
              'Identify any food or dish',
            ],
            onTap: () => onChoice(0),
          ),
          const SizedBox(height: 16),

          // Option 2: Manual
          _ChoiceOptionCard(
            icon: Icons.edit_rounded,
            title: 'MANUAL ENTRY',
            subtitle: 'Enter calories, protein, carbs and fat yourself with full control.',
            badge: 'FULL CONTROL',
            badgeColor: Colors.blueAccent,
            color: Colors.blueAccent,
            bullets: const [
              'Enter exact macro values',
              'Best for packaged foods',
            ],
            onTap: () => onChoice(1),
          ),
        ],
      ),
    );
  }
}

class _ChoiceOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final Color badgeColor;
  final Color color;
  final List<String> bullets;
  final VoidCallback onTap;

  const _ChoiceOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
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
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.35), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: GoogleFonts.orbitron(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: badgeColor.withOpacity(0.4)),
                          ),
                          child: Text(badge, style: GoogleFonts.rajdhani(color: badgeColor, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: color, size: 16),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Text(subtitle, style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 13, height: 1.4)),
            ),
            Divider(color: color.withOpacity(0.1), height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                children: bullets.map((b) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: color, size: 13),
                    const SizedBox(width: 6),
                    Text(b, style: GoogleFonts.rajdhani(color: Colors.white60, fontSize: 12)),
                  ],
                )).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
