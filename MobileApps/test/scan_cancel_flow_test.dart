import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/cancellation.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';
import 'package:meatfresh_ai/domain/models/prediction_output.dart';
import 'package:meatfresh_ai/domain/repositories/classification_repository.dart';
import 'package:meatfresh_ai/domain/repositories/image_storage_repository.dart';
import 'package:meatfresh_ai/domain/repositories/meat_classifier_repository.dart';
import 'package:meatfresh_ai/domain/repositories/server_health_repository.dart';
import 'package:meatfresh_ai/domain/usecases/analyze_meat_usecase.dart';
import 'package:meatfresh_ai/presentation/capture/scan_flow_helper.dart';
import 'package:meatfresh_ai/presentation/preview/preview_screen.dart';
import 'package:meatfresh_ai/presentation/preview/widgets/meat_type_selector.dart';
import 'package:meatfresh_ai/presentation/providers/history_provider.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/result/result_screen.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/loading_overlay.dart';
import 'package:provider/provider.dart';

class _CancellableFakeClassifierRepository implements MeatClassifierRepository {
  @override
  Future<({PredictionOutput? output, Failure? failure})> classify({
    required String imagePath,
    PredictionModelType modelType = PredictionModelType.svm,
    String? meatType,
    CancellationSignal? cancellation,
  }) async {
    if (cancellation != null) {
      await cancellation.whenCancelled;
    }
    return (output: null, failure: const CancelledFailure());
  }
}

class _OfflineFakeClassifierRepository implements MeatClassifierRepository {
  int classifyCalls = 0;
  Completer<void>? pendingGate;

  @override
  Future<({PredictionOutput? output, Failure? failure})> classify({
    required String imagePath,
    PredictionModelType modelType = PredictionModelType.svm,
    String? meatType,
    CancellationSignal? cancellation,
  }) async {
    classifyCalls++;
    if (pendingGate != null) {
      await Future.any([
        pendingGate!.future,
        if (cancellation != null) cancellation.whenCancelled,
      ]);
      if (cancellation?.isCancelled ?? false) {
        return (output: null, failure: const CancelledFailure());
      }
    }
    return (
      output: null,
      failure: const NetworkFailure(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      ),
    );
  }
}

class _CountingClassificationRepository implements ClassificationRepository {
  int saveCalls = 0;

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
  ) async {
    saveCalls++;
    return (result: result, failure: null);
  }
}

class _CountingImageStorageRepository implements ImageStorageRepository {
  int saveCalls = 0;

  @override
  Future<void> deleteScanImage(String imagePath) async {}

  @override
  Future<({Failure? failure, String? path})> saveScanImage(
    String sourcePath,
  ) async {
    saveCalls++;
    return (path: '/stored/image.jpg', failure: null);
  }
}

class _FakeServerHealthRepository implements ServerHealthRepository {
  Failure? failureToReturn;
  int checkCalls = 0;

  @override
  Future<({Failure? failure, int? latencyMs})> checkHealth() async {
    checkCalls++;
    return (failure: failureToReturn, latencyMs: 12);
  }
}

class _UnwindRaceFakeClassifierRepository implements MeatClassifierRepository {
  final List<Completer<({PredictionOutput? output, Failure? failure})>>
  completers = [];

  @override
  Future<({PredictionOutput? output, Failure? failure})> classify({
    required String imagePath,
    PredictionModelType modelType = PredictionModelType.svm,
    String? meatType,
    CancellationSignal? cancellation,
  }) {
    final completer =
        Completer<({PredictionOutput? output, Failure? failure})>();
    completers.add(completer);
    return completer.future;
  }
}

void main() {
  testWidgets(
    'PreviewScreen memilih jenis daging merah secara opsional pada 360x640',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: _CountingImageStorageRepository(),
          classifierRepository: _OfflineFakeClassifierRepository(),
          classificationRepository: _CountingClassificationRepository(),
        ),
      )..selectImage('/nonexistent/preview.jpg');
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: scanProvider,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: PreviewScreen(
              imagePath: '/nonexistent/preview.jpg',
              onAnalyze: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Banner tips cahaya sudah dihapus dari PreviewScreen.
      expect(find.textContaining('Gunakan cahaya alami'), findsNothing);
      expect(scanProvider.selectedMeatType, isNull);
      // Opsi daging merah hanya muncul lewat dropdown bottom sheet.
      expect(find.byKey(kMeatTypeSelectorKey), findsOneWidget);
      expect(find.text(kMeatTypePlaceholder), findsOneWidget);
      expect(find.text('Ayam'), findsNothing);

      await tester.tap(find.byKey(kMeatTypeSelectorKey));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Jenis Daging Merah'), findsOneWidget);
      expect(find.text('Daging Sapi'), findsOneWidget);
      expect(find.text('Daging Kambing'), findsOneWidget);
      expect(find.text('Daging Domba'), findsOneWidget);
      expect(find.text('Daging Babi'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);
      expect(find.text('Ayam'), findsNothing);

      await tester.tap(find.byKey(meatTypeOptionKey('Daging Kambing')));
      await tester.pumpAndSettle();
      expect(scanProvider.selectedMeatType, 'Daging Kambing');

      // Tombol `×` pada trigger membatalkan pilihan (null).
      await tester.tap(find.byKey(kMeatTypeClearKey));
      await tester.pumpAndSettle();
      expect(scanProvider.selectedMeatType, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  tearDown(() {
    AppLoadingOverlay.hide();
  });

  Widget buildHarness({
    required ScanProvider scanProvider,
    required HistoryProvider historyProvider,
    ServerHealthRepository? serverHealthRepository,
    Future<bool> Function()? checkConnection,
  }) {
    return MultiProvider(
      providers: [
        if (serverHealthRepository != null)
          Provider<ServerHealthRepository>.value(value: serverHealthRepository),
        ChangeNotifierProvider.value(value: scanProvider),
        ChangeNotifierProvider.value(value: historyProvider),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => openMeatPreviewAndAnalyze(
                  ctx,
                  '/nonexistent/sample.jpg',
                  checkConnection: checkConnection,
                ),
                child: const Text('BUKA'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'Tombol Back saat analisis berlangsung membatalkan request dan tetap di PreviewScreen',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final classificationRepo = _CountingClassificationRepository();
      final imageStorageRepo = _CountingImageStorageRepository();
      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: imageStorageRepo,
          classifierRepository: _CancellableFakeClassifierRepository(),
          classificationRepository: classificationRepo,
        ),
      );
      final historyProvider = HistoryProvider(repository: classificationRepo);

      await tester.pumpWidget(
        buildHarness(
          scanProvider: scanProvider,
          historyProvider: historyProvider,
        ),
      );
      await tester.tap(find.text('BUKA'));
      await tester.pumpAndSettle();

      expect(find.byType(PreviewScreen), findsOneWidget);

      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();

      expect(
        find.byKey(const Key('loading_overlay_cancel_button')),
        findsOneWidget,
      );
      expect(scanProvider.isProcessing, isTrue);
      expect(AppLoadingOverlay.isShowing, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump();

      expect(find.byType(PreviewScreen), findsOneWidget);
      expect(scanProvider.scanState, ScanState.imageSelected);
      expect(AppLoadingOverlay.isShowing, isFalse);
      expect(classificationRepo.saveCalls, 0);
      expect(imageStorageRepo.saveCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tombol BATALKAN di AppLoadingOverlay membatalkan analisis tanpa menulis storage/DB',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final classificationRepo = _CountingClassificationRepository();
      final imageStorageRepo = _CountingImageStorageRepository();
      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: imageStorageRepo,
          classifierRepository: _CancellableFakeClassifierRepository(),
          classificationRepository: classificationRepo,
        ),
      );
      final historyProvider = HistoryProvider(repository: classificationRepo);

      await tester.pumpWidget(
        buildHarness(
          scanProvider: scanProvider,
          historyProvider: historyProvider,
        ),
      );
      await tester.tap(find.text('BUKA'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();

      final cancelBtn = find.byKey(const Key('loading_overlay_cancel_button'));
      expect(cancelBtn, findsOneWidget);
      expect(AppLoadingOverlay.isShowing, isTrue);

      await tester.tap(cancelBtn);
      await tester.pump();
      await tester.pump();

      expect(find.byType(PreviewScreen), findsOneWidget);
      expect(scanProvider.scanState, ScanState.imageSelected);
      expect(AppLoadingOverlay.isShowing, isFalse);
      expect(classificationRepo.saveCalls, 0);
      expect(imageStorageRepo.saveCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Offline dan spam tap ANALISIS hanya memicu 1 request, menutup overlay, dan tidak menumpuk SnackBar',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final classificationRepo = _CountingClassificationRepository();
      final imageStorageRepo = _CountingImageStorageRepository();
      final offlineClassifier = _OfflineFakeClassifierRepository()
        ..pendingGate = Completer<void>();
      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: imageStorageRepo,
          classifierRepository: offlineClassifier,
          classificationRepository: classificationRepo,
        ),
      );
      final historyProvider = HistoryProvider(repository: classificationRepo);

      await tester.pumpWidget(
        buildHarness(
          scanProvider: scanProvider,
          historyProvider: historyProvider,
        ),
      );
      await tester.tap(find.text('BUKA'));
      await tester.pumpAndSettle();

      // Tap cepat berkali-kali saat request pertama masih berjalan
      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();
      await tester.tap(find.text('ANALISIS DAGING'), warnIfMissed: false);
      await tester.tap(find.text('ANALISIS DAGING'), warnIfMissed: false);
      await tester.pump();

      expect(offlineClassifier.classifyCalls, 1);
      expect(AppLoadingOverlay.isShowing, isTrue);

      // Selesaikan request sebagai kegagalan jaringan (offline)
      offlineClassifier.pendingGate!.complete();
      await tester.pumpAndSettle();

      expect(AppLoadingOverlay.isShowing, isFalse);
      expect(scanProvider.scanState, ScanState.error);
      expect(find.byType(SnackBar), findsOneWidget);
      final errorMsgFinder = find.text(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
      expect(errorMsgFinder, findsOneWidget);
      final snackBarTextRect = tester.getRect(errorMsgFinder);
      final analyzeBtnRect = tester.getRect(find.text('ANALISIS DAGING'));
      expect(snackBarTextRect.bottom, lessThan(analyzeBtnRect.top));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Saat tidak ada internet, card MENGANALISIS tidak tampil dan hanya SnackBar atas yang muncul',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final classificationRepo = _CountingClassificationRepository();
      final imageStorageRepo = _CountingImageStorageRepository();
      final offlineClassifier = _OfflineFakeClassifierRepository();
      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: imageStorageRepo,
          classifierRepository: offlineClassifier,
          classificationRepository: classificationRepo,
        ),
      );
      final historyProvider = HistoryProvider(repository: classificationRepo);

      await tester.pumpWidget(
        buildHarness(
          scanProvider: scanProvider,
          historyProvider: historyProvider,
          checkConnection: () async => false,
        ),
      );
      await tester.tap(find.text('BUKA'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(AppLoadingOverlay.isShowing, isFalse);
      expect(find.textContaining('MENGANALISIS'), findsNothing);
      expect(offlineClassifier.classifyCalls, 0);
      expect(find.byType(SnackBar), findsOneWidget);
      final noNetFinder = find.text(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
      expect(noNetFinder, findsOneWidget);

      final snackBarTextRect = tester.getRect(noNetFinder);
      final analyzeBtnRect = tester.getRect(find.text('ANALISIS DAGING'));
      expect(snackBarTextRect.bottom, lessThan(analyzeBtnRect.top));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Batal lalu langsung analisis ulang: unwind request ke-1 tidak menutup overlay request ke-2 maupun memicu SnackBar palsu',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final classificationRepo = _CountingClassificationRepository();
      final imageStorageRepo = _CountingImageStorageRepository();
      final raceClassifier = _UnwindRaceFakeClassifierRepository();
      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: imageStorageRepo,
          classifierRepository: raceClassifier,
          classificationRepository: classificationRepo,
        ),
      );
      final historyProvider = HistoryProvider(repository: classificationRepo);

      await tester.pumpWidget(
        buildHarness(
          scanProvider: scanProvider,
          historyProvider: historyProvider,
          checkConnection: () async => true,
        ),
      );
      await tester.tap(find.text('BUKA'));
      await tester.pumpAndSettle();

      // Request ke-1 dimulai lalu langsung dibatalkan sebelum network selesai unwind.
      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();
      expect(raceClassifier.completers.length, 1);
      expect(AppLoadingOverlay.isShowing, isTrue);

      await tester.tap(find.byKey(const Key('loading_overlay_cancel_button')));
      await tester.pump();
      expect(AppLoadingOverlay.isShowing, isFalse);

      // User segera mengetuk ANALISIS lagi (request ke-2) sebelum request ke-1 selesai unwind.
      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();
      expect(raceClassifier.completers.length, 2);
      expect(AppLoadingOverlay.isShowing, isTrue);

      // Request ke-1 akhirnya selesai dengan error jaringan setelah request ke-2 berjalan.
      raceClassifier.completers[0].complete((
        output: null,
        failure: const NetworkFailure('Koneksi terputus terlambat.'),
      ));
      await tester.pump();

      // Overlay request ke-2 HARUS tetap tampil dan tidak ada SnackBar error palsu.
      expect(AppLoadingOverlay.isShowing, isTrue);
      expect(find.byType(SnackBar), findsNothing);
      expect(scanProvider.isProcessing, isTrue);

      // Request ke-2 sukses -> menuju ResultScreen tanpa error.
      raceClassifier.completers[1].complete((
        output: const PredictionOutput(
          label: 'fresh',
          confidence: 0.92,
          modelType: PredictionModelType.svm,
        ),
        failure: null,
      ));
      await tester.pumpAndSettle();

      expect(AppLoadingOverlay.isShowing, isFalse);
      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'startMeatAnalysis membaca ServerHealthRepository dari Provider saat checkConnection tidak diberikan',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final classificationRepo = _CountingClassificationRepository();
      final imageStorageRepo = _CountingImageStorageRepository();
      final offlineClassifier = _OfflineFakeClassifierRepository();
      final healthRepo = _FakeServerHealthRepository()
        ..failureToReturn = const NetworkFailure('Server tidak terjangkau.');
      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: imageStorageRepo,
          classifierRepository: offlineClassifier,
          classificationRepository: classificationRepo,
        ),
      );
      final historyProvider = HistoryProvider(repository: classificationRepo);

      await tester.pumpWidget(
        buildHarness(
          scanProvider: scanProvider,
          historyProvider: historyProvider,
          serverHealthRepository: healthRepo,
        ),
      );
      await tester.tap(find.text('BUKA'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(healthRepo.checkCalls, 1);
      expect(offlineClassifier.classifyCalls, 0);
      expect(AppLoadingOverlay.isShowing, isFalse);
      expect(
        find.text(
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tombol ANALISIS menampilkan spinner dan MEMERIKSA KONEKSI... selama pre-check koneksi berlangsung',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final classificationRepo = _CountingClassificationRepository();
      final imageStorageRepo = _CountingImageStorageRepository();
      final raceClassifier = _UnwindRaceFakeClassifierRepository();
      final connectionGate = Completer<bool>();
      final scanProvider = ScanProvider(
        analyzeMeatUseCase: AnalyzeMeatUseCase(
          imageStorageRepository: imageStorageRepo,
          classifierRepository: raceClassifier,
          classificationRepository: classificationRepo,
        ),
      );
      final historyProvider = HistoryProvider(repository: classificationRepo);

      await tester.pumpWidget(
        buildHarness(
          scanProvider: scanProvider,
          historyProvider: historyProvider,
          checkConnection: () => connectionGate.future,
        ),
      );
      await tester.tap(find.text('BUKA'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ANALISIS DAGING'));
      await tester.pump();

      expect(find.text('MEMERIKSA KONEKSI...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(AppLoadingOverlay.isShowing, isFalse);

      connectionGate.complete(true);
      await tester.pump();

      expect(find.text('MEMERIKSA KONEKSI...'), findsNothing);
      expect(AppLoadingOverlay.isShowing, isTrue);

      raceClassifier.completers.first.complete((
        output: null,
        failure: const CancelledFailure(),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
