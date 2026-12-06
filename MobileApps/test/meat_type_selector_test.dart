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
import 'package:meatfresh_ai/presentation/preview/preview_screen.dart';
import 'package:meatfresh_ai/presentation/preview/widgets/meat_type_selector.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _RecordingClassifierRepository implements MeatClassifierRepository {
  String? lastMeatType;
  String? lastImagePath;

  @override
  Future<({PredictionOutput? output, Failure? failure})> classify({
    required String imagePath,
    PredictionModelType modelType = PredictionModelType.svm,
    String? meatType,
    CancellationSignal? cancellation,
  }) async {
    lastImagePath = imagePath;
    lastMeatType = meatType;
    return (
      output: const PredictionOutput(
        label: 'fresh',
        confidence: 0.93,
        modelType: PredictionModelType.svm,
      ),
      failure: null,
    );
  }
}

class _StubImageStorageRepository implements ImageStorageRepository {
  @override
  Future<({String? path, Failure? failure})> saveScanImage(
    String sourcePath,
  ) async => (path: '/app_docs/scan_images/copied.jpg', failure: null);

  @override
  Future<void> deleteScanImage(String imagePath) async {}
}

class _StubClassificationRepository implements ClassificationRepository {
  ClassificationResult? lastSaved;

  @override
  Future<({ClassificationResult? result, Failure? failure})> save(
    ClassificationResult result,
  ) async {
    lastSaved = result.copyWith(id: 7);
    return (result: lastSaved, failure: null);
  }

  @override
  Future<({List<ClassificationResult> results, Failure? failure})>
  getAll() async => (results: const <ClassificationResult>[], failure: null);

  @override
  Future<Failure?> delete(int id) async => null;

  @override
  Future<Failure?> deleteAll() async => null;
}

ScanProvider _buildScanProvider({
  _RecordingClassifierRepository? classifier,
  _StubClassificationRepository? classificationRepository,
}) {
  final useCase = AnalyzeMeatUseCase(
    imageStorageRepository: _StubImageStorageRepository(),
    classifierRepository: classifier ?? _RecordingClassifierRepository(),
    classificationRepository:
        classificationRepository ?? _StubClassificationRepository(),
  );
  return ScanProvider(analyzeMeatUseCase: useCase);
}

Widget _buildPreview(ScanProvider scanProvider) {
  return ChangeNotifierProvider.value(
    value: scanProvider,
    child: MaterialApp(
      theme: buildAppTheme(),
      home: const PreviewScreen(
        imagePath: '/nonexistent/preview.jpg',
        onAnalyze: _noop,
      ),
    ),
  );
}

void _noop() {}

void setNarrowPhoneViewport(WidgetTester tester, {double height = 800}) {
  tester.view.physicalSize = Size(360, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> openPicker(WidgetTester tester) async {
  await tester.tap(find.byKey(kMeatTypeSelectorKey));
  await tester.pumpAndSettle();
}

void main() {
  group('MeatTypeSelector — dropdown mobile daging merah', () {
    testWidgets(
      'trigger ringkas tampil, opsi daging merah hanya di bottom sheet',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final scanProvider = _buildScanProvider()
          ..selectImage('/nonexistent/preview.jpg');

        await tester.pumpWidget(_buildPreview(scanProvider));
        await tester.pumpAndSettle();

        // Trigger dropdown ringkas + label & placeholder.
        expect(find.byKey(kMeatTypeSelectorKey), findsOneWidget);
        expect(find.text('Jenis Daging (Opsional)'), findsOneWidget);
        expect(find.text(kMeatTypePlaceholder), findsOneWidget);
        expect(find.byKey(kMeatTypeClearKey), findsNothing);
        expect(find.text(kRedMeatHelperNote), findsOneWidget);
        expect(find.byIcon(Icons.restaurant_rounded), findsNothing);
        expect(find.byIcon(Icons.edit_rounded), findsNothing);

        // Banner cahaya lama sudah dihapus dari PreviewScreen.
        expect(find.textContaining('Gunakan cahaya alami'), findsNothing);

        // Opsi tidak dirender sebagai chip di luar sheet.
        for (final label in kRedMeatTypeOptions) {
          expect(find.text(label), findsNothing);
        }
        expect(find.text(kCustomMeatTypeOption), findsNothing);
        expect(find.text('Ayam'), findsNothing);

        await openPicker(tester);

        // Bottom sheet berisi judul, subjudul, dan seluruh opsi.
        expect(find.byKey(kMeatTypeSheetKey), findsOneWidget);
        expect(find.text('Pilih Jenis Daging Merah'), findsOneWidget);
        expect(find.text(kMeatTypeSheetSubtitle), findsOneWidget);
        expect(kRedMeatTypeOptions, [
          'Daging Sapi',
          'Daging Kambing',
          'Daging Domba',
          'Daging Babi',
        ]);
        for (final label in kRedMeatTypeOptions) {
          expect(
            find.byKey(meatTypeOptionKey(label)),
            findsOneWidget,
            reason: 'opsi $label hilang dari bottom sheet',
          );
          expect(find.text(label), findsOneWidget);
        }
        expect(
          find.byKey(meatTypeOptionKey(kCustomMeatTypeOption)),
          findsOneWidget,
        );
        expect(find.text(kCustomMeatTypeOption), findsOneWidget);
        expect(find.text('Ayam'), findsNothing);
        expect(find.byIcon(Icons.restaurant_rounded), findsNothing);
        expect(find.byIcon(Icons.edit_rounded), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('memilih preset & tombol clear menyinkronkan ScanProvider', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      final scanProvider = _buildScanProvider()
        ..selectImage('/nonexistent/preview.jpg');

      await tester.pumpWidget(_buildPreview(scanProvider));
      await tester.pumpAndSettle();
      expect(scanProvider.selectedMeatType, isNull);

      for (final label in kRedMeatTypeOptions) {
        await openPicker(tester);
        await tester.tap(find.byKey(meatTypeOptionKey(label)));
        await tester.pumpAndSettle();

        expect(scanProvider.selectedMeatType, label);
        expect(find.byKey(kMeatTypeSheetKey), findsNothing);
        expect(find.text(label), findsOneWidget);
        expect(find.byKey(kMeatTypeClearKey), findsOneWidget);
      }

      // Tombol `×` mereset pilihan kembali ke placeholder.
      await tester.tap(find.byKey(kMeatTypeClearKey));
      await tester.pumpAndSettle();
      expect(scanProvider.selectedMeatType, isNull);
      expect(find.text(kMeatTypePlaceholder), findsOneWidget);
      expect(find.byKey(kMeatTypeClearKey), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'memilih Custom menampilkan TextField, trim nilai, dan reset lewat ×',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        final scanProvider = _buildScanProvider()
          ..selectImage('/nonexistent/preview.jpg');

        await tester.pumpWidget(_buildPreview(scanProvider));
        await tester.pumpAndSettle();

        await openPicker(tester);
        await tester.tap(find.byKey(meatTypeOptionKey(kCustomMeatTypeOption)));
        await tester.pumpAndSettle();

        final customField = find.byKey(kMeatTypeCustomFieldKey);
        expect(customField, findsOneWidget);
        expect(find.byKey(kMeatTypeSheetKey), findsNothing);
        // Custom dipilih namun belum ada teks -> tetap `null`.
        expect(scanProvider.selectedMeatType, isNull);
        // Kolom langsung fokus agar pengguna bisa mengetik.
        final field = tester.widget<TextField>(customField);
        expect(field.focusNode?.hasFocus, isTrue);

        await tester.enterText(customField, '  Daging Rusa  ');
        await tester.pump();
        expect(scanProvider.selectedMeatType, 'Daging Rusa');
        // Trigger menampilkan nilai yang sudah di-trim.
        expect(find.text('Daging Rusa'), findsOneWidget);

        // Teks kosong/spasi saja -> `null`, kolom tetap tampil.
        await tester.enterText(customField, '   ');
        await tester.pump();
        expect(scanProvider.selectedMeatType, isNull);
        expect(customField, findsOneWidget);

        await tester.enterText(customField, 'Daging Kerbau');
        await tester.pump();
        expect(scanProvider.selectedMeatType, 'Daging Kerbau');

        // Tombol `×` menutup mode Custom dan membersihkan nilai.
        await tester.tap(find.byKey(kMeatTypeClearKey));
        await tester.pumpAndSettle();
        expect(scanProvider.selectedMeatType, isNull);
        expect(find.byKey(kMeatTypeCustomFieldKey), findsNothing);
        expect(find.text(kMeatTypePlaceholder), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'tanpa overflow pada 360x800 saat Custom dipilih (termasuk keyboard)',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        tester.view.viewInsets = FakeViewPadding.zero;
        addTearDown(tester.view.resetViewInsets);

        final scanProvider = _buildScanProvider()
          ..selectImage('/nonexistent/preview.jpg');

        await tester.pumpWidget(_buildPreview(scanProvider));
        await tester.pumpAndSettle();

        await openPicker(tester);
        await tester.tap(find.byKey(meatTypeOptionKey(kCustomMeatTypeOption)));
        await tester.pumpAndSettle();
        expect(find.byKey(kMeatTypeCustomFieldKey), findsOneWidget);
        expect(find.text('ANALISIS DAGING'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Keyboard muncul (inset 300) saat pengguna mengetik nama daging.
        await tester.tap(find.byKey(kMeatTypeCustomFieldKey));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);

        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'nilai Custom mengalir ke AnalyzeMeatUseCase dan hasil tersimpan',
      () async {
        final classifier = _RecordingClassifierRepository();
        final classificationRepository = _StubClassificationRepository();
        final scanProvider =
            _buildScanProvider(
                classifier: classifier,
                classificationRepository: classificationRepository,
              )
              ..selectImage('/nonexistent/preview.jpg')
              ..selectMeatType('  Daging Rusa  ');

        expect(scanProvider.selectedMeatType, 'Daging Rusa');

        await scanProvider.analyzeImage();

        expect(scanProvider.scanState, ScanState.success);
        expect(classifier.lastMeatType, 'Daging Rusa');
        expect(scanProvider.currentResult?.meatType, 'Daging Rusa');
        expect(classificationRepository.lastSaved?.meatType, 'Daging Rusa');
      },
    );
  });
}
