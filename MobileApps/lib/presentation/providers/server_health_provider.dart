import 'package:flutter/foundation.dart';

import '../../domain/repositories/server_health_repository.dart';

/// Status pengecekan koneksi server FastAPI.
///
/// Enum ini tinggal di provider agar status dapat dibagi (shared) antar layar,
/// misalnya Pengaturan dan Beranda.
enum ServerCheckStatus { idle, checking, connected, error }

/// State bersama untuk kesehatan/konektivitas server inferensi AI.
///
/// Hanya bergantung pada abstraksi [ServerHealthRepository] dari domain layer;
/// tidak mengetahui Dio, datasource, maupun detail data layer lainnya.
class ServerHealthProvider extends ChangeNotifier {
  ServerHealthProvider({required this.repository});

  final ServerHealthRepository repository;

  ServerCheckStatus _status = ServerCheckStatus.idle;
  int? _latencyMs;
  String? _errorMessage;
  bool _disposed = false;
  Future<void>? _activeCheck;

  ServerCheckStatus get status => _status;
  int? get latencyMs => _latencyMs;
  String? get errorMessage => _errorMessage;

  bool get isOnline => _status == ServerCheckStatus.connected;
  bool get isOffline => _status == ServerCheckStatus.error;
  bool get isChecking => _status == ServerCheckStatus.checking;

  /// Memeriksa kesehatan server.
  ///
  /// Panggilan yang datang saat pengecekan masih berjalan akan memakai future
  /// yang sama (deduplikasi), sehingga tidak menumpuk request.
  Future<void> checkHealth() {
    if (_disposed) return Future<void>.value();

    final active = _activeCheck;
    if (active != null) return active;

    final future = _performCheck();
    _activeCheck = future;
    return future;
  }

  Future<void> _performCheck() async {
    _status = ServerCheckStatus.checking;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      // Pastikan future selalu asinkron sehingga penanda `_activeCheck` sudah
      // terpasang sebelum pengecekan dapat selesai (termasuk bila repository
      // melempar error secara sinkron).
      await Future<void>.value();
      if (_disposed) return;

      final outcome = await repository.checkHealth();
      if (_disposed) return;

      final failure = outcome.failure;
      if (failure != null) {
        _status = ServerCheckStatus.error;
        _latencyMs = null;
        _errorMessage = failure.message;
      } else {
        _status = ServerCheckStatus.connected;
        _latencyMs = outcome.latencyMs;
        _errorMessage = null;
      }
    } catch (error) {
      if (_disposed) return;
      _status = ServerCheckStatus.error;
      _latencyMs = null;
      _errorMessage = 'Server belum merespons. Periksa koneksi Anda.';
    } finally {
      _activeCheck = null;
      _safeNotifyListeners();
    }
  }

  void _safeNotifyListeners() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
