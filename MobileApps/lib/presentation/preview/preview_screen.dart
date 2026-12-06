import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/scan_provider.dart';
import '../theme/theme.dart';
import '../widgets/curved_app_bar.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/pressable_scale.dart';
import 'widgets/meat_type_selector.dart';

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
    final colors = context.appColors;
    final s = AppStrings.of(context);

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
          backgroundColor: colors.bgCanvas,
          body: LayoutBuilder(
            builder: (context, constraints) {
              // Batasi tinggi panel kontrol agar pratinjau foto tetap terlihat
              // dan panel tetap bisa di-scroll saat keyboard terbuka
              // (mis. ketika kolom nama daging `Custom` difokuskan).
              final maxControlSheetHeight = constraints.maxHeight * 0.66;

              return Column(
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
                          color: colors.bgSurface,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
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
                              color: colors.surfaceContainer,
                              child: Icon(
                                Icons.broken_image_rounded,
                                size: 56,
                                color: colors.textTertiary,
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
                      color: colors.bgSurface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.xl),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: colors.borderSubtle,
                          width: 1,
                        ),
                      ),
                      boxShadow: [AppShadows.navBar()],
                    ),
                    child: SafeArea(
                      top: false,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: maxControlSheetHeight,
                        ),
                        child: SingleChildScrollView(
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
                              MeatTypeSelector(
                                selectedMeatType: scanProvider.selectedMeatType,
                                enabled: !isBusy,
                                onChanged: scanProvider.selectMeatType,
                              ),
                              const SizedBox(height: 12),
                              _GoldenPrimaryButton(
                                text: isCheckingConnection
                                    ? s.checkingConnection
                                    : s.analyzeMeat,
                                icon: Icons.science_rounded,
                                isLoading: isCheckingConnection,
                                onPressed: isBusy ? null : onAnalyze,
                              ),
                              const SizedBox(height: 10),
                              _SecondaryGhostButton(
                                text: s.chooseOtherPhoto,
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
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final s = AppStrings.of(context);
    return CurvedAppBar(
      title: s.previewTitle,
      onBack: () => Navigator.of(context).pop(),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Text(
          s.readyToScan,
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
    final colors = context.appColors;
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 19, color: colors.textPrimary),
        label: Text(
          text,
          style: AppTextStyles.labelMd.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: colors.bgCanvas,
          side: BorderSide(color: colors.borderDefault, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
  }
}
