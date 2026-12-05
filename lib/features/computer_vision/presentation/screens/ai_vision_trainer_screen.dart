import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/neu_widgets.dart';
import '../../../ai_coach/presentation/providers/ai_provider.dart';
import '../../domain/services/form_analyzer_service.dart';
import '../widgets/camera_view.dart';
import '../widgets/pose_painter.dart';

class AiVisionTrainerScreen extends ConsumerStatefulWidget {
  final String exercise;

  const AiVisionTrainerScreen({super.key, required this.exercise});

  @override
  ConsumerState<AiVisionTrainerScreen> createState() =>
      _AiVisionTrainerScreenState();
}

class _AiVisionTrainerScreenState
    extends ConsumerState<AiVisionTrainerScreen>
    with SingleTickerProviderStateMixin {
  final PoseDetector _poseDetector =
      PoseDetector(options: PoseDetectorOptions());
  late final FormAnalyzerService _formAnalyzer;
  final FlutterTts _tts = FlutterTts();

  CustomPaint? _customPaint;
  int _reps = 0;
  double _formScore = 100;
  String _feedback = 'Get into position!';
  FormSeverity _severity = FormSeverity.good;
  String _lastSpokenFeedback = '';
  bool _isBusy = false;
  bool _ttsReady = false;
  bool _submittingSession = false;

  Future<void> _finishAndAnalyzeSet() async {
    if (_submittingSession) return;
    setState(() => _submittingSession = true);
    final payload = _formAnalyzer.toStructuredJson(widget.exercise);
    try {
      final res = await ref.read(aiRepositoryProvider).submitFormSession(payload);
      if (!mounted) return;
      setState(() => _submittingSession = false);
      showModalBottomSheet(
        context: context,
        backgroundColor: AppTheme.darkBg,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) {
          final cues = (res['corrective_cues'] as List?) ?? [];
          final issues = (res['form_issues'] as List?) ?? [];
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PHASE 4 FORM INTELLIGENCE REPORT',
                  style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                NeuContainer(
                  padding: const EdgeInsets.all(14),
                  accentColor: AppTheme.neonGreen,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat('REPS', '${res['rep_count']}', AppTheme.neonGreen),
                      _buildStat('SCORE', '${(res['quality_score'] as num).toInt()}/100', _severityColor),
                      _buildStat('HIST AVG', '${res['historical_avg_score'] ?? '-'}', Colors.cyanAccent),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (issues.isNotEmpty) ...[
                  Text('DETECTED ISSUES: ${issues.join(', ')}', style: GoogleFonts.orbitron(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                ],
                Text((res['explanation'] ?? '').toString(), style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 15.5, height: 1.4)),
                const SizedBox(height: 12),
                ...cues.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_outline, color: AppTheme.neonGreen, size: 16),
                          const SizedBox(width: 8),
                          Expanded(child: Text(c.toString(), style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 14.5))),
                        ],
                      ),
                    )),
                const SizedBox(height: 16),
                NeuButton(
                  isAccentFilled: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _formAnalyzer.reset();
                    setState(() { _reps = 0; _formScore = 100; _displayedScore = 100; _feedback = 'Get into position!'; });
                  },
                  child: Text('DONE / NEW SET', style: GoogleFonts.orbitron(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _submittingSession = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save form report: $e')));
      }
    }
  }

  // Throttle TTS: don't speak more often than every 3 seconds
  DateTime _lastSpokenAt = DateTime.fromMillisecondsSinceEpoch(0);

  late AnimationController _scoreAnimController;
  late Animation<double> _scoreAnim;
  double _displayedScore = 100;

  @override
  void initState() {
    super.initState();
    _formAnalyzer = FormAnalyzerService();

    _scoreAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scoreAnim = Tween<double>(begin: 100, end: 100).animate(
      CurvedAnimation(parent: _scoreAnimController, curve: Curves.easeOut),
    )..addListener(() {
        setState(() => _displayedScore = _scoreAnim.value);
      });

    _initTts();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.05);
    setState(() => _ttsReady = true);
    await Future.delayed(const Duration(milliseconds: 800));
    await _tts.speak('${widget.exercise} mode. Get into position!');
  }

  @override
  void dispose() {
    _poseDetector.close();
    _tts.stop();
    _scoreAnimController.dispose();
    super.dispose();
  }

  Future<void> _processImage(InputImage inputImage) async {
    if (_isBusy) return;
    _isBusy = true;

    final poses = await _poseDetector.processImage(inputImage);

    if (poses.isNotEmpty && inputImage.metadata != null) {
      final painter = PosePainter(
        poses,
        inputImage.metadata!.size,
        inputImage.metadata!.rotation,
      );
      _customPaint = CustomPaint(painter: painter);

      final result = _formAnalyzer.analyze(widget.exercise, poses.first);
      final now = DateTime.now();

      // Only speak if: feedback changed AND severity is warning/error AND throttle passed
      if (result.feedback != _lastSpokenFeedback &&
          result.severity != FormSeverity.good &&
          now.difference(_lastSpokenAt).inSeconds >= 3) {
        _lastSpokenFeedback = result.feedback;
        _lastSpokenAt = now;
        await _tts.stop();
        await _tts.speak(result.feedback);
      }

      // Animate score change
      if ((result.formScore - _formScore).abs() > 0.5) {
        _scoreAnim = Tween<double>(
          begin: _displayedScore,
          end: result.formScore,
        ).animate(CurvedAnimation(
            parent: _scoreAnimController, curve: Curves.easeOut));
        _scoreAnimController.forward(from: 0);
      }

      if (mounted) {
        setState(() {
          _reps = result.reps;
          _formScore = result.formScore;
          _feedback = result.feedback;
          _severity = result.severity;
          _customPaint = CustomPaint(painter: painter);
        });
      }
    }

    _isBusy = false;
  }

  Color get _severityColor {
    switch (_severity) {
      case FormSeverity.good:    return AppTheme.neonGreen;
      case FormSeverity.warning: return Colors.orangeAccent;
      case FormSeverity.error:   return Colors.redAccent;
    }
  }

  IconData get _severityIcon {
    switch (_severity) {
      case FormSeverity.good:    return Icons.check_circle;
      case FormSeverity.warning: return Icons.warning_amber_rounded;
      case FormSeverity.error:   return Icons.error_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Camera + skeleton ─────────────────────────────────────────────
          CameraView(
            customPaint: _customPaint,
            onImage: _processImage,
            initialDirection: CameraLensDirection.back,
          ),

          // ── Top bar ───────────────────────────────────────────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: AppTheme.neonGreen.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome, color: AppTheme.neonGreen, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            widget.exercise.toUpperCase(),
                            style: GoogleFonts.orbitron(
                              color: AppTheme.neonGreen,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Form score badge
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withOpacity(0.6),
                        border: Border.all(color: _severityColor, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '${_displayedScore.toStringAsFixed(0)}',
                          style: GoogleFonts.orbitron(
                            color: _severityColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
          ),

          // ── Bottom HUD ────────────────────────────────────────────────────
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.92),
                    Colors.black.withOpacity(0.5),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Feedback pill
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _severityColor.withOpacity(0.12),
                      border: Border.all(color: _severityColor.withOpacity(0.6)),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_severityIcon, color: _severityColor, size: 20),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            _feedback,
                            style: GoogleFonts.rajdhani(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // TTS indicator
                        if (_ttsReady && _severity != FormSeverity.good)
                          const Icon(Icons.volume_up, color: Colors.white54, size: 16),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStat('REPS', _reps.toString(), AppTheme.neonGreen),
                      _buildDivider(),
                      _buildStat(
                        'FORM',
                        '${_displayedScore.toStringAsFixed(0)}%',
                        _severityColor,
                      ),
                      _buildDivider(),
                      _buildStat(
                        'STATUS',
                        _severity == FormSeverity.good ? '✓ GOOD'
                            : _severity == FormSeverity.warning ? '⚠ WARN'
                            : '✗ FIX',
                        _severityColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  NeuButton(
                    isAccentFilled: true,
                    height: 48,
                    onTap: _submittingSession ? null : _finishAndAnalyzeSet,
                    child: Text(
                      _submittingSession ? 'ANALYZING...' : 'FINISH SET & AI COACH REPORT',
                      style: GoogleFonts.orbitron(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.orbitron(
            color: color,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.rajdhani(
            color: Colors.white38,
            fontSize: 11,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() => Container(
        width: 1,
        height: 40,
        color: Colors.white12,
      );
}
