import 'dart:async';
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
import 'package:meatfresh_ai/presentation/preview/preview_screen.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _StubClassificationRepository implements ClassificationRepository {
  @override
  Future<Failure?> delete(int id) async => null;

  @override
  Future<Failure?> deleteAll() async => null;

  @override
  Future<({Failure? failure, List<ClassificationResult> results})>
      getAll() async => (results: const <ClassificationResult>[], failure: null);

  @override
  Future<({Failure? failure, ClassificationResult? result})> save(
    ClassificationResult result,
  ) async =>
      (result: result, failure: null);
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

class _FakeCaptureCameraService implements CaptureCameraService {
  CaptureCameraPermissionState permissionState;
  CaptureCameraPermissionState? requestPermissionResult;
  bool shouldThrowOnInit;
  int failInitCount;
  Completer<void>? initCompleter;
  Completer<void>? disposeCompleter;

  int initializeCount = 0;
  int disposeCount = 0;
  int takePictureCount = 0;
  int toggleFlashCount = 0;
  int openSettingsCount = 0;
  int requestPermissionCount = 0;
  Offset? lastFocusPoint;

  bool _initialized = false;
  bool _flashOn = false;

  _FakeCaptureCameraService({
    this.permissionState = CaptureCameraPermissionState.granted,
    this.requestPermissionResult,
    this.shouldThrowOnInit = false,
    this.failInitCount = 0,
    this.initCompleter,
    this.disposeCompleter,
  });

  @override
  bool get isInitialized => _initialized;

  @override
  bool get isFlashOn => _flashOn;

  @override
  Future<CaptureCameraPermissionState> checkPermission() async =>
      permissionState;

  @override
  Future<CaptureCameraPermissionState> requestPermission() async {
    requestPermissionCount++;
    final next = requestPermissionResult ?? permissionState;
    permissionState = next;
    return next;
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCount++;
    return true;
  }

  @override
  Future<void> initialize() async {
    initializeCount++;
    if (initCompleter != null && !initCompleter!.isCompleted) {
      await initCompleter!.future;
    }
    if (shouldThrowOnInit || initializeCount <= failInitCount) {
      throw StateError('Simulated camera initialization failure');
    }
    _initialized = true;
    _flashOn = false;
  }

  @override
  Widget buildPreview(BuildContext context) {
    return Container(
      key: const Key('fake_camera_preview'),
      color: const Color(0xFF42181E),
    );
  }

  @override
  Future<String?> takePicture() async {
    takePictureCount++;
    return '/tmp/captured_meat.jpg';
  }

  @override
  Future<bool> toggleFlash() async {
    toggleFlashCount++;
    _flashOn = !_flashOn;
    return _flashOn;
  }

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {
    lastFocusPoint = normalizedPoint;
  }

  @override
  Future<void> disposeController() async {
    disposeCount++;
    _initialized = false;
    _flashOn = false;
    if (disposeCompleter != null && !disposeCompleter!.isCompleted) {
      await disposeCompleter!.future;
    }
  }
}

void main() {
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget wrapWithApp(Widget child) {
    return ChangeNotifierProvider(
      create: (_) => _buildScanProvider(),
      child: MaterialApp(
        theme: buildAppTheme(),
        home: child,
      ),
    );
  }

  testWidgets('CaptureScreen langsung mengaktifkan kamera saat dibuka',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService();

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();

    expect(fakeCamera.initializeCount, 1);
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);
    expect(find.text('KAMERA AKTIF'), findsNothing);
    expect(find.text('TARGET: DAGING'), findsNothing);
    expect(find.byKey(const Key('capture_flash_button')), findsOneWidget);
    expect(find.text('AMBIL FOTO'), findsOneWidget);
    expect(find.text('UNGGAH FOTO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Siklus hidup isActive mengaktifkan dan melepas kamera dengan bersih',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService();

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: false, cameraService: fakeCamera)),
    );
    await tester.pump();

    expect(fakeCamera.initializeCount, 0);
    expect(find.byKey(const Key('fake_camera_preview')), findsNothing);

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();

    expect(fakeCamera.initializeCount, 1);
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: false, cameraService: fakeCamera)),
    );
    await tester.pump();

    expect(fakeCamera.disposeCount, greaterThanOrEqualTo(1));
    expect(find.byKey(const Key('fake_camera_preview')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tombol AMBIL FOTO memotret, masuk ke PreviewScreen, dan menyalakan kamera lagi saat kembali',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService();

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();

    expect(fakeCamera.initializeCount, 1);

    final shutterFinder = find.byKey(const Key('capture_shutter_button'));
    await tester.ensureVisible(shutterFinder);
    await tester.tap(shutterFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(fakeCamera.takePictureCount, 1);
    expect(fakeCamera.disposeCount, greaterThanOrEqualTo(1));
    expect(find.byType(PreviewScreen), findsOneWidget);

    await tester.tap(find.text('PILIH FOTO LAIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.byType(PreviewScreen), findsNothing);
    expect(fakeCamera.initializeCount, 2);
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tombol flash dan ketuk fokus pada pratinjau kamera berfungsi',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService();

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();

    expect(find.byIcon(Icons.flash_off_rounded), findsOneWidget);
    await tester.tap(find.byKey(const Key('capture_flash_button')));
    await tester.pump();

    expect(fakeCamera.toggleFlashCount, 1);
    expect(find.byIcon(Icons.flash_on_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('fake_camera_preview')));
    await tester.pump();

    expect(fakeCamera.lastFocusPoint, isNotNull);
    expect(fakeCamera.lastFocusPoint!.dx, inInclusiveRange(0.0, 1.0));
    expect(fakeCamera.lastFocusPoint!.dy, inInclusiveRange(0.0, 1.0));

    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tombol UNGGAH FOTO lebih ringkas dari tombol utama dan membuka PreviewScreen',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService();
    var galleryCalled = false;

    await tester.pumpWidget(
      wrapWithApp(
        CaptureScreen(
          isActive: true,
          cameraService: fakeCamera,
          onPickGallery: () async {
            galleryCalled = true;
            return '/tmp/gallery_meat.jpg';
          },
        ),
      ),
    );
    await tester.pump();

    final shutterSize =
        tester.getSize(find.byKey(const Key('capture_shutter_button')));
    final gallerySize =
        tester.getSize(find.byKey(const Key('capture_gallery_button')));

    expect(gallerySize.width, lessThan(shutterSize.width));
    expect(gallerySize.height, lessThan(shutterSize.height));

    final galleryFinder = find.byKey(const Key('capture_gallery_button'));
    await tester.ensureVisible(galleryFinder);
    await tester.tap(galleryFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(galleryCalled, isTrue);
    expect(find.byType(PreviewScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Menampilkan tombol izin saat akses kamera ditolak dan ditolak permanen',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final deniedCamera = _FakeCaptureCameraService(
      permissionState: CaptureCameraPermissionState.denied,
      requestPermissionResult: CaptureCameraPermissionState.denied,
    );

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: deniedCamera)),
    );
    await tester.pump();

    expect(find.text('IZINKAN KAMERA'), findsOneWidget);
    expect(deniedCamera.initializeCount, 0);

    deniedCamera.requestPermissionResult = CaptureCameraPermissionState.granted;
    await tester.tap(find.text('IZINKAN KAMERA'));
    await tester.pump();

    expect(deniedCamera.requestPermissionCount, 2);
    expect(deniedCamera.initializeCount, 1);
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);

    final permanentCamera = _FakeCaptureCameraService(
      permissionState: CaptureCameraPermissionState.permanentlyDenied,
    );
    await tester.pumpWidget(
      wrapWithApp(
        CaptureScreen(
          key: const ValueKey('permanent_camera'),
          isActive: true,
          cameraService: permanentCamera,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('BUKA PENGATURAN'), findsOneWidget);
    await tester.tap(find.text('BUKA PENGATURAN'));
    await tester.pump();

    expect(permanentCamera.openSettingsCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Menampilkan COBA LAGI dan fallback kamera saat pratinjau gagal',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final failingCamera = _FakeCaptureCameraService(shouldThrowOnInit: true);
    var fallbackCalled = false;

    await tester.pumpWidget(
      wrapWithApp(
        CaptureScreen(
          isActive: true,
          cameraService: failingCamera,
          onFallbackCamera: () async {
            fallbackCalled = true;
            return '/tmp/fallback_meat.jpg';
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(find.text('COBA LAGI'), findsOneWidget);
    expect(failingCamera.initializeCount, 2);
    expect(tester.takeException(), isNull);

    final shutterFinder = find.byKey(const Key('capture_shutter_button'));
    await tester.ensureVisible(shutterFinder);
    await tester.tap(shutterFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(fallbackCalled, isTrue);
    expect(find.byType(PreviewScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppLifecycleState.resumed tidak memicu inisialisasi ganda saat kamera initializing/ready',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final initCompleter = Completer<void>();
    final fakeCamera = _FakeCaptureCameraService(initCompleter: initCompleter);

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();

    expect(fakeCamera.initializeCount, 1);

    // Simulasikan resumed saat kamera masih initializing (mis. setelah dialog izin).
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(fakeCamera.initializeCount, 1);

    initCompleter.complete();
    await tester.pump();
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);

    // Simulasikan resumed saat kamera sudah ready.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(fakeCamera.initializeCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kamera mencoba inisialisasi ulang otomatis saat percobaan pertama gagal sementara',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService(failInitCount: 1);

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();
    expect(fakeCamera.initializeCount, 1);

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(fakeCamera.initializeCount, 2);
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);
    expect(find.text('KAMERA AKTIF'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Preview kamera dilepas dari tree sebelum disposeController selesai saat memotret',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final disposeCompleter = Completer<void>();
    final fakeCamera =
        _FakeCaptureCameraService(disposeCompleter: disposeCompleter);

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);

    final shutterFinder = find.byKey(const Key('capture_shutter_button'));
    await tester.ensureVisible(shutterFinder);
    await tester.tap(shutterFinder);
    await tester.pump();

    // Saat disposeController belum selesai, preview harus sudah di-unmount agar tidak melempar Disposed CameraController.
    expect(disposeCompleter.isCompleted, isFalse);
    expect(find.byKey(const Key('fake_camera_preview')), findsNothing);
    expect(tester.takeException(), isNull);

    disposeCompleter.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.byType(PreviewScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tombol flash tidak bertabrakan dengan bracket kuning kanan atas',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService();

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();

    final flashRect =
        tester.getRect(find.byKey(const Key('capture_flash_button')));
    final topRightBracketRect =
        tester.getRect(find.byKey(const Key('capture_bracket_top_right')));

    expect(flashRect.overlaps(topRightBracketRect), isFalse);
    expect(flashRect.top, greaterThan(topRightBracketRect.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tombol AMBIL FOTO nonaktif saat kamera masih initializing dan tidak memicu fallback kamera',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final initCompleter = Completer<void>();
    final fakeCamera = _FakeCaptureCameraService(initCompleter: initCompleter);
    var fallbackCalled = false;

    await tester.pumpWidget(
      wrapWithApp(
        CaptureScreen(
          isActive: true,
          cameraService: fakeCamera,
          onFallbackCamera: () async {
            fallbackCalled = true;
            return '/tmp/fallback.jpg';
          },
        ),
      ),
    );
    await tester.pump();

    expect(fakeCamera.initializeCount, 1);

    final shutterFinder = find.byKey(const Key('capture_shutter_button'));
    await tester.ensureVisible(shutterFinder);
    await tester.tap(shutterFinder, warnIfMissed: false);
    await tester.pump();

    expect(fallbackCalled, isFalse);
    expect(find.byType(PreviewScreen), findsNothing);

    initCompleter.complete();
    await tester.pump();
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kamera tidak menyala kembali di balik layar saat PreviewScreen melakukan pushReplacement',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeCamera = _FakeCaptureCameraService();

    await tester.pumpWidget(
      wrapWithApp(CaptureScreen(isActive: true, cameraService: fakeCamera)),
    );
    await tester.pump();
    expect(fakeCamera.initializeCount, 1);

    final shutterFinder = find.byKey(const Key('capture_shutter_button'));
    await tester.ensureVisible(shutterFinder);
    await tester.tap(shutterFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.byType(PreviewScreen), findsOneWidget);
    expect(fakeCamera.initializeCount, 1);

    // Simulasikan ResultScreen menggantikan PreviewScreen (pushReplacement).
    final previewContext = tester.element(find.byType(PreviewScreen));
    unawaited(
      Navigator.of(previewContext).pushReplacement(
        MaterialPageRoute(
          builder: (resultContext) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(resultContext).pop(),
              child: const Text('TUTUP HASIL'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    // Saat berada di layar Hasil, kamera TIDAK boleh menyala ulang diam-diam.
    expect(find.text('TUTUP HASIL'), findsOneWidget);
    expect(fakeCamera.initializeCount, 1);

    // Saat layar Hasil ditutup kembali ke CaptureScreen, kamera baru menyala ulang.
    await tester.tap(find.text('TUTUP HASIL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(fakeCamera.initializeCount, 2);
    expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
