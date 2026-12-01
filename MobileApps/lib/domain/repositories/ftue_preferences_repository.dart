import '../models/ftue_preferences.dart';

/// Kontrak penyimpanan preferensi FTUE (Coach Marks / panduan pengguna pertama).
abstract class FtuePreferencesRepository {
  Future<FtuePreferences> load();
  Future<void> save(FtuePreferences preferences);
}
