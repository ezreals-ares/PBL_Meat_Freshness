import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/data/repositories/local_app_settings_repository.dart';
import 'package:meatfresh_ai/domain/models/app_settings.dart';

void main() {
  late Directory tempRoot;
  late Directory docsDir;
  late LocalAppSettingsRepository repository;

  File settingsFile() => File('${docsDir.path}/app_settings.json');

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('meatfresh_settings_');
    docsDir = Directory('${tempRoot.path}/docs')..createSync(recursive: true);
    repository = LocalAppSettingsRepository(
      directoryProvider: () async => docsDir,
    );
  });

  tearDown(() async {
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  group('AppSettings (model & codec)', () {
    test('default adalah mode terang dan bahasa Indonesia', () {
      const settings = AppSettings();
      expect(settings.themeMode, AppThemeMode.light);
      expect(settings.locale, AppLocale.id);
      expect(settings.isDarkMode, isFalse);
      expect(settings.isEnglish, isFalse);
      expect(settings.toJson(), {'themeMode': 'light', 'locale': 'id'});
    });

    test('toJson/fromJson melakukan round-trip tanpa kehilangan nilai', () {
      const settings = AppSettings(
        themeMode: AppThemeMode.dark,
        locale: AppLocale.en,
      );
      final restored = AppSettings.fromJson(settings.toJson());
      expect(restored, settings);
      expect(restored.isDarkMode, isTrue);
      expect(restored.isEnglish, isTrue);
    });

    test('codec memakai fallback aman untuk nilai tidak dikenal', () {
      expect(AppSettingsCodec.parseThemeMode(null), AppThemeMode.light);
      expect(AppSettingsCodec.parseThemeMode('  DARK '), AppThemeMode.dark);
      expect(AppSettingsCodec.parseThemeMode('neon'), AppThemeMode.light);
      expect(AppSettingsCodec.parseLocale(42), AppLocale.id);
      expect(AppSettingsCodec.parseLocale('EN'), AppLocale.en);
      expect(AppSettingsCodec.parseLocale('fr'), AppLocale.id);
    });

    test('copyWith hanya mengubah field yang diminta', () {
      const base = AppSettings();
      final dark = base.copyWith(themeMode: AppThemeMode.dark);
      expect(dark.themeMode, AppThemeMode.dark);
      expect(dark.locale, AppLocale.id);
      final english = dark.copyWith(locale: AppLocale.en);
      expect(english.themeMode, AppThemeMode.dark);
      expect(english.locale, AppLocale.en);
    });
  });

  group('LocalAppSettingsRepository', () {
    test('load mengembalikan default saat berkas belum ada', () async {
      final loaded = await repository.load();
      expect(loaded, const AppSettings());
      expect(await settingsFile().exists(), isFalse);
    });

    test('save lalu load mempertahankan mode gelap dan bahasa Inggris',
        () async {
      const settings = AppSettings(
        themeMode: AppThemeMode.dark,
        locale: AppLocale.en,
      );

      await repository.save(settings);

      expect(await settingsFile().exists(), isTrue);
      expect(await repository.load(), settings);
    });

    test('save bersifat atomik: tidak meninggalkan berkas .tmp', () async {
      await repository.save(
        const AppSettings(themeMode: AppThemeMode.dark),
      );

      final leftovers = docsDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('.tmp.'))
          .toList();
      expect(leftovers, isEmpty);
      expect(settingsFile().existsSync(), isTrue);
    });

    test('load memulihkan default bila isi JSON rusak', () async {
      await settingsFile().writeAsString('{ini bukan json');

      final loaded = await repository.load();

      expect(loaded, const AppSettings());
    });

    test('load memulihkan default bila JSON bukan objek', () async {
      await settingsFile().writeAsString(jsonEncode([1, 2, 3]));

      final loaded = await repository.load();

      expect(loaded, const AppSettings());
    });

    test('load mengabaikan nilai tak dikenal dan memakai default', () async {
      await settingsFile().writeAsString(
        jsonEncode({'themeMode': 'sepia', 'locale': 'klingon'}),
      );

      final loaded = await repository.load();

      expect(loaded.themeMode, AppThemeMode.light);
      expect(loaded.locale, AppLocale.id);
    });

    test('save menimpa berkas lama tanpa duplikasi', () async {
      await repository.save(
        const AppSettings(themeMode: AppThemeMode.dark),
      );
      await repository.save(const AppSettings());

      final decoded =
          jsonDecode(await settingsFile().readAsString()) as Map<String, dynamic>;
      expect(decoded['themeMode'], 'light');
      expect(decoded['locale'], 'id');
      expect(
        docsDir.listSync().whereType<File>().length,
        1,
        reason: 'hanya boleh ada satu berkas app_settings.json',
      );
    });
  });
}
