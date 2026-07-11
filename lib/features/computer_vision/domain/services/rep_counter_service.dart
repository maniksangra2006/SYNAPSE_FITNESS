import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

enum ExerciseState { up, down, unknown }

class RepCounterResult {
  final int reps;
  final double formScore;
  final String feedback;

  RepCounterResult({required this.reps, required this.formScore, required this.feedback});
}

class RepCounterService {
  ExerciseState _currentState = ExerciseState.unknown;
  int _reps = 0;
  double _formScore = 100.0;
  
  // Calculate angle between three points (A, B, C) where B is the vertex
  double _calculateAngle(PoseLandmark first, PoseLandmark middle, PoseLandmark last) {
    double angle = math.atan2(last.y - middle.y, last.x - middle.x) -
        math.atan2(first.y - middle.y, first.x - middle.x);
        
    angle = angle * (180.0 / math.pi);
    angle = angle.abs();
    
    if (angle > 180.0) {
      angle = 360.0 - angle;
    }
    
    return angle;
  }

  RepCounterResult processSquat(Pose pose) {
    // Get landmarks for left leg (can do both and average or just use visible one)
    final hip = pose.landmarks[PoseLandmarkType.leftHip];
    final knee = pose.landmarks[PoseLandmarkType.leftKnee];
    final ankle = pose.landmarks[PoseLandmarkType.leftAnkle];

    String feedback = "Good Form";
    
    if (hip != null && knee != null && ankle != null) {
      double angle = _calculateAngle(hip, knee, ankle);

      // Squat logic
      if (angle > 160) {
        if (_currentState == ExerciseState.down) {
          _reps++;
          // Up phase - check if they locked out properly
        }
        _currentState = ExerciseState.up;
      } else if (angle < 90) {
        _currentState = ExerciseState.down;
        if (angle < 60) {
           feedback = "Too deep, watch your knees";
           _formScore = math.max(0, _formScore - 0.5);
        }
      } else if (angle < 140 && _currentState == ExerciseState.up) {
         feedback = "Go lower for a full rep";
         // They are going down but haven't hit 90 yet
      }
    } else {
      feedback = "Full body not visible";
    }

    return RepCounterResult(reps: _reps, formScore: _formScore, feedback: feedback);
  }
  
  void reset() {
    _reps = 0;
    _formScore = 100.0;
    _currentState = ExerciseState.unknown;
  }
}
