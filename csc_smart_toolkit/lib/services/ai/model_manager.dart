import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';

/// Enumerates all AI models used in the toolkit.
enum AiModel {
  u2net,          // Background removal  (320×320 input)
  realEsrgan,     // Photo enhancement   (tile-based 4× SR)
  gfpgan,         // Face restoration    (512×512 face crop)
  paddleOcrDet,   // OCR text detection  (variable size)
  paddleOcrRec,   // OCR text recognition(32×W input strips)
}

extension AiModelX on AiModel {
  String get assetPath => switch (this) {
    AiModel.u2net         => 'assets/models/u2net_portrait.onnx',
    AiModel.realEsrgan    => 'assets/models/realesrgan_x4plus_mobile.onnx',
    AiModel.gfpgan        => 'assets/models/gfpgan_v1.4.onnx',
    AiModel.paddleOcrDet  => 'assets/models/paddleocr_v3_det.onnx',
    AiModel.paddleOcrRec  => 'assets/models/paddleocr_v3_rec.onnx',
  };

  String get displayName => switch (this) {
    AiModel.u2net         => 'U2-Net Background Removal',
    AiModel.realEsrgan    => 'Real-ESRGAN Super Resolution',
    AiModel.gfpgan        => 'GFPGAN Face Restoration',
    AiModel.paddleOcrDet  => 'PaddleOCR Text Detection',
    AiModel.paddleOcrRec  => 'PaddleOCR Text Recognition',
  };

  /// Approximate model size for UI display.
  String get sizeLabel => switch (this) {
    AiModel.u2net         => '4.7 MB',
    AiModel.realEsrgan    => '67 MB',
    AiModel.gfpgan        => '348 MB',
    AiModel.paddleOcrDet  => '2.3 MB',
    AiModel.paddleOcrRec  => '10 MB',
  };
}

/// Session load status for a single model.
enum ModelStatus { notLoaded, loading, ready, unavailable, failed }

/// Manages ONNX Runtime sessions for all AI models.
/// All models are loaded lazily on first inference request.
/// Gracefully falls back to classical processing when models
/// are not present in assets (placeholder / missing binaries).
class ModelManager {
  ModelManager._();
  static final ModelManager instance = ModelManager._();

  bool _envInitialized = false;
  final Map<AiModel, OrtSession?> _sessions = {};
  final Map<AiModel, ModelStatus> _status = {
    for (final m in AiModel.values) m: ModelStatus.notLoaded,
  };

  // ── ORT Environment ───────────────────────────────────────────────────────

  void _ensureEnv() {
    if (!_envInitialized) {
      OrtEnv.instance.init();
      _envInitialized = true;
    }
  }

  // ── Status queries ────────────────────────────────────────────────────────

  ModelStatus statusOf(AiModel model) => _status[model] ?? ModelStatus.notLoaded;
  bool isReady(AiModel model) => _status[model] == ModelStatus.ready;
  bool isLoading(AiModel model) => _status[model] == ModelStatus.loading;
  bool isFailed(AiModel model) => _status[model] == ModelStatus.failed;

  /// Returns a map of all model statuses (for the AI status screen).
  Map<AiModel, ModelStatus> get allStatuses => Map.unmodifiable(_status);

  // ── Asset availability check ──────────────────────────────────────────────

  /// Returns true if the ONNX binary exists in assets and is non-empty.
  /// Call this BEFORE trying to load — avoids exceptions on missing models.
  Future<bool> isModelAvailable(AiModel model) async {
    try {
      final data = await rootBundle.load(model.assetPath);
      // Real ONNX files start with magic bytes: ONNX_NAMESPACE = 0x08 (protobuf field tag)
      // Minimum valid ONNX file is at least 100 bytes
      return data.lengthInBytes > 100;
    } catch (_) {
      return false;
    }
  }

  // ── Session loading ───────────────────────────────────────────────────────

  /// Loads the ONNX model and caches the session.
  /// Returns the session or null if unavailable/failed.
  Future<OrtSession?> loadModel(
    AiModel model, {
    void Function(String step)? onProgress,
  }) async {
    if (_sessions.containsKey(model) && _sessions[model] != null) {
      return _sessions[model];
    }
    if (_status[model] == ModelStatus.loading) {
      // Wait for existing load
      await Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 100));
        return _status[model] == ModelStatus.loading;
      });
      return _sessions[model];
    }

    _status[model] = ModelStatus.loading;

    try {
      onProgress?.call('Checking model availability…');
      final available = await isModelAvailable(model);
      if (!available) {
        _status[model] = ModelStatus.unavailable;
        return null;
      }

      _ensureEnv();

      onProgress?.call('Loading ${model.displayName}…');
      final rawAsset = await rootBundle.load(model.assetPath);
      final bytes = rawAsset.buffer.asUint8List();

      onProgress?.call('Initializing inference engine…');
      final opts = OrtSessionOptions()
        ..setInterOpNumThreads(1)
        ..setIntraOpNumThreads(2)
        ..setSessionGraphOptimizationLevel(
            GraphOptimizationLevel.ortEnableExtendedOptimizations);

      final session = OrtSession.fromBuffer(bytes, opts);
      _sessions[model] = session;
      _status[model] = ModelStatus.ready;
      onProgress?.call('Model ready ✓');
      return session;
    } catch (e) {
      _status[model] = ModelStatus.failed;
      _sessions[model] = null;
      return null;
    }
  }

  /// Loads a model and returns session, or null with reason.
  Future<(OrtSession? session, String? errorReason)> getSession(
    AiModel model, {
    void Function(String step)? onProgress,
  }) async {
    if (isReady(model) && _sessions[model] != null) {
      return (_sessions[model], null);
    }
    final session = await loadModel(model, onProgress: onProgress);
    if (session == null) {
      final reason = switch (_status[model]) {
        ModelStatus.unavailable => 'Model file not found in assets. Falling back to classical processing.',
        ModelStatus.failed      => 'Model failed to load. Falling back to classical processing.',
        _                       => 'Model unavailable.',
      };
      return (null, reason);
    }
    return (session, null);
  }

  // ── Session disposal ──────────────────────────────────────────────────────

  void releaseModel(AiModel model) {
    _sessions[model]?.release();
    _sessions.remove(model);
    _status[model] = ModelStatus.notLoaded;
  }

  void releaseAll() {
    for (final m in AiModel.values) { releaseModel(m); }
    if (_envInitialized) {
      OrtEnv.instance.release();
      _envInitialized = false;
    }
  }

  // ── Tensor utilities ──────────────────────────────────────────────────────

  /// Safely runs inference; releases tensors and run options automatically.
  Future<List<OrtValue?>?> runInference(
    OrtSession session,
    Map<String, OrtValue> inputs,
  ) async {
    final runOptions = OrtRunOptions();
    try {
      final outputs = await session.runAsync(runOptions, inputs);
      return outputs;
    } finally {
      runOptions.release();
      for (final v in inputs.values) { v.release(); }
    }
  }
}
