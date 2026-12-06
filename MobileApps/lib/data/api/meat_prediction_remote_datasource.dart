import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/cancellation.dart';
import '../errors/app_exceptions.dart';
import '../models/llm_advice_model.dart';
import '../models/prediction_response_model.dart';
import 'api_endpoints.dart';

/// Kontrak remote data source untuk komunikasi HTTP dengan FastAPI.
abstract class MeatPredictionRemoteDataSource {
  Future<PredictionResponseModel> predict({
    required String endpointPath,
    required String imagePath,
    String? meatType,
    CancellationSignal? cancellation,
  });

  /// Cek ketersediaan layanan backend lewat endpoint `/health`.
  Future<void> checkHealth();

  /// Konsultasi asisten AI Gemini lewat endpoint `/llm/advice`.
  Future<LlmAdviceModel> requestAdvice({
    required String label,
    required double confidence,
    String? meatType,
    String? question,
    CancellationSignal? cancellation,
  });
}

/// Implementasi [MeatPredictionRemoteDataSource] menggunakan library [Dio]
/// untuk mengirim gambar multipart ke `/predict/svm`.
class MeatPredictionRemoteDataSourceImpl
    implements MeatPredictionRemoteDataSource {
  static const Duration _minLlmReceiveTimeout = Duration(seconds: 45);
  static const Duration _healthTimeout = Duration(seconds: 5);

  final Dio _dio;

  MeatPredictionRemoteDataSourceImpl({required this._dio});

  Duration _boundedHealthTimeout(Duration? configured) {
    if (configured != null &&
        configured > Duration.zero &&
        configured < _healthTimeout) {
      return configured;
    }
    return _healthTimeout;
  }

  @override
  Future<PredictionResponseModel> predict({
    required String endpointPath,
    required String imagePath,
    String? meatType,
    CancellationSignal? cancellation,
  }) async {
    try {
      if (cancellation?.isCancelled ?? false) {
        throw const RequestCancelledException();
      }

      final file = File(imagePath);
      if (!await file.exists()) {
        throw const ImageProcessingException('File gambar tidak ditemukan.');
      }

      final fileLength = await file.length();
      if (fileLength == 0) {
        throw const ImageProcessingException('File gambar kosong atau rusak.');
      }
      if (fileLength > ApiEndpoints.maxUploadBytes) {
        throw const ImageProcessingException(
          'Ukuran gambar terlalu besar (maksimal 10MB).',
        );
      }

      final cancelToken = CancelToken();
      cancellation?.whenCancelled.then((_) {
        if (!cancelToken.isCancelled) {
          cancelToken.cancel('Dibatalkan pengguna');
        }
      });

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(imagePath),
        if (meatType != null && meatType.trim().isNotEmpty)
          'meat_type': meatType.trim(),
      });

      final response = await _dio.post<dynamic>(
        endpointPath,
        data: formData,
        cancelToken: cancelToken,
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const InferenceException('Format respons server tidak valid.');
      }

      return PredictionResponseModel.fromJson(data);
    } on AppException {
      rethrow;
    } on FileSystemException catch (e) {
      throw ImageProcessingException('Gagal membaca file gambar lokal.', e);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel || CancelToken.isCancel(e)) {
        throw const RequestCancelledException();
      }
      throw _mapDioException(e);
    } catch (e) {
      throw InferenceException(
        'Terjadi kesalahan saat memproses prediksi di server.',
        e,
      );
    }
  }

  @override
  Future<void> checkHealth() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.health,
        options: Options(
          sendTimeout: _boundedHealthTimeout(_dio.options.sendTimeout),
          receiveTimeout: _boundedHealthTimeout(_dio.options.receiveTimeout),
        ),
      );
      final statusCode = response.statusCode;
      if (statusCode == null || statusCode < 200 || statusCode >= 300) {
        throw NetworkException(
          _extractErrorMessage(response, statusCode, isPrediction: false),
          statusCode: statusCode,
        );
      }
    } on AppException {
      rethrow;
    } on DioException catch (e) {
      throw _mapDioException(e, isPrediction: false);
    } catch (e) {
      throw InferenceException('Gagal memeriksa status server.', e);
    }
  }

  @override
  Future<LlmAdviceModel> requestAdvice({
    required String label,
    required double confidence,
    String? meatType,
    String? question,
    CancellationSignal? cancellation,
  }) async {
    try {
      if (cancellation?.isCancelled ?? false) {
        throw const RequestCancelledException();
      }
      final trimmedMeat = meatType?.trim();
      final trimmedQuestion = question?.trim();
      final cancelToken = CancelToken();
      cancellation?.whenCancelled.then((_) {
        if (!cancelToken.isCancelled) {
          cancelToken.cancel('Dibatalkan pengguna');
        }
      });
      final configuredTimeout = _dio.options.receiveTimeout;
      final llmReceiveTimeout =
          configuredTimeout != null && configuredTimeout > _minLlmReceiveTimeout
          ? configuredTimeout
          : _minLlmReceiveTimeout;

      final response = await _dio.post<dynamic>(
        ApiEndpoints.llmAdvice,
        data: {
          'label': label,
          'confidence': confidence,
          if (trimmedMeat != null && trimmedMeat.isNotEmpty)
            'meat_type': trimmedMeat,
          if (trimmedQuestion != null && trimmedQuestion.isNotEmpty)
            'question': trimmedQuestion,
        },
        cancelToken: cancelToken,
        options: Options(receiveTimeout: llmReceiveTimeout),
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const InferenceException('Format respons server tidak valid.');
      }

      return LlmAdviceModel.fromJson(data);
    } on AppException {
      rethrow;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel || CancelToken.isCancel(e)) {
        throw const RequestCancelledException();
      }
      throw _mapDioException(e, isPrediction: false);
    } catch (e) {
      throw InferenceException(
        'Terjadi kesalahan saat memproses konsultasi Gemini AI.',
        e,
      );
    }
  }

  AppException _mapDioException(DioException e, {bool isPrediction = true}) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return NetworkException(
          'Waktu koneksi ke server habis. Periksa jaringan lalu coba lagi.',
          originalError: e,
        );
      case DioExceptionType.connectionError:
        return NetworkException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
          originalError: e,
        );
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        return NetworkException(
          _extractErrorMessage(
            e.response,
            statusCode,
            isPrediction: isPrediction,
          ),
          statusCode: statusCode,
          originalError: e,
        );
      case DioExceptionType.cancel:
        return NetworkException(
          'Permintaan ke server dibatalkan.',
          originalError: e,
        );
      case DioExceptionType.badCertificate:
        return NetworkException(
          'Sertifikat SSL server tidak valid.',
          originalError: e,
        );
      case DioExceptionType.unknown:
        if (e.error is HandshakeException || e.error is TlsException) {
          return NetworkException(
            'Koneksi aman (SSL/TLS) ke server gagal. Periksa jaringan atau sertifikat server.',
            originalError: e,
          );
        }
        if (e.error is SocketException || e.error is HttpException) {
          return NetworkException(
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
            originalError: e,
          );
        }
        return InferenceException(
          isPrediction
              ? 'Gagal memproses prediksi dari server.'
              : 'Permintaan ke server gagal diproses.',
          e,
        );
    }
  }

  String _extractErrorMessage(
    Response<dynamic>? response,
    int? statusCode, {
    bool isPrediction = true,
  }) {
    final data = response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }
    }

    switch (statusCode) {
      case 400:
        return isPrediction
            ? 'File bukan gambar yang valid.'
            : 'Permintaan tidak valid.';
      case 401:
        return 'Autentikasi API gagal. Periksa konfigurasi API key.';
      case 403:
        return isPrediction
            ? 'Akses ke layanan prediksi ditolak.'
            : 'Akses ke layanan ditolak.';
      case 413:
        return isPrediction
            ? 'Ukuran gambar terlalu besar (maksimal 10MB).'
            : 'Ukuran data permintaan terlalu besar.';
      case 422:
        return 'Permintaan tidak valid oleh server.';
      case 429:
        final retryAfterRaw = response?.headers.value('retry-after')?.trim();
        final retrySeconds = retryAfterRaw != null
            ? int.tryParse(retryAfterRaw)
            : null;
        if (retrySeconds != null && retrySeconds > 0) {
          return 'Terlalu banyak permintaan. Coba lagi dalam $retrySeconds detik.';
        }
        return 'Terlalu banyak permintaan. Tunggu beberapa saat lalu coba lagi.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'Server mengalami gangguan ($statusCode). Coba lagi nanti.';
        }
        return 'Permintaan gagal dengan kode ${statusCode ?? 'tidak diketahui'}.';
    }
  }
}
