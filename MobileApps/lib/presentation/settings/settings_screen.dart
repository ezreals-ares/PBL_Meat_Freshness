import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../domain/models/app_settings.dart';
import '../l10n/app_strings.dart';
import '../providers/app_settings_provider.dart';
import '../providers/ftue_provider.dart';
import '../theme/theme.dart';
import '../widgets/curved_app_bar.dart';
import '../widgets/guide_and_about_cards.dart';
import 'widgets/settings_cards.dart';

/// Layar Pengaturan — izin perangkat, panduan, dan tentang aplikasi.
class SettingsScreen extends StatefulWidget {
  final Future<({bool cameraGranted, bool galleryGranted})> Function()?
  loadPermissions;
  final Future<({bool camera, bool gallery})> Function()? loadPermanentlyDenied;
  final Future<bool> Function()? onRequestCameraPermission;
  final Future<bool> Function()? onRequestGalleryPermission;
  final Future<bool> Function()? onOpenSystemSettings;

  const SettingsScreen({
    super.key,
    this.loadPermissions,
    this.loadPermanentlyDenied,
    this.onRequestCameraPermission,
    this.onRequestGalleryPermission,
    this.onOpenSystemSettings,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  bool _cameraGranted = false;
  bool _galleryGranted = false;
  bool _cameraPermanentlyDenied = false;
  bool _galleryPermanentlyDenied = false;
  bool _fallbackFtueEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    final result = await (widget.loadPermissions != null
        ? widget.loadPermissions!()
        : _defaultLoadPermissions());
    final permanentDenials = widget.loadPermanentlyDenied != null
        ? await widget.loadPermanentlyDenied!()
        : widget.loadPermissions != null
        ? (camera: false, gallery: false)
        : await _defaultLoadPermanentlyDenied();
    if (!mounted) return;
    setState(() {
      _cameraGranted = result.cameraGranted;
      _galleryGranted = result.galleryGranted;
      _cameraPermanentlyDenied = permanentDenials.camera;
      _galleryPermanentlyDenied = permanentDenials.gallery;
    });
  }

  Future<({bool camera, bool gallery})> _defaultLoadPermanentlyDenied() async {
    try {
      final cameraStatus = await Permission.camera.status;
      final photosStatus = await Permission.photos.status;
      var galleryPermanentlyDenied = photosStatus.isPermanentlyDenied;
      if (!photosStatus.isGranted && !photosStatus.isLimited) {
        final storageStatus = await Permission.storage.status;
        galleryPermanentlyDenied =
            galleryPermanentlyDenied || storageStatus.isPermanentlyDenied;
      }
      return (
        camera: cameraStatus.isPermanentlyDenied,
        gallery: galleryPermanentlyDenied,
      );
    } catch (_) {
      return (camera: false, gallery: false);
    }
  }

  Future<({bool cameraGranted, bool galleryGranted})>
  _defaultLoadPermissions() async {
    try {
      final cameraStatus = await Permission.camera.status;
      final photosStatus = await Permission.photos.status;
      var galleryGranted = photosStatus.isGranted || photosStatus.isLimited;
      if (!galleryGranted) {
        final storageStatus = await Permission.storage.status;
        galleryGranted = storageStatus.isGranted || storageStatus.isLimited;
      }
      return (
        cameraGranted: cameraStatus.isGranted,
        galleryGranted: galleryGranted,
      );
    } catch (_) {
      return (cameraGranted: false, galleryGranted: false);
    }
  }

  Future<void> _requestCameraPermission() async {
    if (widget.onRequestCameraPermission != null) {
      final granted = await widget.onRequestCameraPermission!();
      if (!mounted) return;
      setState(() => _cameraGranted = granted);
      return;
    }
    final PermissionStatus status;
    try {
      status = await Permission.camera.request();
    } on PlatformException {
      _showPermissionRequestError();
      return;
    } on MissingPluginException {
      _showPermissionRequestError();
      return;
    }
    if (!mounted) return;
    setState(() {
      _cameraGranted = status.isGranted;
      _cameraPermanentlyDenied = status.isPermanentlyDenied;
    });
  }

  Future<void> _requestGalleryPermission() async {
    if (widget.onRequestGalleryPermission != null) {
      final granted = await widget.onRequestGalleryPermission!();
      if (!mounted) return;
      setState(() => _galleryGranted = granted);
      return;
    }
    PermissionStatus status;
    try {
      final photosStatus = await Permission.photos.request();
      status = photosStatus;
      if (!photosStatus.isGranted && !photosStatus.isLimited) {
        status = await Permission.storage.request();
      }
    } on PlatformException {
      _showPermissionRequestError();
      return;
    } on MissingPluginException {
      _showPermissionRequestError();
      return;
    }
    if (!mounted) return;
    setState(() {
      _galleryGranted = status.isGranted || status.isLimited;
      _galleryPermanentlyDenied = status.isPermanentlyDenied;
    });
  }

  void _showPermissionRequestError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context, listen: false).permissionErrorSnack)),
    );
  }

  Future<void> _openSystemSettings() async {
    if (widget.onOpenSystemSettings != null) {
      await widget.onOpenSystemSettings!();
      return;
    }
    try {
      await openAppSettings();
    } catch (_) {}
  }

  Future<void> _handleToggleFtue(bool value, FtueProvider? ftueProvider) async {
    if (ftueProvider != null) {
      await ftueProvider.setFtueEnabled(value);
    } else {
      setState(() => _fallbackFtueEnabled = value);
    }
  }

  Future<void> _handleReplayFtue(FtueProvider? ftueProvider) async {
    if (ftueProvider != null) {
      await ftueProvider.resetTours();
    } else {
      setState(() => _fallbackFtueEnabled = true);
    }
    if (!mounted) return;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _handleDarkModeChanged(
    bool value,
    AppSettingsProvider? provider,
  ) async {
    if (provider != null) {
      await provider.setDarkMode(value);
    }
  }

  Future<void> _handleLocaleChanged(
    AppLocale locale,
    AppSettingsProvider? provider,
  ) async {
    if (provider != null) {
      await provider.setLocale(locale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ftueProvider = Provider.of<FtueProvider?>(context);
    final settingsProvider = Provider.of<AppSettingsProvider?>(context);
    final isFtueEnabled = ftueProvider?.isFtueEnabled ?? _fallbackFtueEnabled;
    final s = AppStrings.of(context);
    final colors = context.appColors;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.bgCanvas,
        body: Column(
          children: [
            CurvedAppBar(
              title: s.settingsTitle,
              onBack: () => Navigator.pop(context),
              trailing: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.settings_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  AppSpacing.md,
                  AppSpacing.margin,
                  32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SettingsSectionHeader(
                      title: s.sectionPermissions,
                      badgeText: s.badgeAccess,
                    ),
                    const SizedBox(height: 10),
                    DevicePermissionsCard(
                      cameraGranted: _cameraGranted,
                      galleryGranted: _galleryGranted,
                      cameraPermanentlyDenied: _cameraPermanentlyDenied,
                      galleryPermanentlyDenied: _galleryPermanentlyDenied,
                      onRequestCamera: _requestCameraPermission,
                      onRequestGallery: _requestGalleryPermission,
                      onOpenSystemSettings: _openSystemSettings,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SettingsSectionHeader(
                      title: s.sectionAppearance,
                      badgeText: s.badgeDisplay,
                    ),
                    const SizedBox(height: 10),
                    AppearanceSettingsCard(
                      isDarkMode: settingsProvider?.isDarkMode ?? false,
                      onDarkModeChanged: (value) =>
                          _handleDarkModeChanged(value, settingsProvider),
                      locale: settingsProvider?.locale ?? AppLocale.id,
                      onLocaleChanged: (locale) =>
                          _handleLocaleChanged(locale, settingsProvider),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SettingsSectionHeader(
                      title: s.sectionGuideAbout,
                      badgeText: s.badgeInfo,
                    ),
                    const SizedBox(height: 10),
                    FtueSettingsCard(
                      isEnabled: isFtueEnabled,
                      onToggle: (value) =>
                          _handleToggleFtue(value, ftueProvider),
                      onReplayTour: () => _handleReplayFtue(ftueProvider),
                    ),
                    const SizedBox(height: 12),
                    const PhotoGuideCard(),
                    const SizedBox(height: 12),
                    const AboutAppCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
