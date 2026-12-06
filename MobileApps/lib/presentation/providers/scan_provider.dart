import 'package:flutter/foundation.dart';

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/classification_result.dart';
import '../../domain/models/prediction_model_type.dart';
import '../../domain/usecases/analyze_meat_usecase.dart';

/// Scan flow states.
enum ScanState { idle, imageSelected, processing, success, error }

/// Provider managing the capture → preview → analyze → result flow.
///
/// Semua dependensi disuntikkan via constructor (Dependency Inversion Principle).
/// Presentation hanya bergantung pada domain layer ([AnalyzeMeatUseCase]) dan
/// menerima `Failure` sebagai data — tidak pernah menangkap exception mentah.
class ScanProvider extends ChangeNotifier {
  final AnalyzeMeatUseCase _analyzeMeatUseCase;

  ScanProvider({required this._analyzeMeatUseCase});

  ScanState _scanState = ScanState.idle;
  String? _selectedImagePath;
  String? _selectedMeatType;
  ClassificationResult? _currentResult;
  String? _errorMessage;
  CancellationSignal? _activeCancellation;
  bool _isCheckingConnection = false;
  bool _isDisposed = false;
  int _requestGeneration = 0;

  // ─── Getters ──────────────────────────────────────────────

  ScanState get scanState => _scanState;
  bool get isProcessing => _scanState == ScanState.processing;
  bool get isCheckingConnection => _isCheckingConnection;
  bool get isBusy => _isCheckingConnection || isProcessing;
  int get requestGeneration => _requestGeneration;
  String? get selectedImagePath => _selectedImagePath;
  String? get selectedMeatType => _selectedMeatType;
  PredictionModelType get selectedModel => PredictionModelType.svm;
  ClassificationResult? get currentResult => _currentResult;
  String? get errorMessage => _errorMessage;

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// Tandai status pemeriksaan koneksi pra-analisis.
  void setCheckingConnection(bool value) {
    if (_isCheckingConnection == value) return;
    _isCheckingConnection = value;
    _safeNotifyListeners();
  }

  // ─── Actions ──────────────────────────────────────────────

  /// Set the selected image path (from camera or gallery).
  void selectImage(String path) {
    _activeCancellation?.cancel();
    _activeCancellation = null;
    _requestGeneration++;
    _isCheckingConnection = false;
    _selectedImagePath = path;
    _selectedMeatType = null;
    _scanState = ScanState.imageSelected;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  /// Clear the current selection and go back to idle.
  void clearSelection() {
    _activeCancellation?.cancel();
    _activeCancellation = null;
    _requestGeneration++;
    _isCheckingConnection = false;
    _selectedImagePath = null;
    _selectedMeatType = null;
    _scanState = ScanState.idle;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  /// Set jenis daging untuk permintaan klasifikasi; `null` berarti opsional.
  void selectMeatType(String? meatType) {
    final trimmed = meatType?.trim();
    final normalized = trimmed == null || trimmed.isEmpty ? null : trimmed;
    if (_selectedMeatType == normalized) return;
    _selectedMeatType = normalized;
    _safeNotifyListeners();
  }

  /// Run analysis on the selected image using the active model endpoint.
  Future<void> analyzeImage() async {
    if (_selectedImagePath == null || _isDisposed) return;

    _activeCancellation?.cancel();
    final signal = CancellationSignal();
    _activeCancellation = signal;
    final generation = ++_requestGeneration;

    _scanState = ScanState.processing;
    _errorMessage = null;
    _safeNotifyListeners();

    final outcome = await _analyzeMeatUseCase(
      sourceImagePath: _selectedImagePath!,
      modelType: PredictionModelType.svm,
      meatType: _selectedMeatType,
      cancellation: signal,
    );

    final isStale =
        _isDisposed ||
        !identical(_activeCancellation, signal) ||
        generation != _requestGeneration;
    if (identical(_activeCancellation, signal)) {
      _activeCancellation = null;
    }
    if (isStale) {
      return;
    }

    if (outcome.failure is CancelledFailure || signal.isCancelled) {
      _scanState = _selectedImagePath != null
          ? ScanState.imageSelected
          : ScanState.idle;
      _errorMessage = null;
    } else if (outcome.failure != null) {
      _errorMessage = outcome.failure!.message;
      _scanState = ScanState.error;
    } else if (outcome.result == null) {
      _errorMessage = 'Hasil analisis tidak tersedia.';
      _scanState = ScanState.error;
    } else {
      _currentResult = outcome.result;
      _scanState = ScanState.success;
    }

    _safeNotifyListeners();
  }

  /// Batalkan analisis yang sedang berjalan (tombol BATALKAN / tombol Back).
  void cancelAnalysis() {
    if (!isBusy) return;
    _activeCancellation?.cancel();
    _activeCancellation = null;
    _requestGeneration++;
    _isCheckingConnection = false;
    _scanState = _selectedImagePath != null
        ? ScanState.imageSelected
        : ScanState.idle;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  /// Full reset back to idle state.
  void reset() {
    _activeCancellation?.cancel();
    _activeCancellation = null;
    _requestGeneration++;
    _isCheckingConnection = false;
    _selectedImagePath = null;
    _selectedMeatType = null;
    _currentResult = null;
    _scanState = ScanState.idle;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  @override
  void dispose() {
    _activeCancellation?.cancel();
    _activeCancellation = null;
    _isDisposed = true;
    super.dispose();
  }
}
