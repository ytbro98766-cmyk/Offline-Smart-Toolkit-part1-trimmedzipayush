import 'dart:io';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

/// Result from face detection on an image.
class FaceDetectionResult {
  final List<DetectedFace> faces;
  final int imageWidth, imageHeight;
  final bool usedAiModel;
  final String? error;

  const FaceDetectionResult({
    required this.faces,
    required this.imageWidth,
    required this.imageHeight,
    required this.usedAiModel,
    this.error,
  });

  bool get hasFaces => faces.isNotEmpty;
  DetectedFace? get primaryFace =>
      faces.isEmpty ? null : faces.reduce((a, b) => a.area > b.area ? a : b);
}

/// Bounding box + landmarks for a detected face.
class DetectedFace {
  final int left, top, width, height;
  final double? rotationY, rotationZ;  // head pose
  final Map<FaceLandmarkType, FaceLandmark?> landmarks;

  const DetectedFace({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    this.rotationY,
    this.rotationZ,
    this.landmarks = const {},
  });

  int get right  => left + width;
  int get bottom => top + height;
  int get area   => width * height;
  double get centerX => left + width / 2;
  double get centerY => top + height / 2;

  /// Expanded bounding box that includes typical head/hair area.
  /// Scale: 1.6× width, 2.2× height (centered on face centroid)
  DetectedFace expandForPassport({double wScale = 1.6, double hScale = 2.2}) {
    final newW = (width * wScale).round();
    final newH = (height * hScale).round();
    return DetectedFace(
      left:   (centerX - newW / 2).round(),
      top:    (centerY - newH * 0.45).round(),  // bias upward for forehead
      width:  newW,
      height: newH,
      rotationY: rotationY,
      rotationZ: rotationZ,
    );
  }
}

/// Offline face detection using Google ML Kit (bundled models, no network).
/// Works completely offline — ML Kit bundles the model in the APK.
///
/// On Android: minSdk 21+, the model is bundled via the MLKit dependency.
/// On iOS: Core ML handles detection natively.
class FaceDetectionAI {
  FaceDetectionAI._();
  static final FaceDetectionAI instance = FaceDetectionAI._();

  FaceDetector? _detector;

  FaceDetector _getDetector() {
    _detector ??= FaceDetector(
      options: FaceDetectorOptions(
        enableLandmarks: true,
        enableContours: false,
        enableClassification: false,
        enableTracking: false,
        minFaceSize: 0.1,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
    return _detector!;
  }

  /// Detect all faces in an image file.
  Future<FaceDetectionResult> detectFaces(String imagePath) async {
    try {
      final inputImage = InputImage.fromFile(File(imagePath));
      final detector = _getDetector();
      final faces = await detector.processImage(inputImage);

      // Get image dimensions
      final bytes = await File(imagePath).readAsBytes();
      final decoded = img.decodeImage(bytes);
      final imageW = decoded?.width ?? 0;
      final imageH = decoded?.height ?? 0;

      final detected = faces.map((f) => DetectedFace(
        left:      f.boundingBox.left.toInt(),
        top:       f.boundingBox.top.toInt(),
        width:     f.boundingBox.width.toInt(),
        height:    f.boundingBox.height.toInt(),
        rotationY: f.headEulerAngleY,
        rotationZ: f.headEulerAngleZ,
        landmarks: f.landmarks,
      )).toList();

      // Sort by area descending (largest face = primary subject)
      detected.sort((a, b) => b.area.compareTo(a.area));

      return FaceDetectionResult(
        faces: detected,
        imageWidth: imageW,
        imageHeight: imageH,
        usedAiModel: true,
      );
    } catch (e) {
      return FaceDetectionResult(
        faces: [],
        imageWidth: 0,
        imageHeight: 0,
        usedAiModel: false,
        error: 'Face detection failed: $e',
      );
    }
  }

  /// Create a passport-ready crop centered on the primary face.
  /// Returns null if no face detected.
  Future<String?> cropPassportFace(
    String inputPath, {
    required int targetWidth,
    required int targetHeight,
    double headScale = 1.6,    // factor of face width for crop
    void Function(String step)? onProgress,
  }) async {
    onProgress?.call('Detecting face…');
    final result = await detectFaces(inputPath);

    if (!result.hasFaces) return null;

    final face = result.primaryFace!.expandForPassport(
      wScale: headScale,
      hScale: headScale * 1.35,
    );

    onProgress?.call('Cropping & aligning…');
    final bytes = await File(inputPath).readAsBytes();
    final original = img.decodeImage(bytes)!;

    // Clamp crop bounds to image
    final cropX = face.left.clamp(0, original.width  - 1);
    final cropY = face.top.clamp(0, original.height - 1);
    final cropW = face.width.clamp(1, original.width  - cropX);
    final cropH = face.height.clamp(1, original.height - cropY);

    var cropped = img.copyCrop(original,
        x: cropX, y: cropY, width: cropW, height: cropH);

    // Resize to target dimensions
    cropped = img.copyResize(cropped,
        width: targetWidth, height: targetHeight,
        interpolation: img.Interpolation.cubic);

    final dir = await Directory.systemTemp.createTemp('csc_passport_');
    final outPath = '${dir.path}/face_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(outPath).writeAsBytes(img.encodeJpg(cropped, quality: 97));

    onProgress?.call('Done ✓');
    return outPath;
  }

  void dispose() {
    _detector?.close();
    _detector = null;
  }
}
