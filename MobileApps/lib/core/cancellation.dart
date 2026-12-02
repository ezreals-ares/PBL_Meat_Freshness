import 'dart:async';

/// Sinyal pembatalan murni Dart agar domain tidak bergantung pada Dio.
class CancellationSignal {
  final Completer<void> _completer = Completer<void>();

  bool get isCancelled => _completer.isCompleted;

  /// Selesai ketika [cancel] dipanggil.
  Future<void> get whenCancelled => _completer.future;

  void cancel() {
    if (!_completer.isCompleted) _completer.complete();
  }
}
