import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/data/api/dio_client.dart';
import 'package:meatfresh_ai/data/api/meat_prediction_remote_datasource.dart';
import 'package:meatfresh_ai/data/repositories/local_image_storage_repository.dart';
import 'package:meatfresh_ai/data/repositories/remote_llm_advice_repository.dart';
import 'package:meatfresh_ai/data/repositories/remote_meat_classifier_repository.dart';
import 'package:meatfresh_ai/data/repositories/remote_server_health_repository.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';
import 'package:meatfresh_ai/domain/repositories/classification_repository.dart';
import 'package:meatfresh_ai/domain/repositories/llm_advice_repository.dart';
import 'package:meatfresh_ai/domain/repositories/server_health_repository.dart';
import 'package:meatfresh_ai/domain/usecases/analyze_meat_usecase.dart';
import 'package:meatfresh_ai/presentation/capture/capture_camera_service.dart';
import 'package:meatfresh_ai/presentation/capture/capture_screen.dart';
import 'package:meatfresh_ai/presentation/home/home_screen.dart';
import 'package:meatfresh_ai/presentation/home/widgets/home_section_cards.dart';
import 'package:meatfresh_ai/presentation/preview/preview_screen.dart';
import 'package:meatfresh_ai/presentation/providers/history_provider.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/result/result_screen.dart';
import 'package:meatfresh_ai/presentation/result/widgets/result_image_preview.dart';
import 'package:meatfresh_ai/presentation/settings/settings_screen.dart';
import 'package:meatfresh_ai/presentation/shell_screen.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/guide_and_about_cards.dart';
import 'package:meatfresh_ai/presentation/widgets/safety_notice_card.dart';
import 'package:provider/provider.dart';

class _StubClassificationRepository implements ClassificationRepository {
  final Duration? readDelay;

  _StubClassificationRepository({this.readDelay});

  @override
  Future<Failure?> delete(int id) async => null;

  @override
  Future<Failure?> deleteAll() async => null;

  @override
  Future<({Failure? failure, List<ClassificationResult> results})>
  getAll() async {
    if (readDelay != null) {
      await Future<void>.delayed(readDelay!);
    }
    return (results: const <ClassificationResult>[], failure: null);
  }

  @override
  Future<({Failure? failure, ClassificationResult? result})> save(
    ClassificationResult result,
  ) async => (result: result, failure: null);
}

class _TrackingFakeCameraService implements CaptureCameraService {
  int initializeCalls = 0;
  int disposeCalls = 0;
  bool _initialized = false;

  @override
  bool get isInitialized => _initialized;

  @override
  bool get isFlashOn => false;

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
    initializeCalls++;
    _initialized = true;
  }

  @override
  Widget buildPreview(BuildContext context) {
    return const ColoredBox(
      key: Key('fake_live_camera_preview'),
      color: Colors.black,
    );
  }

  @override
  Future<String?> takePicture() async => null;

  @override
  Future<bool> toggleFlash() async => false;

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {}

  @override
  Future<void> disposeController() async {
    disposeCalls++;
    _initialized = false;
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

ServerHealthRepository _buildHealthRepository() {
  final dio = DioClient.create(baseUrl: 'https://example.test');
  return RemoteServerHealthRepository(
    remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
  );
}

LlmAdviceRepository _buildLlmAdviceRepository() {
  final dio = DioClient.create(baseUrl: 'https://example.test');
  return RemoteLlmAdviceRepository(
    remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
  );
}

/// Mengurai nama aset dari sebuah `ImageProvider`, menembus pembungkus
/// `ResizeImage` yang otomatis dibuat `Image.asset(cacheWidth/cacheHeight: ...)`.
String _assetNameOf(ImageProvider provider) {
  ImageProvider current = provider;
  while (current is ResizeImage) {
    current = current.imageProvider;
  }
  expect(current, isA<AssetImage>());
  return (current as AssetImage).assetName;
}

void main() {
  testWidgets('HomeScreen ignores rapid repeated gallery taps', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final galleryGate = Completer<String?>();
    var pickerCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: HomeScreen(
          onPickGallery: () {
            pickerCalls++;
            return galleryGate.future;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('UNGGAH'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UNGGAH'));
    await tester.pump();
    await tester.tap(find.text('UNGGAH'));
    await tester.pump();
    expect(pickerCalls, 1);

    galleryGate.complete(null);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'HomeScreen & ShellScreen render bersih pada layar 360dp dan menjaga label E2E',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => _buildScanProvider()),
            ChangeNotifierProvider(
              create: (_) =>
                  HistoryProvider(repository: _StubClassificationRepository()),
            ),
          ],
          child: MaterialApp(theme: buildAppTheme(), home: const ShellScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('MEATFRESH AI'), findsOneWidget);
      expect(find.textContaining('CEK KESEGARAN'), findsOneWidget);
      expect(find.text('MULAI CEK'), findsOneWidget);
      expect(find.text('SEMUA SCAN'), findsOneWidget);
      expect(find.text('DARI GALERI'), findsOneWidget);
      expect(find.text('Panduan & Keamanan'), findsOneWidget);
      // Seksi Panduan & Keamanan hanya berisi panduan foto + disclaimer.
      expect(find.byType(PhotoGuideCard), findsOneWidget);
      expect(find.byType(SafetyNoticeCard), findsOneWidget);
      expect(find.text('Disclaimer Keamanan Pangan'), findsOneWidget);
      // Kartu "MeatFresh AI" (AboutAppCard) tidak lagi dirender di Beranda.
      expect(find.byType(AboutAppCard), findsNothing);
      // Kartu lama (rekomendasi penyimpanan & catatan keamanan) dihapus.
      expect(find.byType(StorageRecommendationCard), findsNothing);
      expect(find.text('REKOMENDASI PENYIMPANAN'), findsNothing);
      expect(find.text('Catatan Keamanan Pangan'), findsNothing);
      expect(find.textContaining('INSPEKSI KEAMANAN PANGAN'), findsNothing);
      expect(find.text('BERANDA'), findsOneWidget);
      expect(find.text('PINDAI'), findsOneWidget);
      expect(find.text('RIWAYAT'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Pindah ke tab PINDAI (geser programatik dari bottom nav)
      await tester.tap(find.text('PINDAI'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);
      expect(find.text('ANALISIS VISUAL'), findsNothing);
      expect(find.text('TARGET: DAGING'), findsNothing);
      // Hanya tombol utama yang menampilkan MULAI KAMERA saat kamera idle.
      expect(find.text('MULAI KAMERA'), findsOneWidget);
      expect(find.text('AMBIL FOTO'), findsNothing);
      expect(find.text('UNGGAH FOTO'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeScreen & SettingsScreen merender kartu Panduan/Keamanan tanpa overflow pada 360x800',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
      );
      await tester.pumpAndSettle();

      // Seksi Panduan & Keamanan berisi panduan foto + disclaimer keamanan.
      expect(find.text('Panduan & Keamanan'), findsOneWidget);
      expect(find.byType(PhotoGuideCard), findsOneWidget);
      expect(find.byType(SafetyNoticeCard), findsOneWidget);
      expect(find.text('Disclaimer Keamanan Pangan'), findsOneWidget);
      // Kartu "MeatFresh AI" (AboutAppCard) tidak lagi dirender di Beranda.
      expect(find.byType(AboutAppCard), findsNothing);
      expect(find.text('Khusus Daging Merah'), findsNothing);
      // Kartu lama tidak lagi dirender di Beranda.
      expect(find.byType(StorageRecommendationCard), findsNothing);
      expect(find.text('Catatan Keamanan Pangan'), findsNothing);
      expect(find.textContaining('INSPEKSI KEAMANAN PANGAN'), findsNothing);
      expect(find.textContaining('Chiller < 4°C'), findsNothing);
      expect(tester.takeException(), isNull);

      // Gulir Beranda sampai dasar untuk memastikan nol overflow.
      await tester.scrollUntilVisible(
        find.text('Disclaimer Keamanan Pangan'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Pengaturan memakai kartu panduan & tentang yang sama (bukan duplikat).
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: SettingsScreen(
            loadPermissions: () async =>
                (cameraGranted: true, galleryGranted: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PhotoGuideCard), findsOneWidget);
      expect(find.byType(AboutAppCard), findsOneWidget);
      // Banner "Khusus daging merah" sudah dihapus dari kartu MeatFresh AI.
      expect(find.text('Khusus Daging Merah'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Disclaimer Keamanan Pangan'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PreviewScreen menampilkan pratinjau tanpa pemilih model & render tanpa overflow pada 360dp',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final scanProvider = _buildScanProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: scanProvider,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: PreviewScreen(
              imagePath: '/nonexistent/sample.jpg',
              onAnalyze: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('PRATINJAU FOTO'), findsOneWidget);
      expect(find.text('PILIH MODEL AI'), findsNothing);
      expect(find.text('MOBILENET V2'), findsNothing);
      expect(find.text('ANALISIS DAGING'), findsOneWidget);
      expect(find.text('PILIH FOTO LAIN'), findsOneWidget);
      expect(
        find.text('Pastikan daging terlihat jelas dan pencahayaan cukup.'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ResultScreen menampilkan semua kartu status tanpa overflow pada 360dp',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      final sampleResult = ClassificationResult(
        id: 42,
        imagePath: '/nonexistent/sample.jpg',
        meatType: 'Daging Sapi',
        result: 'fresh',
        confidence: 0.94,
        createdAt: DateTime(2026, 11, 21, 10, 30),
        modelType: PredictionModelType.svm,
        probabilities: const {
          'fresh': 0.94,
          'half_fresh': 0.04,
          'spoiled': 0.02,
        },
        segmentationFallback: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ResultScreen(result: sampleResult),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('HASIL PINDAI'), findsOneWidget);
      expect(find.text('PINDAI #MF-42'), findsOneWidget);
      expect(find.text('MODEL: SVM'), findsOneWidget);
      expect(find.text('DISTRIBUSI PROBABILITAS'), findsOneWidget);
      expect(find.text('PINDAI LAGI'), findsOneWidget);
      expect(find.text('SELESAI'), findsOneWidget);

      // Header Hasil Pindai tidak menampilkan ikon aplikasi di pojok kanan atas.
      expect(find.byKey(const Key('result_app_icon')), findsNothing);
      expect(find.byIcon(Icons.restaurant_menu_rounded), findsNothing);
      expect(tester.takeException(), isNull);

      // Ketuk preview foto untuk membuka tampilan layar penuh (fullscreen)
      await tester.ensureVisible(find.byType(ResultImagePreview));
      await tester.tap(find.byType(ResultImagePreview));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('Cubit untuk perbesar gambar'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.text('HASIL PINDAI'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ResultScreen menampilkan kartu penolakan non-daging pada 360dp',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      final nonMeatResult = ClassificationResult(
        imagePath: '/nonexistent/meja.jpg',
        result: 'non_meat',
        confidence: 0.0,
        createdAt: DateTime(2026, 11, 24, 20, 30),
        modelType: PredictionModelType.svm,
        isMeat: false,
        rejectionReason: 'Objek daging tidak terdeteksi pada gambar.',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ResultScreen(result: nonMeatResult),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TIDAK DISIMPAN KE RIWAYAT'), findsOneWidget);
      expect(find.text('OBJEK BUKAN DAGING'), findsOneWidget);
      expect(
        find.text('Objek daging tidak terdeteksi pada gambar.'),
        findsOneWidget,
      );
      expect(find.text('AMBIL ULANG FOTO'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('HomeScreen & CaptureScreen standalone render bersih', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);

    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const CaptureScreen()),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Tombol UNGGAH di HomeScreen langsung memilih galeri lalu ke PreviewScreen',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakePath =
          '${Directory.systemTemp.path}/home_direct_upload_test.jpg';
      File(fakePath).writeAsBytesSync([1, 2, 3]);
      addTearDown(() {
        final f = File(fakePath);
        if (f.existsSync()) f.deleteSync();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => _buildScanProvider()),
            ChangeNotifierProvider(
              create: (_) =>
                  HistoryProvider(repository: _StubClassificationRepository()),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: HomeScreen(onPickGallery: () async => fakePath),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('UNGGAH'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('UNGGAH'));
      await tester.pumpAndSettle();

      expect(find.byType(PreviewScreen), findsOneWidget);
      expect(find.text('PRATINJAU FOTO'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ShellScreen melakukan animasi transisi antar tab dengan mulus pada 360dp',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => _buildScanProvider()),
            ChangeNotifierProvider(
              create: (_) =>
                  HistoryProvider(repository: _StubClassificationRepository()),
            ),
          ],
          child: MaterialApp(theme: buildAppTheme(), home: const ShellScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MEATFRESH AI'), findsOneWidget);

      await tester.tap(find.text('PINDAI'));
      // CaptureScreen memiliki animasi pulse berulang (repeat) saat aktif,
      // sehingga kita majukan frame eksplisit melampaui durasi transisi tab (280ms/300ms).
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);
      expect(find.text('ANALISIS VISUAL'), findsNothing);

      await tester.tap(find.text('RIWAYAT').last);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.text('RIWAYAT SCAN'), findsOneWidget);

      await tester.tap(find.text('BERANDA'));
      await tester.pumpAndSettle();
      expect(find.text('MEATFRESH AI'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ShellScreen tidak me-remount CaptureScreen dan tidak menyalakan kamera otomatis saat transisi tab',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakeCamera = _TrackingFakeCameraService();
      final repo = _StubClassificationRepository(
        readDelay: const Duration(milliseconds: 50),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => _buildScanProvider()),
            ChangeNotifierProvider(
              create: (_) => HistoryProvider(repository: repo),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: ShellScreen(captureCameraService: fakeCamera),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fakeCamera.initializeCalls, 0);

      // Beranda -> Pindai: kamera TIDAK menyala otomatis.
      await tester.tap(find.text('PINDAI'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 220));
      expect(fakeCamera.initializeCalls, 0);
      expect(fakeCamera.disposeCalls, 0);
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

      // Pengguna menyalakan kamera secara manual lewat tombol utama.
      await tester.ensureVisible(
        find.byKey(const Key('capture_shutter_button')),
      );
      await tester.tap(find.byKey(const Key('capture_shutter_button')));
      await tester.pump();
      await tester.pump();
      expect(fakeCamera.initializeCalls, 1);
      expect(find.byKey(const Key('fake_live_camera_preview')), findsOneWidget);

      // Pindai -> Beranda: kamera tidak dilepas sebelum animasi keluar selesai
      await tester.tap(find.text('BERANDA'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(fakeCamera.disposeCalls, 0);

      await tester.pumpAndSettle();
      expect(fakeCamera.disposeCalls, 1);
      expect(find.text('MEATFRESH AI'), findsOneWidget);

      // Kembali ke Pindai -> kamera tetap idle (tidak menyala otomatis).
      await tester.tap(find.text('PINDAI'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 220));
      expect(fakeCamera.initializeCalls, 1);
      expect(fakeCamera.disposeCalls, 1);
      expect(
        find.descendant(
          of: find.byKey(const Key('capture_shutter_button')),
          matching: find.text('MULAI KAMERA'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('RIWAYAT').last);
      await tester.pump(const Duration(milliseconds: 20));
      expect(fakeCamera.disposeCalls, 1);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pump(const Duration(milliseconds: 100));
      expect(fakeCamera.disposeCalls, 1);

      await tester.pumpAndSettle();
      expect(fakeCamera.disposeCalls, 2);
      expect(find.text('RIWAYAT SCAN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ShellScreen melanjutkan sesi kamera Pindai setelah sub-rute ditutup tanpa menekan MULAI KAMERA lagi',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakeCamera = _TrackingFakeCameraService();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => _buildScanProvider()),
            ChangeNotifierProvider(
              create: (_) =>
                  HistoryProvider(repository: _StubClassificationRepository()),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: ShellScreen(captureCameraService: fakeCamera),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('PINDAI'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 220));
      expect(fakeCamera.initializeCalls, 0);

      // Pengguna menyalakan kamera sekali lewat MULAI KAMERA.
      await tester.ensureVisible(
        find.byKey(const Key('capture_shutter_button')),
      );
      await tester.tap(find.byKey(const Key('capture_shutter_button')));
      await tester.pump();
      await tester.pump();
      expect(fakeCamera.initializeCalls, 1);
      expect(find.byKey(const Key('fake_live_camera_preview')), findsOneWidget);

      // Sub-rute menutup ShellScreen: kamera dilepas, sesi tetap dipertahankan.
      final shellContext = tester.element(find.text('PINDAI'));
      unawaited(
        Navigator.of(shellContext).push(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('HALAMAN LAIN')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('HALAMAN LAIN'), findsOneWidget);
      expect(fakeCamera.initializeCalls, 1);
      expect(find.byKey(const Key('fake_live_camera_preview')), findsNothing);

      Navigator.of(tester.element(find.text('HALAMAN LAIN'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      // Kembali ke tab Pindai: kamera menyala lagi otomatis.
      expect(fakeCamera.initializeCalls, 2);
      expect(find.byKey(const Key('fake_live_camera_preview')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('HomeScreen menampilkan ikon aplikasi dari aset pada 360dp', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);

    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
    );
    await tester.pump();

    final iconFinder = find.byKey(const Key('home_app_icon'));
    expect(iconFinder, findsOneWidget);
    expect(tester.getSize(iconFinder), const Size(46, 46));

    final iconImage = tester.widget<Image>(
      find.descendant(of: iconFinder, matching: find.byType(Image)),
    );
    // `Image.asset(cacheWidth/cacheHeight: ...)` membungkus `AssetImage` dalam
    // `ResizeImage`, jadi nama aset diurai lewat helper yang menembus wrapper.
    expect(iconImage.image, isA<ResizeImage>());
    expect(_assetNameOf(iconImage.image), 'assets/images/icon_app.png');
    expect(iconImage.fit, BoxFit.cover);
    expect(iconImage.gaplessPlayback, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tombol Pengaturan di Beranda membuka SettingsScreen', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ServerHealthRepository>.value(
            value: _buildHealthRepository(),
          ),
          Provider<LlmAdviceRepository>.value(
            value: _buildLlmAdviceRepository(),
          ),
          ChangeNotifierProvider(create: (_) => _buildScanProvider()),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();

    expect(find.text('PENGATURAN'), findsOneWidget);
    expect(find.text('Status Server AI'), findsNothing);
    expect(find.text('Izin Perangkat'), findsOneWidget);
    expect(find.text('Preferensi Analisis AI'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Tombol PINDAI LAGI di ResultScreen kembali ke root dan memanggil onScanAgain',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      var called = 0;

      final sampleResult = ClassificationResult(
        id: 42,
        imagePath: '/nonexistent/sample.jpg',
        meatType: 'Daging Sapi',
        result: 'fresh',
        confidence: 0.94,
        createdAt: DateTime(2026, 11, 21, 10, 30),
        modelType: PredictionModelType.svm,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) => ResultScreen(
                          result: sampleResult,
                          onScanAgain: () => called++,
                        ),
                      ),
                    );
                  },
                  child: const Text('DETAIL'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('DETAIL'));
      await tester.pumpAndSettle();

      expect(find.byType(ResultScreen), findsOneWidget);

      await tester.ensureVisible(find.text('PINDAI LAGI'));
      await tester.tap(find.text('PINDAI LAGI'));
      await tester.pumpAndSettle();

      expect(called, 1);
      expect(find.byType(ResultScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tombol Back di tab PINDAI dan RIWAYAT pada ShellScreen kembali ke BERANDA terlebih dahulu',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => _buildScanProvider()),
            ChangeNotifierProvider(
              create: (_) =>
                  HistoryProvider(repository: _StubClassificationRepository()),
            ),
          ],
          child: MaterialApp(theme: buildAppTheme(), home: const ShellScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Pindah ke tab PINDAI lalu tekan Back -> kembali ke BERANDA
      await tester.tap(find.text('PINDAI'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ShellScreen), findsOneWidget);
      expect(find.text('MEATFRESH AI'), findsOneWidget);

      // Pindah ke tab RIWAYAT lalu tekan Back -> kembali ke BERANDA
      await tester.tap(find.text('RIWAYAT').last);
      await tester.pumpAndSettle();
      expect(find.text('RIWAYAT SCAN'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ShellScreen), findsOneWidget);
      expect(find.text('MEATFRESH AI'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
