import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
enum FormSeverity { good, warning, error }
class FormResult {
  final int reps;
  final double formScore;
  final String feedback;
  final FormSeverity severity;

  const FormResult({
    required this.reps,
    required this.formScore,
    required this.feedback,
    required this.severity,
  });
}

class FormAnalyzerService {
  int _reps = 0;
  double _formScore = 100.0;
  bool _wasDown = false;
  int _holdFrames = 0; // for static exercises like plank
  final Set<String> _formIssues = {};
  final Map<String, double> _trackedAngles = {};

  // ─── Utils ──────────────────────────────────────────────────────────────────

  void _recordAngle(String key, double value) {
    final prev = _trackedAngles[key];
    if (prev == null) {
      _trackedAngles[key] = double.parse(value.toStringAsFixed(1));
    } else if (key.startsWith('min_')) {
      _trackedAngles[key] = double.parse(math.min(prev, value).toStringAsFixed(1));
    } else {
      _trackedAngles[key] = double.parse(math.max(prev, value).toStringAsFixed(1));
    }
  }

  void _classifyIssue(String msg, {String? issueTag}) {
    if (issueTag != null && issueTag.isNotEmpty) {
      _formIssues.add(issueTag);
      return;
    }
    final m = msg.toLowerCase();
    if (m.contains('leaning too far forward') || m.contains('torso upright')) {
      _formIssues.add('forward_lean');
    } else if (m.contains('caving')) {
      _formIssues.add('knee_valgus');
    } else if (m.contains('flaring')) {
      _formIssues.add('elbow_flare');
    } else if (m.contains('rounding')) {
      _formIssues.add('rounded_back');
    } else if (m.contains('sag')) {
      _formIssues.add('hip_sag');
    } else if (m.contains('swing')) {
      _formIssues.add('excessive_swing');
    } else if (m.contains('go lower') || m.contains('deeper') || m.contains('full lockout')) {
      _formIssues.add('shallow_depth');
    }
  }

  double _angle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    double angle = math.atan2(c.y - b.y, c.x - b.x) -
        math.atan2(a.y - b.y, a.x - b.x);
    angle = angle.abs() * (180.0 / math.pi);
    return angle > 180.0 ? 360.0 - angle : angle;
  }

  PoseLandmark? _lm(Pose pose, PoseLandmarkType type) =>
      pose.landmarks[type];

  FormResult _good(String msg) => FormResult(
      reps: _reps, formScore: _formScore, feedback: msg, severity: FormSeverity.good);

  FormResult _warn(String msg, {String? issueTag}) {
    _formScore = math.max(0, _formScore - 0.8);
    if (!msg.contains('not visible')) {
      _classifyIssue(msg, issueTag: issueTag);
    }
    return FormResult(
        reps: _reps, formScore: _formScore, feedback: msg, severity: FormSeverity.warning);
  }

  FormResult _error(String msg, {String? issueTag}) {
    _formScore = math.max(0, _formScore - 1.5);
    _classifyIssue(msg, issueTag: issueTag);
    return FormResult(
        reps: _reps, formScore: _formScore, feedback: msg, severity: FormSeverity.error);
  }

  FormResult _notVisible() => _warn('Step back — full body not visible');

  void reset() {
    _reps = 0;
    _formScore = 100.0;
    _wasDown = false;
    _holdFrames = 0;
    _formIssues.clear();
    _trackedAngles.clear();
  }

  /// Phase 4 structured CV pipeline output sent to the AI coaching backend.
  Map<String, dynamic> toStructuredJson(String exercise) {
    return {
      'exercise': exercise.toLowerCase().trim(),
      'rep_count': _reps,
      'form_issues': _formIssues.toList(),
      'quality_score': _formScore.round(),
      'joint_angles': Map<String, double>.from(_trackedAngles),
    };
  }

  // ─── Entry ──────────────────────────────────────────────────────────────────

  FormResult analyze(String exercise, Pose pose) {
    switch (exercise.toLowerCase().replaceAll('-', ' ').trim()) {
      // LEGS
      case 'squat':             return _squat(pose);
      case 'lunge':             return _lunge(pose);
      case 'deadlift':          return _deadlift(pose);
      case 'calf raise':        return _calfRaise(pose);
      case 'sumo squat':        return _sumoSquat(pose);
      // CHEST
      case 'flat bench press':    return _benchPress(pose, variant: 'flat');
      case 'incline bench press': return _benchPress(pose, variant: 'incline');
      case 'decline bench press': return _benchPress(pose, variant: 'decline');
      case 'cable fly':           return _cableFly(pose);
      case 'pec deck fly':        return _pecDeckFly(pose);
      // BACK
      case 'bent-over row':
      case 'bent over row':     return _bentOverRow(pose);
      case 'pull up':
      case 'pull-up':           return _pullUp(pose);
      case 'lat pulldown':      return _latPulldown(pose);
      case 'cable row':         return _cableRow(pose);
      // SHOULDERS
      case 'overhead press':    return _overheadPress(pose);
      case 'lateral raise':     return _lateralRaise(pose);
      case 'front raise':       return _frontRaise(pose);
      case 'arnold press':      return _overheadPress(pose); // same cues
      case 'face pull':         return _facePull(pose);
      case 'shrugs':            return _shrugs(pose);
      // ARMS
      case 'bicep curl':        return _bicepCurl(pose, isHammer: false);
      case 'hammer curl':       return _bicepCurl(pose, isHammer: true);
      case 'tricep dip':        return _tricepDip(pose);
      case 'skull crusher':     return _skullCrusher(pose);
      case 'concentration curl': return _bicepCurl(pose, isHammer: false);
      // CORE
      case 'plank':             return _plank(pose);
      case 'crunch':            return _crunch(pose);
      case 'mountain climber':  return _mountainClimber(pose);
      case 'leg raise':         return _legRaise(pose);
      case 'russian twist':     return _russianTwist(pose);
      default:                  return _squat(pose);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // LEGS
  // ═══════════════════════════════════════════════════════════════════════════

  FormResult _squat(Pose pose) {
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final knee = _lm(pose, PoseLandmarkType.leftKnee);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    if (hip == null || knee == null || ankle == null) return _notVisible();

    final kneeAngle = _angle(hip, knee, ankle);
    _recordAngle('min_knee_angle', kneeAngle);

    if (kneeAngle < 100 && !_wasDown) _wasDown = true;
    if (kneeAngle > 160 && _wasDown) { _reps++; _wasDown = false; }

    if (shoulder != null) {
      final backAngle = _angle(shoulder, hip, knee);
      _recordAngle('min_torso_angle', backAngle);
      if (backAngle < 50) return _error('Chest up! You are leaning too far forward', issueTag: 'forward_lean');
    }
    if ((knee.x - ankle.x).abs() > 45) return _error('Knees caving — push them out over your toes');
    if (kneeAngle < 60)  return _warn('Too deep — watch your knee alignment');
    if (kneeAngle < 100) return _good('Great depth — hold it!');
    if (kneeAngle < 145) return _warn('Go lower for a full rep');
    return _good('Good position — squat down');
  }

  FormResult _lunge(Pose pose) {
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final knee = _lm(pose, PoseLandmarkType.leftKnee);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    if (hip == null || knee == null || ankle == null) return _notVisible();

    final kneeAngle = _angle(hip, knee, ankle);
    if (kneeAngle < 95 && !_wasDown) _wasDown = true;
    if (kneeAngle > 155 && _wasDown) { _reps++; _wasDown = false; }

    if (shoulder != null) {
      final torso = _angle(shoulder, hip, knee);
      if (torso < 60) return _warn('Stand tall — keep your torso upright');
    }
    if (knee.x - ankle.x > 50) return _error('Front knee too far forward — step out wider');
    if (kneeAngle < 95)  return _good('Good depth — back knee toward the floor!');
    if (kneeAngle < 135) return _warn('Lower your back knee closer to the ground');
    return _good('Step forward into a lunge');
  }

  FormResult _deadlift(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final knee = _lm(pose, PoseLandmarkType.leftKnee);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    if (shoulder == null || hip == null || knee == null) return _notVisible();

    final hipAngle = _angle(shoulder, hip, knee);
    final kneeAngle = ankle != null ? _angle(hip, knee, ankle) : 180.0;

    if (hipAngle < 100 && !_wasDown) _wasDown = true;
    if (hipAngle > 165 && _wasDown) { _reps++; _wasDown = false; }

    if (hipAngle < 70) return _error('Back is rounding — keep your spine neutral and chest up');
    if (kneeAngle < 80) return _warn('Drive through hips — this is a hip hinge, not a squat');
    if (hipAngle < 120) return _good('Good hinge — drive hips forward to stand');
    return _good('Hinge at the hips — push them back');
  }

  FormResult _calfRaise(Pose pose) {
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    final foot = _lm(pose, PoseLandmarkType.leftFootIndex);
    if (hip == null || ankle == null) return _notVisible();

    // Approximate calf raise by ankle y movement relative to hip
    final ankleRelativeY = ankle.y / (hip.y + 1);

    if (ankleRelativeY < 0.85 && !_wasDown) _wasDown = true;
    if (ankleRelativeY > 0.95 && _wasDown) { _reps++; _wasDown = false; }

    if (foot != null && (foot.x - ankle.x).abs() > 30) {
      return _warn('Keep your feet straight — avoid rolling to the sides');
    }
    if (ankleRelativeY < 0.88) return _good('Full height — squeeze the calves!');
    return _good('Rise up onto your toes as high as possible');
  }

  FormResult _sumoSquat(Pose pose) {
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final knee = _lm(pose, PoseLandmarkType.leftKnee);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    final rHip = _lm(pose, PoseLandmarkType.rightHip);
    final rAnkle = _lm(pose, PoseLandmarkType.rightAnkle);
    if (hip == null || knee == null || ankle == null) return _notVisible();

    final kneeAngle = _angle(hip, knee, ankle);
    if (kneeAngle < 100 && !_wasDown) _wasDown = true;
    if (kneeAngle > 160 && _wasDown) { _reps++; _wasDown = false; }

    // Check stance width
    if (rHip != null && rAnkle != null) {
      final stanceWidth = (rAnkle.x - ankle.x).abs();
      final hipWidth = (rHip.x - hip.x).abs();
      if (stanceWidth < hipWidth * 1.2) return _warn('Widen your stance — feet wider than hips');
    }
    if ((knee.x - ankle.x).abs() > 40) return _error('Knees caving — push them out in line with toes');
    if (kneeAngle < 100) return _good('Great sumo depth!');
    if (kneeAngle < 140) return _warn('Sit deeper between your heels');
    return _good('Wide stance — now squat down between your heels');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CHEST
  // ═══════════════════════════════════════════════════════════════════════════

  /// Flat / Incline / Decline Bench Press — user lies on bench, camera side-on
  FormResult _benchPress(Pose pose, {required String variant}) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow    = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist    = _lm(pose, PoseLandmarkType.leftWrist);
    final hip      = _lm(pose, PoseLandmarkType.leftHip);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);

    // Rep counting: arm goes from ~75° (bottom) to ~160°+ (lockout)
    if (elbowAngle < 80 && !_wasDown) _wasDown = true;
    if (elbowAngle > 155 && _wasDown) { _reps++; _wasDown = false; }

    // Elbow flare: elbows should stay roughly 45–75° from torso
    if (hip != null) {
      final elbowFlare = _angle(hip, shoulder, elbow);
      if (elbowFlare > 90) return _warn('Elbows flaring too wide — tuck them slightly toward your hips');
    }

    // Wrist alignment: wrist should be roughly above elbow
    if ((wrist.x - elbow.x).abs() > 40) {
      return _warn('Keep wrists stacked over elbows — avoid bending the wrists back');
    }

    final variantCue = variant == 'incline'
        ? 'Drive the bar up and slightly toward your face'
        : variant == 'decline'
            ? 'Press the bar straight up — feel the lower chest'
            : 'Press the bar straight up to lockout';

    if (elbowAngle < 80)  return _good('Good stretch at the bottom — press up!');
    if (elbowAngle < 130) return _warn('Press to full lockout — straighten your arms');
    return _good(variantCue);
  }

  /// Cable Fly — arms wide open → squeeze to center, camera front-facing
  FormResult _cableFly(Pose pose) {
    final lShoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final rShoulder = _lm(pose, PoseLandmarkType.rightShoulder);
    final lWrist    = _lm(pose, PoseLandmarkType.leftWrist);
    final rWrist    = _lm(pose, PoseLandmarkType.rightWrist);
    final lElbow    = _lm(pose, PoseLandmarkType.leftElbow);
    if (lShoulder == null || rShoulder == null || lWrist == null || rWrist == null) return _notVisible();

    // Track wrist distance — decreasing = arms coming together (concentric)
    final wristGap = (lWrist.x - rWrist.x).abs();
    final shoulderGap = (lShoulder.x - rShoulder.x).abs();

    if (wristGap < shoulderGap * 0.4 && !_wasDown) _wasDown = true;
    if (wristGap > shoulderGap * 1.2 && _wasDown) { _reps++; _wasDown = false; }

    // Elbow bend: slight bend is fine, too much = arm curl not fly
    if (lElbow != null) {
      final elbowAngle = _angle(lShoulder, lElbow, lWrist);
      if (elbowAngle < 100) return _warn('Arms bending too much — keep a soft fixed arc throughout');
    }

    if (wristGap < shoulderGap * 0.4) return _good('Perfect squeeze — hold and feel the chest!');
    if (wristGap < shoulderGap * 0.8) return _warn('Squeeze hands closer together at the center');
    return _good('Bring your hands together in a wide arc');
  }

  /// Pec Deck Fly — elbows on pads → squeeze forearms together, camera front
  FormResult _pecDeckFly(Pose pose) {
    final lShoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final rShoulder = _lm(pose, PoseLandmarkType.rightShoulder);
    final lElbow    = _lm(pose, PoseLandmarkType.leftElbow);
    final rElbow    = _lm(pose, PoseLandmarkType.rightElbow);
    if (lShoulder == null || rShoulder == null || lElbow == null || rElbow == null) return _notVisible();

    final elbowGap     = (lElbow.x - rElbow.x).abs();
    final shoulderGap  = (lShoulder.x - rShoulder.x).abs();

    if (elbowGap < shoulderGap * 0.5 && !_wasDown) _wasDown = true;
    if (elbowGap > shoulderGap * 1.1 && _wasDown) { _reps++; _wasDown = false; }

    // Elbows should be at shoulder height
    final elbowHeight = lShoulder.y - lElbow.y;
    if (elbowHeight.abs() > 35) return _warn('Keep elbows level with your shoulders on the pads');

    if (elbowGap < shoulderGap * 0.5) return _good('Great squeeze — hold for 1 second!');
    if (elbowGap < shoulderGap * 0.8) return _warn('Bring elbows closer together — squeeze harder');
    return _good('Drive elbows toward each other to squeeze the chest');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BACK
  // ═══════════════════════════════════════════════════════════════════════════

  FormResult _bentOverRow(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow    = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist    = _lm(pose, PoseLandmarkType.leftWrist);
    final hip      = _lm(pose, PoseLandmarkType.leftHip);
    final knee     = _lm(pose, PoseLandmarkType.leftKnee);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 70 && !_wasDown) _wasDown = true;
    if (elbowAngle > 150 && _wasDown) { _reps++; _wasDown = false; }

    if (hip != null && knee != null) {
      final backAngle = _angle(shoulder, hip, knee);
      if (backAngle > 60) return _warn('Hinge more — torso should be nearly parallel to floor');
      if (backAngle < 20) return _error('Back rounding — keep your spine flat and neutral');
    }
    if (elbowAngle < 70) return _good('Good row — squeeze your shoulder blade!');
    if (elbowAngle < 120) return _warn('Pull the elbow higher — drive it past your ribs');
    return _good('Row the weight up toward your hip');
  }

  FormResult _pullUp(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow    = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist    = _lm(pose, PoseLandmarkType.leftWrist);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 70 && !_wasDown) _wasDown = true;
    if (elbowAngle > 160 && _wasDown) { _reps++; _wasDown = false; }

    if (elbowAngle < 70 && shoulder.y > wrist.y + 20) {
      return _warn('Get your chin over the bar — pull higher!');
    }
    if (elbowAngle < 90)  return _good('Great pull — chin over bar!');
    if (elbowAngle < 130) return _warn('Keep pulling — elbows toward your hips');
    return _good('Dead hang — pull yourself up to the bar');
  }

  /// Lat Pulldown — vertical pull, bar from overhead to upper chest, camera side
  FormResult _latPulldown(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow    = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist    = _lm(pose, PoseLandmarkType.leftWrist);
    final hip      = _lm(pose, PoseLandmarkType.leftHip);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 80 && !_wasDown) _wasDown = true;
    if (elbowAngle > 150 && _wasDown) { _reps++; _wasDown = false; }

    if (elbow.y < shoulder.y - 20) return _warn('Pull elbows DOWN and back — not forward');
    if (hip != null) {
      final torsoLean = _angle(shoulder, hip, elbow);
      if (torsoLean < 70) return _warn('Too much lean — keep your torso mostly upright');
    }
    if (elbowAngle < 80)  return _good('Bar to upper chest — squeeze your lats!');
    if (elbowAngle < 130) return _warn('Pull the bar down to your upper chest');
    return _good('Grip wide, pull elbows down toward your hips');
  }

  /// Cable Row — horizontal pull seated, elbows drive back past ribs, camera side
  FormResult _cableRow(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow    = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist    = _lm(pose, PoseLandmarkType.leftWrist);
    final hip      = _lm(pose, PoseLandmarkType.leftHip);
    final knee     = _lm(pose, PoseLandmarkType.leftKnee);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 70 && !_wasDown) _wasDown = true;
    if (elbowAngle > 155 && _wasDown) { _reps++; _wasDown = false; }

    if (hip != null && knee != null) {
      final torsoAngle = _angle(shoulder, hip, knee);
      if (torsoAngle < 60) return _error('Swinging too much — use your back muscles, not momentum');
      if (torsoAngle > 110) return _warn('Don\'t over-extend back — slight forward lean at start');
    }
    if (elbowAngle < 70) return _good('Elbow past your torso — squeeze your back and hold!');
    if (elbowAngle < 120) return _warn('Pull the handle all the way to your stomach');
    return _good('Reach forward, then drive elbows back past your ribs');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SHOULDERS
  // ═══════════════════════════════════════════════════════════════════════════

  FormResult _overheadPress(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist = _lm(pose, PoseLandmarkType.leftWrist);
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle > 160 && !_wasDown) _wasDown = true;
    if (elbowAngle < 90 && _wasDown) { _reps++; _wasDown = false; }

    if (hip != null) {
      final backAngle = _angle(shoulder, hip, elbow);
      if (backAngle < 155) return _error('Lower back arching — brace your core and tuck hips');
    }
    if (elbowAngle > 160) return _good('Full lockout — arms straight overhead!');
    if (elbowAngle > 120) return _warn('Press to full lockout — straighten your arms');
    return _good('Press the weight directly overhead');
  }

  FormResult _lateralRaise(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist = _lm(pose, PoseLandmarkType.leftWrist);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    // Elbow height relative to shoulder
    final elbowAboveShoulder = shoulder.y - elbow.y;

    if (elbowAboveShoulder > 10 && !_wasDown) _wasDown = true;
    if (elbowAboveShoulder < -20 && _wasDown) { _reps++; _wasDown = false; }

    if (wrist.y < elbow.y - 20) return _warn('Lead with your elbows — keep wrists lower than elbows');
    if (elbowAboveShoulder > 10) return _good('Good height — control on the way down');
    if (elbowAboveShoulder > -10) return _warn('Raise to shoulder height — slightly higher');
    return _good('Raise arms out to your sides to shoulder level');
  }

  FormResult _frontRaise(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist = _lm(pose, PoseLandmarkType.leftWrist);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final armAngle = _angle(shoulder, elbow, wrist);
    final raiseHeight = shoulder.y - wrist.y;

    if (raiseHeight > 20 && !_wasDown) _wasDown = true;
    if (raiseHeight < -10 && _wasDown) { _reps++; _wasDown = false; }

    if (armAngle < 140) return _warn('Keep your arm straight — slight bend only');
    if (raiseHeight > 20) return _good('Good height — lower with control');
    return _good('Raise arm straight in front to shoulder height');
  }

  FormResult _facePull(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist = _lm(pose, PoseLandmarkType.leftWrist);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 80 && !_wasDown) _wasDown = true;
    if (elbowAngle > 150 && _wasDown) { _reps++; _wasDown = false; }

    if (elbow.y > shoulder.y + 20) return _warn('Keep elbows at or above shoulder height');
    if (elbowAngle < 80) return _good('Good pull — squeeze your rear delts!');
    if (elbowAngle < 120) return _warn('Pull the rope to your face, elbows wide');
    return _good('Pull toward your face with elbows flared wide');
  }

  /// Shrugs — elevate shoulders straight up toward ears, camera front or side
  FormResult _shrugs(Pose pose) {
    final lShoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final rShoulder = _lm(pose, PoseLandmarkType.rightShoulder);
    final lEar      = _lm(pose, PoseLandmarkType.leftEar);
    final rEar      = _lm(pose, PoseLandmarkType.rightEar);
    final lHip      = _lm(pose, PoseLandmarkType.leftHip);
    if (lShoulder == null || rShoulder == null) return _notVisible();

    // Elevation: shoulder y moving UP means y value decreasing (screen coords)
    // Use ear-to-shoulder gap — smaller gap = shoulders elevated toward ears
    double elevation = 0;
    if (lEar != null && rEar != null) {
      final earShoulderGap = ((lEar.y - lShoulder.y) + (rEar.y - rShoulder.y)) / 2;
      elevation = earShoulderGap; // smaller = higher shrug
    } else {
      // Fallback: track shoulder y relative to hip
      if (lHip != null) elevation = lHip.y - lShoulder.y;
    }

    // Rep counting: shrug UP (gap shrinks) then DOWN (gap restores)
    if (elevation < 60 && !_wasDown) _wasDown = true;
    if (elevation > 90 && _wasDown) { _reps++; _wasDown = false; }

    // Neck check: head should stay neutral — not jutting forward
    if (lEar != null && lEar.x < lShoulder.x - 30) {
      return _warn('Keep your head neutral — don\'t jut your chin forward');
    }

    // Rolling check: both shoulders should rise evenly
    if (lShoulder != null && rShoulder != null) {
      final asymmetry = (lShoulder.y - rShoulder.y).abs();
      if (asymmetry > 20) return _warn('Keep both shoulders level — shrug evenly');
    }

    if (elevation < 60) return _good('Full shrug — hold at the top and squeeze your traps!');
    if (elevation < 80) return _warn('Shrug higher — bring shoulders up toward your ears');
    return _good('Shrug straight up toward your ears — no rolling');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ARMS
  // ═══════════════════════════════════════════════════════════════════════════

  FormResult _bicepCurl(Pose pose, {required bool isHammer}) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist = _lm(pose, PoseLandmarkType.leftWrist);
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 50 && !_wasDown) _wasDown = true;
    if (elbowAngle > 155 && _wasDown) { _reps++; _wasDown = false; }

    if (hip != null && (elbow.x - hip.x).abs() > 60) {
      return _error('Keep elbow still — don\'t swing your shoulder');
    }
    if (elbowAngle < 50)  return _good('Full contraction — squeeze hard at the top!');
    if (elbowAngle < 100) return _warn('Curl higher — full range of motion');
    return _good(isHammer ? 'Curl up with neutral grip' : 'Curl the weight up toward your shoulder');
  }

  FormResult _tricepDip(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist = _lm(pose, PoseLandmarkType.leftWrist);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 90 && !_wasDown) _wasDown = true;
    if (elbowAngle > 155 && _wasDown) { _reps++; _wasDown = false; }

    if (shoulder.y > elbow.y + 30) return _warn('Keep shoulders down — don\'t shrug');
    if (elbowAngle < 90) return _good('Good depth — push back up!');
    if (elbowAngle < 140) return _warn('Lower yourself further for full range');
    return _good('Lower your body by bending your elbows');
  }

  FormResult _skullCrusher(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final elbow = _lm(pose, PoseLandmarkType.leftElbow);
    final wrist = _lm(pose, PoseLandmarkType.leftWrist);
    if (shoulder == null || elbow == null || wrist == null) return _notVisible();

    final elbowAngle = _angle(shoulder, elbow, wrist);
    if (elbowAngle < 70 && !_wasDown) _wasDown = true;
    if (elbowAngle > 160 && _wasDown) { _reps++; _wasDown = false; }

    // Elbow should stay fixed — check it doesn't drift
    if ((elbow.x - shoulder.x).abs() > 50) {
      return _warn('Keep elbows pointing up — don\'t let them flare');
    }
    if (elbowAngle < 70)  return _good('Good lowering — press back to full extension!');
    if (elbowAngle < 130) return _warn('Lower the weight closer to your forehead');
    return _good('Lower weight toward forehead, elbows fixed');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CORE
  // ═══════════════════════════════════════════════════════════════════════════

  FormResult _plank(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    if (shoulder == null || hip == null || ankle == null) return _notVisible();

    final bodyAngle = _angle(shoulder, hip, ankle);
    _holdFrames++;

    if (bodyAngle < 155) return _error('Hips dropping — squeeze core and glutes hard');
    if (bodyAngle > 192) return _warn('Hips too high — lower them to make a straight line');

    _formScore = math.min(100, _formScore + 0.05);
    return _good('Perfect plank — hold! ${(_holdFrames / 15).toStringAsFixed(0)}s');
  }

  FormResult _crunch(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final knee = _lm(pose, PoseLandmarkType.leftKnee);
    if (shoulder == null || hip == null || knee == null) return _notVisible();

    final crunchAngle = _angle(shoulder, hip, knee);
    if (crunchAngle < 60 && !_wasDown) _wasDown = true;
    if (crunchAngle > 100 && _wasDown) { _reps++; _wasDown = false; }

    if (crunchAngle < 60) return _good('Good crunch — squeeze abs at the top!');
    if (crunchAngle < 85) return _warn('Crunch higher — bring shoulder blades fully off the floor');
    return _good('Curl your shoulder blades off the floor');
  }

  FormResult _mountainClimber(Pose pose) {
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final knee = _lm(pose, PoseLandmarkType.leftKnee);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    if (shoulder == null || hip == null) return _notVisible();

    if (ankle != null) {
      final bodyAngle = _angle(shoulder, hip, ankle);
      if (bodyAngle < 150) return _error('Hips rising — keep your hips level with shoulders');
    }
    if (knee != null) {
      final kneeToChest = hip.y - knee.y;
      if (kneeToChest > 30 && !_wasDown) _wasDown = true;
      if (kneeToChest < 0 && _wasDown) { _reps++; _wasDown = false; }
      if (kneeToChest > 30) return _good('Good drive — switch legs!');
    }
    return _good('Drive knees to chest alternately — keep hips level');
  }

  FormResult _legRaise(Pose pose) {
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    final knee = _lm(pose, PoseLandmarkType.leftKnee);
    final ankle = _lm(pose, PoseLandmarkType.leftAnkle);
    final shoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    if (hip == null || ankle == null) return _notVisible();

    final legHeight = hip.y - ankle.y; // positive = legs raised
    if (legHeight > 40 && !_wasDown) _wasDown = true;
    if (legHeight < 0 && _wasDown) { _reps++; _wasDown = false; }

    if (legHeight > 40) return _good('Good height — lower slowly with control');
    if (legHeight > 10) return _warn('Raise legs higher — aim for 90 degrees');
    return _good('Raise legs straight up to 90 degrees');
  }

  FormResult _russianTwist(Pose pose) {
    final lShoulder = _lm(pose, PoseLandmarkType.leftShoulder);
    final rShoulder = _lm(pose, PoseLandmarkType.rightShoulder);
    final hip = _lm(pose, PoseLandmarkType.leftHip);
    if (lShoulder == null || rShoulder == null || hip == null) return _notVisible();

    // Track rotation: difference between left and right shoulder x positions
    final rotation = (lShoulder.x - rShoulder.x).abs();
    if (rotation > 40 && !_wasDown) _wasDown = true;
    if (rotation < 15 && _wasDown) { _reps++; _wasDown = false; }

    // Lean back check
    final torsoAngle = _angle(lShoulder, hip, rShoulder);
    if (hip.y - lShoulder.y < 20) return _warn('Lean back more — torso at 45 degree angle');
    if (rotation > 40) return _good('Good rotation — twist to the other side!');
    return _good('Rotate your torso side to side');
  }
}
