/// Model AI untuk klasifikasi kesegaran daging.
///
/// Murni identitas bisnis. Pemetaan ke string/endpoint API ('svm',
/// '/predict/svm') adalah urusan data layer.
enum PredictionModelType {
  /// Support Vector Machine (fitur warna & tekstur).
  svm,
}
