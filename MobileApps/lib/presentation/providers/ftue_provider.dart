import 'package:flutter/foundation.dart';
import '../../domain/models/ftue_preferences.dart';
import '../../domain/repositories/ftue_preferences_repository.dart';

/// Provider pengelola status FTUE (Coach Marks & tooltip panduan pertama kali).
class FtueProvider extends ChangeNotifier {
  final FtuePreferencesRepository repository;

  FtuePreferences _preferences;
  bool _isLoaded;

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

  Future<void> load() async {
    _preferences = await repository.load();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> setFtueEnabled(bool enabled) async {
    _preferences = enabled
        ? _preferences.copyWith(
            enabled: true,
            homeTourCompleted: false,
            scanTourCompleted: false,
            historyTourCompleted: false,
          )
        : _preferences.copyWith(enabled: false);
    _isLoaded = true;
    notifyListeners();
    await repository.save(_preferences);
  }

  Future<void> completeHomeTour() async {
    if (_preferences.homeTourCompleted) return;
    _preferences = _preferences.copyWith(homeTourCompleted: true);
    _isLoaded = true;
    notifyListeners();
    await repository.save(_preferences);
  }

  Future<void> completeScanTour() async {
    if (_preferences.scanTourCompleted) return;
    _preferences = _preferences.copyWith(scanTourCompleted: true);
    _isLoaded = true;
    notifyListeners();
    await repository.save(_preferences);
  }

  Future<void> completeHistoryTour() async {
    if (_preferences.historyTourCompleted) return;
    _preferences = _preferences.copyWith(historyTourCompleted: true);
    _isLoaded = true;
    notifyListeners();
    await repository.save(_preferences);
  }

  Future<void> resetTours() async {
    _preferences = const FtuePreferences(
      enabled: true,
      homeTourCompleted: false,
      scanTourCompleted: false,
      historyTourCompleted: false,
    );
    _isLoaded = true;
    notifyListeners();
    await repository.save(_preferences);
  }
}
