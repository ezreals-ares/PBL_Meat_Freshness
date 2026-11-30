import 'dart:developer' as developer;
import 'package:dio/dio.dart';
import 'api_endpoints.dart';
import 'dio_client.dart';

/// Model respons rekomendasi keamanan pangan dari Groq LLM.
class LlmAdviceResult {
  final String status;
  final String label;
  final String model;
  final String advice;
  final String? safetyWarning;

  const LlmAdviceResult({
    required this.status,
    required this.label,
    required this.model,
    required this.advice,
    this.safetyWarning,
  });

  factory LlmAdviceResult.fromJson(Map<String, dynamic> json) {
    return LlmAdviceResult(
      status: json['status'] as String? ?? 'success',
      label: json['label'] as String? ?? '',
      model: json['model'] as String? ?? '',
      advice: json['advice'] as String? ?? '',
      safetyWarning: json['safety_warning'] as String?,
    );
  }
}

/// Service komunikasi ke endpoint `/llm/advice` di backend FastAPI.
class LlmAdviceService {
  final Dio _dio;

  LlmAdviceService({Dio? dio}) : _dio = dio ?? DioClient.create();

  Future<LlmAdviceResult> getAdvice({
    required String label,
    required double confidence,
    String? meatType,
    String? question,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.llmAdvice,
        data: {
          'label': label,
          'confidence': confidence,
          if (meatType != null && meatType.isNotEmpty) 'meat_type': meatType,
          if (question != null && question.trim().isNotEmpty)
            'question': question.trim(),
        },
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return LlmAdviceResult.fromJson(data);
      }
      throw Exception('Format respons server tidak valid.');
    } on DioException catch (e) {
      developer.log('DioException di LlmAdviceService: $e');
      final res = e.response;
      if (res?.statusCode == 503) {
        throw Exception(
          'Layanan AI Groq belum aktif. Pastikan GROQ_API_KEY sudah disetel di FastAPI/.env',
        );
      }
      if (res?.statusCode == 429) {
        throw Exception(
          'Batas kuota Groq API tercapai (Rate Limit). Silakan coba beberapa saat lagi.',
        );
      }
      if (res?.statusCode == 401) {
        throw Exception('Autentikasi gagal. Periksa API_KEY aplikasi Anda.');
      }
      throw Exception(
        'Gagal menghubungi server AI: ${e.message ?? 'Koneksi bermasalah'}',
      );
    } catch (e) {
      developer.log('Error di LlmAdviceService: $e');
      throw Exception('Terjadi kesalahan saat memproses konsultasi AI: $e');
    }
  }
}
