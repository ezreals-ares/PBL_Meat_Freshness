import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../capture/scan_flow_helper.dart';
import '../l10n/app_strings.dart';
import '../providers/server_health_provider.dart';
import '../settings/settings_screen.dart';
import '../theme/theme.dart';
import '../widgets/guide_and_about_cards.dart';
import '../widgets/safety_notice_card.dart';
import 'widgets/home_hero_card.dart';
import 'widgets/home_section_cards.dart';

class HomeScreen extends StatefulWidget {
  /// Dipanggil oleh ShellScreen untuk navigasi ke tab lain (0=Beranda, 1=Pindai, 2=Riwayat).
  final void Function(int tabIndex)? onNavigateToTab;
  final GlobalKey? startCheckKey;
  final GlobalKey? settingsButtonKey;
  final VoidCallback? onReturnedFromSettings;
  final Future<String?> Function()? onPickGallery;

  const HomeScreen({
    super.key,
    this.onNavigateToTab,
    this.startCheckKey,
    this.settingsButtonKey,
    this.onReturnedFromSettings,
    this.onPickGallery,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isPickingGallery = false;

  @override
  Widget build(BuildContext context) {
    final serverHealth = Provider.of<ServerHealthProvider?>(context);
    final colors = context.appColors;
    final s = AppStrings.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: colors.bgCanvas,
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              await serverHealth?.checkHealth();
            },
            color: AppColors.primary,
            backgroundColor: colors.bgSurface,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildGreetingAppBar(context, serverHealth),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.margin,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.md),
                        HomeHeroCard(
                          startCheckKey: widget.startCheckKey,
                          onStartCheck: () => widget.onNavigateToTab?.call(1),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _buildSectionHeader(s.sectionQuickActions),
                        const SizedBox(height: 12),
                        _buildQuickActions(context),
                        const SizedBox(height: AppSpacing.lg),
                        _buildSectionHeader(s.sectionGuideSafety),
                        const SizedBox(height: 12),
                        // Panduan foto memakai widget bersama Pengaturan;
                        // kartu "MeatFresh AI" kini hanya tampil di Pengaturan.
                        const PhotoGuideCard(),
                        const SizedBox(height: 12),
                        SafetyNoticeCard(
                          title: s.disclaimerTitle,
                          message: s.disclaimerMessage,
                        ),
                      ],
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

  Widget _buildGreetingAppBar(
    BuildContext context,
    ServerHealthProvider? serverHealth,
  ) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.md,
        AppSpacing.margin,
        4,
      ),
      child: Row(
        children: [
          Container(
            key: const Key('home_app_icon'),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: [AppShadows.glow(AppColors.accent, alpha: 0.30)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Image.asset(
                'assets/images/icon_app.png',
                width: 46,
                height: 46,
                fit: BoxFit.cover,
                cacheWidth: 184,
                cacheHeight: 184,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.restaurant_menu_rounded,
                  color: AppColors.onAccent,
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        s.greeting,
                        style: AppTextStyles.labelMd.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildServerStatusBadge(serverHealth),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  'MEATFRESH AI',
                  style: context.appText.headlineSm.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          HomeIconCircleAction(
            key: widget.settingsButtonKey,
            icon: Icons.settings_rounded,
            tooltip: s.settingsTooltip,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              widget.onReturnedFromSettings?.call();
            },
          ),
        ],
      ),
    );
  }

  /// Pil status server ringkas di header Beranda.
  ///
  /// `ServerHealthProvider` bersifat opsional agar HomeScreen tetap dapat
  /// dirender pada widget test terisolasi tanpa provider.
  Widget _buildServerStatusBadge(ServerHealthProvider? serverHealth) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    final isOnline = serverHealth?.isOnline ?? false;
    final isChecking = serverHealth?.isChecking ?? false;

    final (backgroundColor, dotColor, textColor, label) = isOnline
        ? (
            colors.statusFreshSoft,
            AppColors.statusFresh,
            colors.statusFreshInk,
            s.statusOnline,
          )
        : isChecking
        ? (colors.accentSoft, colors.amberInk, colors.amberInk, s.statusChecking)
        : (
            colors.statusSpoiledSoft,
            AppColors.statusSpoiled,
            colors.statusSpoiledInk,
            s.statusOffline,
          );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: serverHealth == null
          ? null
          : () {
              serverHealth.checkHealth();
            },
      child: Container(
        key: const Key('home_server_status_badge'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSm.copyWith(
                color: textColor,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: context.appText.headlineSm.copyWith(fontSize: 17),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Future<void> _handleDirectUploadFromGallery(BuildContext context) async {
    if (_isPickingGallery) return;
    _isPickingGallery = true;
    try {
      final path = widget.onPickGallery != null
          ? await widget.onPickGallery!()
          : await pickMeatImageFromGallery();
      if (path != null && context.mounted) {
        await openMeatPreviewAndAnalyze(
          context,
          path,
          onScanAgain: () => widget.onNavigateToTab?.call(1),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context, listen: false).galleryError)),
        );
      }
    } finally {
      _isPickingGallery = false;
    }
  }

  Widget _buildQuickActions(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Row(
      children: [
        Expanded(
          child: QuickFeatureCard(
            title: s.quickHistoryTitle,
            subtitle: s.quickHistorySubtitle,
            icon: Icons.history_rounded,
            bannerColor: colors.secondaryFixed,
            iconBgColor: AppColors.secondary,
            iconColor: Colors.white,
            accentDotColor: AppColors.tertiary,
            onTap: () => widget.onNavigateToTab?.call(2),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: QuickFeatureCard(
            title: s.quickUploadTitle,
            subtitle: s.quickUploadSubtitle,
            icon: Icons.photo_library_rounded,
            bannerColor: colors.accentSoft,
            iconBgColor: AppColors.accent,
            iconColor: AppColors.onAccent,
            accentDotColor: AppColors.primary,
            onTap: () => _handleDirectUploadFromGallery(context),
          ),
        ),
      ],
    );
  }
}
