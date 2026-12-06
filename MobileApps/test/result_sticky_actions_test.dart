import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';
import 'package:meatfresh_ai/presentation/result/result_screen.dart';
import 'package:meatfresh_ai/presentation/result/widgets/result_action_bar.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';

const double _viewportHeight = 800;
const double _viewportWidth = 360;

ClassificationResult _freshResult() => ClassificationResult(
  id: 42,
  imagePath: '/nonexistent/sample.jpg',
  meatType: 'Daging Sapi',
  result: 'fresh',
  confidence: 0.94,
  createdAt: DateTime(2026, 12, 6, 10, 30),
  modelType: PredictionModelType.svm,
  probabilities: const {
    'fresh': 0.94,
    'half_fresh': 0.04,
    'spoiled': 0.02,
  },
  segmentationFallback: true,
);

ClassificationResult _nonMeatResult({String? reason}) => ClassificationResult(
  imagePath: '/nonexistent/meja.jpg',
  result: 'non_meat',
  confidence: 0.0,
  createdAt: DateTime(2026, 12, 6, 20, 30),
  modelType: PredictionModelType.svm,
  isMeat: false,
  rejectionReason:
      reason ?? 'Objek daging tidak terdeteksi pada gambar.',
);

void setNarrowPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(_viewportWidth, _viewportHeight);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Memastikan tombol aksi lengket benar-benar terlihat & bisa diketuk tanpa
/// menggulir konten di atasnya.
void expectStickyButtonVisible(WidgetTester tester, String label) {
  final finder = find.text(label);
  expect(finder, findsOneWidget, reason: 'tombol $label tidak dirender');

  final rect = tester.getRect(finder);
  expect(rect.top, greaterThanOrEqualTo(0.0));
  expect(
    rect.bottom,
    lessThanOrEqualTo(_viewportHeight),
    reason: 'tombol $label keluar dari viewport 360x800',
  );

  // Tombol harus berada di luar area yang dapat digulir.
  expect(
    find.descendant(
      of: find.byType(SingleChildScrollView).first,
      matching: find.text(label),
    ),
    findsNothing,
    reason: 'tombol $label masih berada di dalam area scroll',
  );

  // Bisa diketuk langsung tanpa menggulir.
  expect(
    finder.hitTestable(),
    findsOneWidget,
    reason: 'tombol $label tidak dapat diketuk tanpa menggulir',
  );
}

void expectStickyBarAnchored(WidgetTester tester) {
  final barFinder = find.byKey(ResultActionBar.actionBarKey);
  expect(barFinder, findsOneWidget);

  final barRect = tester.getRect(barFinder);
  expect(barRect.bottom, closeTo(_viewportHeight, 0.5));

  final scrollRect = tester.getRect(find.byType(SingleChildScrollView).first);
  expect(
    scrollRect.bottom,
    lessThanOrEqualTo(barRect.top + 0.5),
    reason: 'area scroll tidak boleh menutupi bar aksi lengket',
  );
}

void main() {
  testWidgets(
    'ResultScreen segar: SELESAI & PINDAI LAGI lengket di bawah tanpa menggulir',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ResultScreen(result: _freshResult()),
        ),
      );
      await tester.pumpAndSettle();

      expectStickyBarAnchored(tester);
      expectStickyButtonVisible(tester, 'SELESAI');
      expectStickyButtonVisible(tester, 'PINDAI LAGI');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ResultScreen non-daging: AMBIL ULANG FOTO & SELESAI lengket tanpa menggulir',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ResultScreen(result: _nonMeatResult()),
        ),
      );
      await tester.pumpAndSettle();

      expectStickyBarAnchored(tester);
      expectStickyButtonVisible(tester, 'AMBIL ULANG FOTO');
      expectStickyButtonVisible(tester, 'SELESAI');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Teks penolakan panjang tetap tanpa overflow & aksi bawah tetap terlihat',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ResultScreen(
            result: _nonMeatResult(
              reason: 'Objek pada gambar tidak terdeteksi sebagai daging. '
                  'Arahkan kamera lebih dekat ke permukaan daging dengan '
                  'pencahayaan terang dan merata, lalu ambil ulang foto. ' *
                  4,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expectStickyBarAnchored(tester);
      expectStickyButtonVisible(tester, 'AMBIL ULANG FOTO');
      expectStickyButtonVisible(tester, 'SELESAI');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Konten di atas bar tetap dapat digulir penuh sementara aksi bawah tetap diam',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ResultScreen(result: _freshResult()),
        ),
      );
      await tester.pumpAndSettle();

      final barTopBefore = tester
          .getRect(find.byKey(ResultActionBar.actionBarKey))
          .top;

      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      // Bar aksi tidak ikut tergulir.
      expect(
        tester.getRect(find.byKey(ResultActionBar.actionBarKey)).top,
        closeTo(barTopBefore, 0.5),
      );
      expectStickyButtonVisible(tester, 'SELESAI');
      expectStickyButtonVisible(tester, 'PINDAI LAGI');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Mode riwayat (tanpa onScanAgain) tetap menampilkan aksi lengket & SELESAI kembali ke root',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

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
                        builder: (_) => ResultScreen(result: _freshResult()),
                      ),
                    );
                  },
                  child: const Text('DETAIL RIWAYAT'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('DETAIL RIWAYAT'));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);
      expectStickyButtonVisible(tester, 'SELESAI');

      await tester.tap(find.text('SELESAI'));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsNothing);
      expect(find.text('DETAIL RIWAYAT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tombol PINDAI LAGI lengket memanggil onScanAgain tanpa menggulir',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      var called = 0;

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
                          result: _freshResult(),
                          onScanAgain: () => called++,
                        ),
                      ),
                    );
                  },
                  child: const Text('BUKA HASIL'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('BUKA HASIL'));
      await tester.pumpAndSettle();

      expectStickyButtonVisible(tester, 'PINDAI LAGI');
      await tester.tap(find.text('PINDAI LAGI'));
      await tester.pumpAndSettle();

      expect(called, 1);
      expect(find.byType(ResultScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
