import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PoseDetectorService {
  final PoseDetector _poseDetector = PoseDetector(options: PoseDetectorOptions());
  bool _isBusy = false;
  
  Future<List<Pose>> processImage(InputImage inputImage) async {
    if (_isBusy) return [];
    _isBusy = true;
    try {
      final poses = await _poseDetector.processImage(inputImage);
      return poses;
    } catch (e) {
      debugPrint("Error processing pose: $e");
      return [];
    } finally {
      _isBusy = false;
    }
  }
  
  void dispose() {
    _poseDetector.close();
  }
}
