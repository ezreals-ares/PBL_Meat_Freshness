import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/models/llm_advice.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';
import 'package:meatfresh_ai/domain/repositories/llm_advice_repository.dart';
import 'package:meatfresh_ai/presentation/result/widgets/ask_ai_section.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _FakeLlmAdviceRepository implements LlmAdviceRepository {
  LlmAdvice? nextAdvice;
  Failure? failureToReturn;
  String? lastQuestion;
  int calls = 0;

  @override
  Future<({LlmAdvice? advice, Failure? failure})> getAdvice({
    required String label,
    required double confidence,
    String? meatType,
    String? question,
  }) async {
    calls++;
    lastQuestion = question;
    if (failureToReturn != null) {
      return (advice: null, failure: failureToReturn);
    }
    return (
      advice: nextAdvice ??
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
    modelType: PredictionModelType.netv2,
  );

  testWidgets('AskAiCard membuka bottom sheet Gemini dan mendukung pertanyaan lanjutan',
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
  });

  testWidgets('AskAiBottomSheet menampilkan safetyWarning untuk status spoiled',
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
  });

  testWidgets('AskAiBottomSheet menampilkan pesan error dan tombol Coba Lagi bekerja',
      (WidgetTester tester) async {
    setNarrowPhoneViewport(tester);
    final fakeRepo = _FakeLlmAdviceRepository()
      ..failureToReturn =
          const ServerFailure('Layanan AI LLM Gemini belum dikonfigurasi.');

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
  });
}
