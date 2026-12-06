import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme/theme.dart';
import '../../widgets/pressable_scale.dart';

/// Tombol utama pengambilan foto (shutter) pada CaptureScreen.
class CaptureShutterButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isCapturing;
  final String label;

  const CaptureShutterButton({
    super.key,
    required this.onTap,
    this.isCapturing = false,
    this.label = 'AMBIL FOTO',
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = isCapturing || onTap == null;
    final s = AppStrings.of(context);

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: isCapturing ? s.actionTakeSubtitle : label,
      child: IgnorePointer(
        ignoring: isDisabled,
        child: PressableScale(
          pressedScale: 0.97,
          mediumHaptic: true,
          onTap: onTap ?? () {},
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: [AppShadows.glow(AppColors.primary, alpha: 0.28)],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isCapturing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.onAccent,
                            ),
                          )
                        : const Icon(
                            Icons.photo_camera_rounded,
                            size: 19,
                            color: AppColors.onAccent,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  isCapturing ? s.actionTaking : label,
                  style: AppTextStyles.labelLg.copyWith(
                    fontSize: 15,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol sekunder ringkas untuk mengunggah foto daging dari galeri.
class CompactGalleryButton extends StatelessWidget {
  final VoidCallback? onTap;
  final String label;

  const CompactGalleryButton({
    super.key,
    required this.onTap,
    this.label = 'UNGGAH FOTO',
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onTap == null;
    final colors = context.appColors;
    final s = AppStrings.of(context);

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: s.actionUploadSubtitle,
      child: IgnorePointer(
        ignoring: isDisabled,
        child: Opacity(
          opacity: isDisabled ? 0.6 : 1.0,
          child: PressableScale(
            pressedScale: 0.96,
            onTap: onTap ?? () {},
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(color: colors.borderDefault, width: 1),
                boxShadow: [AppShadows.softSm(color: colors.shadowBase)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: colors.secondaryFixed,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 13,
                      color: colors.secondaryDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
