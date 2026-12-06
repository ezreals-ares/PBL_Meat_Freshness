import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/app.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/data/api/dio_client.dart';
import 'package:meatfresh_ai/data/api/meat_prediction_remote_datasource.dart';
import 'package:meatfresh_ai/data/repositories/local_ftue_preferences_repository.dart';
import 'package:meatfresh_ai/data/repositories/local_image_storage_repository.dart';
import 'package:meatfresh_ai/data/repositories/remote_meat_classifier_repository.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/models/ftue_preferences.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';
import 'package:meatfresh_ai/domain/repositories/classification_repository.dart';
import 'package:meatfresh_ai/domain/repositories/ftue_preferences_repository.dart';
import 'package:meatfresh_ai/domain/repositories/server_health_repository.dart';
import 'package:meatfresh_ai/domain/usecases/analyze_meat_usecase.dart';
import 'package:meatfresh_ai/presentation/capture/capture_camera_service.dart';
import 'package:meatfresh_ai/presentation/capture/capture_screen.dart';
import 'package:meatfresh_ai/presentation/history/history_screen.dart';
import 'package:meatfresh_ai/presentation/providers/ftue_provider.dart';
import 'package:meatfresh_ai/presentation/providers/history_provider.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/shell_screen.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/coach_mark_overlay.dart';
import 'package:provider/provider.dart';

class _StubClassificationRepository implements ClassificationRepository {
  List<ClassificationResult> items;

  _StubClassificationRepository([this.items = const <ClassificationResult>[]]);

  @override
  Future<Failure?> delete(int id) async => null;

  @override
  Future<Failure?> deleteAll() async => null;

  @override
  Future<({Failure? failure, List<ClassificationResult> results})>
  getAll() async => (results: items, failure: null);

  @override
  Future<({Failure? failure, ClassificationResult? result})> save(
    ClassificationResult result,
  ) async => (result: result, failure: null);
}

class _FakeServerHealthRepository implements ServerHealthRepository {
  @override
  Future<({Failure? failure, int? latencyMs})> checkHealth() async =>
      (latencyMs: 25, failure: null);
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

class _ReadyFakeCameraService implements CaptureCameraService {
  bool _initialized = false;
  bool _flashOn = false;

  @override
  bool get isInitialized => _initialized;

  @override
  bool get isFlashOn => _flashOn;

  @override
  Future<CaptureCameraPermissionState> checkPermission() async =>
      CaptureCameraPermissionState.granted;

  @override
  Future<CaptureCameraPermissionState> requestPermission() async =>
      CaptureCameraPermissionState.granted;

  @override
  Future<bool> openSystemSettings() async => true;

  @override
  Future<void> initialize() async {
    _initialized = true;
  }

  @override
  Widget buildPreview(BuildContext context) {
    return Container(
      key: const Key('fake_camera_preview'),
      color: const Color(0xFF42181E),
    );
  }

  @override
  Future<String?> takePicture() async => '/tmp/captured.jpg';

  @override
  Future<bool> toggleFlash() async {
    _flashOn = !_flashOn;
    return _flashOn;
  }

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {}

  @override
  Future<void> disposeController() async {
    _initialized = false;
    _flashOn = false;
  }
}

ScanProvider _buildScanProvider() {
  final dio = DioClient.create(baseUrl: 'https://example.test');
  final remote = MeatPredictionRemoteDataSourceImpl(dio: dio);
  final classifier = RemoteMeatClassifierRepository(remoteDataSource: remote);
  final useCase = AnalyzeMeatUseCase(
    imageStorageRepository: const LocalImageStorageRepository(),
    classifierRepository: classifier,
    classificationRepository: _StubClassificationRepository(),
  );
  return ScanProvider(analyzeMeatUseCase: useCase);
}

void main() {
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('LocalFtuePreferencesRepository', () {
    test(
      'memuat default dan menyimpan preferensi FTUE ke berkas JSON',
      () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'meatfresh_ftue_test',
        );
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final repo = LocalFtuePreferencesRepository(
          directoryProvider: () async => tempDir,
        );

        final initial = await repo.load();
        expect(initial, const FtuePreferences());

        const updated = FtuePreferences(
          enabled: false,
          homeTourCompleted: true,
          scanTourCompleted: true,
          historyTourCompleted: true,
        );
        await repo.save(updated);

        final reloaded = await repo.load();
        expect(reloaded, updated);
      },
    );
  });

  group('FtueProvider', () {
    test(
      'mengelola load, completeTour, toggle, dan resetTours dengan benar',
      () async {
        final repo = _MemoryFtueRepository();
        final provider = FtueProvider(repository: repo);

        expect(provider.isLoaded, isFalse);
        expect(provider.shouldShowHomeTour, isFalse);

        await provider.load();
        expect(provider.isLoaded, isTrue);
        expect(provider.shouldShowHomeTour, isTrue);
        expect(provider.shouldShowScanTour, isTrue);
        expect(provider.shouldShowHistoryTour, isTrue);

        await provider.completeHomeTour();
        expect(provider.shouldShowHomeTour, isFalse);
        expect(provider.shouldShowScanTour, isTrue);
        expect(provider.shouldShowHistoryTour, isTrue);

        await provider.completeScanTour();
        expect(provider.shouldShowScanTour, isFalse);

        await provider.completeHistoryTour();
        expect(provider.shouldShowHistoryTour, isFalse);

        await provider.setFtueEnabled(false);
        expect(provider.isFtueEnabled, isFalse);
        expect(provider.shouldShowHomeTour, isFalse);
        expect(provider.shouldShowScanTour, isFalse);
        expect(provider.shouldShowHistoryTour, isFalse);

        await provider.setFtueEnabled(true);
        expect(provider.isFtueEnabled, isTrue);
        expect(provider.shouldShowHomeTour, isTrue);
        expect(provider.shouldShowScanTour, isTrue);
        expect(provider.shouldShowHistoryTour, isTrue);

        await provider.completeHomeTour();
        await provider.resetTours();
        expect(provider.shouldShowHomeTour, isTrue);
        expect(provider.shouldShowScanTour, isTrue);
        expect(provider.shouldShowHistoryTour, isTrue);
      },
    );
  });

  group('FTUE Coach Marks Widget', () {
    testWidgets(
      'ShellScreen menampilkan 4 langkah Coach Marks Beranda hingga selesai pada 360dp',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final repo = _MemoryFtueRepository();
        final ftueProvider = FtueProvider(
          repository: repo,
          initialPreferences: const FtuePreferences(),
          initiallyLoaded: true,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => _buildScanProvider()),
              ChangeNotifierProvider(
                create: (_) => HistoryProvider(
                  repository: _StubClassificationRepository(),
                ),
              ),
              ChangeNotifierProvider.value(value: ftueProvider),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              home: const ShellScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsOneWidget);
        expect(find.text('1 / 4'), findsOneWidget);
        expect(find.text('Mulai Pindai Kesegaran'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('2 / 4'), findsOneWidget);
        expect(find.text('Tab Pindai Cepat'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('3 / 4'), findsOneWidget);
        expect(find.text('Riwayat Hasil Scan'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('4 / 4'), findsOneWidget);
        expect(find.text('Pengaturan & Panduan'), findsOneWidget);
        expect(find.text('SELESAI'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsNothing);
        expect(ftueProvider.shouldShowHomeTour, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tombol Lewati menutup Coach Marks segera dan menonaktifkan FTUE mencegah popup muncul',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final repo = _MemoryFtueRepository();
        final ftueProvider = FtueProvider(
          repository: repo,
          initialPreferences: const FtuePreferences(),
          initiallyLoaded: true,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => _buildScanProvider()),
              ChangeNotifierProvider(
                create: (_) => HistoryProvider(
                  repository: _StubClassificationRepository(),
                ),
              ),
              ChangeNotifierProvider.value(value: ftueProvider),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              home: const ShellScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsOneWidget);
        await tester.tap(find.byKey(const Key('coach_mark_skip_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsNothing);
        expect(ftueProvider.shouldShowHomeTour, isFalse);

        // Saat FTUE nonaktif, Coach Marks tidak boleh tampil saat halaman dimuat
        final disabledProvider = FtueProvider(
          repository: _MemoryFtueRepository(),
          initialPreferences: const FtuePreferences(enabled: false),
          initiallyLoaded: true,
        );
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => _buildScanProvider()),
              ChangeNotifierProvider(
                create: (_) => HistoryProvider(
                  repository: _StubClassificationRepository(),
                ),
              ),
              ChangeNotifierProvider.value(value: disabledProvider),
            ],
            child: MaterialApp(
              key: const ValueKey('disabled_ftue_shell'),
              theme: buildAppTheme(),
              home: const ShellScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CaptureScreen menampilkan 3 langkah Coach Marks Pindai saat kamera idle pada 360dp',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final ftueProvider = FtueProvider(
          repository: _MemoryFtueRepository(),
          initialPreferences: const FtuePreferences(homeTourCompleted: true),
          initiallyLoaded: true,
        );
        final fakeCamera = _ReadyFakeCameraService();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => _buildScanProvider()),
              ChangeNotifierProvider.value(value: ftueProvider),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              home: CaptureScreen(isActive: true, cameraService: fakeCamera),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();

        expect(find.byKey(const Key('coach_mark_card')), findsOneWidget);
        expect(find.text('1 / 3'), findsOneWidget);
        expect(find.text('Kotak Kamera Langsung'), findsOneWidget);
        // Kamera belum dinyalakan otomatis, tombol di box kamera tidak ada dan tombol utama menampilkan MULAI KAMERA.
        expect(
          find.byKey(const Key('capture_start_camera_button')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('capture_shutter_button')),
            matching: find.text('MULAI KAMERA'),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(find.text('2 / 3'), findsOneWidget);
        expect(find.text('Ambil Foto Daging'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.text('Unggah dari Galeri'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byKey(const Key('coach_mark_card')), findsNothing);
        expect(ftueProvider.shouldShowScanTour, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mengaktifkan kembali FTUE di SettingsScreen tidak memunculkan overlay di Pengaturan dan tidak freeze',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final ftueProvider = FtueProvider(
          repository: _MemoryFtueRepository(),
          initialPreferences: const FtuePreferences(
            enabled: true,
            homeTourCompleted: true,
            scanTourCompleted: true,
            historyTourCompleted: true,
          ),
          initiallyLoaded: true,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServerHealthRepository>.value(
                value: _FakeServerHealthRepository(),
              ),
              ChangeNotifierProvider(create: (_) => _buildScanProvider()),
              ChangeNotifierProvider(
                create: (_) => HistoryProvider(
                  repository: _StubClassificationRepository(),
                ),
              ),
              ChangeNotifierProvider.value(value: ftueProvider),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              navigatorObservers: [appRouteObserver],
              home: const ShellScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.settings_rounded));
        await tester.pumpAndSettle();

        expect(find.text('PENGATURAN'), findsOneWidget);
        final switchFinder = find.byKey(const Key('ftue_settings_switch'));
        await tester.ensureVisible(switchFinder);
        await tester.pumpAndSettle();

        // Matikan lalu nyalakan kembali FTUE di halaman Settings
        await tester.tap(switchFinder);
        await tester.pumpAndSettle();
        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        // Overlay FTUE Beranda tidak boleh muncul di atas SettingsScreen
        expect(find.byKey(const Key('coach_mark_card')), findsNothing);

        // SettingsScreen harus tetap responsif (tombol replay & tombol kembali berfungsi)
        await tester.tap(find.byKey(const Key('ftue_replay_button')));
        await tester.pumpAndSettle();

        // Setelah kembali ke ShellScreen, Coach Marks Beranda langsung tampil
        expect(find.text('PENGATURAN'), findsNothing);
        expect(find.byKey(const Key('coach_mark_card')), findsOneWidget);
        expect(find.text('1 / 4'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CoachMarkOverlay mempertahankan langkah aktif saat widget direbuild dengan list baru yang ekuivalen',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final key1 = GlobalKey();
        final key2 = GlobalKey();
        final key3 = GlobalKey();

        List<CoachMarkStep> buildSteps() => [
          CoachMarkStep(
            targetKey: key1,
            title: 'Langkah Satu',
            description: 'Deskripsi satu.',
            icon: Icons.looks_one_rounded,
          ),
          CoachMarkStep(
            targetKey: key2,
            title: 'Langkah Dua',
            description: 'Deskripsi dua.',
            icon: Icons.looks_two_rounded,
          ),
          CoachMarkStep(
            targetKey: key3,
            title: 'Langkah Tiga',
            description: 'Deskripsi tiga.',
            icon: Icons.looks_3_rounded,
          ),
        ];

        Widget buildScene(List<CoachMarkStep> steps) {
          return MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(
              body: Stack(
                children: [
                  Column(
                    children: [
                      SizedBox(key: key1, height: 48, width: 140),
                      const SizedBox(height: 12),
                      SizedBox(key: key2, height: 48, width: 140),
                      const SizedBox(height: 12),
                      SizedBox(key: key3, height: 48, width: 140),
                    ],
                  ),
                  CoachMarkOverlay(
                    steps: steps,
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          );
        }

        await tester.pumpWidget(buildScene(buildSteps()));
        await tester.pumpAndSettle();
        expect(find.text('1 / 3'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('2 / 3'), findsOneWidget);
        expect(find.text('Langkah Dua'), findsOneWidget);

        // Rebuild dengan instance List baru namun target & title ekuivalen
        await tester.pumpWidget(buildScene(buildSteps()));
        await tester.pumpAndSettle();

        expect(find.text('2 / 3'), findsOneWidget);
        expect(find.text('Langkah Dua'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CoachMarkOverlay melompati langkah tersembunyi tanpa loop saat kembali, menghalangi frame awal, dan merespons Back/metrics',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final firstTarget = GlobalKey();
        final skippedTarget = GlobalKey();
        final lastTarget = GlobalKey();
        var skipCalled = false;
        final steps = [
          CoachMarkStep(
            targetKey: firstTarget,
            title: 'Langkah pertama',
            description: 'Deskripsi pertama.',
            icon: Icons.looks_one_rounded,
          ),
          CoachMarkStep(
            targetKey: skippedTarget,
            title: 'Langkah tidak tersedia',
            description: 'Target sengaja tidak dirender.',
            icon: Icons.looks_two_rounded,
          ),
          CoachMarkStep(
            targetKey: lastTarget,
            title: 'Langkah terakhir',
            description: 'Deskripsi terakhir.',
            icon: Icons.looks_3_rounded,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(
              body: Stack(
                children: [
                  Column(
                    children: [
                      SizedBox(key: firstTarget, width: 140, height: 48),
                      const SizedBox(height: 12),
                      SizedBox(key: lastTarget, width: 140, height: 48),
                    ],
                  ),
                  CoachMarkOverlay(
                    steps: steps,
                    onComplete: () {},
                    onSkip: () => skipCalled = true,
                  ),
                ],
              ),
            ),
          ),
        );
        expect(
          find.descendant(
            of: find.byType(CoachMarkOverlay),
            matching: find.byType(ModalBarrier),
          ),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
        expect(find.text('1 / 3'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.text('Langkah terakhir'), findsOneWidget);

        await tester.tap(find.text('Kembali'));
        await tester.pumpAndSettle();
        expect(find.text('1 / 3'), findsOneWidget);
        expect(find.text('Langkah pertama'), findsOneWidget);

        tester.view.physicalSize = const Size(800, 360);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('coach_mark_card')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(skipCalled, isTrue);
      },
    );

    testWidgets(
      'HistoryScreen menampilkan 2 langkah Coach Marks saat kosong pada 360dp',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final ftueProvider = FtueProvider(
          repository: _MemoryFtueRepository(),
          initialPreferences: const FtuePreferences(
            homeTourCompleted: true,
            scanTourCompleted: true,
          ),
          initiallyLoaded: true,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) => HistoryProvider(
                  repository: _StubClassificationRepository(),
                ),
              ),
              ChangeNotifierProvider.value(value: ftueProvider),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              home: const HistoryScreen(isActive: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsOneWidget);
        expect(find.text('1 / 2'), findsOneWidget);
        expect(find.text('Filter Status Daging'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('2 / 2'), findsOneWidget);
        expect(find.text('Daftar Hasil Tersimpan'), findsOneWidget);
        expect(find.text('SELESAI'), findsOneWidget);
        expect(find.text('Ringkasan & Ekspor Data'), findsNothing);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsNothing);
        expect(ftueProvider.shouldShowHistoryTour, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'HistoryScreen menampilkan Coach Mark Pilih & Hapus Riwayat saat memiliki data pada 360dp',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final ftueProvider = FtueProvider(
          repository: _MemoryFtueRepository(),
          initialPreferences: const FtuePreferences(
            homeTourCompleted: true,
            scanTourCompleted: true,
          ),
          initiallyLoaded: true,
        );
        final sampleItem = ClassificationResult(
          id: 1,
          imagePath: '/nonexistent/sample.jpg',
          meatType: 'Daging Sapi',
          result: 'fresh',
          confidence: 0.94,
          createdAt: DateTime(2026, 12, 1, 10, 0),
          modelType: PredictionModelType.svm,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) => HistoryProvider(
                  repository: _StubClassificationRepository([sampleItem]),
                ),
              ),
              ChangeNotifierProvider.value(value: ftueProvider),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              home: const HistoryScreen(isActive: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 / 2'), findsOneWidget);
        expect(find.text('Filter Status Daging'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('2 / 2'), findsOneWidget);
        expect(find.text('Pilih & Hapus Riwayat'), findsOneWidget);

        await tester.tap(find.byKey(const Key('coach_mark_skip_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('coach_mark_card')), findsNothing);
        expect(ftueProvider.shouldShowHistoryTour, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
