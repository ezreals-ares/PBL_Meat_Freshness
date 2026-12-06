import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/cancellation.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/models/llm_advice.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';
import 'package:meatfresh_ai/domain/repositories/llm_advice_repository.dart';
import 'package:meatfresh_ai/presentation/result/widgets/ai_markdown_text.dart';
import 'package:meatfresh_ai/presentation/result/widgets/ask_ai_section.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _FakeLlmAdviceRepository implements LlmAdviceRepository {
  LlmAdvice? nextAdvice;
  Failure? failureToReturn;
  String? lastQuestion;
  CancellationSignal? lastCancellation;
  Completer<({LlmAdvice? advice, Failure? failure})>? pendingAdvice;
  int calls = 0;

  @override
  Future<({LlmAdvice? advice, Failure? failure})> getAdvice({
    required String label,
    required double confidence,
    String? meatType,
    String? question,
    CancellationSignal? cancellation,
  }) async {
    calls++;
    lastQuestion = question;
    lastCancellation = cancellation;
    if (pendingAdvice != null) return pendingAdvice!.future;
    if (failureToReturn != null) {
      return (advice: null, failure: failureToReturn);
    }
    return (
      advice:
          nextAdvice ??
          const LlmAdvice(
            status: 'success',
            label: 'fresh',
            model: 'gemini-2.5-flash',
            advice: 'Simpan daging segar pada suhu 0-4°C.',
          ),
      failure: null,
    );
  }
}

void main() {
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  final freshResult = ClassificationResult(
    id: 1,
    imagePath: '/nonexistent/meat.jpg',
    meatType: 'Daging Sapi',
    result: 'fresh',
    confidence: 0.95,
    createdAt: DateTime(2026, 11, 30, 9, 0),
    modelType: PredictionModelType.svm,
  );

  testWidgets(
    'AskAiCard membuka bottom sheet Gemini dan mendukung pertanyaan lanjutan',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakeRepo = _FakeLlmAdviceRepository();

      await tester.pumpWidget(
        Provider<LlmAdviceRepository>.value(
          value: fakeRepo,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AskAiCard(result: freshResult),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TANYA AI GEMINI'), findsOneWidget);
      expect(find.text('GEMINI'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('TANYA AI GEMINI'));
      await tester.pumpAndSettle();

      expect(find.text('KONSULTASI AI GEMINI'), findsOneWidget);
      expect(find.text('Simpan daging segar pada suhu 0-4°C.'), findsOneWidget);
      expect(find.textContaining('Model: gemini-2.5-flash'), findsOneWidget);
      expect(fakeRepo.calls, 1);

      // Ajukan pertanyaan lanjutan
      fakeRepo.nextAdvice = const LlmAdvice(
        status: 'success',
        label: 'fresh',
        model: 'gemini-2.5-flash',
        advice: 'Cocok dimasak menjadi rendang atau tumis.',
      );
      await tester.enterText(find.byType(TextField), 'Cocok dimasak apa?');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(fakeRepo.calls, 2);
      expect(fakeRepo.lastQuestion, 'Cocok dimasak apa?');
      expect(find.text('Cocok dimasak apa?'), findsOneWidget);
      expect(
        find.text('Cocok dimasak menjadi rendang atau tumis.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AskAiBottomSheet menampilkan safetyWarning untuk status spoiled',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakeRepo = _FakeLlmAdviceRepository()
        ..nextAdvice = const LlmAdvice(
          status: 'success',
          label: 'spoiled',
          model: 'gemini-2.5-flash',
          advice: 'Segera buang dalam kantong tertutup.',
          safetyWarning:
              'PERINGATAN: Daging berstatus BUSUK tidak aman dikonsumsi!',
        );

      final spoiledResult = freshResult.copyWith(result: 'spoiled');

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: AskAiBottomSheet(
              result: spoiledResult,
              adviceRepository: fakeRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('PERINGATAN: Daging berstatus BUSUK tidak aman dikonsumsi!'),
        findsOneWidget,
      );
      expect(find.text('Segera buang dalam kantong tertutup.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AskAiBottomSheet menampilkan pesan error dan tombol Coba Lagi bekerja',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakeRepo = _FakeLlmAdviceRepository()
        ..failureToReturn = const ServerFailure(
          'Layanan AI LLM Gemini belum dikonfigurasi.',
        );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: AskAiBottomSheet(
              result: freshResult,
              adviceRepository: fakeRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal Memuat Saran AI'), findsOneWidget);
      expect(
        find.text('Layanan AI LLM Gemini belum dikonfigurasi.'),
        findsOneWidget,
      );

      fakeRepo.failureToReturn = null;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Simpan daging segar pada suhu 0-4°C.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AskAiBottomSheet merender Markdown Gemini dengan rapi tanpa karakter ** mentah',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      const markdownResponse = '''
### **1. Penilaian Keamanan**
- **Status Aman:** Daging dalam kondisi *segar* dengan label `half_fresh`.
  - Sub-poin penyimpanan higienis.
1. **Chiller (0-4°C):** Simpan selama **1-2 hari**.
> **Penting:** Pisahkan talenan daging mentah.
---
''';
      final fakeRepo = _FakeLlmAdviceRepository()
        ..nextAdvice = const LlmAdvice(
          status: 'success',
          label: 'fresh',
          model: 'gemini-3.5-flash-lite',
          advice: markdownResponse,
        );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: AskAiBottomSheet(
              result: freshResult,
              adviceRepository: fakeRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('**'), findsNothing);
      expect(find.textContaining('###'), findsNothing);
      expect(find.text('1. Penilaian Keamanan'), findsOneWidget);
      expect(
        find.text(
          'Status Aman: Daging dalam kondisi segar dengan label half_fresh.',
        ),
        findsOneWidget,
      );
      expect(find.text('Sub-poin penyimpanan higienis.'), findsOneWidget);
      expect(
        find.text('Chiller (0-4°C): Simpan selama 1-2 hari.'),
        findsOneWidget,
      );
      expect(
        find.text('Penting: Pisahkan talenan daging mentah.'),
        findsOneWidget,
      );
      expect(find.byType(Divider), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  test('parseMarkdownInlineSpans memformat bold/italic dengan benar dan menjaga snake_case', () {
    const baseStyle = TextStyle(fontSize: 14, color: Colors.black);

    final spans = parseMarkdownInlineSpans(
      '**Suhu (0-4°C):** Simpan daging *segar* dan label half_fresh atau non_meat.',
      baseStyle,
    );

    final textSpans = spans.whereType<TextSpan>().toList();
    final boldSpan = textSpans.firstWhere(
      (s) => s.children != null && s.toPlainText() == 'Suhu (0-4°C):',
    );
    expect(boldSpan.style?.fontWeight, FontWeight.w700);

    final italicSpan = textSpans.firstWhere(
      (s) => s.children != null && s.toPlainText() == 'segar',
    );
    expect(italicSpan.style?.fontStyle, FontStyle.italic);

    // Pastikan tidak ada span italic yang membungkus 'half_fresh' atau 'non_meat'
    final italicTexts = textSpans
        .where((s) => s.style?.fontStyle == FontStyle.italic)
        .map((s) => s.toPlainText())
        .toList();
    expect(italicTexts, ['segar']);
  });

  testWidgets(
    'AskAiBottomSheet menyesuaikan ruang keyboard tanpa overflow saat fokus TextField',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.viewInsets = FakeViewPadding.zero;
      addTearDown(tester.view.resetViewInsets);

      final fakeRepo = _FakeLlmAdviceRepository()
        ..nextAdvice = const LlmAdvice(
          status: 'success',
          label: 'fresh',
          model: 'gemini-3.5-flash-lite',
          advice: '### **Ringkasan**\n- Simpan pada suhu **0-4°C**.',
        );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: AskAiBottomSheet(
                result: freshResult,
                adviceRepository: fakeRepo,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Chip half_fresh memakai warna teks dengan kontras tinggi', (
    WidgetTester tester,
  ) async {
    setNarrowPhoneViewport(tester);
    final halfFreshResult = freshResult.copyWith(result: 'half_fresh');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: AskAiBottomSheet(
            result: halfFreshResult,
            adviceRepository: _FakeLlmAdviceRepository(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final statusText = tester.widget<Text>(
      find.textContaining('Status SETENGAH SEGAR'),
    );
    expect(statusText.style?.color, AppColors.amberInk);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Menutup AskAiBottomSheet membatalkan request yang masih berjalan',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final fakeRepo = _FakeLlmAdviceRepository()
        ..pendingAdvice = Completer<({LlmAdvice? advice, Failure? failure})>();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: AskAiBottomSheet(
              result: freshResult,
              adviceRepository: fakeRepo,
            ),
          ),
        ),
      );
      await tester.pump();
      final requestCancellation = fakeRepo.lastCancellation;
      expect(requestCancellation, isNotNull);
      expect(requestCancellation!.isCancelled, isFalse);

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      expect(requestCancellation.isCancelled, isTrue);
      fakeRepo.pendingAdvice!.complete((
        advice: const LlmAdvice(
          status: 'success',
          label: 'fresh',
          model: 'test',
          advice: 'Saran.',
        ),
        failure: null,
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
