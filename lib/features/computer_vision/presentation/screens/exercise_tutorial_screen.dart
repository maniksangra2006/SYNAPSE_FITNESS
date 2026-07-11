import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../ai_coach/presentation/providers/ai_provider.dart';

class ExerciseTutorialScreen extends ConsumerStatefulWidget {
  final String? exercise; // pre-fill from exercise picker
  const ExerciseTutorialScreen({super.key, this.exercise});

  @override
  ConsumerState<ExerciseTutorialScreen> createState() => _ExerciseTutorialScreenState();
}

class _ExerciseTutorialScreenState extends ConsumerState<ExerciseTutorialScreen> {
  final TextEditingController _exerciseController = TextEditingController();
  bool _isLoading = false;
  String? _error;
  String? _videoId;
  bool _videoWatched = false;

  @override
  void initState() {
    super.initState();
    if (widget.exercise != null) {
      _exerciseController.text = widget.exercise!;
      // Auto-fetch after first frame
      WidgetsBinding.instance.addPostFrameCallback((_) => _fetchTutorial());
    }
  }

  @override
  void dispose() {
    _exerciseController.dispose();
    super.dispose();
  }

  Future<void> _fetchTutorial() async {
    final exercise = _exerciseController.text.trim();
    if (exercise.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _videoId = null;
      _videoWatched = false;
    });

    try {
      final repository = ref.read(aiRepositoryProvider);
      final response = await repository.getExerciseTutorial(exercise);
      final videoId = response['videoId'] as String?;

      if (videoId != null && videoId.isNotEmpty) {
        setState(() => _videoId = videoId);
      } else {
        setState(() => _error = 'Could not find a tutorial for this exercise.');
      }
    } catch (e) {
      setState(() => _error = 'Failed to find tutorial: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openInYoutube() async {
    if (_videoId == null) return;
    final youtubeWeb = Uri.parse('https://www.youtube.com/watch?v=$_videoId');
    try {
      await launchUrl(youtubeWeb, mode: LaunchMode.externalApplication);
    } catch (e) {
      // Fallback: try platform default
      await launchUrl(youtubeWeb);
    }
    setState(() => _videoWatched = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('AI VISION TRAINER'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              'Learn Before You Train',
              style: GoogleFonts.orbitron(
                color: AppTheme.neonGreen,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Type any exercise and our AI will find the perfect tutorial.',
              style: GoogleFonts.rajdhani(color: Colors.grey, fontSize: 15),
            ),
            const SizedBox(height: 24),

            // Search field
            TextField(
              controller: _exerciseController,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'e.g. Bench Press, Squats, Deadlift',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.fitness_center, color: AppTheme.neonGreen),
                suffixIcon: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.neonGreen),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.search, color: AppTheme.neonGreen),
                        onPressed: _fetchTutorial,
                      ),
                filled: true,
                fillColor: AppTheme.fieldBg,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.fieldBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.neonGreen, width: 2),
                ),
              ),
              onSubmitted: (_) => _fetchTutorial(),
            ),
            const SizedBox(height: 24),

            // Error
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withOpacity(0.4)),
                ),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),

            // Video card
            if (_videoId != null) ...[
              // Thumbnail with play overlay
              GestureDetector(
                onTap: _openInYoutube,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        'https://img.youtube.com/vi/$_videoId/hqdefault.jpg',
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, st) => Container(
                          height: 200,
                          decoration: BoxDecoration(
                            color: AppTheme.fieldBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.video_library, color: Colors.white24, size: 60),
                        ),
                      ),
                    ),
                    // Dark overlay
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 200,
                        width: double.infinity,
                        color: Colors.black.withOpacity(0.4),
                      ),
                    ),
                    // Play button
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.5), blurRadius: 20)],
                      ),
                      child: const Icon(Icons.play_arrow, color: Colors.white, size: 40),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Tap the thumbnail to watch the tutorial video',
                style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),

              // Divider
              Row(
                children: [
                  const Expanded(child: Divider(color: Colors.white24)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'Ready to train?',
                      style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 14),
                    ),
                  ),
                  const Expanded(child: Divider(color: Colors.white24)),
                ],
              ),
              const SizedBox(height: 20),

              // "I learned it" button — always enabled once video card is shown
              ElevatedButton.icon(
                onPressed: () => context.push('/vision-trainer'),
                icon: const Icon(Icons.camera_alt),
                label: const Text("OKAY, I LEARNED IT — LET'S GO!"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonGreen,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: GoogleFonts.rajdhani(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],

            // Empty state
            if (_videoId == null && !_isLoading && _error == null)
              Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Column(
                  children: [
                    Icon(Icons.play_circle_outline, size: 80, color: AppTheme.neonGreen.withOpacity(0.3)),
                    const SizedBox(height: 16),
                    Text(
                      'Search for an exercise\nto see a tutorial',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rajdhani(color: Colors.white30, fontSize: 16),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
