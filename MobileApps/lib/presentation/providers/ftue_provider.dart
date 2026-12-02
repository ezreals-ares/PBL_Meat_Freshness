import 'package:flutter/foundation.dart';
import '../../domain/models/ftue_preferences.dart';
import '../../domain/repositories/ftue_preferences_repository.dart';

/// Provider pengelola status FTUE (Coach Marks & tooltip panduan pertama kali).
class FtueProvider extends ChangeNotifier {
  final FtuePreferencesRepository repository;

  FtuePreferences _preferences;
  bool _isLoaded;
  bool _isDisposed = false;
  int _mutationVersion = 0;
  Future<void> _saveQueue = Future<void>.value();

  FtueProvider({
    required this.repository,
    FtuePreferences? initialPreferences,
    bool initiallyLoaded = false,
  })  : _preferences = initialPreferences ?? const FtuePreferences(),
        _isLoaded = initiallyLoaded;

  bool get isLoaded => _isLoaded;
  FtuePreferences get preferences => _preferences;
  bool get isFtueEnabled => _preferences.enabled;

  bool get shouldShowHomeTour =>
      _isLoaded && _preferences.enabled && !_preferences.homeTourCompleted;

  bool get shouldShowScanTour =>
      _isLoaded && _preferences.enabled && !_preferences.scanTourCompleted;

  bool get shouldShowHistoryTour =>
      _isLoaded && _preferences.enabled && !_preferences.historyTourCompleted;

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  Future<void> _persistSnapshot() {
    final snapshot = _preferences;
    _saveQueue =
        _saveQueue.then((_) => repository.save(snapshot)).catchError((_) {});
    return _saveQueue;
  }

  Future<void> load() async {
    final startVersion = _mutationVersion;
    final loaded = await repository.load();
    if (_isDisposed) return;
    if (_mutationVersion == startVersion) {
      _preferences = loaded;
    }
    _isLoaded = true;
    _safeNotifyListeners();
  }

  Future<void> setFtueEnabled(bool enabled) async {
    _mutationVersion++;
    _preferences = enabled
        ? _preferences.copyWith(
            enabled: true,
            homeTourCompleted: false,
            scanTourCompleted: false,
            historyTourCompleted: false,
          )
        : _preferences.copyWith(enabled: false);
    _isLoaded = true;
    _safeNotifyListeners();
    await _persistSnapshot();
  }

  Future<void> completeHomeTour() async {
    if (_preferences.homeTourCompleted) return;
    _mutationVersion++;
    _preferences = _preferences.copyWith(homeTourCompleted: true);
    _isLoaded = true;
    _safeNotifyListeners();
    await _persistSnapshot();
  }

  Future<void> completeScanTour() async {
    if (_preferences.scanTourCompleted) return;
    _mutationVersion++;
    _preferences = _preferences.copyWith(scanTourCompleted: true);
    _isLoaded = true;
    _safeNotifyListeners();
    await _persistSnapshot();
  }

  Future<void> completeHistoryTour() async {
    if (_preferences.historyTourCompleted) return;
    _mutationVersion++;
    _preferences = _preferences.copyWith(historyTourCompleted: true);
    _isLoaded = true;
    _safeNotifyListeners();
    await _persistSnapshot();
  }

  Future<void> resetTours() async {
    _mutationVersion++;
    _preferences = const FtuePreferences(
      enabled: true,
      homeTourCompleted: false,
      scanTourCompleted: false,
      historyTourCompleted: false,
    );
    _isLoaded = true;
    _safeNotifyListeners();
    await _persistSnapshot();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
