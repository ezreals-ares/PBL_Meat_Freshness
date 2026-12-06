import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shell_screen.dart';
import 'meat_splash_painter.dart';
import 'splash_config.dart';

/// Splash screen animasi: daging dipotong, sisi kiri membusuk,
/// lalu nama aplikasi muncul dan pindah ke ShellScreen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ui.Image? _fresh;
  ui.Image? _rotten;
  Timer? _holdTimer;
  bool _navigated = false;
  bool _reducedMotion = false;
  bool _didPrecache = false;

  /// Aset Beranda yang dipanaskan ke [ImageCache] selama splash berjalan agar
  /// foto hero & ikon aplikasi tampil tanpa jeda saat [ShellScreen] dibuka.
  static const String _heroAsset = 'assets/images/hero_fresh_meat.jpg';
  static const String _appIconAsset = 'assets/images/icon_app.png';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SplashConfig.totalDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_reducedMotion) {
          _goNext();
        }
      });
    _prepare();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecache) return;
    _didPrecache = true;
    // Dijadwalkan setelah frame pertama agar `context` valid untuk
    // `precacheImage`, dan berjalan paralel dengan animasi splash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _precacheHomeImages();
    });
  }

  /// Panaskan foto hero (1080px) & ikon aplikasi (184x184) di latar belakang.
  ///
  /// Kunci [ResizeImage] di sini sengaja dibuat identik dengan `cacheWidth` /
  /// `cacheHeight` di `HomeScreen` dan `HomeHeroCard` supaya gambar memakai
  /// entri cache yang sama (tanpa decode ulang). Kegagalan apa pun diabaikan
  /// agar splash tetap dapat bernavigasi normal.
  void _precacheHomeImages() {
    _precache(
      ResizeImage.resizeIfNeeded(1080, null, const AssetImage(_heroAsset)),
      _heroAsset,
    );
    _precache(
      ResizeImage.resizeIfNeeded(184, 184, const AssetImage(_appIconAsset)),
      _appIconAsset,
    );
  }

  void _precache(ImageProvider provider, String label) {
    unawaited(
      precacheImage(
        provider,
        context,
        onError: (error, stackTrace) {
          debugPrint('Splash: gagal precache $label: $error');
        },
      ).catchError((Object error) {
        debugPrint('Splash: gagal precache $label: $error');
      }),
    );
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller.dispose();
    _fresh?.dispose();
    _rotten?.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final fresh = await _loadImage(SplashConfig.freshAsset);
      ui.Image? rotten;
      try {
        rotten = await _loadImage(SplashConfig.rottenAsset);
      } catch (_) {
        rotten = null;
      }
      if (!mounted) {
        fresh.dispose();
        rotten?.dispose();
        return;
      }
      setState(() {
        _fresh = fresh;
        _rotten = rotten;
      });
      _startAnimation();
    } catch (e) {
      debugPrint('Splash: gagal memuat gambar: $e');
      _goNext();
    }
  }

  Future<ui.Image> _loadImage(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  void _startAnimation() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _reducedMotion = true;
      _controller.value = 1.0;
      _holdTimer = Timer(SplashConfig.reducedMotionHold, _goNext);
    } else {
      _controller.forward();
    }
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _holdTimer?.cancel();
    _controller.stop();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: SplashConfig.navigationFade,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ShellScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fresh = _fresh;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // ikon status bar jadi putih
      child: Scaffold(
        backgroundColor: SplashConfig.backgroundColor,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                SplashConfig.backgroundTop,
                SplashConfig.backgroundBottom,
              ],
            ),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _goNext,
            child: fresh == null ? const SizedBox.expand() : _buildScene(fresh),
          ),
        ),
      ),
    );
  }

  Widget _buildScene(ui.Image fresh) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = SplashLayout.fromSize(constraints.biggest);
        final scale = layout.scale;
        final baseStyle = (Theme.of(context).textTheme.bodyMedium ??
                const TextStyle())
            .copyWith(fontFamily: SplashConfig.fontFamily);

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final seconds = (_controller.value *
                    SplashConfig.totalDuration.inMilliseconds /
                    1000)
                .clamp(0.0, SplashConfig.timelineSeconds)
                .toDouble();
            final textOpacity = splashProgress(
                seconds, SplashConfig.textStart, SplashConfig.textEnd);

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: MeatSplashPainter(
                      seconds: seconds,
                      freshImage: fresh,
                      rottenImage: _rotten,
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: layout.origin.dy + (SplashConfig.nameY - 12) * scale,
                  child: Opacity(
                    opacity: textOpacity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          SplashConfig.appName,
                          textAlign: TextAlign.center,
                          style: baseStyle.copyWith(
                            fontSize: SplashConfig.nameSize * scale,
                            fontWeight: FontWeight.w800,
                            letterSpacing: SplashConfig.nameLetterSpacing,
                            color: SplashConfig.nameColor,
                          ),
                        ),
                        SizedBox(height: 6 * scale),
                        Text(
                          SplashConfig.tagline,
                          textAlign: TextAlign.center,
                          style: baseStyle.copyWith(
                            fontSize: SplashConfig.taglineSize * scale,
                            color: SplashConfig.taglineColor,
                          ),
                        ),
                        SizedBox(height: 16 * scale),
                        _buildLevelBar(scale),
                        SizedBox(height: 6 * scale),
                        _buildLevelLabels(scale, baseStyle),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Bar tiga warna: Segar - Kurang Segar - Tidak Segar (seperti di ikon).
  Widget _buildLevelBar(double scale) {
    final h = SplashConfig.levelBarHeight * scale;
    final radius = BorderRadius.circular(h / 2);
    return Container(
      width: SplashConfig.levelBarWidth * scale,
      height: h,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: SplashConfig.levelBarBorder, width: 1),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final c in SplashConfig.levelColors)
              Expanded(child: ColoredBox(color: c)),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelLabels(double scale, TextStyle baseStyle) {
    return SizedBox(
      width: SplashConfig.levelBarWidth * scale,
      child: Row(
        children: [
          for (final label in SplashConfig.levelLabels)
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: baseStyle.copyWith(
                    fontSize: SplashConfig.levelLabelSize * scale,
                    color: SplashConfig.taglineColor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}