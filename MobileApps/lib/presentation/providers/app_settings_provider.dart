import 'package:flutter/material.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/repositories/app_settings_repository.dart';

/// Provider pengelola preferensi tampilan: mode tema (terang/gelap) dan
/// bahasa antarmuka (Indonesia/English).
///
/// Mengikuti pola [FtueProvider]: `load()` tidak boleh menimpa mutasi pengguna
/// yang terjadi lebih dulu (guard `_mutationVersion`), dan penyimpanan
/// diantrekan agar penulisan file tidak saling menimpa.
class AppSettingsProvider extends ChangeNotifier {
  final AppSettingsRepository repository;

  AppSettings _settings;
  bool _isLoaded;
  bool _isDisposed = false;
  int _mutationVersion = 0;
  Future<void> _saveQueue = Future<void>.value();

  AppSettingsProvider({
    required this.repository,
    AppSettings? initialSettings,
    bool initiallyLoaded = false,
  })  : _settings = initialSettings ?? const AppSettings(),
        _isLoaded = initiallyLoaded;

  bool get isLoaded => _isLoaded;
  AppSettings get settings => _settings;
  AppThemeMode get themeMode => _settings.themeMode;
  bool get isDarkMode => _settings.isDarkMode;
  AppLocale get locale => _settings.locale;
  bool get isEnglish => _settings.isEnglish;

  /// Mode tema untuk `MaterialApp.themeMode`.
  ThemeMode get flutterThemeMode =>
      _settings.isDarkMode ? ThemeMode.dark : ThemeMode.light;

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  Future<void> _persistSnapshot() {
    final snapshot = _settings;
    _saveQueue =
        _saveQueue.then((_) => repository.save(snapshot)).catchError((_) {});
    return _saveQueue;
  }

  Future<void> load() async {
    final startVersion = _mutationVersion;
    final loaded = await repository.load();
    if (_isDisposed) return;
    if (_mutationVersion == startVersion) {
      _settings = loaded;
    }
    _isLoaded = true;
    _safeNotifyListeners();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (_settings.themeMode == mode) return;
    _mutationVersion++;
    _settings = _settings.copyWith(themeMode: mode);
    _isLoaded = true;
    _safeNotifyListeners();
    await _persistSnapshot();
  }

  Future<void> setDarkMode(bool enabled) =>
      setThemeMode(enabled ? AppThemeMode.dark : AppThemeMode.light);

  Future<void> setLocale(AppLocale locale) async {
    if (_settings.locale == locale) return;
    _mutationVersion++;
    _settings = _settings.copyWith(locale: locale);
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
