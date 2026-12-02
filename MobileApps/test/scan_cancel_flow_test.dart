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
import 'package:meatfresh_ai/domain/usecases/analyze_meat_usecase.dart';
import 'package:meatfresh_ai/presentation/capture/scan_flow_helper.dart';
import 'package:meatfresh_ai/presentation/preview/preview_screen.dart';
import 'package:meatfresh_ai/presentation/providers/history_provider.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/loading_overlay.dart';
import 'package:provider/provider.dart';

class _CancellableFakeClassifierRepository
    implements MeatClassifierRepository {
  @override
  Future<({PredictionOutput? output, Failure? failure})> classify({
    required String imagePath,
    required PredictionModelType modelType,
    CancellationSignal? cancellation,
  }) async {
    if (cancellation != null) {
      await cancellation.whenCancelled;
    }
    return (output: null, failure: const CancelledFailure());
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

void main() {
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
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: scanProvider),
        ChangeNotifierProvider.value(value: historyProvider),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () =>
                    openMeatPreviewAndAnalyze(ctx, '/nonexistent/sample.jpg'),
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
      buildHarness(scanProvider: scanProvider, historyProvider: historyProvider),
    );
    await tester.tap(find.text('BUKA'));
    await tester.pumpAndSettle();

    expect(find.byType(PreviewScreen), findsOneWidget);

    await tester.tap(find.textContaining('ANALISIS ('));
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
  });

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
      buildHarness(scanProvider: scanProvider, historyProvider: historyProvider),
    );
    await tester.tap(find.text('BUKA'));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('ANALISIS ('));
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
  });
}
