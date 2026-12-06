import 'package:flutter/material.dart';

import '../../../domain/models/app_settings.dart';
import '../../l10n/app_strings.dart';
import '../../theme/theme.dart';
import '../../widgets/pressable_scale.dart';

/// Header seksi pada halaman Pengaturan dengan judul dan badge kategori.
class SettingsSectionHeader extends StatelessWidget {
  final String title;
  final String badgeText;

  const SettingsSectionHeader({
    super.key,
    required this.title,
    required this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            style: context.appText.headlineSm.copyWith(fontSize: 17),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: colors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Text(
            badgeText,
            style: context.appText.labelSm.copyWith(
              color: colors.primaryDark,
              fontSize: 10,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu status izin kamera & galeri perangkat + pintasan buka pengaturan sistem.
class DevicePermissionsCard extends StatelessWidget {
  final bool cameraGranted;
  final bool galleryGranted;
  final bool cameraPermanentlyDenied;
  final bool galleryPermanentlyDenied;
  final VoidCallback onRequestCamera;
  final VoidCallback onRequestGallery;
  final VoidCallback onOpenSystemSettings;

  const DevicePermissionsCard({
    super.key,
    required this.cameraGranted,
    required this.galleryGranted,
    this.cameraPermanentlyDenied = false,
    this.galleryPermanentlyDenied = false,
    required this.onRequestCamera,
    required this.onRequestGallery,
    required this.onOpenSystemSettings,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle, width: 1),
        boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PermissionRow(
            icon: Icons.camera_alt_rounded,
            title: s.cameraPermissionTitle,
            subtitle: s.cameraPermissionSubtitle,
            isGranted: cameraGranted,
            isPermanentlyDenied: cameraPermanentlyDenied,
            onRequest: onRequestCamera,
            onOpenSettings: onOpenSystemSettings,
          ),
          Divider(height: 20, color: colors.borderSubtle),
          _PermissionRow(
            icon: Icons.photo_library_rounded,
            title: s.galleryPermissionTitle,
            subtitle: s.galleryPermissionSubtitle,
            isGranted: galleryGranted,
            isPermanentlyDenied: galleryPermanentlyDenied,
            onRequest: onRequestGallery,
            onOpenSettings: onOpenSystemSettings,
          ),
          const SizedBox(height: 14),
          PressableScale(
            onTap: onOpenSystemSettings,
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: colors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.openSystemSettings,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.appText.labelSm.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isGranted;
  final bool isPermanentlyDenied;
  final VoidCallback onRequest;
  final VoidCallback onOpenSettings;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isGranted,
    required this.isPermanentlyDenied,
    required this.onRequest,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isGranted
                ? colors.statusFreshSoft
                : colors.surfaceContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isGranted ? AppColors.statusFresh : colors.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.appText.labelMd.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isPermanentlyDenied
                    ? s.permissionDeniedSuffix(subtitle)
                    : subtitle,
                style: context.appText.bodySm.copyWith(
                  color: isPermanentlyDenied
                      ? colors.amberInk
                      : colors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (isGranted)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: colors.statusFreshSoft,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Text(
              s.grantedBadge,
              style: context.appText.labelSm.copyWith(
                color: colors.statusFreshInk,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        else if (isPermanentlyDenied)
          GestureDetector(
            onTap: onOpenSettings,
            child: _AllowPill(text: s.openSettingsShort),
          )
        else
          GestureDetector(
            onTap: onRequest,
            child: _AllowPill(text: s.allowPermission),
          ),
      ],
    );
  }
}

class _AllowPill extends StatelessWidget {
  final String text;

  const _AllowPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: context.appText.labelSm.copyWith(
          color: colors.amberInk,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Kartu pengaturan aktif/nonaktif FTUE (First Time User Experience / Coach Marks).
class FtueSettingsCard extends StatelessWidget {
  final bool isEnabled;
  final ValueChanged<bool> onToggle;
  final VoidCallback onReplayTour;

  const FtueSettingsCard({
    super.key,
    required this.isEnabled,
    required this.onToggle,
    required this.onReplayTour,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle, width: 1),
        boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isEnabled
                      ? colors.accentSoft
                      : colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.tips_and_updates_rounded,
                  size: 20,
                  color: isEnabled ? colors.amberInk : colors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.ftueTitle,
                      style: context.appText.labelMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isEnabled ? s.ftueEnabledBody : s.ftueDisabledBody,
                      style: context.appText.bodySm.copyWith(
                        color: colors.textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                key: const Key('ftue_settings_switch'),
                value: isEnabled,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
                onChanged: onToggle,
              ),
            ],
          ),
          if (isEnabled) ...[
            const SizedBox(height: 12),
            PressableScale(
              onTap: onReplayTour,
              child: Container(
                key: const Key('ftue_replay_button'),
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.replay_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        s.ftueReplay,
                        style: context.appText.labelSm.copyWith(
                          color: colors.primaryDark,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu **Tampilan & Bahasa**: sakelar Dark Mode dan pemilih bahasa
/// Indonesia / English.
class AppearanceSettingsCard extends StatelessWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onDarkModeChanged;
  final AppLocale locale;
  final ValueChanged<AppLocale> onLocaleChanged;

  const AppearanceSettingsCard({
    super.key,
    required this.isDarkMode,
    required this.onDarkModeChanged,
    required this.locale,
    required this.onLocaleChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle, width: 1),
        boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDarkMode ? colors.primarySoft : colors.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  size: 20,
                  color: isDarkMode ? colors.primaryDark : colors.amberInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.darkModeTitle,
                      style: context.appText.labelMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isDarkMode
                          ? s.darkModeSubtitleOn
                          : s.darkModeSubtitleOff,
                      style: context.appText.bodySm.copyWith(
                        color: colors.textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                key: const Key('dark_mode_switch'),
                value: isDarkMode,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
                onChanged: onDarkModeChanged,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: colors.borderSubtle),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.translate_rounded,
                size: 18,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.languageTitle,
                  style: context.appText.labelMd.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            s.languageSubtitle,
            style: context.appText.bodySm.copyWith(
              color: colors.textSecondary,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _LanguageOption(
                  key: const Key('language_id_button'),
                  label: s.languageIndonesian,
                  isSelected: locale == AppLocale.id,
                  onTap: () => onLocaleChanged(AppLocale.id),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LanguageOption(
                  key: const Key('language_en_button'),
                  label: s.languageEnglish,
                  isSelected: locale == AppLocale.en,
                  onTap: () => onLocaleChanged(AppLocale.en),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageOption({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return PressableScale(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : colors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected ? AppColors.primary : colors.borderDefault,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.appText.labelSm.copyWith(
            color: isSelected ? AppColors.onPrimary : colors.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}
