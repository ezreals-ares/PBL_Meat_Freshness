import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/domain/models/ftue_preferences.dart';
import 'package:meatfresh_ai/domain/repositories/ftue_preferences_repository.dart';
import 'package:meatfresh_ai/domain/repositories/server_health_repository.dart';
import 'package:meatfresh_ai/presentation/providers/ftue_provider.dart';
import 'package:meatfresh_ai/presentation/settings/settings_screen.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _FakeServerHealthRepository implements ServerHealthRepository {
  int? latencyToReturn = 42;
  Failure? failureToReturn;

  @override
  Future<({Failure? failure, int? latencyMs})> checkHealth() async {
    if (failureToReturn != null) {
      return (latencyMs: null, failure: failureToReturn);
    }
    return (latencyMs: latencyToReturn, failure: null);
  }
}

class _MemoryFtueRepository implements FtuePreferencesRepository {
  FtuePreferences stored = const FtuePreferences();

  @override
  Future<FtuePreferences> load() async => stored;

  @override
  Future<void> save(FtuePreferences preferences) async {
    stored = preferences;
  }
}

Widget _buildTestApp({
  required ServerHealthRepository healthRepo,
  FtueProvider? ftueProvider,
  Future<({bool cameraGranted, bool galleryGranted})> Function()?
      loadPermissions,
  Future<bool> Function()? onRequestCameraPermission,
  Future<bool> Function()? onOpenSystemSettings,
}) {
  return MultiProvider(
    providers: [
      Provider<ServerHealthRepository>.value(value: healthRepo),
      if (ftueProvider != null)
        ChangeNotifierProvider.value(value: ftueProvider),
    ],
    child: MaterialApp(
      theme: buildAppTheme(),
      home: SettingsScreen(
        loadPermissions: loadPermissions ??
            () async => (cameraGranted: false, galleryGranted: true),
        onRequestCameraPermission: onRequestCameraPermission,
        onOpenSystemSettings: onOpenSystemSettings,
      ),
    ),
  );
}

void main() {
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('SettingsScreen merender seluruh 3 bagian tanpa pemilih model & tanpa overflow pada 360dp',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final healthRepo = _FakeServerHealthRepository();

    await tester.pumpWidget(
      _buildTestApp(healthRepo: healthRepo),
    );
    await tester.pumpAndSettle();

    expect(find.text('PENGATURAN'), findsOneWidget);
    expect(find.text('Preferensi Analisis AI'), findsNothing);
    expect(find.text('MOBILENET V2'), findsNothing);
    expect(find.text('Status Server AI'), findsOneWidget);
    expect(find.text('Izin Perangkat'), findsOneWidget);
    expect(find.text('Panduan & Tentang'), findsOneWidget);
    expect(find.text('Versi 1.0.0 • Support Vector Machine (SVM)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsScreen menampilkan status server terhubung & error saat dicek',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final healthRepo = _FakeServerHealthRepository()..latencyToReturn = 38;

    await tester.pumpWidget(
      _buildTestApp(healthRepo: healthRepo),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('CEK KONEKSI SERVER'));
    await tester.tap(find.text('CEK KONEKSI SERVER'));
    await tester.pumpAndSettle();

    expect(find.text('TERHUBUNG (38 MS)'), findsOneWidget);

    healthRepo.failureToReturn =
        const NetworkFailure('Server tidak dapat dijangkau.');
    await tester.tap(find.text('CEK KONEKSI SERVER'));
    await tester.pumpAndSettle();

    expect(find.text('TIDAK TERJANGKAU'), findsOneWidget);
    expect(find.text('Server tidak dapat dijangkau.'), findsOneWidget);
  });

  testWidgets('SettingsScreen menampilkan status izin perangkat dan aksi pengaturan sistem',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final healthRepo = _FakeServerHealthRepository();
    var openedSystemSettings = false;

    await tester.pumpWidget(
      _buildTestApp(
        healthRepo: healthRepo,
        loadPermissions: () async =>
            (cameraGranted: false, galleryGranted: true),
        onRequestCameraPermission: () async => true,
        onOpenSystemSettings: () async {
          openedSystemSettings = true;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('IZINKAN'));
    await tester.pumpAndSettle();

    expect(find.text('IZINKAN'), findsOneWidget);
    expect(find.text('DIIZINKAN'), findsOneWidget);

    await tester.tap(find.text('IZINKAN'));
    await tester.pumpAndSettle();
    expect(find.text('DIIZINKAN'), findsNWidgets(2));

    await tester.ensureVisible(find.text('BUKA PENGATURAN SISTEM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BUKA PENGATURAN SISTEM'));
    await tester.pumpAndSettle();
    expect(openedSystemSettings, isTrue);
  });

  testWidgets('SettingsScreen mendukung aktif/nonaktif FTUE dan ulangi Coach Marks pada 360dp',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final healthRepo = _FakeServerHealthRepository();
    final ftueRepo = _MemoryFtueRepository()
      ..stored = const FtuePreferences(
        enabled: true,
        homeTourCompleted: true,
        scanTourCompleted: true,
        historyTourCompleted: true,
      );
    final ftueProvider = FtueProvider(
      repository: ftueRepo,
      initialPreferences: ftueRepo.stored,
      initiallyLoaded: true,
    );

    await tester.pumpWidget(
      _buildTestApp(
        healthRepo: healthRepo,
        ftueProvider: ftueProvider,
      ),
    );
    await tester.pumpAndSettle();

    final switchFinder = find.byKey(const Key('ftue_settings_switch'));
    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();

    expect(find.text('Panduan Pengguna (FTUE)'), findsOneWidget);
    expect(find.byKey(const Key('ftue_replay_button')), findsOneWidget);
    expect(ftueProvider.isFtueEnabled, isTrue);
    expect(tester.takeException(), isNull);

    // Nonaktifkan FTUE
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(ftueProvider.isFtueEnabled, isFalse);
    expect(find.byKey(const Key('ftue_replay_button')), findsNothing);
    expect(tester.takeException(), isNull);

    // Aktifkan kembali FTUE
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(ftueProvider.isFtueEnabled, isTrue);
    expect(ftueProvider.shouldShowHomeTour, isTrue);
    expect(ftueProvider.shouldShowScanTour, isTrue);
    expect(ftueProvider.shouldShowHistoryTour, isTrue);
    expect(find.byKey(const Key('ftue_replay_button')), findsOneWidget);

    // Selesaikan tour lagi lalu tekan tombol Ulangi Panduan
    await ftueProvider.completeHomeTour();
    await ftueProvider.completeScanTour();
    await ftueProvider.completeHistoryTour();
    expect(ftueProvider.shouldShowHomeTour, isFalse);
    expect(ftueProvider.shouldShowScanTour, isFalse);
    expect(ftueProvider.shouldShowHistoryTour, isFalse);

    await tester.ensureVisible(find.byKey(const Key('ftue_replay_button')));
    await tester.tap(find.byKey(const Key('ftue_replay_button')));
    await tester.pumpAndSettle();

    expect(ftueProvider.shouldShowHomeTour, isTrue);
    expect(ftueProvider.shouldShowScanTour, isTrue);
    expect(ftueProvider.shouldShowHistoryTour, isTrue);
    expect(
      find.text('Panduan Coach Marks siap ditampilkan kembali.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
