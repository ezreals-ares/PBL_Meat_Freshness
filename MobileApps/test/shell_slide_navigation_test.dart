import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/data/api/dio_client.dart';
import 'package:meatfresh_ai/data/api/meat_prediction_remote_datasource.dart';
import 'package:meatfresh_ai/data/repositories/local_image_storage_repository.dart';
import 'package:meatfresh_ai/data/repositories/remote_meat_classifier_repository.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/repositories/classification_repository.dart';
import 'package:meatfresh_ai/domain/usecases/analyze_meat_usecase.dart';
import 'package:meatfresh_ai/presentation/capture/capture_camera_service.dart';
import 'package:meatfresh_ai/presentation/capture/capture_screen.dart';
import 'package:meatfresh_ai/presentation/history/history_screen.dart';
import 'package:meatfresh_ai/presentation/providers/history_provider.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/shell_screen.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _StubClassificationRepository implements ClassificationRepository {
  int getAllCalls = 0;

  @override
  Future<({Failure? failure, List<ClassificationResult> results})>
  getAll() async {
    getAllCalls++;
    return (results: const <ClassificationResult>[], failure: null);
  }

  @override
  Future<Failure?> delete(int id) async => null;

  @override
  Future<Failure?> deleteAll() async => null;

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
  final useCase = AnalyzeMeatUseCase(
    imageStorageRepository: const LocalImageStorageRepository(),
    classifierRepository: RemoteMeatClassifierRepository(
      remoteDataSource: remote,
    ),
    classificationRepository: _StubClassificationRepository(),
  );
  return ScanProvider(analyzeMeatUseCase: useCase);
}

void setNarrowPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _buildHarness({
  CaptureCameraService? cameraService,
  HistoryProvider? historyProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => _buildScanProvider()),
      ChangeNotifierProvider(
        create: (_) =>
            historyProvider ??
            HistoryProvider(repository: _StubClassificationRepository()),
      ),
    ],
    child: MaterialApp(
      theme: buildAppTheme(),
      home: ShellScreen(captureCameraService: cameraService),
    ),
  );
}

/// Menggeser `PageView` satu halaman ke kanan (`-1`) atau ke kiri (`1`).
Future<void> slidePage(WidgetTester tester, int direction) async {
  await tester.drag(
    find.byKey(ShellScreen.pageViewKey),
    Offset(-260.0 * direction, 0),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
}

void main() {
  testWidgets(
    'ShellScreen memakai PageView dan bisa digeser Beranda -> Pindai',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      await tester.pumpWidget(_buildHarness());
      await tester.pumpAndSettle();

      expect(find.byKey(ShellScreen.pageViewKey), findsOneWidget);
      expect(find.text('MEATFRESH AI'), findsOneWidget);

      // Geser ke kiri: Beranda -> Pindai.
      await slidePage(tester, 1);
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);
      expect(find.text('MEATFRESH AI'), findsNothing);
      // Bottom nav ikut tersinkron: ikon PINDAI menjadi versi aktif (filled).
      expect(find.byIcon(Icons.document_scanner_rounded), findsOneWidget);
      expect(find.byIcon(Icons.document_scanner_outlined), findsNothing);
      expect(tester.takeException(), isNull);

      // Geser ke kanan: Pindai -> Beranda.
      await slidePage(tester, -1);
      expect(find.text('MEATFRESH AI'), findsOneWidget);
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsNothing);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Geser Beranda -> Pindai -> Riwayat menyinkronkan konten, nav, dan history',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final repository = _StubClassificationRepository();
      await tester.pumpWidget(
        _buildHarness(historyProvider: HistoryProvider(repository: repository)),
      );
      await tester.pumpAndSettle();

      await slidePage(tester, 1);
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);

      await slidePage(tester, 1);
      await tester.pumpAndSettle();
      expect(find.text('RIWAYAT SCAN'), findsOneWidget);
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsNothing);
      expect(find.byIcon(Icons.receipt_long_rounded), findsOneWidget);
      // Riwayat dimuat ulang saat tab Riwayat dicapai lewat geser.
      expect(repository.getAllCalls, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Tap bottom nav setelah geser tetap menyinkronkan halaman', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);
    await tester.pumpWidget(_buildHarness());
    await tester.pumpAndSettle();

    await slidePage(tester, 1);
    expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);

    // Tap BERANDA dari tab Pindai yang dicapai lewat geser.
    await tester.tap(find.text('BERANDA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('MEATFRESH AI'), findsOneWidget);
    expect(find.text('AMBIL ATAU PILIH FOTO'), findsNothing);

    // Tap RIWAYAT (lompat 2 halaman) lalu kembali ke BERANDA.
    await tester.tap(find.text('RIWAYAT').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('RIWAYAT SCAN'), findsOneWidget);
    expect(find.text('MEATFRESH AI'), findsNothing);

    await tester.tap(find.text('BERANDA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('MEATFRESH AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('State tiap halaman tetap hidup saat digeser keluar viewport', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);
    await tester.pumpWidget(_buildHarness());
    await tester.pumpAndSettle();

    await slidePage(tester, 1);
    final captureElement = tester.element(
      find.byType(CaptureScreen, skipOffstage: false),
    );

    await slidePage(tester, 1);
    await tester.pumpAndSettle();
    final historyElement = tester.element(
      find.byType(HistoryScreen, skipOffstage: false),
    );
    expect(
      identical(
        captureElement,
        tester.element(find.byType(CaptureScreen, skipOffstage: false)),
      ),
      isTrue,
      reason: 'CaptureScreen tidak boleh di-remount setelah digeser keluar',
    );

    // Geser balik ke Pindai lalu ke Beranda: HistoryScreen tetap instance lama.
    await slidePage(tester, -1);
    await tester.pump(const Duration(milliseconds: 200));
    await slidePage(tester, -1);
    await tester.pumpAndSettle();

    expect(find.text('MEATFRESH AI'), findsOneWidget);
    expect(
      identical(
        historyElement,
        tester.element(find.byType(HistoryScreen, skipOffstage: false)),
      ),
      isTrue,
      reason: 'HistoryScreen tidak boleh di-remount setelah digeser keluar',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tombol Back setelah geser ke Pindai kembali ke Beranda', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);
    await tester.pumpWidget(_buildHarness());
    await tester.pumpAndSettle();

    await slidePage(tester, 1);
    expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(ShellScreen), findsOneWidget);
    expect(find.text('MEATFRESH AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Kamera Pindai dilepas saat digeser ke Beranda dan tidak menyala otomatis saat kembali',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakeCamera = _TrackingFakeCameraService();
      await tester.pumpWidget(_buildHarness(cameraService: fakeCamera));
      await tester.pumpAndSettle();
      expect(fakeCamera.initializeCalls, 0);

      // Beranda -> Pindai lewat geser: kamera tetap idle.
      await slidePage(tester, 1);
      expect(fakeCamera.initializeCalls, 0);
      expect(
        find.descendant(
          of: find.byKey(const Key('capture_shutter_button')),
          matching: find.text('MULAI KAMERA'),
        ),
        findsOneWidget,
      );

      // Pengguna menyalakan kamera sekali.
      await tester.ensureVisible(
        find.byKey(const Key('capture_shutter_button')),
      );
      await tester.tap(find.byKey(const Key('capture_shutter_button')));
      await tester.pump();
      await tester.pump();
      expect(fakeCamera.initializeCalls, 1);
      expect(find.byKey(const Key('fake_live_camera_preview')), findsOneWidget);

      // Geser ke Beranda: sesi kamera direset & kamera dilepas.
      await slidePage(tester, -1);
      expect(fakeCamera.disposeCalls, 1);
      expect(find.byKey(const Key('fake_live_camera_preview')), findsNothing);

      // Geser kembali ke Pindai: kamera TIDAK menyala otomatis.
      await slidePage(tester, 1);
      expect(fakeCamera.initializeCalls, 1);
      expect(
        find.descendant(
          of: find.byKey(const Key('capture_shutter_button')),
          matching: find.text('MULAI KAMERA'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Indikator pill mengikuti PageController secara real-time saat swipe & tap',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      await tester.pumpWidget(_buildHarness());
      await tester.pumpAndSettle();

      // Tiap halaman dibungkus RepaintBoundary agar panning mulus.
      expect(
        find.descendant(
          of: find.byKey(ShellScreen.pageViewKey),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );

      // Geometri bottom nav: margin 20, gap 10 -> slot 100.
      const double navLeft = 20;
      const double slotStep = 110;

      PageController pageController() => tester
          .widget<PageView>(find.byKey(ShellScreen.pageViewKey))
          .controller!;

      double indicatorLeft() =>
          tester.getTopLeft(find.byKey(ShellScreen.navIndicatorKey)).dx;

      expect(indicatorLeft(), closeTo(navLeft, 0.5));

      // Geser sebagian tanpa melepas jari: pill harus sama persis dengan
      // progres `PageController` (bukan menunggu `onPageChanged`).
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(ShellScreen.pageViewKey)),
      );
      // Lewati touch slop lebih dulu agar drag benar-benar dikenali.
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(-200, 0));
      await tester.pump();

      final midSwipePage = pageController().page!;
      expect(midSwipePage, greaterThan(0.0));
      expect(midSwipePage, lessThan(1.0));
      expect(
        indicatorLeft(),
        closeTo(navLeft + midSwipePage * slotStep, 0.75),
        reason: 'pill harus mengikuti jari secara real-time',
      );

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();
      expect(pageController().page, closeTo(1.0, 0.001));
      expect(indicatorLeft(), closeTo(navLeft + slotStep, 0.5));

      // Tap bottom nav: pill bergerak bersama `animateToPage`, bukan melompat.
      await tester.tap(find.text('RIWAYAT').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));

      final midTapPage = pageController().page!;
      expect(midTapPage, greaterThan(1.0));
      expect(midTapPage, lessThan(2.0));
      expect(
        indicatorLeft(),
        closeTo(navLeft + midTapPage * slotStep, 0.75),
        reason: 'pill tap & swipe memakai sumber animasi yang sama',
      );

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(pageController().page, closeTo(2.0, 0.001));
      expect(indicatorLeft(), closeTo(navLeft + 2 * slotStep, 0.5));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Swipe menunda loadHistory sampai ScrollEnd (bukan di tengah gestur)',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final repository = _StubClassificationRepository();
      await tester.pumpWidget(
        _buildHarness(historyProvider: HistoryProvider(repository: repository)),
      );
      await tester.pumpAndSettle();

      // Beranda -> Pindai -> Riwayat lebih dulu agar `HistoryScreen` sudah
      // ter-mount (initState-nya memuat riwayat sekali di awal).
      await slidePage(tester, 1);
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);
      await slidePage(tester, 1);
      await tester.pumpAndSettle();
      expect(find.text('RIWAYAT SCAN'), findsOneWidget);

      // Kembali ke Pindai; hitung panggilan setelah Riwayat pernah dibuka.
      await slidePage(tester, -1);
      expect(find.text('AMBIL ATAU PILIH FOTO'), findsOneWidget);
      final callsBeforeSwipe = repository.getAllCalls;

      // Seret melewati 50% menuju Riwayat, lalu tahan jari.
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(ShellScreen.pageViewKey)),
      );
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(-220, 0));
      await tester.pump();

      // Konten sudah berpindah ke Riwayat, namun `loadHistory()` ditunda.
      expect(find.text('RIWAYAT SCAN'), findsOneWidget);
      expect(
        repository.getAllCalls,
        callsBeforeSwipe,
        reason: 'loadHistory() tidak boleh jalan di tengah swipe',
      );

      // Lepas jari -> scroll settle -> riwayat baru dimuat sekali.
      await gesture.up();
      await tester.pumpAndSettle();
      expect(repository.getAllCalls, greaterThan(callsBeforeSwipe));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Swipe menahan kamera Pindai tetap aktif sampai ScrollEnd', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _TrackingFakeCameraService();
    await tester.pumpWidget(_buildHarness(cameraService: fakeCamera));
    await tester.pumpAndSettle();

    await slidePage(tester, 1);
    await tester.ensureVisible(find.byKey(const Key('capture_shutter_button')));
    await tester.tap(find.byKey(const Key('capture_shutter_button')));
    await tester.pump();
    await tester.pump();
    expect(fakeCamera.initializeCalls, 1);

    // Seret dari Pindai ke Riwayat dan tahan: kamera belum dilepas.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(ShellScreen.pageViewKey)),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-220, 0));
    await tester.pump();
    expect(find.text('RIWAYAT SCAN'), findsOneWidget);
    expect(
      fakeCamera.disposeCalls,
      0,
      reason: '_previousIndex harus ditahan sampai gestur selesai',
    );

    // Setelah ScrollEnd barulah kamera dilepas (sama seperti tap manual).
    await gesture.up();
    await tester.pumpAndSettle();
    expect(fakeCamera.disposeCalls, 1);
    expect(tester.takeException(), isNull);
  });
}
