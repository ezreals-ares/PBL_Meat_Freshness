import 'package:flutter/material.dart';

import '../../../domain/models/classification_result.dart';
import '../../l10n/app_strings.dart';
import '../../theme/result_ui_ext.dart';
import '../../theme/theme.dart';
import 'ask_ai_section.dart';
import 'result_image_preview.dart';

/// Tampilan khusus saat backend menandai gambar sebagai objek non-daging (`isMeat == false`).
///
/// Widget ini hanya berisi konten yang dapat digulir. Tombol aksi
/// (`AMBIL ULANG FOTO` & `SELESAI`) dipasang oleh [ResultScreen] pada bar aksi
/// lengket di dasar layar agar selalu terlihat tanpa perlu menggulir.
class NonMeatRejectionView extends StatelessWidget {
  final ClassificationResult result;

  const NonMeatRejectionView({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    final reason = (result.rejectionReason?.trim().isNotEmpty ?? false)
        ? result.rejectionReason!.trim()
        : s.nonMeatDefaultReason;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 8,
          spacing: 8,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.tertiaryFixed,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history_toggle_off_rounded,
                    size: 14,
                    color: colors.tertiaryInk,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      s.notSavedToHistory,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSm.copyWith(
                        color: colors.tertiaryInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.secondaryFixed,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.memory_rounded,
                    size: 14,
                    color: colors.secondaryDark,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      s.modelPrefix(result.modelDisplayName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSm.copyWith(
                        color: colors.secondaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ResultImagePreview(
          imagePath: result.imagePath,
          meatType: result.meatType,
          badgeText: s.invalidObject,
          captionTitle: s.validationStatus,
          specimenText: s.notMeatObject,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.tertiary,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: [AppShadows.glow(AppColors.tertiary, alpha: 0.28)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.image_not_supported_rounded,
                      color: AppColors.onAccent,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.imageValidation,
                          style: AppTextStyles.labelSm.copyWith(
                            color: Colors.white.withValues(alpha: 0.82),
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.objectNotMeat,
                          style: AppTextStyles.headlineLgMobile.copyWith(
                            color: Colors.white,
                            fontSize: 21,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  reason,
                  style: AppTextStyles.bodySm.copyWith(
                    color: Colors.white,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AskAiCard(result: result),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: colors.borderSubtle, width: 1),
            boxShadow: [AppShadows.softSm(color: colors.shadowBase)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.meatPhotoTips,
                style: AppTextStyles.labelMd.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              _RejectionTipRow(
                icon: Icons.center_focus_strong_rounded,
                text: s.meatTip1,
              ),
              const SizedBox(height: 8),
              _RejectionTipRow(
                icon: Icons.wb_sunny_outlined,
                text: s.meatTip2,
              ),
              const SizedBox(height: 8),
              _RejectionTipRow(
                icon: Icons.crop_free_rounded,
                text: s.meatTip3,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RejectionTipRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _RejectionTipRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodySm.copyWith(
              color: colors.textSecondary,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
