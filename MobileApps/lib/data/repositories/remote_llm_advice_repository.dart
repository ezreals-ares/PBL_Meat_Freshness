import 'dart:developer' as developer;

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/llm_advice.dart';
import '../../domain/repositories/llm_advice_repository.dart';
import '../api/meat_prediction_remote_datasource.dart';
import '../errors/app_exceptions.dart';

/// Implementasi [LlmAdviceRepository] yang terhubung ke endpoint `/llm/advice`
/// (Google AI Studio Gemini) pada backend FastAPI.
class RemoteLlmAdviceRepository implements LlmAdviceRepository {
  final MeatPredictionRemoteDataSource _remoteDataSource;

  RemoteLlmAdviceRepository({required this._remoteDataSource});

  @override
  Future<({LlmAdvice? advice, Failure? failure})> getAdvice({
    required String label,
    required double confidence,
    String? meatType,
    String? question,
    CancellationSignal? cancellation,
  }) async {
    try {
      final model = await _remoteDataSource.requestAdvice(
        label: label,
        confidence: confidence,
        meatType: meatType,
        question: question,
        cancellation: cancellation,
      );
      return (advice: model.toEntity(), failure: null);
    } on RequestCancelledException {
      return (advice: null, failure: const CancelledFailure());
    } on NetworkException catch (e, stackTrace) {
      developer.log(
        'Kegagalan jaringan/HTTP saat konsultasi Gemini AI',
        name: 'RemoteLlmAdviceRepository',
        error: e,
        stackTrace: stackTrace,
      );
      final Failure failure = e.statusCode != null
          ? ServerFailure(e.message, statusCode: e.statusCode)
          : NetworkFailure(e.message);
      return (advice: null, failure: failure);
    } on AppException catch (e, stackTrace) {
      developer.log(
        'Kegagalan parsing respons Gemini AI',
        name: 'RemoteLlmAdviceRepository',
        error: e,
        stackTrace: stackTrace,
      );
      return (advice: null, failure: ServerFailure(e.message));
    } catch (e, stackTrace) {
      developer.log(
        'Kesalahan tak terduga saat konsultasi Gemini AI',
        name: 'RemoteLlmAdviceRepository',
        error: e,
        stackTrace: stackTrace,
      );
      return (
        advice: null,
        failure: const ServerFailure(
          'Terjadi kesalahan saat memproses konsultasi AI.',
        ),
      );
    }
  }
}
