import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../models/llm_advice.dart';

/// Kontrak domain untuk layanan konsultasi asisten AI (Google AI Studio Gemini).
abstract interface class LlmAdviceRepository {
  /// Meminta rekomendasi keamanan pangan, penyimpanan, dan pengolahan daging.
  /// Berhasil → `advice` terisi; gagal → `failure` terisi.
  Future<({LlmAdvice? advice, Failure? failure})> getAdvice({
    required String label,
    required double confidence,
    String? meatType,
    String? question,
    CancellationSignal? cancellation,
  });
}
