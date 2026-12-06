import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../theme/theme.dart';
import '../../widgets/vector_illustrations.dart';
import '../capture_camera_service.dart';

/// Area viewfinder interaktif yang menampilkan pratinjau kamera langsung
/// serta menangani status izin, fokus sentuh, flash, dan fallback pada CaptureScreen.
class CaptureViewfinder extends StatefulWidget {
  final CaptureCameraStatus status;
  final Widget? previewWidget;
  final String? frozenImagePath;
  final Animation<double> pulseAnimation;
  final bool isFlashOn;
  final bool isCapturing;
  final String? statusMessage;
  final VoidCallback? onToggleFlash;
  final ValueChanged<Offset>? onTapFocus;
  final VoidCallback? onRequestPermission;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onRetry;
  final VoidCallback? onFallbackTap;

  /// Saat `true`, status `initializing` tanpa frame beku tidak menampilkan
  /// spinner/teks "Menyalakan kamera..." melainkan latar viewfinder gelap yang
  /// bersih. Dipakai untuk auto-resume kamera secara diam-diam (mis. kembali
  /// dari rute non-kamera) agar transisi tidak berkedip.
  final bool suppressInitializingIndicator;

  const CaptureViewfinder({
    super.key,
    required this.status,
    required this.pulseAnimation,
    this.previewWidget,
    this.frozenImagePath,
    this.isFlashOn = false,
    this.isCapturing = false,
    this.statusMessage,
    this.onToggleFlash,
    this.onTapFocus,
    this.onRequestPermission,
    this.onOpenSettings,
    this.onRetry,
    this.onFallbackTap,
    this.suppressInitializingIndicator = false,
  });

  @override
  State<CaptureViewfinder> createState() => _CaptureViewfinderState();
}

class _CaptureViewfinderState extends State<CaptureViewfinder> {
  Offset? _focusPosition;
  Timer? _focusTimer;

  @override
  void didUpdateWidget(covariant CaptureViewfinder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status == CaptureCameraStatus.ready &&
        widget.status != CaptureCameraStatus.ready) {
      _clearFocusIndicator();
    }
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    super.dispose();
  }

  void _clearFocusIndicator() {
    _focusTimer?.cancel();
    _focusTimer = null;
    if (_focusPosition != null) {
      _focusPosition = null;
    }
  }

  void _handlePreviewTapUp(TapUpDetails details, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    if (width <= 0 || height <= 0) return;

    final local = details.localPosition;
    final normalized = Offset(
      (local.dx / width).clamp(0.0, 1.0).toDouble(),
      (local.dy / height).clamp(0.0, 1.0).toDouble(),
    );

    _focusTimer?.cancel();
    setState(() {
      _focusPosition = local;
    });
    _focusTimer = Timer(const Duration(milliseconds: 750), () {
      if (!mounted) return;
      setState(() {
        _focusPosition = null;
      });
    });

    widget.onTapFocus?.call(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AspectRatio(
      aspectRatio: 1 / 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: _buildStateContent(),
        ),
      ),
    );
  }

  Widget _buildStateContent() {
    if (widget.frozenImagePath != null) {
      return _buildFrozenCaptureView(widget.frozenImagePath!);
    }
    if (widget.status == CaptureCameraStatus.ready &&
        widget.previewWidget != null) {
      return _buildLiveCameraView();
    }
    if (widget.status == CaptureCameraStatus.idle) {
      return _buildStandbyView();
    }
    if (widget.status == CaptureCameraStatus.permissionDenied ||
        widget.status == CaptureCameraStatus.permissionPermanentlyDenied) {
      return _buildPermissionView(
        permanentlyDenied:
            widget.status == CaptureCameraStatus.permissionPermanentlyDenied,
      );
    }
    if (widget.status == CaptureCameraStatus.unavailable ||
        widget.status == CaptureCameraStatus.error) {
      return _buildUnavailableView();
    }
    if (widget.suppressInitializingIndicator) {
      return _buildSilentInitializingView();
    }
    return _buildInitializingView();
  }

  Widget _buildLiveCameraView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _handlePreviewTapUp(details, constraints),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  widget.previewWidget!,
                  IgnorePointer(
                    child: CustomPaint(painter: _ViewfinderGridPainter()),
                  ),
                ],
              ),
            ),
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.34),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.34),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.65),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            if (_focusPosition != null)
              IgnorePointer(
                child: Stack(
                  children: [
                    Positioned(
                      left: (_focusPosition!.dx - 26)
                          .clamp(8.0, (constraints.maxWidth - 60).clamp(8.0, double.infinity)),
                      top: (_focusPosition!.dy - 26)
                          .clamp(8.0, (constraints.maxHeight - 60).clamp(8.0, double.infinity)),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.accent,
                            width: 2.2,
                          ),
                          color: AppColors.accent.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ..._buildCornerBrackets(),
            Positioned(
              top: 54,
              right: 14,
              child: Tooltip(
                message: AppStrings.of(context).flashTooltip,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('capture_flash_button'),
                    onTap: widget.onToggleFlash,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.42),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: widget.isFlashOn
                                  ? AppColors.accent.withValues(alpha: 0.75)
                                  : Colors.white.withValues(alpha: 0.24),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            widget.isFlashOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                            size: 18,
                            color: widget.isFlashOn
                                ? AppColors.accent
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.38),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      AppStrings.of(context).tapToFocus,
                      style: AppTextStyles.labelSm.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.isCapturing)
              IgnorePointer(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.25),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFrozenCaptureView(String imagePath) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          File(imagePath),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              CustomPaint(painter: ScannerBackdropPainter()),
        ),
        ..._buildCornerBrackets(),
      ],
    );
  }

  /// Tampilan standby saat kamera belum dinyalakan secara manual.
  Widget _buildStandbyView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: ScannerBackdropPainter()),
        ..._buildCornerBrackets(),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.75),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.photo_camera_rounded,
                    size: 28,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppStrings.of(context).cameraInactiveTitle,
                  style: AppTextStyles.headlineSm.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.of(context).cameraInactiveBody,
                  style: AppTextStyles.bodySm.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Latar viewfinder gelap bersih tanpa teks/spinner, dipakai saat kamera
  /// dinyalakan ulang secara diam-diam agar tidak ada kedipan indikator.
  Widget _buildSilentInitializingView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: ScannerBackdropPainter()),
        ..._buildCornerBrackets(),
      ],
    );
  }

  Widget _buildInitializingView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: ScannerBackdropPainter()),
        ..._buildCornerBrackets(),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.75),
                    width: 1.5,
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppStrings.of(context).cameraTurningOn,
                style: AppTextStyles.labelMd.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionView({required bool permanentlyDenied}) {
    final s = AppStrings.of(context);
    final ctaLabel = permanentlyDenied ? s.openSettings : s.allowCamera;
    final onAction =
        permanentlyDenied ? widget.onOpenSettings : widget.onRequestPermission;

    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: ScannerBackdropPainter()),
        Container(color: Colors.black.withValues(alpha: 0.24)),
        ..._buildCornerBrackets(),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.75),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.videocam_off_rounded,
                    size: 26,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.cameraAccessRequired,
                  style: AppTextStyles.headlineSm.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  permanentlyDenied
                      ? s.cameraPermanentlyDeniedBody
                      : s.cameraAllowBody,
                  style: AppTextStyles.bodySm.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Material(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: InkWell(
                    onTap: onAction,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Text(
                        ctaLabel,
                        style: AppTextStyles.labelMd.copyWith(
                          color: AppColors.onAccent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnavailableView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onFallbackTap,
          child: CustomPaint(painter: ScannerBackdropPainter()),
        ),
        ..._buildCornerBrackets(),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: widget.onFallbackTap,
                  child: ScaleTransition(
                    scale: widget.pulseAnimation,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.14),
                        border: Border.all(
                          color: AppColors.accent,
                          width: 2.2,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.accent,
                          ),
                          child: const Icon(
                            Icons.center_focus_weak_rounded,
                            size: 21,
                            color: AppColors.onAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.statusMessage ?? AppStrings.of(context).cameraPreviewUnavailable,
                  style: AppTextStyles.bodySm.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Material(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: InkWell(
                    onTap: widget.onRetry,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.32),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        AppStrings.of(context).retryButton,
                        style: AppTextStyles.labelSm.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        IgnorePointer(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.30),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  AppStrings.of(context).tapTakePhotoToOpenCamera,
                  style: AppTextStyles.labelSm.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCornerBrackets() {
    return [
      Positioned(top: 18, left: 18, child: _buildBracket(true, true)),
      Positioned(
        top: 18,
        right: 18,
        child: _buildBracket(
          true,
          false,
          key: const Key('capture_bracket_top_right'),
        ),
      ),
      Positioned(bottom: 18, left: 18, child: _buildBracket(false, true)),
      Positioned(bottom: 18, right: 18, child: _buildBracket(false, false)),
    ];
  }

  Widget _buildBracket(bool isTop, bool isLeft, {Key? key}) {
    const side = BorderSide(color: AppColors.accent, width: 3.5);
    return IgnorePointer(
      child: Container(
        key: key,
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft:
                isTop && isLeft ? const Radius.circular(10) : Radius.zero,
            topRight:
                isTop && !isLeft ? const Radius.circular(10) : Radius.zero,
            bottomLeft:
                !isTop && isLeft ? const Radius.circular(10) : Radius.zero,
            bottomRight:
                !isTop && !isLeft ? const Radius.circular(10) : Radius.zero,
          ),
          border: Border(
            top: isTop ? side : BorderSide.none,
            bottom: !isTop ? side : BorderSide.none,
            left: isLeft ? side : BorderSide.none,
            right: !isLeft ? side : BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _ViewfinderGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(2 * size.width / 3, 0),
      Offset(2 * size.width / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height / 3),
      Offset(size.width, size.height / 3),
      paint,
    );
    canvas.drawLine(
      Offset(0, 2 * size.height / 3),
      Offset(size.width, 2 * size.height / 3),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Barisan chip tips pengambilan foto daging di bawah viewfinder.
class CaptureTipsRow extends StatelessWidget {
  const CaptureTipsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        _CaptureTipChip(
          icon: Icons.wb_sunny_outlined,
          label: s.captureTipLight,
        ),
        _CaptureTipChip(
          icon: Icons.center_focus_strong_outlined,
          label: s.captureTipFocus,
        ),
        _CaptureTipChip(
          icon: Icons.straighten_rounded,
          label: s.captureTipDistance,
        ),
      ],
    );
  }
}

class _CaptureTipChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _CaptureTipChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: colors.borderSubtle, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.tertiaryInk),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.labelSm.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
