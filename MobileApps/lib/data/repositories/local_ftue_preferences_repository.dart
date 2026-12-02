import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../domain/models/ftue_preferences.dart';
import '../../domain/repositories/ftue_preferences_repository.dart';

/// Implementasi penyimpanan lokal preferensi FTUE menggunakan berkas JSON.
class LocalFtuePreferencesRepository implements FtuePreferencesRepository {
  static const String _fileName = 'ftue_preferences.json';
  final Future<Directory> Function()? directoryProvider;

  const LocalFtuePreferencesRepository({this.directoryProvider});

  Future<File> _getPreferencesFile() async {
    final dir = await (directoryProvider != null
        ? directoryProvider!()
        : getApplicationDocumentsDirectory());
    return File(p.join(dir.path, _fileName));
  }

  @override
  Future<FtuePreferences> load() async {
    try {
      final file = await _getPreferencesFile();
      if (!await file.exists()) {
        return const FtuePreferences();
      }
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return FtuePreferences.fromJson(decoded);
      }
      if (decoded is Map) {
        return FtuePreferences.fromJson(Map<String, dynamic>.from(decoded));
      }
      return const FtuePreferences();
    } catch (_) {
      return const FtuePreferences();
    }
  }

  @override
  Future<void> save(FtuePreferences preferences) async {
    File? tempFile;
    try {
      final file = await _getPreferencesFile();
      await file.parent.create(recursive: true);
      tempFile = File(
        '${file.path}.tmp.${DateTime.now().microsecondsSinceEpoch}',
      );
      await tempFile.writeAsString(
        jsonEncode(preferences.toJson()),
        flush: true,
      );
      await tempFile.rename(file.path);
    } catch (_) {
      if (tempFile != null) {
        try {
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }
      // Abaikan kegagalan I/O atau MissingPluginException di lingkungan uji.
    }
  }
}
