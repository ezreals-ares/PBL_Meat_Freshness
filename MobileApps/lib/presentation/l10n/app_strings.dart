import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../domain/models/app_settings.dart';
import '../providers/app_settings_provider.dart';

/// Lokalisasi ringan Indonesia (`id`) & English (`en`) tanpa dependensi
/// eksternal (tidak memakai `flutter_localizations`/ARB).
///
/// Default selalu **Indonesia** dan teks Indonesia di sini identik dengan teks
/// yang sebelumnya di-*hardcode*, sehingga seluruh test lama tetap lulus.
class AppStrings {
  const AppStrings(this.locale);

  final AppLocale locale;

  bool get isEnglish => locale == AppLocale.en;

  /// Membaca bahasa aktif dari [AppSettingsProvider].
  ///
  /// Aman dipakai pada widget test terisolasi tanpa provider (fallback ke
  /// `AppLocale.id`). Di luar `build` (mis. di dalam callback *post-frame*
  /// atau *event handler*) panggil dengan `listen: false` agar tidak memicu
  /// assertion `Provider.of` di luar widget tree.
  static AppStrings of(BuildContext context, {bool listen = true}) {
    final provider = listen
        ? Provider.of<AppSettingsProvider?>(context)
        : Provider.of<AppSettingsProvider?>(context, listen: false);
    return AppStrings(provider?.locale ?? AppLocale.id);
  }

  String _t(String id, String en) => isEnglish ? en : id;

  // ─── Bottom navigation (ShellScreen) ───────────────────────
  String get navHome => _t('BERANDA', 'HOME');
  String get navScan => _t('PINDAI', 'SCAN');
  String get navHistory => _t('RIWAYAT', 'HISTORY');

  // ─── FTUE Coach Marks ──────────────────────────────────────
  String get tourHomeTitle => _t('Mulai Pindai Kesegaran', 'Start a Freshness Scan');
  String get tourHomeBody => _t(
        'Ketuk tombol ini untuk langsung memotret daging dan menganalisis kesegarannya.',
        'Tap this button to photograph meat and analyze its freshness right away.',
      );
  String get tourScanTitle => _t('Tab Pindai Cepat', 'Quick Scan Tab');
  String get tourScanBody => _t(
        'Buka tab Pindai kapan saja untuk mengaktifkan kamera pemindai atau memilih foto dari galeri.',
        'Open the Scan tab anytime to start the camera or pick a photo from the gallery.',
      );
  String get tourHistoryTitle => _t('Riwayat Hasil Scan', 'Scan History');
  String get tourHistoryBody => _t(
        'Semua hasil analisis daging tersimpan otomatis di tab Riwayat agar mudah dicek ulang.',
        'Every meat analysis is saved automatically in the History tab for easy review.',
      );
  String get tourSettingsTitle => _t('Pengaturan & Panduan', 'Settings & Guide');
  String get tourSettingsBody => _t(
        'Atur izin kamera & galeri, tema gelap, bahasa, panduan foto, serta aktif/nonaktifkan Coach Marks di sini.',
        'Manage camera & gallery permissions, dark mode, language, photo tips, and Coach Marks here.',
      );

  // ─── Coach Mark overlay controls ───────────────────────────
  String get coachSkip => _t('Lewati', 'Skip');
  String get coachBack => _t('Kembali', 'Back');
  String get coachNext => _t('LANJUT', 'NEXT');

  // ─── HomeScreen ────────────────────────────────────────────
  String get greeting => _t('Selamat Datang', 'Welcome');
  String get settingsTooltip => _t('Pengaturan', 'Settings');
  String get statusOnline => _t('ONLINE', 'ONLINE');
  String get statusChecking => _t('CEK...', 'CHECK...');
  String get statusOffline => _t('OFFLINE', 'OFFLINE');
  String get sectionQuickActions => _t('Aksi Cepat', 'Quick Actions');
  String get sectionGuideSafety => _t('Panduan & Keamanan', 'Guide & Safety');
  String get disclaimerTitle =>
      _t('Disclaimer Keamanan Pangan', 'Food Safety Disclaimer');
  String get disclaimerMessage => _t(
        AppConstants.disclaimer,
        'This is only an initial indication based on image analysis. '
            'It is not a substitute for laboratory testing or expert assessment.',
      );
  String get galleryError =>
      _t('Tidak dapat mengakses galeri. Periksa izin aplikasi.',
          'Cannot access the gallery. Check the app permissions.');
  String get quickHistoryTitle => _t('RIWAYAT', 'HISTORY');
  String get quickHistorySubtitle => _t('SEMUA SCAN', 'ALL SCANS');
  String get quickUploadTitle => _t('UNGGAH', 'UPLOAD');
  String get quickUploadSubtitle => _t('DARI GALERI', 'FROM GALLERY');
  String get heroTitle =>
      _t('CEK KESEGARAN\nDAGING KAMU', 'CHECK YOUR\nMEAT FRESHNESS');
  String get heroSubtitle => _t(
        'Analisis visual kesegaran daging secara instan langsung dari kamera.',
        'Instantly analyze meat freshness straight from your camera.',
      );
  String get heroCta => _t('MULAI CEK', 'START CHECK');
  String get heroScanCamera => _t('PINDAI DENGAN KAMERA', 'SCAN WITH CAMERA');

  // ─── PhotoGuideCard ────────────────────────────────────────
  String get photoTip1 => _t(
        'Pastikan objek adalah daging merah (sapi, kambing, domba, babi), bukan unggas seperti ayam atau bebek.',
        'Make sure the object is red meat (beef, goat, lamb, pork), not poultry such as chicken or duck.',
      );
  String get photoTip2 => _t(
        'Gunakan cahaya putih/netral dan hindari lampu kuning hangat berlebih.',
        'Use white/neutral light and avoid excessive warm yellow lighting.',
      );
  String get photoTip3 => _t(
        'Arahkan kamera berjarak 15–30 cm tepat pada permukaan daging.',
        'Hold the camera 15–30 cm away, aimed right at the meat surface.',
      );
  String get photoTip4 => _t(
        'Pastikan foto tajam, tidak buram, dan bebas bayangan tangan.',
        'Keep the photo sharp, not blurry, and free of hand shadows.',
      );
  String get photoTip5 => _t(
        'Gunakan alas polos agar segmentasi area daging lebih akurat.',
        'Use a plain background so the meat area is segmented more accurately.',
      );

  // ─── AboutAppCard ──────────────────────────────────────────
  String get aboutVersion =>
      _t('Versi 1.0.0 • Support Vector Machine (SVM)',
          'Version 1.0.0 • Support Vector Machine (SVM)');
  String get aboutDescription => _t(
        'Sistem deteksi awal kesegaran daging berbasis citra menggunakan model AI Support Vector Machine (SVM) dengan ekstraksi fitur warna dan tekstur.',
        'An image-based meat freshness detection system powered by a Support Vector Machine (SVM) model with color and texture feature extraction.',
      );

  // ─── SettingsScreen ────────────────────────────────────────
  String get settingsTitle => _t('PENGATURAN', 'SETTINGS');
  String get sectionPermissions => _t('Izin Perangkat', 'Device Permissions');
  String get badgeAccess => _t('AKSES', 'ACCESS');
  String get sectionAppearance =>
      _t('Tampilan & Bahasa', 'Appearance & Language');
  String get badgeDisplay => _t('TAMPILAN', 'DISPLAY');
  String get sectionGuideAbout => _t('Panduan & Tentang', 'Guide & About');
  String get badgeInfo => _t('INFO', 'INFO');
  String get permissionErrorSnack => _t(
        'Status izin tidak dapat diperbarui. Coba lagi nanti.',
        'Permission status could not be refreshed. Try again later.',
      );

  String get darkModeTitle => _t('Mode Gelap', 'Dark Mode');
  String get darkModeSubtitleOn => _t(
        'Antarmuka menggunakan tema gelap yang nyaman di malam hari.',
        'The interface uses a dark theme that is easier on the eyes at night.',
      );
  String get darkModeSubtitleOff => _t(
        'Antarmuka menggunakan tema terang (Fresh Meat Culinary).',
        'The interface uses the light Fresh Meat Culinary theme.',
      );
  String get languageTitle => _t('Bahasa', 'Language');
  String get languageSubtitle =>
      _t('Pilih bahasa antarmuka aplikasi.', 'Choose the app interface language.');
  String get languageIndonesian => _t('Indonesia', 'Indonesian');
  String get languageEnglish => _t('English', 'English');

  // ─── DevicePermissionsCard ─────────────────────────────────
  String get cameraPermissionTitle => _t('Izin Kamera', 'Camera Permission');
  String get cameraPermissionSubtitle =>
      _t('Untuk memotret daging secara langsung', 'To photograph meat directly');
  String get galleryPermissionTitle =>
      _t('Izin Galeri / Foto', 'Gallery / Photos Permission');
  String get galleryPermissionSubtitle =>
      _t('Untuk mengunggah foto dari penyimpanan', 'To upload photos from storage');
  String get openSystemSettings =>
      _t('BUKA PENGATURAN SISTEM', 'OPEN SYSTEM SETTINGS');
  String permissionDeniedSuffix(String subtitle) => _t(
        '$subtitle. Izin ditolak permanen; aktifkan melalui pengaturan aplikasi.',
        '$subtitle. Permission permanently denied; enable it in the app settings.',
      );
  String get grantedBadge => _t('DIIZINKAN', 'GRANTED');
  String get openSettingsShort => _t('BUKA PENGATURAN', 'OPEN SETTINGS');
  String get allowPermission => _t('IZINKAN', 'ALLOW');

  // ─── FtueSettingsCard ──────────────────────────────────────
  String get ftueTitle => _t('Panduan Pengguna (FTUE)', 'User Guide (FTUE)');
  String get ftueEnabledBody => _t(
        'Tampilkan Coach Marks & tooltip panduan saat menggunakan fitur utama.',
        'Show Coach Marks & guide tooltips while using the main features.',
      );
  String get ftueDisabledBody => _t(
        'Coach Marks & tooltip panduan sedang dinonaktifkan.',
        'Coach Marks & guide tooltips are currently disabled.',
      );
  String get ftueReplay =>
      _t('ULANGI PANDUAN (COACH MARKS)', 'REPLAY GUIDE (COACH MARKS)');

  // ─── CaptureScreen ─────────────────────────────────────────
  String get captureTitle => _t('AMBIL ATAU PILIH FOTO', 'TAKE OR PICK A PHOTO');
  String get captureTip => _t(
        'Arahkan kamera ke permukaan daging dengan pencahayaan merata.',
        'Aim the camera at the meat surface with even lighting.',
      );
  String get shutterStart => _t('MULAI KAMERA', 'START CAMERA');
  String get shutterReady => _t('AMBIL FOTO', 'TAKE PHOTO');
  String get shutterPreparing => _t('MENYIAPKAN...', 'PREPARING...');
  String get actionTakeTitle => _t('AMBIL FOTO', 'TAKE PHOTO');
  String get actionTakeSubtitle =>
      _t('Sedang mengambil foto', 'Capturing photo');
  String get actionTaking => _t('MENGAMBIL...', 'CAPTURING...');
  String get actionUploadTitle => _t('UNGGAH FOTO', 'UPLOAD PHOTO');
  String get actionUploadSubtitle =>
      _t('Unggah foto dari galeri', 'Upload a photo from the gallery');
  String get cameraUnavailable => _t(
        'Pratinjau kamera tidak tersedia di perangkat ini.',
        'Camera preview is not available on this device.',
      );
  String get cameraFailed => _t(
        'Gagal menyalakan kamera. Coba lagi atau gunakan tombol Ambil Foto.',
        'Failed to start the camera. Try again or use the Take Photo button.',
      );
  String get captureFailed =>
      _t('Gagal mengambil foto. Coba lagi.', 'Failed to take the photo. Try again.');
  String get cameraPermissionNeeded => _t(
        'Akses kamera diperlukan. Aktifkan izin di pengaturan.',
        'Camera access is required. Enable the permission in settings.',
      );
  String get flashUnsupported => _t(
        'Lampu kilat tidak didukung perangkat ini.',
        'Flash is not supported on this device.',
      );

  // ─── PreviewScreen ─────────────────────────────────────────
  String get previewTitle => _t('PRATINJAU FOTO', 'PHOTO PREVIEW');
  String get analyzeMeat => _t('ANALISIS DAGING', 'ANALYZE MEAT');
  String get checkingConnection =>
      _t('MEMERIKSA KONEKSI...', 'CHECKING CONNECTION...');
  String get chooseOtherPhoto => _t('PILIH FOTO LAIN', 'CHOOSE ANOTHER PHOTO');
  String get readyToScan => _t('SIAP PINDAI', 'READY TO SCAN');

  // ─── Alur analisis & loading overlay ───────────────────────
  String get noInternet => _t(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        'No internet connection. Check your network and try again.',
      );
  String get analyzingMeat => _t('MENGANALISIS DAGING...', 'ANALYZING MEAT...');
  String get analysisFailedFallback => _t('Analisis gagal. Coba lagi.', 'Analysis failed. Try again.');
  String get loadingOverlaySubtitle => _t(
        'Mohon tunggu sebentar, AI sedang memeriksa warna dan tekstur daging.',
        'Please wait a moment, the AI is checking the meat color and texture.',
      );
  String get cancelLoading => _t('BATALKAN', 'CANCEL');

  // ─── MeatTypeSelector ──────────────────────────────────────
  String get meatTypeOptional => _t('Jenis Daging (Opsional)', 'Meat Type (Optional)');
  String get meatTypePlaceholder =>
      _t('Pilih jenis daging merah', 'Choose a red meat type');
  String get meatTypeSheetTitle =>
      _t('Pilih Jenis Daging Merah', 'Choose a Red Meat Type');
  String get meatTypeHelper => _t(
        'Khusus daging merah — bukan daging putih/unggas seperti ayam atau bebek',
        'Red meat only — not white meat/poultry such as chicken or duck',
      );
  String get meatTypeHelperNote => _t(
        'Khusus daging merah (sapi, kambing, domba, babi) — bukan unggas seperti ayam atau bebek.',
        'Red meat only (beef, goat, lamb, pork) — not poultry such as chicken or duck.',
      );
  String get meatTypeCustomHint => _t(
        'Tulis nama daging merah (contoh: Daging Rusa)',
        'Type a red meat name (e.g. Venison)',
      );
  String get meatTypeCustomLabel =>
      _t('Tulis nama daging merah sendiri', 'Type your own red meat name');
  String get meatTypeCustomPlaceholder =>
      _t('Nama daging kustom...', 'Custom meat name...');
  String get customOption => _t('Custom', 'Custom');

  // ─── ResultScreen ──────────────────────────────────────────
  String get resultTitle => _t('HASIL PINDAI', 'SCAN RESULT');
  String get scanAgain => _t('PINDAI LAGI', 'SCAN AGAIN');
  String get done => _t('SELESAI', 'DONE');
  String get retakePhoto => _t('AMBIL ULANG FOTO', 'RETAKE PHOTO');
  String get safetyNoteTitle => _t('CATATAN KEAMANAN', 'SAFETY NOTE');
  String scanId(int id) => _t('PINDAI #MF-$id', 'SCAN #MF-$id');
  String modelPrefix(String model) => _t('MODEL: $model', 'MODEL: $model');
  String get segmentationInfo => _t(
        'INFO SVM - Area daging sulit dipisahkan dari latar, analisis dilakukan pada seluruh frame gambar.',
        'SVM INFO - The meat area was hard to separate from the background, so the whole image frame was analyzed.',
      );
  String get lowConfidenceInfo => _t(
        'KEPERCAYAAN RENDAH - Coba ambil ulang foto dengan pencahayaan yang lebih baik.',
        'LOW CONFIDENCE - Try retaking the photo with better lighting.',
      );

  // ─── FreshnessResultCards ──────────────────────────────────
  String get analysisResultTitle => _t('HASIL ANALISIS', 'ANALYSIS RESULT');
  String get confidenceOptimal => _t('OPTIMAL', 'OPTIMAL');
  String get confidenceMedium => _t('SEDANG', 'MODERATE');
  String get confidenceLow => _t('RENDAH', 'LOW');
  String confidenceLabel(int percent) =>
      _t('KEPERCAYAAN: $percent%', 'CONFIDENCE: $percent%');
  String confidenceTitle(String percent) =>
      _t('KEPERCAYAAN: $percent', 'CONFIDENCE: $percent');
  String get confidenceScaleLow => _t('0% TIDAK PASTI', '0% UNCERTAIN');
  String get confidenceScaleMid => _t('50% SEDANG', '50% MODERATE');
  String get confidenceScaleHigh => _t('100% PASTI', '100% CERTAIN');
  String get probabilityDistribution =>
      _t('DISTRIBUSI PROBABILITAS', 'PROBABILITY DISTRIBUTION');

  // ─── Non-meat rejection ────────────────────────────────────
  String get notSavedToHistory =>
      _t('TIDAK DISIMPAN KE RIWAYAT', 'NOT SAVED TO HISTORY');
  String get invalidObject => _t('OBJEK TIDAK VALID', 'INVALID OBJECT');
  String get validationStatus => _t('STATUS VALIDASI', 'VALIDATION STATUS');
  String get notMeatObject => _t('BUKAN OBJEK DAGING', 'NOT A MEAT OBJECT');
  String get imageValidation => _t('VALIDASI GAMBAR', 'IMAGE VALIDATION');
  String get objectNotMeat => _t('OBJEK BUKAN DAGING', 'OBJECT IS NOT MEAT');
  String get meatPhotoTips =>
      _t('TIPS MENGAMBIL FOTO DAGING', 'MEAT PHOTO TIPS');
  String get meatTip1 => _t(
        'Arahkan kamera dekat ke permukaan daging (jarak 15-30 cm).',
        'Hold the camera close to the meat surface (15-30 cm away).',
      );
  String get meatTip2 => _t(
        'Pastikan pencahayaan terang & merata tanpa bayangan gelap.',
        'Make sure the lighting is bright & even without dark shadows.',
      );
  String get meatTip3 => _t(
        'Hindari objek latar belakang mendominasi sebagian besar frame.',
        'Avoid background objects dominating most of the frame.',
      );

  // ─── AskAiSection ──────────────────────────────────────────
  String get askAiTitle => _t('TANYA AI GEMINI', 'ASK GEMINI AI');
  String get askAiSubtitle => _t(
        'Konsultasi cara simpan, batas aman, & saran pengolahan daging.',
        'Ask about storage, safe limits, & meat preparation tips.',
      );
  String get geminiUnavailable => _t(
        'Layanan Asisten AI Gemini belum tersedia.',
        'The Gemini AI Assistant service is not available yet.',
      );
  String get geminiFailed => _t(
        'Gagal memuat saran dari Google AI Studio Gemini.',
        'Failed to load advice from Google AI Studio Gemini.',
      );
  String get askAiSheetTitle =>
      _t('KONSULTASI AI GEMINI', 'GEMINI AI CONSULTATION');
  String get askAiSheetSubtitle =>
      _t('Pakar Keamanan & Kualitas Daging', 'Meat Safety & Quality Expert');
  String askAiContext(String meatType, String status, int percent) => _t(
        'Konteks: $meatType  Status $status ($percent%)',
        'Context: $meatType  Status $status ($percent%)',
      );
  String get askAiLoading => _t(
        'Menghubungi Gemini AI untuk analisis daging...',
        'Contacting Gemini AI for meat analysis...',
      );
  String get askAiErrorTitle =>
      _t('Gagal Memuat Saran AI', 'Failed to Load AI Advice');
  String get retry => _t('Coba Lagi', 'Try Again');
  String get spoiledWarning => _t(
        'PERINGATAN: Daging berstatus BUSUK tidak aman dikonsumsi meskipun dimasak atau direbus!',
        'WARNING: Meat marked SPOILED is not safe to eat even if cooked or boiled!',
      );
  String askAiFootnote(String model) => _t(
        'Model: $model  Selalu periksa fisik & aroma daging sebelum memasak.',
        'Model: $model  Always check the meat physically & by smell before cooking.',
      );
  String get askAiHint => _t(
        'Tanyakan hal lain (cth: resep/daya tahan)...',
        'Ask something else (e.g. recipes/shelf life)...',
      );
  String get genericMeat => _t('Daging', 'Meat');
  String get sendQuestion => _t('Kirim Pertanyaan', 'Send Question');

  // ─── HistoryScreen ─────────────────────────────────────────
  String get historyTitle => _t('RIWAYAT SCAN', 'SCAN HISTORY');
  String samplesAnalyzed(int count) =>
      _t('$count SAMPEL DIANALISIS', '$count SAMPLES ANALYZED');
  String filterAll(int count) => _t('SEMUA ($count)', 'ALL ($count)');
  String filterFresh(int count) => _t('SEGAR ($count)', 'FRESH ($count)');
  String filterHalfFresh(int count) =>
      _t('SETENGAH SEGAR ($count)', 'HALF FRESH ($count)');
  String filterSpoiled(int count) => _t('BUSUK ($count)', 'SPOILED ($count)');
  String get selectMode => _t('PILIH', 'SELECT');
  String get cancelSelectMode => _t('BATAL PILIH', 'CANCEL');
  String get selectAll => _t('PILIH SEMUA', 'SELECT ALL');
  String selectedCount(int count) => _t('$count DIPILIH', '$count SELECTED');
  String deleteSelected(int count) =>
      _t('HAPUS TERPILIH ($count)', 'DELETE SELECTED ($count)');
  String get retryButton => _t('COBA LAGI', 'TRY AGAIN');
  String get emptyHistoryTitle => _t('BELUM ADA CEK', 'NO SCANS YET');
  String get emptyHistoryMessage => _t(
        'Ambil foto daging dari tab pindai untuk mulai mencatat hasil kesegaran.',
        'Take a meat photo from the scan tab to start recording freshness results.',
      );
  String get resetFilter => _t('RESET FILTER', 'RESET FILTER');
  String get startScan => _t('MULAI PINDAI', 'START SCAN');
  String get deleteAll => _t('HAPUS SEMUA', 'DELETE ALL');
  String get cancel => _t('BATAL', 'CANCEL');
  String get delete => _t('HAPUS', 'DELETE');
  String get noteDeleted => _t('Catatan dihapus', 'Note deleted');
  String get deleteNoteTitle => _t('Hapus Catatan?', 'Delete Note?');
  String get deleteNoteBody => _t(
        'Tindakan ini tidak dapat dibatalkan.',
        'This action cannot be undone.',
      );
  String deleteSelectedTitle(int count) => _t(
        'Hapus $count Catatan Terpilih?',
        'Delete $count Selected Notes?',
      );
  String get deleteSelectedBody => _t(
        'Semua catatan dan foto yang dipilih akan dihapus permanen.',
        'All selected notes and photos will be permanently deleted.',
      );
  String deletedCount(int count) =>
      _t('$count catatan dihapus', '$count notes deleted');
  String get deleteAllTitle =>
      _t('Hapus Semua Riwayat?', 'Delete All History?');
  String deleteAllBody(int total) => _t(
        'Seluruh $total catatan riwayat dan foto terkait akan dihapus permanen.',
        'All $total history notes and related photos will be permanently deleted.',
      );
  String get allHistoryDeleted =>
      _t('Seluruh riwayat dihapus', 'All history deleted');
  String get historyLoadFailed =>
      _t('Riwayat gagal dimuat.', 'Failed to load history.');
  String get deleteNoteFailed =>
      _t('Gagal menghapus catatan.', 'Failed to delete the note.');
  String confidencePercentLabel(int percent) =>
      _t('$percent% KEPERCAYAAN', '$percent% CONFIDENCE');

  // ─── Tour: History ─────────────────────────────────────────
  String get historyTourFilterTitle =>
      _t('Filter Status Daging', 'Meat Status Filter');
  String get historyTourFilterBody => _t(
        'Saring riwayat scan berdasarkan kondisi daging: Semua, Segar, Setengah Segar, atau Busuk.',
        'Filter scan history by meat condition: All, Fresh, Half Fresh, or Spoiled.',
      );
  String get historyTourSelectTitle =>
      _t('Pilih & Hapus Riwayat', 'Select & Delete History');
  String get historyTourListTitle =>
      _t('Daftar Hasil Tersimpan', 'Saved Results');
  String get historyTourListBody => _t(
        'Gunakan tombol Pilih untuk menghapus beberapa catatan sekaligus, atau ketuk kartu riwayat untuk melihat detail.',
        'Use the Select button to delete several notes at once, or tap a history card to see details.',
      );
  String get historyTourEmptyBody => _t(
        'Setiap hasil scan daging tersimpan otomatis di sini. Ketuk kartu hasil kapan saja untuk melihat detail & konsultasi AI.',
        'Every meat scan result is saved here automatically. Tap a result card anytime to see details & AI consultation.',
      );

  // ─── Capture tour (Coach Marks) ────────────────────────────
  String get captureTourViewfinderTitle =>
      _t('Kotak Kamera Langsung', 'Live Camera Frame');
  String get captureTourViewfinderBody => _t(
        'Arahkan kamera 15–30 cm ke permukaan daging. Ketuk layar untuk fokus atau pakai tombol flash.',
        'Aim the camera 15–30 cm from the meat surface. Tap the screen to focus or use the flash button.',
      );
  String get captureTourShutterTitle => _t('Ambil Foto Daging', 'Take a Meat Photo');
  String get captureTourShutterBody => _t(
        'Tekan MULAI KAMERA untuk menyalakan kamera, lalu AMBIL FOTO untuk memotret daging dan lanjut ke pratinjau analisis AI.',
        'Press START CAMERA to turn the camera on, then TAKE PHOTO to capture the meat and continue to the AI analysis preview.',
      );
  String get captureTourGalleryTitle =>
      _t('Unggah dari Galeri', 'Upload from Gallery');
  String get captureTourGalleryBody => _t(
        'Punya foto daging tersimpan? Ketuk tombol ringkas ini untuk memilih foto dari galeri.',
        'Already have a meat photo? Tap this compact button to pick a photo from the gallery.',
      );

  // ─── CaptureViewfinder ─────────────────────────────────────
  String get cameraInactiveTitle => _t('Kamera Belum Aktif', 'Camera Not Active');
  String get cameraInactiveBody => _t(
        'Ketuk tombol MULAI KAMERA di bawah untuk menyalakan kamera dan mulai memindai daging.',
        'Tap the START CAMERA button below to turn the camera on and start scanning meat.',
      );
  String get cameraTurningOn => _t('Menyalakan kamera...', 'Turning the camera on...');
  String get cameraAccessRequired =>
      _t('Akses Kamera Diperlukan', 'Camera Access Required');
  String get cameraPermanentlyDeniedBody => _t(
        'Izin kamera ditolak. Aktifkan melalui pengaturan perangkat.',
        'Camera permission was denied. Enable it in the device settings.',
      );
  String get cameraAllowBody => _t(
        'Izinkan kamera agar pratinjau langsung aktif di kotak pindai.',
        'Allow the camera so the live preview appears in the scan frame.',
      );
  String get openSettings => _t('BUKA PENGATURAN', 'OPEN SETTINGS');
  String get allowCamera => _t('IZINKAN KAMERA', 'ALLOW CAMERA');
  String get cameraPreviewUnavailable =>
      _t('Pratinjau kamera tidak tersedia', 'Camera preview is not available');
  String get tapToFocus => _t('Ketuk layar untuk fokus', 'Tap the screen to focus');
  String get tapTakePhotoToOpenCamera => _t(
        'Ketuk Ambil Foto untuk membuka kamera',
        'Tap Take Photo to open the camera',
      );
  String get flashTooltip => _t('Lampu kilat', 'Flash');
  String get captureTipLight => _t('Cahaya Cukup', 'Enough Light');
  String get captureTipFocus => _t('Fokus Jelas', 'Sharp Focus');
  String get captureTipDistance => _t('Jarak 15–30 cm', '15–30 cm Away');
  String get captureScreenTitle =>
      _t('AMBIL ATAU PILIH FOTO', 'TAKE OR PICK A PHOTO');
  String get captureScreenSubtitle => _t(
        'Arahkan kamera ke permukaan daging dengan pencahayaan merata.',
        'Aim the camera at the meat surface with even lighting.',
      );

  // ─── ResultImagePreview ────────────────────────────────────
  String get previewBadgeDone =>
      _t('PINDAI PERMUKAAN SELESAI', 'SURFACE SCAN COMPLETE');
  String get previewCaptionSpecimen =>
      _t('SPESIMEN TERIDENTIFIKASI', 'IDENTIFIED SPECIMEN');
  String get previewSpecimenFallback => _t('SAMPEL DAGING', 'MEAT SAMPLE');
  String get closeTooltip => _t('Tutup', 'Close');
  String get pinchToZoomHint =>
      _t('Cubit untuk perbesar gambar', 'Pinch to zoom the image');

  // ─── Meat option display labels (nilai kanonis tetap Indonesia) ───
  String meatOptionLabel(String canonical) {
    if (!isEnglish) return canonical;
    switch (canonical) {
      case 'Daging Sapi':
        return 'Beef';
      case 'Daging Kambing':
        return 'Goat';
      case 'Daging Domba':
        return 'Lamb';
      case 'Daging Babi':
        return 'Pork';
      default:
        return canonical;
    }
  }

  // ─── VerdictCard advice ────────────────────────────────────
  String statusAdvice(String code) {
    switch (code) {
      case 'fresh':
        return _t(
          'Warna dan permukaan tampak segar. Aman untuk diolah atau disimpan di chiller.',
          'The color and surface look fresh. Safe to cook or keep in the chiller.',
        );
      case 'half_fresh':
        return _t(
          'Kesegaran mulai menurun. Segera masak hingga matang sempurna dan cek aroma.',
          'Freshness is dropping. Cook it thoroughly right away and check the smell.',
        );
      case 'spoiled':
        return _t(
          'Indikasi pembusukan terdeteksi. Sebaiknya tidak dikonsumsi demi keamanan pangan.',
          'Signs of spoilage were detected. It is best not to eat it, for food safety.',
        );
      case AppConstants.nonMeatLabel:
        return _t(
          'Objek pada foto tidak teridentifikasi sebagai daging. Ambil ulang foto tepat pada permukaan daging.',
          'The object in the photo was not identified as meat. Retake the photo right on the meat surface.',
        );
      default:
        return _t(
          'Periksa kembali kondisi fisik dan aroma daging sebelum diolah.',
          'Check the meat’s physical condition and smell again before cooking.',
        );
    }
  }

  // ─── Non-meat default reason ───────────────────────────────
  String get nonMeatDefaultReason => _t(
        'Objek daging tidak terdeteksi dengan jelas pada gambar. '
            'Arahkan kamera lebih dekat ke permukaan daging dengan pencahayaan cukup.',
        'A meat object was not clearly detected in the image. '
            'Point the camera closer to the meat surface with enough lighting.',
      );

  // ─── Status labels ─────────────────────────────────────────
  String labelName(String code) {
    switch (code) {
      case 'fresh':
        return _t('SEGAR', 'FRESH');
      case 'half_fresh':
        return _t('SETENGAH SEGAR', 'HALF FRESH');
      case 'spoiled':
        return _t('BUSUK', 'SPOILED');
      case 'non_meat':
        return _t('BUKAN DAGING', 'NOT MEAT');
      default:
        return code;
    }
  }
}
