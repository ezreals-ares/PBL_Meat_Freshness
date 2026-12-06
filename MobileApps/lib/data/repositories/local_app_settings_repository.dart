import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/repositories/app_settings_repository.dart';

/// Implementasi penyimpanan lokal preferensi tampilan (mode tema & bahasa)
/// menggunakan berkas JSON dengan penulisan atomik (*temp file* + rename).
///
/// Pola ini mengikuti [LocalFtuePreferencesRepository] agar kegagalan I/O
/// parsial tidak pernah meninggalkan berkas preferensi yang korup.
class LocalAppSettingsRepository implements AppSettingsRepository {
  static const String _fileName = 'app_settings.json';

  /// Injeksi direktori dokumen untuk unit test (default: `path_provider`).
  final Future<Directory> Function()? directoryProvider;

  const LocalAppSettingsRepository({this.directoryProvider});

  Future<File> _getSettingsFile() async {
    final dir = await (directoryProvider != null
        ? directoryProvider!()
        : getApplicationDocumentsDirectory());
    return File(p.join(dir.path, _fileName));
  }

  @override
  Future<AppSettings> load() async {
    try {
      final file = await _getSettingsFile();
      if (!await file.exists()) {
        return const AppSettings();
      }
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppSettings.fromJson(Map<String, dynamic>.from(decoded));
      }
      return const AppSettings();
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    File? tempFile;
    try {
      final file = await _getSettingsFile();
      await file.parent.create(recursive: true);
      tempFile = File(
        '${file.path}.tmp.${DateTime.now().microsecondsSinceEpoch}',
      );
      await tempFile.writeAsString(
        jsonEncode(settings.toJson()),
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
