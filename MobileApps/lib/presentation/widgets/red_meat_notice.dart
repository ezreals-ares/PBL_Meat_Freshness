import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Judul banner cakupan aplikasi.
const String kRedMeatScopeTitle = 'Khusus Daging Merah';

/// Pesan ringkas bahwa MeatFresh AI hanya untuk daging merah, bukan unggas.
const String kRedMeatScopeMessage =
    'Pemindaian dirancang untuk daging merah — sapi, kambing, domba, dan babi. '
    'Bukan untuk daging putih/unggas seperti ayam atau bebek.';

/// Key banner cakupan daging merah pada Beranda.
const Key kHomeRedMeatNoticeKey = Key('home_red_meat_notice');

/// Key banner cakupan daging merah pada Pengaturan.
const Key kSettingsRedMeatNoticeKey = Key('settings_red_meat_notice');

/// Banner ringkas "khusus daging merah" bergaya Fresh Meat Culinary.
///
/// Non-intrusif: satu kartu lembut dengan ikon, judul pendek, dan satu paragraf
/// penjelasan yang membungkus rapi pada layar sempit (`360x800`).
class RedMeatNoticeCard extends StatelessWidget {
  /// Versi lebih rapat untuk kartu Pengaturan.
  final bool compact;

  const RedMeatNoticeCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: compact ? 32 : 36,
            height: compact ? 32 : 36,
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              Icons.info_outline_rounded,
              size: compact ? 17 : 19,
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: compact ? 10 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kRedMeatScopeTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMd.copyWith(
                    color: colors.primaryDark,
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 12 : 12.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  kRedMeatScopeMessage,
                  style: AppTextStyles.bodySm.copyWith(
                    color: colors.textSecondary,
                    fontSize: compact ? 11.5 : 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
