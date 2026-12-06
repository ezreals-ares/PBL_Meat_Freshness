import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/models/classification_result.dart';
import '../l10n/app_strings.dart';
import '../theme/result_ui_ext.dart';
import '../theme/theme.dart';
import '../widgets/curved_app_bar.dart';
import '../widgets/safety_notice_card.dart';
import 'widgets/ask_ai_section.dart';
import 'widgets/freshness_result_cards.dart';
import 'widgets/non_meat_rejection_view.dart';
import 'widgets/result_action_bar.dart';
import 'widgets/result_action_button.dart';
import 'widgets/result_image_preview.dart';

/// Layar Hasil — orkestrator tampilan hasil klasifikasi atau penolakan non-daging.
class ResultScreen extends StatelessWidget {
  final ClassificationResult result;
  final VoidCallback? onScanAgain;

  const ResultScreen({
    super.key,
    required this.result,
    this.onScanAgain,
  });

  void _handleScanAgain(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    onScanAgain?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isNonMeat = result.isNonMeat;
    final colors = context.appColors;
    final s = AppStrings.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.bgCanvas,
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            CurvedAppBar(
              title: s.resultTitle,
              onBack: () => Navigator.pop(context),
            ),
            // Konten hasil tetap dapat digulir penuh tanpa menutupi aksi bawah.
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  AppSpacing.md,
                  AppSpacing.margin,
                  20,
                ),
                child: isNonMeat
                    ? NonMeatRejectionView(result: result)
                    : _buildMeatResultContent(context),
              ),
            ),
            // Bar aksi lengket: selalu terlihat tanpa perlu menggulir.
            ResultActionBar(
              actions: isNonMeat
                  ? _buildNonMeatActions(context)
                  : _buildMeatActions(context),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMeatActions(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return [
      ResultActionButton(
        label: s.scanAgain,
        icon: Icons.photo_camera_outlined,
        iconFirst: true,
        color: colors.bgSurface,
        textColor: colors.textPrimary,
        outlined: true,
        onTap: () => _handleScanAgain(context),
      ),
      ResultActionButton(
        label: s.done,
        icon: Icons.check_circle_rounded,
        iconFirst: false,
        color: AppColors.accent,
        textColor: AppColors.onAccent,
        outlined: false,
        onTap: () {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    ];
  }

  List<Widget> _buildNonMeatActions(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return [
      ResultActionButton(
        label: s.done,
        icon: Icons.home_outlined,
        iconFirst: true,
        color: colors.bgSurface,
        textColor: colors.textPrimary,
        outlined: true,
        onTap: () {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
      ResultActionButton(
        label: s.retakePhoto,
        icon: Icons.photo_camera_rounded,
        iconFirst: true,
        color: AppColors.accent,
        textColor: AppColors.onAccent,
        outlined: false,
        onTap: () => _handleScanAgain(context),
      ),
    ];
  }

  Widget _buildMeatResultContent(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildScanIdBar(context),
        const SizedBox(height: 12),
        ResultImagePreview(
          imagePath: result.imagePath,
          meatType: result.meatType,
        ),
        const SizedBox(height: 14),
        VerdictCard(result: result),
        const SizedBox(height: 14),
        AskAiCard(result: result),
        const SizedBox(height: 14),
        ConfidenceCard(result: result),
        if (result.probabilities != null &&
            result.probabilities!.isNotEmpty) ...[
          const SizedBox(height: 14),
          ProbabilitiesCard(probabilities: result.probabilities!),
        ],
        if (result.segmentationFallback == true) ...[
          const SizedBox(height: 14),
          _buildSegmentationFallbackNotice(context),
        ],
        if (result.isLowConfidence) ...[
          const SizedBox(height: 14),
          _buildLowConfidenceWarning(context),
        ],
        const SizedBox(height: 14),
        SafetyNoticeCard(
          title: s.safetyNoteTitle,
          message: s.disclaimerMessage,
          uppercaseTitle: true,
        ),
      ],
    );
  }

  Widget _buildScanIdBar(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      runSpacing: 8,
      spacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: colors.borderSubtle, width: 1),
            boxShadow: [AppShadows.softSm(color: colors.shadowBase)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: result.statusColor,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                s.scanId(result.id ?? 0),
                style: AppTextStyles.labelSm.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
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
              Text(
                s.modelPrefix(result.modelDisplayName),
                style: AppTextStyles.labelSm.copyWith(
                  color: colors.secondaryDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentationFallbackNotice(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.secondaryFixed,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: colors.secondaryDark,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.segmentationInfo,
              style: AppTextStyles.bodySm.copyWith(
                color: colors.textPrimary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLowConfidenceWarning(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.warningBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: colors.amberInk,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.lowConfidenceInfo,
              style: AppTextStyles.bodySm.copyWith(
                color: colors.amberInk,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
