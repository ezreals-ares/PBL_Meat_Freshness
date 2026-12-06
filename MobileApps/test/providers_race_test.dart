import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/cancellation.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/domain/models/classification_result.dart';
import 'package:meatfresh_ai/domain/models/ftue_preferences.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';
import 'package:meatfresh_ai/domain/models/prediction_output.dart';
import 'package:meatfresh_ai/domain/repositories/classification_repository.dart';
import 'package:meatfresh_ai/domain/repositories/ftue_preferences_repository.dart';
import 'package:meatfresh_ai/domain/repositories/image_storage_repository.dart';
import 'package:meatfresh_ai/domain/repositories/meat_classifier_repository.dart';
import 'package:meatfresh_ai/domain/usecases/analyze_meat_usecase.dart';
import 'package:meatfresh_ai/presentation/providers/ftue_provider.dart';
import 'package:meatfresh_ai/presentation/providers/history_provider.dart';
import 'package:meatfresh_ai/presentation/providers/scan_provider.dart';

class _FakeHistoryRepository implements ClassificationRepository {
  List<ClassificationResult> rows;
  Failure? deleteFailure;
  int deleteAllCalls = 0;
  final List<int> deletedIds = [];
  Completer<({List<ClassificationResult> results, Failure? failure})>?
  customGetAllCompleter;

  _FakeHistoryRepository(this.rows);

  @override
  Future<Failure?> delete(int id) async {
    deletedIds.add(id);
    if (deleteFailure != null) return deleteFailure;
    rows = rows.where((r) => r.id != id).toList();
    return null;
  }

  @override
  Future<Failure?> deleteAll() async {
    deleteAllCalls++;
    rows = [];
    return null;
  }

  @override
  Future<({Failure? failure, List<ClassificationResult> results})>
  getAll() async {
    if (customGetAllCompleter != null) {
      return customGetAllCompleter!.future;
    }
    return (results: rows, failure: null);
  }

  @override
  Future<({Failure? failure, ClassificationResult? result})> save(
    ClassificationResult result,
  ) async => (result: result, failure: null);
}

class _SlowOrNullClassifier implements MeatClassifierRepository {
  Completer<({PredictionOutput? output, Failure? failure})>? gate;
  bool returnNullOutput = false;

  @override
  Future<({PredictionOutput? output, Failure? failure})> classify({
    required String imagePath,
    PredictionModelType modelType = PredictionModelType.svm,
    String? meatType,
    CancellationSignal? cancellation,
  }) async {
    if (gate != null) {
      return gate!.future;
    }
    if (returnNullOutput) {
      return (output: null, failure: null);
    }
    return (
      output: const PredictionOutput(
        label: 'fresh',
        confidence: 0.9,
        modelType: PredictionModelType.svm,
      ),
      failure: null,
    );
  }
}

class _StubStorage implements ImageStorageRepository {
  @override
  Future<void> deleteScanImage(String imagePath) async {}

  @override
  Future<({Failure? failure, String? path})> saveScanImage(
    String sourcePath,
  ) async => (path: '/tmp/copied.jpg', failure: null);
}

class _DelayedFtueRepository implements FtuePreferencesRepository {
  final Completer<FtuePreferences> loadCompleter = Completer<FtuePreferences>();
  final List<FtuePreferences> savedSnapshots = [];

  @override
  Future<FtuePreferences> load() => loadCompleter.future;

  @override
  Future<void> save(FtuePreferences preferences) async {
    savedSnapshots.add(preferences);
  }
}

ClassificationResult _sampleRow(int id) {
  return ClassificationResult(
    id: id,
    imagePath: '/tmp/$id.jpg',
    result: 'fresh',
    confidence: 0.9,
    createdAt: DateTime(2026, 12, 1, 10, id),
    modelType: PredictionModelType.svm,
  );
}

void main() {
  test('HistoryProvider mengembalikan List.unmodifiable, menghapus per-ID tanpa deleteAll, dan me-reset errorMessage', () async {
    final repo = _FakeHistoryRepository([_sampleRow(1), _sampleRow(2)]);
    final provider = HistoryProvider(repository: repo);

    await provider.loadHistory();
    expect(provider.items.length, 2);
    expect(() => provider.items.add(_sampleRow(3)), throwsUnsupportedError);

    // Simulasikan gagal deleteItem lalu sukses deleteAll -> errorMessage harus reset.
    repo.deleteFailure = const LocalFailure('Gagal hapus DB.');
    await provider.deleteItem(1);
    expect(provider.errorMessage, 'Gagal hapus DB.');

    repo.deleteFailure = null;
    await provider.deleteItem(1);
    expect(provider.errorMessage, isNull);
    expect(provider.items.map((e) => e.id), [2]);

    // Memilih seluruh item tersisa dan memanggil deleteSelected TIDAK boleh memanggil deleteAll().
    provider.toggleSelection(2);
    final deletedCount = await provider.deleteSelected();
    expect(deletedCount, 1);
    expect(repo.deleteAllCalls, 0);
    expect(repo.deletedIds, [1, 1, 2]);
    expect(provider.items, isEmpty);
  });

  test(
    'HistoryProvider mengabaikan hasil loadHistory() yang usang setelah delete',
    () async {
      final completer =
          Completer<({List<ClassificationResult> results, Failure? failure})>();
      final repo = _FakeHistoryRepository([_sampleRow(10)])
        ..customGetAllCompleter = completer;
      final provider = HistoryProvider(repository: repo);

      final slowLoad = provider.loadHistory();
      await provider.deleteAll();

      completer.complete((results: [_sampleRow(99)], failure: null));
      await slowLoad;

      expect(provider.items, isEmpty);
    },
  );

  test('ScanProvider.selectImage membatalkan analisis aktif dan null outcome menghasilkan ScanState.error', () async {
    final repo = _FakeHistoryRepository(const []);
    final classifier = _SlowOrNullClassifier()
      ..gate = Completer<({PredictionOutput? output, Failure? failure})>();
    final provider = ScanProvider(
      analyzeMeatUseCase: AnalyzeMeatUseCase(
        imageStorageRepository: _StubStorage(),
        classifierRepository: classifier,
        classificationRepository: repo,
      ),
    );

    provider.selectImage('/tmp/first.jpg');
    final future = provider.analyzeImage();
    expect(provider.isProcessing, isTrue);

    provider.selectImage('/tmp/second.jpg');
    expect(provider.scanState, ScanState.imageSelected);

    classifier.gate!.complete((
      output: const PredictionOutput(
        label: 'spoiled',
        confidence: 0.8,
        modelType: PredictionModelType.svm,
      ),
      failure: null,
    ));
    await future;
    expect(provider.scanState, ScanState.imageSelected);
    expect(provider.currentResult, isNull);

    // Uji result == null && failure == null -> ScanState.error (tidak pernah ScanState.success).
    classifier.gate = null;
    classifier.returnNullOutput = true;
    await provider.analyzeImage();
    expect(provider.scanState, ScanState.error);
  });

  test(
    'FtueProvider.load() yang lambat tidak menimpa mutasi pengguna',
    () async {
      final repo = _DelayedFtueRepository();
      final provider = FtueProvider(repository: repo);

      final slowLoad = provider.load();
      await provider.completeHomeTour();
      expect(provider.preferences.homeTourCompleted, isTrue);

      repo.loadCompleter.complete(
        const FtuePreferences(enabled: true, homeTourCompleted: false),
      );
      await slowLoad;

      expect(provider.preferences.homeTourCompleted, isTrue);
      expect(repo.savedSnapshots.last.homeTourCompleted, isTrue);
    },
  );
}
