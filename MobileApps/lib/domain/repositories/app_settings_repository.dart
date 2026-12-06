import '../models/app_settings.dart';

/// Kontrak persistensi preferensi tampilan aplikasi (mode tema & bahasa).
abstract interface class AppSettingsRepository {
  /// Membaca preferensi tersimpan; mengembalikan default aman bila kosong
  /// atau rusak.
  Future<AppSettings> load();

  /// Menyimpan preferensi secara atomik.
  Future<void> save(AppSettings settings);
}
