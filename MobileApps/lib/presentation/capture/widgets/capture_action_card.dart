import 'package:flutter/material.dart';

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

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: isCapturing ? 'Sedang mengambil foto' : label,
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
                  isCapturing ? 'MENGAMBIL...' : label,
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

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: 'Unggah foto dari galeri',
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
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(color: AppColors.borderDefault, width: 1),
                boxShadow: [AppShadows.softSm()],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryFixed,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 13,
                      color: AppColors.secondaryDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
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
