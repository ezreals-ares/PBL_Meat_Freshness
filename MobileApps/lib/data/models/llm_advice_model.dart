import '../../domain/models/llm_advice.dart';
import '../errors/app_exceptions.dart';

/// Data model respons endpoint `/llm/advice` dari FastAPI.
class LlmAdviceModel {
  final String status;
  final String label;
  final String model;
  final String advice;
  final String? safetyWarning;

  const LlmAdviceModel({
    required this.status,
    required this.label,
    required this.model,
    required this.advice,
    this.safetyWarning,
  });

  factory LlmAdviceModel.fromJson(Map<String, dynamic> json) {
    final rawAdvice = json['advice'];
    if (rawAdvice is! String || rawAdvice.trim().isEmpty) {
      throw const InferenceException(
        'Format respons asisten AI tidak valid: konten saran kosong.',
      );
    }

    final rawStatus = json['status'];
    final rawLabel = json['label'];
    final rawModel = json['model'];
    final rawWarning = json['safety_warning'];
    final warningText = rawWarning is String ? rawWarning.trim() : null;

    return LlmAdviceModel(
      status: rawStatus is String && rawStatus.trim().isNotEmpty
          ? rawStatus.trim()
          : 'success',
      label: rawLabel is String ? rawLabel.trim() : '',
      model: rawModel is String ? rawModel.trim() : '',
      advice: rawAdvice.trim(),
      safetyWarning:
          (warningText != null && warningText.isNotEmpty) ? warningText : null,
    );
  }

  /// Konversi ke pure Dart domain entity [LlmAdvice].
  LlmAdvice toEntity() => LlmAdvice(
        status: status,
        label: label,
        model: model,
        advice: advice,
        safetyWarning: safetyWarning,
      );
}
