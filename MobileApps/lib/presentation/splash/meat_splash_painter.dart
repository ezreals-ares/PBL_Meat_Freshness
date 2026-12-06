import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'splash_config.dart';

/// Mengembalikan 0.0 - 1.0 untuk waktu [t] di antara [start] dan [end].
double splashProgress(double t, double start, double end) {
  return ((t - start) / (end - start)).clamp(0.0, 1.0).toDouble();
}

/// Mengatur skala dan posisi adegan 240x480 agar pas di layar mana pun.
class SplashLayout {
  const SplashLayout({required this.scale, required this.origin});

  final double scale;
  final Offset origin;

  factory SplashLayout.fromSize(Size size) {
    final s = math.min(
      size.width / SplashConfig.designWidth,
      size.height / SplashConfig.designHeight,
    );
    return SplashLayout(
      scale: s,
      origin: Offset(
        (size.width - SplashConfig.designWidth * s) / 2,
        (size.height - SplashConfig.designHeight * s) / 2,
      ),
    );
  }
}

/// Menggambar seluruh adegan: daging, pisau, garis potong, bau, dan lalat.
class MeatSplashPainter extends CustomPainter {
  MeatSplashPainter({
    required this.seconds,
    required this.freshImage,
    this.rottenImage,
  });

  final double seconds;
  final ui.Image freshImage;
  final ui.Image? rottenImage;

  // Objek Paint dipakai ulang agar tidak dibuat baru di setiap frame.
  static final Paint _freshPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  static final Paint _rottenPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  static final Paint _fillPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  static final Paint _linePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  static final ColorFilter _rottenFilter = ColorFilter.matrix(
    SplashConfig.rottenMatrix,
  );

  /// Mengatur transparansi sebuah warna (0.0 - 1.0).
  static Color _fade(Color color, double opacity) {
    final o = opacity.clamp(0.0, 1.0).toDouble();
    return color.withAlpha((o * 255).round());
  }

  @override
  void paint(Canvas canvas, Size size) {
    final layout = SplashLayout.fromSize(size);
    canvas.save();
    canvas.translate(layout.origin.dx, layout.origin.dy);
    canvas.scale(layout.scale);
    _paintScene(canvas);
    canvas.restore();
  }

  void _paintScene(Canvas canvas) {
    final t = seconds;
    const piece = SplashConfig.pieceWidth;
    const left = SplashConfig.centerX - SplashConfig.meatWidth / 2;
    const top = SplashConfig.centerY - SplashConfig.meatHeight / 2;
    const outer = SplashConfig.outerRadius;

    // Nilai animasi tiap tahap
    final intro = Curves.easeOutCubic.transform(
      splashProgress(t, SplashConfig.introStart, SplashConfig.introEnd),
    );
    final gapRight = Curves.easeInOutCubic.transform(
      splashProgress(t, SplashConfig.gap1Start, SplashConfig.gap1End),
    );
    final gapLeft = Curves.easeInOutCubic.transform(
      splashProgress(t, SplashConfig.gap2Start, SplashConfig.gap2End),
    );
    final rot = Curves.easeInOutCubic.transform(
      splashProgress(t, SplashConfig.rotStart, SplashConfig.rotEnd),
    );

    final offsetLeft = -SplashConfig.gapOffset * gapLeft;
    final offsetRight = SplashConfig.gapOffset * gapRight;
    final innerLeft = _innerRadius(gapLeft);
    final innerRight = _innerRadius(gapRight);

    // ── Tahap 1 + 2b + 2d: gambar tiga potongan daging ──
    final scale =
        SplashConfig.introStartScale +
        (1 - SplashConfig.introStartScale) * intro;
    canvas.save();
    canvas.translate(SplashConfig.centerX, SplashConfig.centerY);
    canvas.scale(scale);
    canvas.translate(-SplashConfig.centerX, -SplashConfig.centerY);

    final leftRRect = _pieceRRect(
      left + offsetLeft,
      top,
      outer,
      innerLeft,
      innerLeft,
      outer,
    );
    final midRRect = _pieceRRect(
      left + piece,
      top,
      innerLeft,
      innerRight,
      innerRight,
      innerLeft,
    );
    final rightRRect = _pieceRRect(
      left + 2 * piece + offsetRight,
      top,
      innerRight,
      outer,
      outer,
      innerRight,
    );

    _freshPaint.color = _fade(Colors.white, intro);
    _drawPiece(canvas, freshImage, _freshPaint, 0, leftRRect);
    _drawPiece(canvas, freshImage, _freshPaint, 1, midRRect);
    _drawPiece(canvas, freshImage, _freshPaint, 2, rightRRect);

    // ── Tahap 3: potongan KIRI berubah menjadi busuk ──
    if (rot > 0) {
      final rotImage = rottenImage ?? freshImage;
      _rottenPaint
        ..color = _fade(Colors.white, intro * rot)
        ..colorFilter = rottenImage == null ? _rottenFilter : null;
      _drawPiece(canvas, rotImage, _rottenPaint, 0, leftRRect);
    }
    canvas.restore();

    // ── Tahap 2a + 2c: garis potong dan pisau ──
    // Pisau 1 di batas tengah/kanan, pisau 2 di batas kiri/tengah.
    const cut1X = left + 2 * piece;
    const cut2X = left + piece;
    _drawCutLine(
      canvas,
      cut1X,
      top,
      SplashConfig.cut1Start,
      SplashConfig.cut1End,
      1 - gapRight,
    );
    _drawCutLine(
      canvas,
      cut2X,
      top,
      SplashConfig.cut2Start,
      SplashConfig.cut2End,
      1 - gapLeft,
    );
    _drawKnife(
      canvas,
      cut1X,
      top,
      SplashConfig.cut1Start,
      SplashConfig.cut1End,
    );
    _drawKnife(
      canvas,
      cut2X,
      top,
      SplashConfig.cut2Start,
      SplashConfig.cut2End,
    );

    // ── Tahap 4: garis bau dan lalat di sekitar potongan KIRI ──
    final rottenCenterX = left + piece / 2 + offsetLeft;
    _drawSmell(canvas, rottenCenterX, top);
    _drawFlies(canvas, rottenCenterX, SplashConfig.centerY);
  }

  double _innerRadius(double gap) {
    return SplashConfig.innerRadiusClosed +
        (SplashConfig.innerRadiusOpen - SplashConfig.innerRadiusClosed) * gap;
  }

  RRect _pieceRRect(
    double dx,
    double top,
    double tl,
    double tr,
    double br,
    double bl,
  ) {
    return RRect.fromRectAndCorners(
      Rect.fromLTWH(dx, top, SplashConfig.pieceWidth, SplashConfig.meatHeight),
      topLeft: Radius.circular(tl),
      topRight: Radius.circular(tr),
      bottomRight: Radius.circular(br),
      bottomLeft: Radius.circular(bl),
    );
  }

  /// Menggambar sepertiga gambar (index 0 = kiri, 1 = tengah, 2 = kanan)
  /// di dalam bentuk [rrect].
  void _drawPiece(
    Canvas canvas,
    ui.Image image,
    Paint paint,
    int index,
    RRect rrect,
  ) {
    final sw = image.width / 3;
    final src = Rect.fromLTWH(sw * index, 0, sw, image.height.toDouble());
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawImageRect(image, src, rrect.outerRect, paint);
    canvas.restore();
  }

  double _knifeTipY(double top, double start, double end) {
    final p = Curves.easeInOutCubic.transform(
      splashProgress(seconds, start, end),
    );
    final from = top - SplashConfig.knifeStartAbove;
    final to = top + SplashConfig.meatHeight + SplashConfig.knifeEndBelow;
    return from + (to - from) * p;
  }

  void _drawCutLine(
    Canvas canvas,
    double x,
    double top,
    double start,
    double end,
    double fade,
  ) {
    if (seconds < start || fade <= 0) return;
    final tip = _knifeTipY(top, start, end);
    final bottom = math.min(tip, top + SplashConfig.meatHeight);
    if (bottom <= top) return;
    _linePaint
      ..strokeWidth = SplashConfig.cutLineWidth
      ..color = _fade(SplashConfig.cutLineColor, fade);
    canvas.drawLine(Offset(x, top), Offset(x, bottom), _linePaint);
  }

  void _drawKnife(
    Canvas canvas,
    double x,
    double top,
    double start,
    double end,
  ) {
    if (seconds < start) return;
    final fade =
        1 - splashProgress(seconds, end, end + SplashConfig.knifeFadeOut);
    if (fade <= 0) return;
    final tip = _knifeTipY(top, start, end);

    final blade = Rect.fromLTWH(
      x - SplashConfig.bladeWidth / 2,
      tip - SplashConfig.bladeHeight,
      SplashConfig.bladeWidth,
      SplashConfig.bladeHeight,
    );
    final handle = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        x - SplashConfig.handleWidth / 2,
        tip - SplashConfig.bladeHeight - SplashConfig.handleHeight,
        SplashConfig.handleWidth,
        SplashConfig.handleHeight,
      ),
      const Radius.circular(2),
    );
    _fillPaint.color = _fade(SplashConfig.bladeColor, fade);
    canvas.drawRect(blade, _fillPaint);
    _fillPaint.color = _fade(SplashConfig.handleColor, fade);
    canvas.drawRRect(handle, _fillPaint);
  }

  void _drawSmell(Canvas canvas, double centerX, double top) {
    final t = seconds;
    if (t < SplashConfig.smellStart || t > SplashConfig.smellEnd) return;

    final fadeIn = splashProgress(
      t,
      SplashConfig.smellStart,
      SplashConfig.smellStart + 0.15,
    );
    final fadeOut =
        1 -
        splashProgress(
          t,
          SplashConfig.smellEnd - SplashConfig.smellFadeOut,
          SplashConfig.smellEnd,
        );
    final envelope = math.min(fadeIn, fadeOut);

    _linePaint.strokeWidth = SplashConfig.smellStroke;
    for (var i = 0; i < SplashConfig.smellLines; i++) {
      // u = posisi siklus (0 -> 1), tiap garis punya fase berbeda
      final u =
          ((t - SplashConfig.smellStart) / SplashConfig.smellCycle +
              i / SplashConfig.smellLines) %
          1.0;
      final lineAlpha =
          math.sin(math.pi * u) * envelope * SplashConfig.smellMaxOpacity;
      if (lineAlpha <= 0.01) continue;

      final x =
          centerX +
          (i - (SplashConfig.smellLines - 1) / 2) * SplashConfig.smellSpacing;
      final headY =
          SplashConfig.centerY -
          SplashConfig.meatHeight / 2 +
          12 -
          SplashConfig.smellRise * u;

      for (var k = 0; k < SplashConfig.smellSegments; k++) {
        final y1 = headY + k * SplashConfig.smellSegmentLength;
        final y2 = y1 + SplashConfig.smellSegmentLength;
        final x1 =
            x +
            SplashConfig.smellAmplitude *
                math.sin(
                  y1 * SplashConfig.smellFreqY + t * SplashConfig.smellFreqTime,
                );
        final x2 =
            x +
            SplashConfig.smellAmplitude *
                math.sin(
                  y2 * SplashConfig.smellFreqY + t * SplashConfig.smellFreqTime,
                );
        // ujung bawah garis dibuat makin pudar
        final segFade = 1 - 0.7 * k / SplashConfig.smellSegments;
        _linePaint.color = _fade(SplashConfig.smellColor, lineAlpha * segFade);
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _linePaint);
      }
    }
  }

  void _drawFlies(Canvas canvas, double cx, double cy) {
    final t = seconds;
    for (var i = 0; i < SplashConfig.flyCount; i++) {
      final start = SplashConfig.flyStart + i * SplashConfig.flyInterval;
      if (t < start) continue;

      final alpha =
          splashProgress(t, start, start + SplashConfig.flyFadeIn) *
          (1 -
              splashProgress(
                t,
                SplashConfig.flyFadeOutStart,
                SplashConfig.flyFadeOutEnd,
              ));
      if (alpha <= 0) continue;

      final angle =
          (t - start) *
              (SplashConfig.flySpeedBase + i * SplashConfig.flySpeedStep) +
          i * SplashConfig.flyPhaseStep;
      final radius =
          SplashConfig.flyRadiusBase + i * SplashConfig.flyRadiusStep;
      final pos = Offset(
        cx + radius * math.cos(angle),
        cy + radius * SplashConfig.flyOrbitY * math.sin(angle),
      );
      _drawFly(canvas, pos, alpha);
    }
  }

  void _drawFly(Canvas canvas, Offset pos, double alpha) {
    final flap =
        SplashConfig.flyWingBase +
        SplashConfig.flyWingFlap * math.sin(seconds * 40);

    // Dua sayap yang mengepak
    _fillPaint.color = _fade(
      SplashConfig.flyWingColor,
      alpha * SplashConfig.flyWingOpacity,
    );
    for (final sign in const <double>[-1, 1]) {
      canvas.save();
      canvas.translate(pos.dx + sign * 1.5, pos.dy - 2.2);
      canvas.rotate(sign * 0.5);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: flap * 2, height: 2.8),
        _fillPaint,
      );
      canvas.restore();
    }

    // Badan
    _fillPaint.color = _fade(SplashConfig.flyBodyColor, alpha);
    canvas.drawOval(
      Rect.fromCenter(
        center: pos,
        width: SplashConfig.flyBodyRadiusX * 2,
        height: SplashConfig.flyBodyRadiusY * 2,
      ),
      _fillPaint,
    );
  }

  @override
  bool shouldRepaint(MeatSplashPainter oldDelegate) {
    return oldDelegate.seconds != seconds ||
        oldDelegate.freshImage != freshImage ||
        oldDelegate.rottenImage != rottenImage;
  }
}
