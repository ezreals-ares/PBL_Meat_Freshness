import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/domain/models/app_settings.dart';
import 'package:meatfresh_ai/domain/repositories/app_settings_repository.dart';
import 'package:meatfresh_ai/presentation/providers/app_settings_provider.dart';

/// Repositori in-memory yang dapat menunda `load()` untuk menguji race guard.
class _MemoryAppSettingsRepository implements AppSettingsRepository {
  AppSettings stored;
  int saveCalls = 0;
  final List<AppSettings> savedSnapshots = [];
  Completer<AppSettings>? loadGate;

  _MemoryAppSettingsRepository([this.stored = const AppSettings()]);

  @override
  Future<AppSettings> load() async {
    if (loadGate != null) {
      return loadGate!.future;
    }
    return stored;
  }

  @override
  Future<void> save(AppSettings settings) async {
    saveCalls++;
    savedSnapshots.add(settings);
    stored = settings;
  }
}

void main() {
  group('AppSettingsProvider', () {
    test('nilai awal default: terang + Indonesia', () {
      final provider = AppSettingsProvider(
        repository: _MemoryAppSettingsRepository(),
      );

      expect(provider.isLoaded, isFalse);
      expect(provider.themeMode, AppThemeMode.light);
      expect(provider.locale, AppLocale.id);
      expect(provider.isDarkMode, isFalse);
      expect(provider.isEnglish, isFalse);
      expect(provider.flutterThemeMode, ThemeMode.light);
    });

    test('load membaca preferensi tersimpan dan memberi notifikasi', () async {
      final repo = _MemoryAppSettingsRepository(
        const AppSettings(themeMode: AppThemeMode.dark, locale: AppLocale.en),
      );
      final provider = AppSettingsProvider(repository: repo);
      var notifications = 0;
      provider.addListener(() => notifications++);

      await provider.load();

      expect(provider.isLoaded, isTrue);
      expect(provider.isDarkMode, isTrue);
      expect(provider.isEnglish, isTrue);
      expect(provider.flutterThemeMode, ThemeMode.dark);
      expect(notifications, 1);
    });

    test('setDarkMode menyimpan perubahan dan mengubah ThemeMode', () async {
      final repo = _MemoryAppSettingsRepository();
      final provider = AppSettingsProvider(repository: repo);

      await provider.setDarkMode(true);

      expect(provider.isDarkMode, isTrue);
      expect(provider.flutterThemeMode, ThemeMode.dark);
      expect(repo.saveCalls, 1);
      expect(repo.stored.themeMode, AppThemeMode.dark);

      await provider.setDarkMode(false);

      expect(provider.isDarkMode, isFalse);
      expect(provider.flutterThemeMode, ThemeMode.light);
      expect(repo.saveCalls, 2);
    });

    test('setLocale beralih ke English lalu kembali ke Indonesia', () async {
      final repo = _MemoryAppSettingsRepository();
      final provider = AppSettingsProvider(repository: repo);

      await provider.setLocale(AppLocale.en);

      expect(provider.isEnglish, isTrue);
      expect(repo.stored.locale, AppLocale.en);

      await provider.setLocale(AppLocale.id);

      expect(provider.isEnglish, isFalse);
      expect(repo.stored.locale, AppLocale.id);
    });

    test('menyetel nilai yang sama tidak menulis ulang berkas', () async {
      final repo = _MemoryAppSettingsRepository();
      final provider = AppSettingsProvider(repository: repo);

      await provider.setDarkMode(false);
      await provider.setLocale(AppLocale.id);

      expect(repo.saveCalls, 0);
    });

    test(
      'mutasi pengguna tidak ditimpa oleh load() yang selesai belakangan',
      () async {
        final repo = _MemoryAppSettingsRepository(
          const AppSettings(themeMode: AppThemeMode.light),
        )..loadGate = Completer<AppSettings>();
        final provider = AppSettingsProvider(repository: repo);

        final loading = provider.load();

        // Pengguna mengubah tema sebelum berkas selesai dibaca.
        await provider.setDarkMode(true);

        repo.loadGate!.complete(
          const AppSettings(themeMode: AppThemeMode.light),
        );
        await loading;

        expect(
          provider.isDarkMode,
          isTrue,
          reason: 'pilihan pengguna tidak boleh ditimpa nilai dari disk',
        );
        expect(provider.isLoaded, isTrue);
      },
    );

    test('load tanpa mutasi tetap memakai nilai dari repositori', () async {
      final repo = _MemoryAppSettingsRepository(
        const AppSettings(themeMode: AppThemeMode.dark),
      )..loadGate = Completer<AppSettings>();
      final provider = AppSettingsProvider(repository: repo);

      final loading = provider.load();
      repo.loadGate!.complete(
        const AppSettings(themeMode: AppThemeMode.dark),
      );
      await loading;

      expect(provider.isDarkMode, isTrue);
    });

    test('penyimpanan beruntun diantrekan berurutan tanpa saling menimpa',
        () async {
      final repo = _MemoryAppSettingsRepository();
      final provider = AppSettingsProvider(repository: repo);

      await Future.wait([
        provider.setDarkMode(true),
        provider.setLocale(AppLocale.en),
      ]);

      expect(repo.saveCalls, 2);
      expect(repo.savedSnapshots.first.themeMode, AppThemeMode.dark);
      expect(repo.savedSnapshots.last.locale, AppLocale.en);
      expect(repo.stored.themeMode, AppThemeMode.dark);
      expect(repo.stored.locale, AppLocale.en);
    });

    test('notifyListeners tidak dipanggil setelah dispose', () async {
      final repo = _MemoryAppSettingsRepository();
      final provider = AppSettingsProvider(repository: repo);
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.dispose();
      await provider.load();

      expect(notifications, 0);
    });
  });
}
