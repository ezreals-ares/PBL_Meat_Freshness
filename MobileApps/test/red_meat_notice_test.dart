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
import 'package:meatfresh_ai/presentation/home/home_screen.dart';
import 'package:meatfresh_ai/presentation/preview/preview_screen.dart';
import 'package:meatfresh_ai/presentation/preview/widgets/meat_type_selector.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';
import 'package:meatfresh_ai/presentation/settings/settings_screen.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/guide_and_about_cards.dart';
import 'package:meatfresh_ai/presentation/widgets/red_meat_notice.dart';
import 'package:provider/provider.dart';

class _StubClassifierRepository implements MeatClassifierRepository {
  @override
  Future<({PredictionOutput? output, Failure? failure})> classify({
    required String imagePath,
    PredictionModelType modelType = PredictionModelType.svm,
    String? meatType,
    CancellationSignal? cancellation,
  }) async => (
    output: const PredictionOutput(
      label: 'fresh',
      confidence: 0.9,
      modelType: PredictionModelType.svm,
    ),
    failure: null,
  );
}

class _StubImageStorageRepository implements ImageStorageRepository {
  @override
  Future<({String? path, Failure? failure})> saveScanImage(
    String sourcePath,
  ) async => (path: sourcePath, failure: null);

  @override
  Future<void> deleteScanImage(String imagePath) async {}
}

class _StubClassificationRepository implements ClassificationRepository {
  @override
  Future<({ClassificationResult? result, Failure? failure})> save(
    ClassificationResult result,
  ) async => (result: result, failure: null);

  @override
  Future<({List<ClassificationResult> results, Failure? failure})>
  getAll() async => (results: const <ClassificationResult>[], failure: null);

  @override
  Future<Failure?> delete(int id) async => null;

  @override
  Future<Failure?> deleteAll() async => null;
}

ScanProvider _buildScanProvider() {
  return ScanProvider(
    analyzeMeatUseCase: AnalyzeMeatUseCase(
      imageStorageRepository: _StubImageStorageRepository(),
      classifierRepository: _StubClassifierRepository(),
      classificationRepository: _StubClassificationRepository(),
    ),
  )..selectImage('/nonexistent/preview.jpg');
}

void setNarrowPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Info khusus daging merah (red meat only)', () {
    testWidgets(
      'HomeScreen tidak lagi menampilkan banner khusus daging merah pada 360x800',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        await tester.pumpWidget(
          MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
        );
        await tester.pumpAndSettle();

        // Banner RedMeatNoticeCard & kartu MeatFresh AI sudah dihapus dari
        // seksi Panduan & Keamanan Beranda.
        expect(find.byType(RedMeatNoticeCard), findsNothing);
        expect(find.byKey(kHomeRedMeatNoticeKey), findsNothing);
        expect(find.byKey(kSettingsRedMeatNoticeKey), findsNothing);
        expect(find.text(kRedMeatScopeTitle), findsNothing);
        expect(find.text(kRedMeatScopeMessage), findsNothing);

        // Panduan foto tetap mengedukasi cakupan khusus daging merah.
        await tester.scrollUntilVisible(
          find.byType(PhotoGuideCard),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('bukan unggas seperti ayam atau bebek'),
          findsOneWidget,
        );
        expect(find.text('Disclaimer Keamanan Pangan'), findsOneWidget);

        // Seluruh konten Beranda dapat digulir tanpa overflow.
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Beranda & Pengaturan sama-sama tidak menampilkan banner khusus daging merah',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        await tester.pumpWidget(
          MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
        );
        await tester.pumpAndSettle();

        // Banner tidak lagi dirender di Beranda.
        expect(find.byType(RedMeatNoticeCard), findsNothing);
        expect(find.byKey(kHomeRedMeatNoticeKey), findsNothing);

        await tester.tap(find.byTooltip('Pengaturan'));
        await tester.pumpAndSettle();

        // Di atas rute Pengaturan pun banner tidak dirender; Beranda tetap di
        // belakang rute sehingga dicek termasuk widget offstage.
        expect(
          find.byType(RedMeatNoticeCard, skipOffstage: false),
          findsNothing,
        );
        expect(
          find.byKey(kSettingsRedMeatNoticeKey, skipOffstage: false),
          findsNothing,
        );
        expect(
          find.byKey(kHomeRedMeatNoticeKey, skipOffstage: false),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('PreviewScreen menampilkan catatan khusus daging merah', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: _buildScanProvider(),
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const PreviewScreen(
              imagePath: '/nonexistent/preview.jpg',
              onAnalyze: _noop,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(kRedMeatHelperNote), findsOneWidget);
      expect(find.textContaining('bukan unggas'), findsOneWidget);
      // Banner tips pencahayaan lama sudah dihapus.
      expect(find.textContaining('Gunakan cahaya alami'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'SettingsScreen tidak lagi menampilkan banner khusus daging merah pada 360x800',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: SettingsScreen(
              loadPermissions: () async =>
                  (cameraGranted: false, galleryGranted: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byType(AboutAppCard),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Banner "Khusus daging merah" sudah dihapus dari kartu MeatFresh AI.
        expect(find.byType(RedMeatNoticeCard), findsNothing);
        expect(find.byKey(kSettingsRedMeatNoticeKey), findsNothing);
        expect(find.text(kRedMeatScopeTitle), findsNothing);

        // Bagian atas kartu MeatFresh AI tetap tampil.
        expect(
          find.text('Versi 1.0.0 • Support Vector Machine (SVM)'),
          findsOneWidget,
        );
        expect(find.text('Disclaimer Keamanan Pangan'), findsOneWidget);

        // Panduan foto juga menyebut daging merah, bukan unggas.
        expect(
          find.textContaining('bukan unggas seperti ayam atau bebek'),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}

void _noop() {}
