import 'dart:async';

import 'package:camera/camera.dart' show CameraException;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/ftue_provider.dart';
import '../theme/theme.dart';
import '../widgets/coach_mark_overlay.dart';
import 'capture_camera_service.dart';
import 'scan_flow_helper.dart';
import 'widgets/capture_action_card.dart';
import 'widgets/capture_viewfinder.dart';

/// Jenis pesan galat kamera yang ditampilkan di viewfinder.
enum _CameraErrorKind { unavailable, startFailed }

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
  _CameraErrorKind? _cameraError;
  String? _frozenCapturePath;
  bool _isFlashOn = false;
  bool _isCapturing = false;
  bool _isPickingImage = false;
  bool _isRouteCovered = false;
  bool _isHostingRouteCurrent = true;
  bool _isRequestingPermission = false;
  bool _openedSystemSettings = false;
  bool _permissionDeniedThisSession = false;
  // Sesi kamera hanya dimulai saat pengguna menekan MULAI KAMERA (atau tombol
  // izin/retry pada viewfinder). Flag ini bertahan selama pengguna masih berada
  // di tab Pindai walau sub-rute (Preview/Result) menutup layar, sehingga
  // kamera dapat menyala lagi otomatis saat kembali ke Pindai.
  bool _isCameraSessionStarted = false;
  // True selama kamera dinyalakan ulang secara otomatis saat kembali dari
  // sub-rute (Preview/Result). Dipakai agar tombol utama tetap AMBIL FOTO dan
  // viewfinder tidak berkedip "Menyalakan kamera..." selama re-inisialisasi.
  bool _isResumingCamera = false;
  int _lifecycleToken = 0;

  final GlobalKey _viewfinderTourKey = GlobalKey();
  final GlobalKey _shutterTourKey = GlobalKey();
  final GlobalKey _galleryTourKey = GlobalKey();

  OverlayEntry? _scanTourOverlay;
  bool _scanTourScheduled = false;

  bool get _shouldCameraBeActive =>
      widget.isActive && !_isRouteCovered && _isHostingRouteCurrent;

  /// True saat Pindai sedang ditutup sub-rute (Preview/Result) atau picker
  /// sistem, sehingga kamera dilepas tanpa mereset sesi kamera pengguna.
  bool get _isCoveredBySubRoute {
    if (_isRouteCovered) return true;
    if (!_isHostingRouteCurrent) return true;
    final route = ModalRoute.of(context);
    return route != null && !route.isCurrent;
  }

  bool _isPermissionCameraException(CameraException e) {
    final code = e.code.toLowerCase();
    return code.contains('cameraaccess') || code.contains('permission');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    // Kamera sengaja TIDAK dinyalakan otomatis saat halaman dibuka.
    // Sesi kamera baru dimulai saat pengguna menekan MULAI KAMERA.
    _isCameraSessionStarted = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (_isHostingRouteCurrent != isCurrent) {
      _isHostingRouteCurrent = isCurrent;
      if (!isCurrent) {
        _removeScanTourOverlay();
        // Sub-rute (Preview/Result) menutup Pindai: kamera dilepas, tetapi
        // sesi kamera dipertahankan agar bisa menyala lagi saat kembali.
        if (!_isRouteCovered) {
          unawaited(
            _deactivateCamera(clearFrozenCapture: !_isCameraSessionStarted),
          );
        }
      } else {
        // Kembali ke Pindai dari sub-rute: lanjutkan sesi kamera otomatis.
        _maybeResumeCameraSession();
      }
    }
    Provider.of<FtueProvider?>(context);
    _syncScanTourOverlay();
  }

  @override
  void didUpdateWidget(covariant CaptureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      // Kembali ke tab Pindai tidak menyalakan kamera otomatis; kamera hanya
      // menyala lagi bila sesi kamera pengguna belum direset (masih di Pindai).
      // Frame beku hanya dibuang bila sesi kamera memang belum pernah dimulai,
      // agar gambar terakhir tetap tampil mulus selama kamera menyala ulang.
      if (!_isCameraSessionStarted) {
        _frozenCapturePath = null;
      }
      _permissionDeniedThisSession = false;
      _maybeResumeCameraSession();
    } else if (oldWidget.isActive && !widget.isActive) {
      _removeScanTourOverlay();
      if (_isCoveredBySubRoute) {
        // Sub-rute (Preview/Result) menutup Pindai — bukan berpindah tab.
        // Frame beku dipertahankan agar viewfinder tidak berkedip
        // "Kamera Belum Aktif" selama animasi push.
        if (!(_isRouteCovered && _cameraStatus == CaptureCameraStatus.idle)) {
          unawaited(_deactivateCamera(clearFrozenCapture: false));
        }
      } else {
        // Benar-benar meninggalkan tab Pindai: reset sesi kamera agar
        // berpindah tab tidak memicu frame drop dari auto-start kamera.
        _isCameraSessionStarted = false;
        unawaited(_deactivateCamera(clearFrozenCapture: true));
      }
    }
    if (oldWidget.isFtueAllowed != widget.isFtueAllowed) {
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
        // Sesi kamera tidak direset: saat aplikasi kembali aktif kamera dapat
        // dinyalakan lagi otomatis bila pengguna masih berada di Pindai.
        unawaited(_deactivateCamera(resetToIdle: true));
      }
    } else if (state == AppLifecycleState.resumed) {
      if (!_shouldCameraBeActive) return;

      // Kasus khusus: pengguna kembali dari pengaturan izin sistem operasi.
      if (_openedSystemSettings) {
        _openedSystemSettings = false;
        _permissionDeniedThisSession = false;
        unawaited(_activateCamera(allowPrompt: false));
        return;
      }

      _maybeResumeCameraSession();
    }
  }

  /// Menyalakan kembali kamera secara otomatis saat pengguna kembali ke Pindai
  /// dari sub-rute (Preview/Result) tanpa perlu menekan MULAI KAMERA lagi.
  /// Tidak melakukan apa pun bila sesi kamera belum dimulai pengguna.
  void _maybeResumeCameraSession() {
    if (!mounted) return;
    if (!_isCameraSessionStarted) return;
    if (!_shouldCameraBeActive) return;
    if (_permissionDeniedThisSession) return;
    if (_cameraStatus == CaptureCameraStatus.ready ||
        _cameraStatus == CaptureCameraStatus.initializing) {
      return;
    }
    // Frame beku (foto terakhir) dipertahankan sampai kamera benar-benar siap
    // agar transisi kembali tidak berkedip "Menyalakan kamera...".
    unawaited(
      _activateCamera(allowPrompt: false, preserveFrozenUntilReady: true),
    );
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
    final canShow =
        ftueProvider != null &&
        ftueProvider.shouldShowScanTour &&
        widget.isActive &&
        isCurrentRoute &&
        !_isRouteCovered &&
        !_isRequestingPermission &&
        _cameraStatus != CaptureCameraStatus.initializing;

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
          _scanTourOverlay != null) {
        return;
      }
      final overlay = Overlay.maybeOf(context);
      if (overlay == null) return;

      final s = AppStrings.of(context, listen: false);
      final steps = [
        CoachMarkStep(
          targetKey: _viewfinderTourKey,
          title: s.captureTourViewfinderTitle,
          description: s.captureTourViewfinderBody,
          icon: Icons.center_focus_strong_rounded,
          borderRadius: AppRadius.xl,
        ),
        CoachMarkStep(
          targetKey: _shutterTourKey,
          title: s.captureTourShutterTitle,
          description: s.captureTourShutterBody,
          icon: Icons.photo_camera_rounded,
          borderRadius: AppRadius.lg,
        ),
        CoachMarkStep(
          targetKey: _galleryTourKey,
          title: s.captureTourGalleryTitle,
          description: s.captureTourGalleryBody,
          icon: Icons.add_photo_alternate_rounded,
          borderRadius: AppRadius.full,
        ),
      ];

      final entry = OverlayEntry(
        builder: (_) => CoachMarkOverlay(
          steps: steps,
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

  Future<void> _activateCamera({
    bool allowPrompt = true,
    bool preserveFrozenUntilReady = false,
  }) async {
    if (!_shouldCameraBeActive) return;
    final token = ++_lifecycleToken;

    if (mounted) {
      setState(() {
        _cameraStatus = CaptureCameraStatus.initializing;
        _cameraError = null;
        _isResumingCamera = preserveFrozenUntilReady;
        // Saat melanjutkan sesi otomatis (kembali dari Preview/Result), frame
        // beku dipertahankan sampai kamera siap supaya tidak berkedip.
        if (!preserveFrozenUntilReady) {
          _frozenCapturePath = null;
        }
        _isFlashOn = false;
      });
    }

    try {
      var permission = await _cameraService.checkPermission();
      if (!mounted || token != _lifecycleToken || !_shouldCameraBeActive) {
        return;
      }

      if (permission == CaptureCameraPermissionState.denied &&
          allowPrompt &&
          !_permissionDeniedThisSession) {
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
          _frozenCapturePath = null;
          _isResumingCamera = false;
        });
        _syncScanTourOverlay();
        return;
      }

      if (permission == CaptureCameraPermissionState.permanentlyDenied) {
        _permissionDeniedThisSession = true;
        setState(() {
          _cameraStatus = CaptureCameraStatus.permissionPermanentlyDenied;
          _frozenCapturePath = null;
          _isResumingCamera = false;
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
        // Kamera siap: frame beku boleh dilepas bersamaan dengan status ready
        // sehingga tidak ada frame standby/initializing di antaranya.
        _frozenCapturePath = null;
        _isResumingCamera = false;
      });
      _syncScanTourOverlay();
    } on MissingPluginException {
      if (!mounted || token != _lifecycleToken) return;
      setState(() {
        _cameraStatus = CaptureCameraStatus.unavailable;
        _cameraError = _CameraErrorKind.unavailable;
        _frozenCapturePath = null;
        _isResumingCamera = false;
      });
      _syncScanTourOverlay();
    } on UnimplementedError {
      if (!mounted || token != _lifecycleToken) return;
      setState(() {
        _cameraStatus = CaptureCameraStatus.unavailable;
        _cameraError = _CameraErrorKind.unavailable;
        _frozenCapturePath = null;
        _isResumingCamera = false;
      });
      _syncScanTourOverlay();
    } on CameraException catch (e, st) {
      if (!mounted || token != _lifecycleToken) return;
      if (_isPermissionCameraException(e)) {
        _permissionDeniedThisSession = true;
        setState(() {
          _cameraStatus = CaptureCameraStatus.permissionDenied;
          _frozenCapturePath = null;
          _isResumingCamera = false;
        });
        _syncScanTourOverlay();
        return;
      }
      debugPrint('CaptureScreen gagal menyalakan kamera: $e\n$st');
      setState(() {
        _cameraStatus = CaptureCameraStatus.error;
        _cameraError = _CameraErrorKind.startFailed;
        _frozenCapturePath = null;
        _isResumingCamera = false;
      });
      _syncScanTourOverlay();
    } catch (e, st) {
      if (!mounted || token != _lifecycleToken) return;
      debugPrint('CaptureScreen gagal menyalakan kamera: $e\n$st');
      setState(() {
        _cameraStatus = CaptureCameraStatus.error;
        _cameraError = _CameraErrorKind.startFailed;
        _frozenCapturePath = null;
        _isResumingCamera = false;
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
        _isResumingCamera = false;
        if (freezeImagePath != null) {
          _frozenCapturePath = freezeImagePath;
        } else if (clearFrozenCapture) {
          _frozenCapturePath = null;
        }
        if (resetToIdle) {
          // Kamera selalu dilepas kembali ke status idle agar pengguna harus
          // menyalakannya lagi secara manual lewat tombol MULAI KAMERA.
          _cameraStatus = CaptureCameraStatus.idle;
        }
      });
    }
    await _cameraService.disposeController();
  }

  Future<void> _handleCaptureAction() async {
    if (_isCapturing ||
        _isPickingImage ||
        _cameraStatus == CaptureCameraStatus.initializing) {
      return;
    }

    // Kamera belum aktif: tap pertama pada tombol utama berfungsi sebagai
    // tombol MULAI KAMERA (alur aktivasi yang sama dengan viewfinder).
    if (_cameraStatus == CaptureCameraStatus.idle) {
      _permissionDeniedThisSession = false;
      _isCameraSessionStarted = true;
      await _activateCamera(allowPrompt: true);
      return;
    }

    if (_cameraStatus == CaptureCameraStatus.ready &&
        _cameraService.isInitialized) {
      // Memotret berarti pengguna sedang memakai sesi kamera: tandai sesi
      // dimulai agar kamera otomatis menyala lagi setelah sub-rute ditutup.
      _isCameraSessionStarted = true;
      setState(() => _isCapturing = true);
      try {
        final path = await _cameraService.takePicture();
        if (path != null && mounted) {
          _isRouteCovered = true;
          try {
            _removeScanTourOverlay();
            await _deactivateCamera(freezeImagePath: path);
            if (!mounted) return;
            setState(() => _isCapturing = false);
            await _navigateToPreview(path);
          } finally {
            _isRouteCovered = false;
            // Kembali dari pratinjau: kamera menyala lagi otomatis karena
            // pengguna masih berada di tab Pindai. Frame beku hanya dibuang
            // bila sesi kamera sudah tidak berjalan (agar tidak ada gambar
            // basi), selain itu biarkan tampil sampai kamera siap kembali.
            if (mounted &&
                !_isCameraSessionStarted &&
                _frozenCapturePath != null) {
              setState(() => _frozenCapturePath = null);
            }
            _maybeResumeCameraSession();
          }
        } else if (mounted) {
          setState(() => _isCapturing = false);
        }
      } catch (_) {
        if (mounted) {
          setState(() => _isCapturing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppStrings.of(context, listen: false).captureFailed)),
          );
        }
      }
      return;
    }

    if (_cameraStatus == CaptureCameraStatus.permissionDenied) {
      _permissionDeniedThisSession = false;
      _isCameraSessionStarted = true;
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
    if (_isPickingImage || _isCapturing) return;
    _isPickingImage = true;
    _isRouteCovered = true;
    _removeScanTourOverlay();
    try {
      await _deactivateCamera();
      final path = widget.onFallbackCamera != null
          ? await widget.onFallbackCamera!()
          : (await _picker.pickImage(
              source: ImageSource.camera,
              imageQuality: 85,
              maxWidth: 1920,
            ))?.path;
      if (path != null && mounted) {
        await _navigateToPreview(path);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.of(context, listen: false).cameraPermissionNeeded),
          ),
        );
      }
    } finally {
      _isPickingImage = false;
      _isRouteCovered = false;
      if (mounted && _frozenCapturePath != null) {
        setState(() => _frozenCapturePath = null);
      }
      _maybeResumeCameraSession();
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isCapturing || _isPickingImage) return;

    _isPickingImage = true;
    _isRouteCovered = true;
    _removeScanTourOverlay();
    try {
      await _deactivateCamera();
      final path = widget.onPickGallery != null
          ? await widget.onPickGallery!()
          : await pickMeatImageFromGallery(picker: _picker);
      if (path != null && mounted) {
        await _navigateToPreview(path);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.of(context, listen: false).galleryError),
          ),
        );
      }
    } finally {
      _isPickingImage = false;
      _isRouteCovered = false;
      if (mounted && _frozenCapturePath != null) {
        setState(() => _frozenCapturePath = null);
      }
      _maybeResumeCameraSession();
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
          SnackBar(
            content: Text(AppStrings.of(context, listen: false).flashUnsupported),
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
    final s = AppStrings.of(context);
    final colors = context.appColors;
    final previewWidget = _cameraStatus == CaptureCameraStatus.ready
        ? _cameraService.buildPreview(context)
        : null;
    // Status idle tidak lagi menonaktifkan tombol utama: tap pertama berfungsi
    // sebagai tombol MULAI KAMERA, tap berikutnya memotret saat kamera siap.
    // Selama transisi sub-rute (frame beku masih tampil) atau saat kamera
    // menyala ulang otomatis setelah kembali dari Preview/Result, tombol utama
    // tetap AMBIL FOTO (nonaktif) agar tidak berkedip MULAI KAMERA /
    // MENYIAPKAN... di tengah animasi.
    final isTransitionHold =
        _isResumingCamera ||
        (_isCameraSessionStarted &&
            (_frozenCapturePath != null || _isRouteCovered));
    final isCameraBusy =
        _isCapturing ||
        _cameraStatus == CaptureCameraStatus.initializing ||
        isTransitionHold;
    final shutterLabel = isTransitionHold
        ? s.shutterReady
        : switch (_cameraStatus) {
            CaptureCameraStatus.idle => s.shutterStart,
            CaptureCameraStatus.initializing => s.shutterPreparing,
            _ => s.shutterReady,
          };
    final statusMessage = switch (_cameraError) {
      _CameraErrorKind.unavailable => s.cameraUnavailable,
      _CameraErrorKind.startFailed => s.cameraFailed,
      null => null,
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.bgCanvas,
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
                        // Saat kamera dinyalakan ulang diam-diam (kembali dari
                        // sub-rute tanpa frame beku), jangan tampilkan spinner
                        // "Menyalakan kamera..." agar tidak berkedip.
                        suppressInitializingIndicator: _isResumingCamera,
                        statusMessage: statusMessage,
                        onToggleFlash: _handleToggleFlash,
                        onTapFocus: _handleTapFocus,
                        onRequestPermission: () {
                          _permissionDeniedThisSession = false;
                          _isCameraSessionStarted = true;
                          unawaited(_activateCamera(allowPrompt: true));
                        },
                        onOpenSettings: _handleOpenSettings,
                        onRetry: () {
                          _permissionDeniedThisSession = false;
                          _isCameraSessionStarted = true;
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
                        label: shutterLabel,
                        onTap: isCameraBusy ? null : _handleCaptureAction,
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
    final s = AppStrings.of(context);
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
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  s.captureScreenTitle,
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
                s.captureScreenSubtitle,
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
