/// Pure Dart entity untuk rekomendasi keamanan pangan & pengolahan dari Gemini AI.
class LlmAdvice {
  final String status;
  final String label;
  final String model;
  final String advice;
  final String? safetyWarning;

  const LlmAdvice({
    required this.status,
    required this.label,
    required this.model,
    required this.advice,
    this.safetyWarning,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LlmAdvice &&
        other.status == status &&
        other.label == label &&
        other.model == model &&
        other.advice == advice &&
        other.safetyWarning == safetyWarning;
  }

  @override
  int get hashCode =>
      Object.hash(status, label, model, advice, safetyWarning);

  @override
  String toString() =>
      'LlmAdvice(status: $status, label: $label, model: $model)';
}
