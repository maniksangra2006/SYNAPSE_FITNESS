import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../computer_vision/domain/services/pose_detector_service.dart';
import '../../../computer_vision/domain/services/rep_counter_service.dart';
import '../../../computer_vision/presentation/widgets/camera_view.dart';
import '../../../computer_vision/presentation/widgets/pose_painter.dart';

class WorkoutTrackingScreen extends StatefulWidget {
  const WorkoutTrackingScreen({Key? key}) : super(key: key);

  @override
  State<WorkoutTrackingScreen> createState() => _WorkoutTrackingScreenState();
}

class _WorkoutTrackingScreenState extends State<WorkoutTrackingScreen> {
  bool _isTracking = false;
  int _reps = 0;
  double _formScore = 100.0;
  String _feedback = "Ready";
  final String _currentExercise = 'BARBELL SQUAT';
  
  final PoseDetectorService _poseDetectorService = PoseDetectorService();
  final RepCounterService _repCounterService = RepCounterService();
  
  CustomPaint? _customPaint;
  
  @override
  void dispose() {
    _poseDetectorService.dispose();
    super.dispose();
  }

  void _toggleTracking() {
    setState(() {
      _isTracking = !_isTracking;
      if (_isTracking) {
        _repCounterService.reset();
        _reps = 0;
        _formScore = 100.0;
        _feedback = "Started tracking...";
      } else {
        _customPaint = null;
      }
    });
  }

  Future<void> _processImage(InputImage inputImage) async {
    if (!_isTracking) return;
    
    final poses = await _poseDetectorService.processImage(inputImage);
    if (poses.isEmpty) return;

    if (inputImage.metadata?.size != null && inputImage.metadata?.rotation != null) {
      final painter = PosePainter(
        poses,
        inputImage.metadata!.size,
        inputImage.metadata!.rotation,
      );
      _customPaint = CustomPaint(painter: painter);
    }
    
    // Pass the first pose to our rep counter
    final result = _repCounterService.processSquat(poses.first);
    
    if (mounted) {
      setState(() {
        _reps = result.reps;
        _formScore = result.formScore;
        _feedback = result.feedback;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: Text(
          'NEURAL_TRACKER',
          style: GoogleFonts.orbitron(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: Column(
        children: [
          // Camera / Pose View
          Container(
            height: MediaQuery.of(context).size.height * 0.45,
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.fieldBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _isTracking ? AppTheme.neonGreen : AppTheme.fieldBorder,
                width: 2,
              ),
              boxShadow: _isTracking
                  ? [
                      BoxShadow(
                        color: AppTheme.neonGreen.withOpacity(0.2),
                        blurRadius: 20,
                        spreadRadius: 2,
                      )
                    ]
                  : [],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  CameraView(
                    customPaint: _customPaint,
                    onImage: _processImage,
                    // Typically front camera is used for workouts
                  ),
                  if (!_isTracking)
                    Container(
                      color: Colors.black.withOpacity(0.5),
                      child: Center(
                        child: Icon(
                          Icons.videocam_off,
                          size: 64,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  if (_isTracking)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'REC',
                              style: GoogleFonts.orbitron(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.fieldBg,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
                border: Border(
                  top: BorderSide(color: AppTheme.fieldBorder),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'CURRENT_TARGET',
                    style: GoogleFonts.orbitron(
                      color: Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentExercise,
                    style: GoogleFonts.orbitron(
                      color: AppTheme.neonGreen,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "AI FEEDBACK: $_feedback",
                    style: GoogleFonts.rajdhani(
                      color: _isTracking ? Colors.white : Colors.grey,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildMetricDial('REPS', _reps.toString()),
                      _buildMetricDial('FORM', '${_formScore.toInt()}%'),
                    ],
                  ),
                  
                  const Spacer(),
                  
                  // Action Button
                  GestureDetector(
                    onTap: _toggleTracking,
                    child: Container(
                      height: 64,
                      decoration: BoxDecoration(
                        color: _isTracking ? Colors.red.withOpacity(0.1) : AppTheme.neonGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _isTracking ? Colors.red : AppTheme.neonGreen,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _isTracking ? Colors.red.withOpacity(0.2) : AppTheme.neonGreen.withOpacity(0.2),
                            blurRadius: 15,
                            spreadRadius: 1,
                          )
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _isTracking ? 'TERMINATE_TRACKING' : 'INITIALIZE_TRACKING',
                          style: GoogleFonts.orbitron(
                            color: _isTracking ? Colors.red : AppTheme.neonGreen,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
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

  Widget _buildMetricDial(String label, String value) {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.neonGreen.withOpacity(0.3), width: 4),
            boxShadow: [
              BoxShadow(
                color: AppTheme.neonGreen.withOpacity(0.1),
                blurRadius: 20,
              )
            ],
          ),
          child: Center(
            child: Text(
              value,
              style: GoogleFonts.rajdhani(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: GoogleFonts.orbitron(
            color: Colors.grey,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}
