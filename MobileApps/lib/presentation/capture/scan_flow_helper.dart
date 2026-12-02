import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/failures.dart';
import '../../domain/repositories/server_health_repository.dart';
import '../preview/preview_screen.dart';
import '../providers/history_provider.dart';
import '../providers/scan_provider.dart';
import '../result/result_screen.dart';
import '../theme/result_ui_ext.dart';
import '../widgets/loading_overlay.dart';

void _showTopErrorSnackBar(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  final media = MediaQuery.of(context);
  final bottomMargin = math.max(
    16.0,
    media.size.height - media.padding.top - 160.0,
  );

  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 0, 16, bottomMargin),
        content: Text(message),
      ),
    );
}

/// Memilih gambar daging dari galeri perangkat dengan kompresi standar.
Future<String?> pickMeatImageFromGallery({ImagePicker? picker}) async {
  final file = await (picker ?? ImagePicker()).pickImage(
    source: ImageSource.gallery,
    imageQuality: 85,
    maxWidth: 1920,
  );
  return file?.path;
}

/// Membuka halaman pratinjau untuk [imagePath] dan menghubungkan alur analisis AI.
Future<void> openMeatPreviewAndAnalyze(
  BuildContext context,
  String imagePath, {
  VoidCallback? onScanAgain,
  Future<bool> Function()? checkConnection,
}) async {
  final scanProvider = context.read<ScanProvider>();
  scanProvider.selectImage(imagePath);

  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (previewContext) => PreviewScreen(
        imagePath: imagePath,
        onAnalyze: () => startMeatAnalysis(
          previewContext,
          onScanAgain: onScanAgain,
          checkConnection: checkConnection,
        ),
      ),
    ),
  );
}

/// Menjalankan analisis AI dari [PreviewScreen] lalu mengarahkan ke [ResultScreen].
Future<void> startMeatAnalysis(
  BuildContext context, {
  VoidCallback? onScanAgain,
  Future<bool> Function()? checkConnection,
}) async {
  final scanProvider = context.read<ScanProvider>();
  if (scanProvider.isBusy) return;

  final checkGeneration = scanProvider.requestGeneration;
  scanProvider.setCheckingConnection(true);
  final bool isConnected;
  try {
    if (checkConnection != null) {
      isConnected = await checkConnection();
    } else {
      final healthRepo = Provider.of<ServerHealthRepository?>(
        context,
        listen: false,
      );
      if (healthRepo != null) {
        final health = await healthRepo.checkHealth();
        isConnected = health.failure is! NetworkFailure;
      } else {
        isConnected = true;
      }
    }
  } finally {
    scanProvider.setCheckingConnection(false);
  }
  if (!context.mounted || scanProvider.requestGeneration != checkGeneration) {
    return;
  }
  if (!isConnected) {
    _showTopErrorSnackBar(
      context,
      'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
    );
    return;
  }

  late final int overlayToken;
  overlayToken = AppLoadingOverlay.show(
    context,
    text: 'MENGANALISIS (${scanProvider.selectedModel.shortName})...',
    onCancel: () {
      scanProvider.cancelAnalysis();
      AppLoadingOverlay.hide(token: overlayToken);
    },
  );

  final analysisFuture = scanProvider.analyzeImage();
  final myGeneration = scanProvider.requestGeneration;
  try {
    await analysisFuture;
  } finally {
    AppLoadingOverlay.hide(token: overlayToken);
  }

  if (!context.mounted || scanProvider.requestGeneration != myGeneration) {
    return;
  }

  if (scanProvider.scanState == ScanState.imageSelected ||
      scanProvider.scanState == ScanState.idle) {
    return;
  }

  final nav = Navigator.of(context);

  if (scanProvider.scanState == ScanState.success &&
      scanProvider.currentResult != null) {
    if (scanProvider.currentResult!.isMeat) {
      context.read<HistoryProvider>().loadHistory();
    }
    nav.pushReplacement(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          result: scanProvider.currentResult!,
          onScanAgain: onScanAgain,
        ),
      ),
    );
  } else {
    _showTopErrorSnackBar(
      context,
      scanProvider.errorMessage ?? 'Analisis gagal. Coba lagi.',
    );
  }
}
