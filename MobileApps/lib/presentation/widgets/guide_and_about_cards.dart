import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../l10n/app_strings.dart';
import '../theme/theme.dart';
import 'safety_notice_card.dart';

/// Kartu panduan pengambilan foto akurat agar model AI bekerja optimal.
///
/// Dipakai bersama oleh Beranda (seksi **Panduan & Keamanan**) dan Pengaturan
/// (seksi **Panduan & Tentang**) sehingga panduan foto hanya ditulis sekali.
class PhotoGuideCard extends StatelessWidget {
  const PhotoGuideCard({super.key});

  static const _icons = [
    Icons.verified_outlined,
    Icons.wb_sunny_outlined,
    Icons.center_focus_strong_rounded,
    Icons.blur_off_rounded,
    Icons.layers_clear_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    final tips = [s.photoTip1, s.photoTip2, s.photoTip3, s.photoTip4, s.photoTip5];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle, width: 1),
        boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
      ),
      child: Column(
        children: [
          for (var i = 0; i < tips.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colors.secondaryFixed,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    _icons[i],
                    size: 16,
                    color: colors.secondaryDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      tips[i],
                      style: context.appText.bodySm.copyWith(
                        color: colors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu informasi versi aplikasi, deskripsi model, dan disclaimer keamanan
/// pangan.
///
/// Dipakai bersama oleh Beranda dan Pengaturan.
class AboutAppCard extends StatelessWidget {
  const AboutAppCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.borderSubtle, width: 1),
            boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: AppColors.onAccent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.appName,
                          style: context.appText.headlineSm.copyWith(
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.aboutVersion,
                          style: context.appText.bodySm.copyWith(
                            color: colors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                s.aboutDescription,
                style: context.appText.bodySm.copyWith(
                  color: colors.textSecondary,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SafetyNoticeCard(
          title: s.disclaimerTitle,
          message: s.disclaimerMessage,
        ),
      ],
    );
  }
}
