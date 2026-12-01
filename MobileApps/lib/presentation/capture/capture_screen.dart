import 'dart:async';
import 'package:camera/camera.dart' show CameraException;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/ftue_provider.dart';
import '../theme/theme.dart';
import '../widgets/coach_mark_overlay.dart';
import 'capture_camera_service.dart';
import 'scan_flow_helper.dart';
import 'widgets/capture_action_card.dart';
import 'widgets/capture_viewfinder.dart';

class CaptureScreen extends StatefulWidget {
  final bool isActive;
  final bool isFtueAllowed;
  final CaptureCameraService? cameraService;
  final Future<String?> Function()? onPickGallery;
  final Future<String?> Function()? onFallbackCamera;

  const CaptureScreen({
    super.key,
    this.isActive = true,
    this.isFtueAllowed = true,
    this.cameraService,
    this.onPickGallery,
    this.onFallbackCamera,
  });

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final ImagePicker _picker = ImagePicker();
  late final CaptureCameraService _cameraService =
      widget.cameraService ?? DeviceCaptureCameraService();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  CaptureCameraStatus _cameraStatus = CaptureCameraStatus.idle;
  String? _cameraError;
  String? _frozenCapturePath;
  bool _isFlashOn = false;
  bool _isCapturing = false;
  bool _isRouteCovered = false;
  bool _isRequestingPermission = false;
  bool _openedSystemSettings = false;
  bool _permissionDeniedThisSession = false;
  int _lifecycleToken = 0;

  final GlobalKey _viewfinderTourKey = GlobalKey();
  final GlobalKey _shutterTourKey = GlobalKey();
  final GlobalKey _galleryTourKey = GlobalKey();

  late final List<CoachMarkStep> _scanTourSteps;

  OverlayEntry? _scanTourOverlay;
  bool _scanTourScheduled = false;

  bool get _shouldCameraBeActive => widget.isActive && !_isRouteCovered;

  bool _isPermissionCameraException(CameraException e) {
    final code = e.code.toLowerCase();
    return code.contains('cameraaccess') || code.contains('permission');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scanTourSteps = [
      CoachMarkStep(
        targetKey: _viewfinderTourKey,
        title: 'Kotak Kamera Langsung',
        description:
            'Arahkan kamera 15–30 cm ke permukaan daging. Ketuk layar untuk fokus atau pakai tombol flash.',
        icon: Icons.center_focus_strong_rounded,
        borderRadius: AppRadius.xl,
      ),
      CoachMarkStep(
        targetKey: _shutterTourKey,
        title: 'Ambil Foto Daging',
        description:
            'Tekan tombol ini untuk memotret daging dan lanjut ke pratinjau analisis AI.',
        icon: Icons.photo_camera_rounded,
        borderRadius: AppRadius.lg,
      ),
      CoachMarkStep(
        targetKey: _galleryTourKey,
        title: 'Unggah dari Galeri',
        description:
            'Punya foto daging tersimpan? Ketuk tombol ringkas ini untuk memilih foto dari galeri.',
        icon: Icons.add_photo_alternate_rounded,
        borderRadius: AppRadius.full,
      ),
    ];
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (_shouldCameraBeActive) {
      unawaited(_activateCamera());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Provider.of<FtueProvider?>(context);
    _syncScanTourOverlay();
  }

  @override
  void didUpdateWidget(covariant CaptureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _frozenCapturePath = null;
      _permissionDeniedThisSession = false;
      unawaited(_activateCamera());
    } else if (oldWidget.isActive && !widget.isActive) {
      _removeScanTourOverlay();
      unawaited(_deactivateCamera(clearFrozenCapture: true));
    } else if (oldWidget.isFtueAllowed != widget.isFtueAllowed) {
      _syncScanTourOverlay();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isRequestingPermission) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_cameraStatus == CaptureCameraStatus.ready ||
          _cameraStatus == CaptureCameraStatus.initializing) {
        unawaited(_deactivateCamera(resetToIdle: true));
      }
    } else if (state == AppLifecycleState.resumed) {
      if (!_shouldCameraBeActive) return;

      if (_openedSystemSettings) {
        _openedSystemSettings = false;
        _permissionDeniedThisSession = false;
        unawaited(_activateCamera(allowPrompt: false));
      } else if (!_permissionDeniedThisSession &&
          _cameraStatus != CaptureCameraStatus.ready &&
          _cameraStatus != CaptureCameraStatus.initializing) {
        unawaited(_activateCamera(allowPrompt: false));
      }
    }
  }

  @override
  void dispose() {
    _removeScanTourOverlay();
    WidgetsBinding.instance.removeObserver(this);
    _lifecycleToken++;
    unawaited(_cameraService.disposeController());
    _pulseController.dispose();
    super.dispose();
  }

  void _removeScanTourOverlay() {
    final entry = _scanTourOverlay;
    _scanTourOverlay = null;
    if (entry != null) {
      try {
        entry.remove();
      } catch (_) {}
    }
  }

  void _syncScanTourOverlay() {
    final ftueProvider = Provider.of<FtueProvider?>(context, listen: false);
    final isCurrentRoute =
        widget.isFtueAllowed && (ModalRoute.of(context)?.isCurrent ?? true);
    final canShow = ftueProvider != null &&
        ftueProvider.shouldShowScanTour &&
        widget.isActive &&
        isCurrentRoute &&
        !_isRouteCovered &&
        !_isRequestingPermission &&
        _cameraStatus != CaptureCameraStatus.initializing &&
        _cameraStatus != CaptureCameraStatus.idle;

    if (!canShow) {
      _scanTourScheduled = false;
      if (ftueProvider == null ||
          !ftueProvider.isFtueEnabled ||
          !widget.isActive ||
          !isCurrentRoute ||
          _isRouteCovered) {
        _removeScanTourOverlay();
      }
      return;
    }

    if (_scanTourOverlay != null || _scanTourScheduled) return;
    _scanTourScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scanTourScheduled = false;
      if (!mounted) return;
      final latest = Provider.of<FtueProvider?>(context, listen: false);
      final currentRoute =
          widget.isFtueAllowed && (ModalRoute.of(context)?.isCurrent ?? true);
      if (latest == null ||
          !latest.shouldShowScanTour ||
          !widget.isActive ||
          !currentRoute ||
          _isRouteCovered ||
          _isRequestingPermission ||
          _cameraStatus == CaptureCameraStatus.initializing ||
          _cameraStatus == CaptureCameraStatus.idle ||
          _scanTourOverlay != null) {
        return;
      }
      final overlay = Overlay.maybeOf(context);
      if (overlay == null) return;

      final entry = OverlayEntry(
        builder: (_) => CoachMarkOverlay(
          steps: _scanTourSteps,
          onComplete: () {
            _removeScanTourOverlay();
            unawaited(latest.completeScanTour());
          },
          onSkip: () {
            _removeScanTourOverlay();
            unawaited(latest.completeScanTour());
          },
        ),
      );
      _scanTourOverlay = entry;
      overlay.insert(entry);
    });
  }

  Future<void> _activateCamera({bool allowPrompt = true}) async {
    if (!_shouldCameraBeActive) return;
    final token = ++_lifecycleToken;

    if (mounted) {
      setState(() {
        _cameraStatus = CaptureCameraStatus.initializing;
        _cameraError = null;
        _frozenCapturePath = null;
        _isFlashOn = false;
      });
    }

    try {
      var permission = await _cameraService.checkPermission();
      if (!mounted || token != _lifecycleToken || !_shouldCameraBeActive) {
        return;
      }

      if (permission == CaptureCameraPermissionState.denied && allowPrompt) {
        _isRequestingPermission = true;
        try {
          permission = await _cameraService.requestPermission();
        } finally {
          _isRequestingPermission = false;
        }
        if (!mounted || token != _lifecycleToken || !_shouldCameraBeActive) {
          return;
        }
      }

      if (permission == CaptureCameraPermissionState.denied) {
        _permissionDeniedThisSession = true;
        setState(() {
          _cameraStatus = CaptureCameraStatus.permissionDenied;
        });
        _syncScanTourOverlay();
        return;
      }

      if (permission == CaptureCameraPermissionState.permanentlyDenied) {
        _permissionDeniedThisSession = true;
        setState(() {
          _cameraStatus = CaptureCameraStatus.permissionPermanentlyDenied;
        });
        _syncScanTourOverlay();
        return;
      }

      try {
        await _cameraService.initialize();
      } on MissingPluginException {
        rethrow;
      } on UnimplementedError {
        rethrow;
      } on CameraException catch (e) {
        if (_isPermissionCameraException(e)) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (!mounted || token != _lifecycleToken || !_shouldCameraBeActive) {
          return;
        }
        await _cameraService.initialize();
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (!mounted || token != _lifecycleToken || !_shouldCameraBeActive) {
          return;
        }
        await _cameraService.initialize();
      }

      if (!mounted || token != _lifecycleToken || !_shouldCameraBeActive) {
        await _cameraService.disposeController();
        return;
      }

      setState(() {
        _cameraStatus = CaptureCameraStatus.ready;
        _isFlashOn = _cameraService.isFlashOn;
        _cameraError = null;
      });
      _syncScanTourOverlay();
    } on MissingPluginException {
      if (!mounted || token != _lifecycleToken) return;
      setState(() {
        _cameraStatus = CaptureCameraStatus.unavailable;
        _cameraError = 'Pratinjau kamera tidak tersedia di perangkat ini.';
      });
      _syncScanTourOverlay();
    } on UnimplementedError {
      if (!mounted || token != _lifecycleToken) return;
      setState(() {
        _cameraStatus = CaptureCameraStatus.unavailable;
        _cameraError = 'Pratinjau kamera tidak tersedia di perangkat ini.';
      });
      _syncScanTourOverlay();
    } on CameraException catch (e, st) {
      if (!mounted || token != _lifecycleToken) return;
      if (_isPermissionCameraException(e)) {
        _permissionDeniedThisSession = true;
        setState(() {
          _cameraStatus = CaptureCameraStatus.permissionDenied;
        });
        _syncScanTourOverlay();
        return;
      }
      debugPrint('CaptureScreen gagal menyalakan kamera: $e\n$st');
      setState(() {
        _cameraStatus = CaptureCameraStatus.error;
        _cameraError =
            'Gagal menyalakan kamera. Coba lagi atau gunakan tombol Ambil Foto.';
      });
      _syncScanTourOverlay();
    } catch (e, st) {
      if (!mounted || token != _lifecycleToken) return;
      debugPrint('CaptureScreen gagal menyalakan kamera: $e\n$st');
      setState(() {
        _cameraStatus = CaptureCameraStatus.error;
        _cameraError =
            'Gagal menyalakan kamera. Coba lagi atau gunakan tombol Ambil Foto.';
      });
      _syncScanTourOverlay();
    }
  }

  Future<void> _deactivateCamera({
    bool resetToIdle = true,
    String? freezeImagePath,
    bool clearFrozenCapture = false,
  }) async {
    _lifecycleToken++;
    if (mounted) {
      setState(() {
        _isFlashOn = false;
        if (freezeImagePath != null) {
          _frozenCapturePath = freezeImagePath;
        } else if (clearFrozenCapture) {
          _frozenCapturePath = null;
        }
        if (resetToIdle &&
            (_cameraStatus == CaptureCameraStatus.ready ||
                _cameraStatus == CaptureCameraStatus.initializing)) {
          _cameraStatus = CaptureCameraStatus.idle;
        }
      });
    }
    await _cameraService.disposeController();
  }

  Future<void> _handleCaptureAction() async {
    if (_isCapturing) return;

    if (_cameraStatus == CaptureCameraStatus.ready &&
        _cameraService.isInitialized) {
      setState(() => _isCapturing = true);
      try {
        final path = await _cameraService.takePicture();
        if (path != null && mounted) {
          _isRouteCovered = true;
          _removeScanTourOverlay();
          await _deactivateCamera(freezeImagePath: path);
          if (!mounted) return;
          setState(() => _isCapturing = false);
          await _navigateToPreview(path);
          _isRouteCovered = false;
          if (mounted) {
            if (widget.isActive) {
              unawaited(_activateCamera(allowPrompt: false));
            } else if (_frozenCapturePath != null) {
              setState(() => _frozenCapturePath = null);
            }
          }
        } else if (mounted) {
          setState(() => _isCapturing = false);
        }
      } catch (_) {
        if (mounted) {
          setState(() => _isCapturing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal mengambil foto. Coba lagi.'),
            ),
          );
        }
      }
      return;
    }

    if (_cameraStatus == CaptureCameraStatus.permissionDenied) {
      _permissionDeniedThisSession = false;
      await _activateCamera(allowPrompt: true);
      return;
    }

    if (_cameraStatus == CaptureCameraStatus.permissionPermanentlyDenied) {
      await _handleOpenSettings();
      return;
    }

    await _pickFromFallbackCamera();
  }

  Future<void> _pickFromFallbackCamera() async {
    _isRouteCovered = true;
    _removeScanTourOverlay();
    await _deactivateCamera();
    try {
      final path = widget.onFallbackCamera != null
          ? await widget.onFallbackCamera!()
          : (await _picker.pickImage(
              source: ImageSource.camera,
              imageQuality: 85,
              maxWidth: 1920,
            ))
              ?.path;
      if (path != null && mounted) {
        await _navigateToPreview(path);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Akses kamera diperlukan. Aktifkan izin di pengaturan.'),
          ),
        );
      }
    } finally {
      _isRouteCovered = false;
      if (mounted && widget.isActive) {
        unawaited(_activateCamera(allowPrompt: false));
      }
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isCapturing) return;

    _isRouteCovered = true;
    _removeScanTourOverlay();
    await _deactivateCamera();
    try {
      final path = widget.onPickGallery != null
          ? await widget.onPickGallery!()
          : await pickMeatImageFromGallery(picker: _picker);
      if (path != null && mounted) {
        await _navigateToPreview(path);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Tidak dapat mengakses galeri. Periksa izin aplikasi.'),
          ),
        );
      }
    } finally {
      _isRouteCovered = false;
      if (mounted && widget.isActive) {
        unawaited(_activateCamera(allowPrompt: false));
      }
    }
  }

  Future<void> _handleToggleFlash() async {
    try {
      final next = await _cameraService.toggleFlash();
      if (mounted) {
        setState(() => _isFlashOn = next);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lampu kilat tidak didukung perangkat ini.'),
          ),
        );
      }
    }
  }

  void _handleTapFocus(Offset normalizedPoint) {
    unawaited(_cameraService.setFocusPoint(normalizedPoint));
  }

  Future<void> _handleOpenSettings() async {
    _openedSystemSettings = true;
    await _cameraService.openSystemSettings();
  }

  Future<void> _navigateToPreview(String imagePath) {
    return openMeatPreviewAndAnalyze(context, imagePath);
  }

  @override
  Widget build(BuildContext context) {
    final previewWidget = _cameraStatus == CaptureCameraStatus.ready
        ? _cameraService.buildPreview(context)
        : null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCurvedHeader(),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  14,
                  AppSpacing.margin,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyedSubtree(
                      key: _viewfinderTourKey,
                      child: CaptureViewfinder(
                        status: _cameraStatus,
                        previewWidget: previewWidget,
                        frozenImagePath: _frozenCapturePath,
                        pulseAnimation: _pulseAnimation,
                        isFlashOn: _isFlashOn,
                        isCapturing: _isCapturing,
                        statusMessage: _cameraError,
                        onToggleFlash: _handleToggleFlash,
                        onTapFocus: _handleTapFocus,
                        onRequestPermission: () {
                          _permissionDeniedThisSession = false;
                          unawaited(_activateCamera(allowPrompt: true));
                        },
                        onOpenSettings: _handleOpenSettings,
                        onRetry: () {
                          _permissionDeniedThisSession = false;
                          unawaited(_activateCamera(allowPrompt: true));
                        },
                        onFallbackTap: _pickFromFallbackCamera,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const CaptureTipsRow(),
                    const SizedBox(height: 14),
                    KeyedSubtree(
                      key: _shutterTourKey,
                      child: CaptureShutterButton(
                        key: const Key('capture_shutter_button'),
                        isCapturing: _isCapturing,
                        onTap: _handleCaptureAction,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: KeyedSubtree(
                        key: _galleryTourKey,
                        child: CompactGalleryButton(
                          key: const Key('capture_gallery_button'),
                          onTap: _isCapturing ? null : _pickFromGallery,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurvedHeader() {
    final isLive = _cameraStatus == CaptureCameraStatus.ready;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.tertiary, AppColors.primary],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.xl),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            12,
            AppSpacing.margin,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'ANALISIS VISUAL',
                            style: AppTextStyles.labelSm.copyWith(
                              color: Colors.white,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isLive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.20),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.statusFresh,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'KAMERA AKTIF',
                              style: AppTextStyles.labelSm.copyWith(
                                color: Colors.white,
                                fontSize: 10,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'AMBIL ATAU PILIH FOTO',
                  maxLines: 1,
                  style: AppTextStyles.headlineLgMobile.copyWith(
                    color: Colors.white,
                    fontSize: 20,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Arahkan kamera ke permukaan daging dengan pencahayaan merata.',
                style: AppTextStyles.bodySm.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
