import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../data/api/api_endpoints.dart';
import '../preview/preview_screen.dart';
import '../providers/history_provider.dart';
import '../providers/scan_provider.dart';
import '../result/result_screen.dart';
import '../theme/result_ui_ext.dart';
import '../widgets/loading_overlay.dart';

/// Mengecek keterjangkauan host backend/internet secara cepat sebelum menampilkan overlay loading.
Future<bool> hasServerConnection({String baseUrl = ApiEndpoints.baseUrl}) async {
  final uri = Uri.tryParse(baseUrl.trim());
  if (uri == null || uri.host.isEmpty) {
    return true;
  }

  final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
  try {
    final socket = await Socket.connect(
      uri.host,
      port,
      timeout: const Duration(seconds: 2),
    );
    socket.destroy();
    return true;
  } catch (_) {
    return false;
  }
}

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

bool _isCheckingConnection = false;

/// Menjalankan analisis AI dari [PreviewScreen] lalu mengarahkan ke [ResultScreen].
Future<void> startMeatAnalysis(
  BuildContext context, {
  VoidCallback? onScanAgain,
  Future<bool> Function()? checkConnection,
}) async {
  final scanProvider = context.read<ScanProvider>();
  if (_isCheckingConnection || scanProvider.isProcessing) return;

  _isCheckingConnection = true;
  final bool isConnected;
  try {
    isConnected = await (checkConnection ?? hasServerConnection)();
  } finally {
    _isCheckingConnection = false;
  }
  if (!context.mounted) return;
  if (!isConnected) {
    _showTopErrorSnackBar(
      context,
      'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
    );
    return;
  }

  AppLoadingOverlay.show(
    context,
    text: 'MENGANALISIS (${scanProvider.selectedModel.shortName})...',
    onCancel: () {
      AppLoadingOverlay.hide();
      scanProvider.cancelAnalysis();
    },
  );

  try {
    await scanProvider.analyzeImage();
  } finally {
    AppLoadingOverlay.hide();
  }

  if (!context.mounted) return;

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
