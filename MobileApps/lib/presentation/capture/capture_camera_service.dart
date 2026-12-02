import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Status siklus hidup kamera pada halaman pindai (`CaptureScreen`).
enum CaptureCameraStatus {
  idle,
  initializing,
  ready,
  permissionDenied,
  permissionPermanentlyDenied,
  unavailable,
  error,
}

/// Hasil pemeriksaan/permintaan izin kamera perangkat.
enum CaptureCameraPermissionState {
  granted,
  denied,
  permanentlyDenied,
}

/// Abstraksi layanan kamera agar `CaptureScreen` mudah diuji tanpa hardware.
abstract class CaptureCameraService {
  bool get isInitialized;
  bool get isFlashOn;

  Future<CaptureCameraPermissionState> checkPermission();
  Future<CaptureCameraPermissionState> requestPermission();
  Future<bool> openSystemSettings();
  Future<void> initialize();
  Widget buildPreview(BuildContext context);
  Future<String?> takePicture();
  Future<bool> toggleFlash();
  Future<void> setFocusPoint(Offset normalizedPoint);
  Future<void> disposeController();
}

/// Implementasi layanan kamera perangkat berbasis plugin `camera` & `permission_handler`.
class DeviceCaptureCameraService implements CaptureCameraService {
  CameraController? _controller;
  bool _isFlashOn = false;
  Future<void> _operationQueue = Future<void>.value();

  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _operationQueue = _operationQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  @override
  bool get isInitialized =>
      _controller != null && _controller!.value.isInitialized;

  @override
  bool get isFlashOn => _isFlashOn;

  CaptureCameraPermissionState _mapPermissionStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return CaptureCameraPermissionState.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return CaptureCameraPermissionState.permanentlyDenied;
    }
    return CaptureCameraPermissionState.denied;
  }

  @override
  Future<CaptureCameraPermissionState> checkPermission() async {
    final status = await Permission.camera.status;
    return _mapPermissionStatus(status);
  }

  @override
  Future<CaptureCameraPermissionState> requestPermission() async {
    final status = await Permission.camera.request();
    return _mapPermissionStatus(status);
  }

  @override
  Future<bool> openSystemSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> initialize() {
    return _runSerialized(() async {
      await _disposeControllerInternal();

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('Tidak ada kamera yang tersedia pada perangkat ini.');
      }

      final selectedCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        selectedCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      try {
        await controller.initialize();
        _controller = controller;
        _isFlashOn = false;
      } catch (_) {
        try {
          await controller.dispose();
        } catch (_) {}
        rethrow;
      }
    });
  }

  @override
  Widget buildPreview(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    final sensorRatio = controller.value.aspectRatio;
    // Aplikasi terkunci di portraitUp pada main.dart; CameraController melaporkan rasio landscape (> 1).
    final portraitPreviewRatio = sensorRatio > 0 ? 1 / sensorRatio : 3 / 4;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 0 ? constraints.maxWidth : 320.0;
        return ClipRect(
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: width,
                height: width / portraitPreviewRatio,
                child: CameraPreview(controller),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Future<String?> takePicture() {
    return _runSerialized(() async {
      final controller = _controller;
      if (controller == null ||
          !controller.value.isInitialized ||
          controller.value.isTakingPicture) {
        return null;
      }

      final file = await controller.takePicture();
      return file.path;
    });
  }

  @override
  Future<bool> toggleFlash() {
    return _runSerialized(() async {
      final controller = _controller;
      if (controller == null || !controller.value.isInitialized) {
        return false;
      }

      final nextFlashOn = !_isFlashOn;
      await controller.setFlashMode(
        nextFlashOn ? FlashMode.torch : FlashMode.off,
      );
      _isFlashOn = nextFlashOn;
      return _isFlashOn;
    });
  }

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) {
    return _runSerialized(() async {
      final controller = _controller;
      if (controller == null || !controller.value.isInitialized) {
        return;
      }

      final clamped = Offset(
        normalizedPoint.dx.clamp(0.0, 1.0).toDouble(),
        normalizedPoint.dy.clamp(0.0, 1.0).toDouble(),
      );

      try {
        await controller.setFocusPoint(clamped);
      } catch (_) {}
      try {
        await controller.setExposurePoint(clamped);
      } catch (_) {}
    });
  }

  @override
  Future<void> disposeController() {
    return _runSerialized(_disposeControllerInternal);
  }

  Future<void> _disposeControllerInternal() async {
    final old = _controller;
    final wasFlashOn = _isFlashOn;
    _controller = null;
    _isFlashOn = false;
    if (old == null) return;

    try {
      if (wasFlashOn && old.value.isInitialized) {
        await old.setFlashMode(FlashMode.off);
      }
    } catch (_) {}

    try {
      await old.dispose();
    } catch (_) {}
  }
}
