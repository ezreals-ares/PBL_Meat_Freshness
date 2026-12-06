import 'package:flutter/material.dart';

class SplashConfig {
  const SplashConfig._();

  // ───────── Teks ─────────
  static const String appName = 'MeatFresh AI';
  static const String tagline = 'Cek kesegaran daging dengan AI';

  static const String? fontFamily = null;

  // ───────── Durasi ─────────
  static const Duration totalDuration = Duration(milliseconds: 5500);
  static const double timelineSeconds = 4.0;
  static const Duration reducedMotionHold = Duration(seconds: 1);
  static const Duration navigationFade = Duration(milliseconds: 400);

  // ───────── Aset gambar ─────────
  static const String freshAsset = 'assets/images/meat_fresh.png';
  static const String rottenAsset = 'assets/images/meat_rotten.png';

  // ───────── Timeline (detik) ─────────
  static const double introStart = 0.0;
  static const double introEnd = 0.6;
  static const double introStartScale = 0.85;

  static const double cut1Start = 0.6;
  static const double cut1End = 1.0;
  static const double gap1Start = 0.9;
  static const double gap1End = 1.3;
  static const double cut2Start = 1.1;
  static const double cut2End = 1.5;
  static const double gap2Start = 1.4;
  static const double gap2End = 1.8;
  static const double knifeFadeOut = 0.25;

  static const double rotStart = 1.8;
  static const double rotEnd = 2.4;

  static const double smellStart = 2.2;
  static const double smellEnd = 3.5;
  static const double smellFadeOut = 0.3;
  static const double smellCycle = 1.0;
  static const double flyStart = 2.3;
  static const double flyInterval = 0.15;
  static const double flyFadeIn = 0.15;
  static const double flyFadeOutStart = 3.5;
  static const double flyFadeOutEnd = 3.8;

  static const double textStart = 3.5;
  static const double textEnd = 4.0;

  // ───────── Ukuran adegan (desain acuan 240x480) ─────────
  static const double designWidth = 240;
  static const double designHeight = 480;
  static const double centerX = 120;
  static const double centerY = 190; // naik sedikit agar teks punya ruang

  static const double pieceWidth = 60;
  static const double meatWidth = pieceWidth * 3; // 180
  static const double meatHeight = 100;
  static const double gapOffset = 10;
  static const double outerRadius = 20;
  static const double innerRadiusClosed = 2;
  static const double innerRadiusOpen = 8;

  // ───────── Pisau ─────────
  static const double bladeWidth = 4;
  static const double bladeHeight = 44;
  static const double handleWidth = 8;
  static const double handleHeight = 22;
  static const double knifeStartAbove = 60;
  static const double knifeEndBelow = 8;
  static const Color bladeColor = Color(0xFFE8EAED);
  static const Color handleColor = Color(0xFFF3C9B8);

  // ───────── Garis potong ─────────
  static const Color cutLineColor = Color(0xFFFFE3DE);
  static const double cutLineWidth = 2;

  // ───────── Garis bau ─────────
  static const Color smellColor = Color(0xFFC6E48B);
  static const double smellMaxOpacity = 0.9;
  static const int smellLines = 3;
  static const int smellSegments = 12;
  static const double smellSegmentLength = 2.5;
  static const double smellSpacing = 14;
  static const double smellRise = 80;
  static const double smellAmplitude = 5;
  static const double smellFreqY = 0.14;
  static const double smellFreqTime = 5;
  static const double smellStroke = 3;

  // ───────── Lalat ─────────
  static const int flyCount = 5;
  static const double flyBodyRadiusX = 3.2;
  static const double flyBodyRadiusY = 2.4;
  static const Color flyBodyColor = Color(0xFF1E1E1E);
  static const Color flyWingColor = Colors.white;
  static const double flyWingOpacity = 0.7;
  static const Color flyOutlineColor = Color(0xFFFFE3DE);
  static const double flyOutlineWidth = 0.8;
  static const double flyWingBase = 3.5;
  static const double flyWingFlap = 1.5;
  static const double flyOrbitY = 0.6;
  static const double flyRadiusBase = 22;
  static const double flyRadiusStep = 7;
  static const double flySpeedBase = 3;
  static const double flySpeedStep = 0.4;
  static const double flyPhaseStep = 1.3;

  // ───────── Warna lain ─────────
  static const Color backgroundTop = Color(0xFFC62828);
  static const Color backgroundBottom = Color(0xFF5E1216);
  static const Color backgroundColor = backgroundBottom;
  // ───────── Teks ─────────
  static const Color nameColor = Colors.white;
  static const Color taglineColor = Color(0xFFFFD2CB);
  static const double nameY = 320;
  static const double taglineY = 354;
  static const double nameSize = 28;
  static const double taglineSize = 14;
  static const double nameLetterSpacing = 0.6;

  // ───────── Bar tiga tingkat (seperti di ikon) ─────────
  static const double levelBarWidth = 200;
  static const double levelBarHeight = 7;
  static const List<Color> levelColors = <Color>[
    Color(0xFFFBD9D3), // Segar
    Color(0xFFEE8F8A), // Kurang Segar
    Color(0xFF8E1B20), // Tidak Segar
  ];
  static const Color levelBarBorder = Color(0x40FFFFFF);
  static const List<String> levelLabels = <String>[
    'Segar',
    'Kurang Segar',
    'Tidak Segar',
  ];
  static const double levelLabelSize = 10;

  /// Matriks filter warna: mengubah daging merah (segar) menjadi
  /// hijau keabu-abuan (busuk)
  static const List<double> rottenMatrix = <double>[
    0.470, 0.174, 0.174, 0, 0, //
    0.609, 0.106, 0.106, 0, 0, //
    0.359, 0.149, 0.149, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}