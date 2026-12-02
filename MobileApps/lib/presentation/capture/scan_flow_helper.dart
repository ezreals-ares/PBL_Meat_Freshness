import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../preview/preview_screen.dart';
import '../providers/history_provider.dart';
import '../providers/scan_provider.dart';
import '../result/result_screen.dart';
import '../theme/result_ui_ext.dart';
import '../widgets/loading_overlay.dart';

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
        ),
      ),
    ),
  );
}

/// Menjalankan analisis AI dari [PreviewScreen] lalu mengarahkan ke [ResultScreen].
Future<void> startMeatAnalysis(
  BuildContext context, {
  VoidCallback? onScanAgain,
}) async {
  final scanProvider = context.read<ScanProvider>();

  AppLoadingOverlay.show(
    context,
    text: 'MENGANALISIS (${scanProvider.selectedModel.shortName})...',
    onCancel: scanProvider.cancelAnalysis,
  );

  await scanProvider.analyzeImage();
  AppLoadingOverlay.hide();

  if (!context.mounted) return;

  if (scanProvider.scanState == ScanState.imageSelected ||
      scanProvider.scanState == ScanState.idle) {
    return;
  }

  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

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
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          scanProvider.errorMessage ?? 'Analisis gagal. Coba lagi.',
        ),
      ),
    );
  }
}
