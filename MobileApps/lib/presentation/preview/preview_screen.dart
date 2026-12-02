import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/scan_provider.dart';
import '../theme/theme.dart';
import '../widgets/curved_app_bar.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/pressable_scale.dart';

class PreviewScreen extends StatelessWidget {
  final String imagePath;
  final VoidCallback onAnalyze;

  const PreviewScreen({
    super.key,
    required this.imagePath,
    required this.onAnalyze,
  });

  @override
  Widget build(BuildContext context) {
    final scanProvider = context.watch<ScanProvider>();
    final isBusy = scanProvider.isBusy;
    final isCheckingConnection = scanProvider.isCheckingConnection;

    return PopScope(
      canPop: !isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isBusy) {
          scanProvider.cancelAnalysis();
          AppLoadingOverlay.hide();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: Column(
          children: [
            _buildTopBar(context),
            // Ruang gambar yang bersih & luas
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  AppSpacing.md,
                  AppSpacing.margin,
                  AppSpacing.md,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    boxShadow: [AppShadows.softCard()],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Image.file(
                      File(imagePath),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      cacheWidth: 1080,
                      errorBuilder: (ctx, err, st) => Container(
                        color: AppColors.surfaceContainer,
                        child: const Center(
                          child: Icon(
                            Icons.broken_image_rounded,
                            size: 56,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Floating bottom control sheet (Terinspirasi Screen 3 Design Guide)
            Container(
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
                border: const Border(
                  top: BorderSide(color: AppColors.borderSubtle, width: 1),
                ),
                boxShadow: [AppShadows.navBar()],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.margin,
                    18,
                    AppSpacing.margin,
                    16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _GoldenPrimaryButton(
                        text: isCheckingConnection
                            ? 'MEMERIKSA KONEKSI...'
                            : 'ANALISIS DAGING',
                        icon: Icons.science_rounded,
                        isLoading: isCheckingConnection,
                        onPressed: isBusy ? null : onAnalyze,
                      ),
                      const SizedBox(height: 10),
                      _SecondaryGhostButton(
                        text: 'PILIH FOTO LAIN',
                        icon: Icons.photo_library_outlined,
                        onPressed: isBusy
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return CurvedAppBar(
      title: 'PRATINJAU FOTO',
      onBack: () => Navigator.of(context).pop(),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Text(
          'SIAP PINDAI',
          style: AppTextStyles.labelSm.copyWith(
            color: Colors.white,
            fontSize: 10,
          ),
        ),
      ),
    );
  }
}

class _GoldenPrimaryButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _GoldenPrimaryButton({
    required this.text,
    required this.icon,
    this.isLoading = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final handler = onPressed;
    final button = Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: [AppShadows.glow(AppColors.accent, alpha: 0.35)],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.onAccent,
                  ),
                )
              else
                Icon(icon, size: 20, color: AppColors.onAccent),
              const SizedBox(width: 8),
              Text(
                text,
                style: AppTextStyles.labelLg.copyWith(
                  color: AppColors.onAccent,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              if (!isLoading) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: AppColors.onAccent,
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (handler == null) {
      return Opacity(opacity: isLoading ? 0.85 : 0.65, child: button);
    }

    return PressableScale(
      pressedScale: 0.98,
      mediumHaptic: true,
      onTap: handler,
      child: button,
    );
  }
}

class _SecondaryGhostButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback? onPressed;

  const _SecondaryGhostButton({
    required this.text,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 19, color: AppColors.textPrimary),
        label: Text(
          text,
          style: AppTextStyles.labelMd.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.bgCanvas,
          side: const BorderSide(color: AppColors.borderDefault, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
  }
}
