import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/domain/models/ftue_preferences.dart';
import 'package:meatfresh_ai/domain/repositories/ftue_preferences_repository.dart';
import 'package:meatfresh_ai/presentation/providers/ftue_provider.dart';
import 'package:meatfresh_ai/presentation/settings/settings_screen.dart';
import 'package:meatfresh_ai/presentation/settings/widgets/settings_cards.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/guide_and_about_cards.dart';
import 'package:meatfresh_ai/presentation/widgets/red_meat_notice.dart';
import 'package:provider/provider.dart';

class _MemoryFtueRepository implements FtuePreferencesRepository {
  FtuePreferences stored = const FtuePreferences();

  @override
  Future<FtuePreferences> load() async => stored;

  @override
  Future<void> save(FtuePreferences preferences) async {
    stored = preferences;
  }
}

Widget _buildTestApp({
  FtueProvider? ftueProvider,
  Future<({bool cameraGranted, bool galleryGranted})> Function()?
  loadPermissions,
  Future<({bool camera, bool gallery})> Function()? loadPermanentlyDenied,
  Future<bool> Function()? onRequestCameraPermission,
  Future<bool> Function()? onOpenSystemSettings,
}) {
  final app = MaterialApp(
    theme: buildAppTheme(),
    home: SettingsScreen(
      loadPermissions:
          loadPermissions ??
          () async => (cameraGranted: false, galleryGranted: true),
      loadPermanentlyDenied: loadPermanentlyDenied,
      onRequestCameraPermission: onRequestCameraPermission,
      onOpenSystemSettings: onOpenSystemSettings,
    ),
  );
  // `MultiProvider` menolak daftar provider kosong, jadi bungkus hanya saat
  // FTUE provider tersedia.
  if (ftueProvider == null) return app;
  return ChangeNotifierProvider.value(value: ftueProvider, child: app);
}

void main() {
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'SettingsScreen merender Izin Perangkat & Panduan tanpa seksi Status Server AI pada 360dp',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('PENGATURAN'), findsOneWidget);
      expect(find.text('Preferensi Analisis AI'), findsNothing);
      expect(find.text('MOBILENET V2'), findsNothing);

      // Seksi "Status Server AI" beserta kartunya sudah dihapus.
      expect(find.text('Status Server AI'), findsNothing);
      expect(find.byType(RefreshIndicator), findsNothing);
      expect(find.text('BELUM DICEK'), findsNothing);
      expect(find.text('CEK KONEKSI SERVER'), findsNothing);
      expect(
        find.text('Tarik ke bawah untuk cek ulang koneksi server'),
        findsNothing,
      );

      // Seksi yang tersisa tetap tampil lengkap.
      expect(find.text('Izin Perangkat'), findsOneWidget);
      expect(find.byType(DevicePermissionsCard), findsOneWidget);
      expect(find.text('Panduan & Tentang'), findsOneWidget);
      expect(find.byType(FtueSettingsCard), findsOneWidget);
      expect(find.byType(PhotoGuideCard), findsOneWidget);
      expect(find.byType(AboutAppCard), findsOneWidget);
      // Banner "Khusus daging merah" sudah dihapus dari kartu MeatFresh AI.
      expect(find.byType(RedMeatNoticeCard), findsNothing);
      expect(find.byKey(kSettingsRedMeatNoticeKey), findsNothing);
      expect(find.text(kRedMeatScopeTitle), findsNothing);
      expect(
        find.text('Versi 1.0.0 • Support Vector Machine (SVM)'),
        findsOneWidget,
      );
      expect(find.text('Disclaimer Keamanan Pangan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SettingsScreen menampilkan status izin perangkat dan aksi pengaturan sistem',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      var openedSystemSettings = false;

      await tester.pumpWidget(
        _buildTestApp(
          loadPermissions: () async =>
              (cameraGranted: false, galleryGranted: true),
          onRequestCameraPermission: () async => true,
          onOpenSystemSettings: () async {
            openedSystemSettings = true;
            return true;
          },
        ),
      );

      await tester.pumpAndSettle();

      final permissionsCard = tester.widget<DevicePermissionsCard>(
        find.byType(DevicePermissionsCard),
      );
      expect(permissionsCard.cameraGranted, isFalse);
      expect(permissionsCard.galleryGranted, isTrue);
      await tester.ensureVisible(find.text('IZINKAN').first);
      await tester.pumpAndSettle();

      expect(find.text('IZINKAN'), findsOneWidget);
      expect(find.text('DIIZINKAN'), findsOneWidget);

      await tester.tap(find.text('IZINKAN'));
      await tester.pumpAndSettle();
      expect(find.text('DIIZINKAN'), findsNWidgets(2));

      await tester.ensureVisible(find.text('BUKA PENGATURAN SISTEM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BUKA PENGATURAN SISTEM'));
      await tester.pumpAndSettle();
      expect(openedSystemSettings, isTrue);
    },
  );

  testWidgets(
    'SettingsScreen memberi panduan dan tombol pengaturan untuk izin permanen',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      var openedSystemSettings = false;
      await tester.pumpWidget(
        _buildTestApp(
          loadPermissions: () async =>
              (cameraGranted: false, galleryGranted: true),
          loadPermanentlyDenied: () async => (camera: true, gallery: false),
          onOpenSystemSettings: () async {
            openedSystemSettings = true;
            return true;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Izin ditolak permanen'), findsOneWidget);
      await tester.ensureVisible(find.text('BUKA PENGATURAN'));
      await tester.tap(find.text('BUKA PENGATURAN'));
      await tester.pumpAndSettle();
      expect(openedSystemSettings, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SettingsScreen mendukung aktif/nonaktif FTUE dan ulangi Coach Marks pada 360dp',
    (WidgetTester tester) async {
      setNarrowPhoneViewport(tester);
      final ftueRepo = _MemoryFtueRepository()
        ..stored = const FtuePreferences(
          enabled: true,
          homeTourCompleted: true,
          scanTourCompleted: true,
          historyTourCompleted: true,
        );
      final ftueProvider = FtueProvider(
        repository: ftueRepo,
        initialPreferences: ftueRepo.stored,
        initiallyLoaded: true,
      );

      await tester.pumpWidget(_buildTestApp(ftueProvider: ftueProvider));
      await tester.pumpAndSettle();

      final switchFinder = find.byKey(const Key('ftue_settings_switch'));
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();

      expect(find.text('Panduan Pengguna (FTUE)'), findsOneWidget);
      expect(find.byKey(const Key('ftue_replay_button')), findsOneWidget);
      expect(ftueProvider.isFtueEnabled, isTrue);
      expect(tester.takeException(), isNull);

      // Nonaktifkan FTUE
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(ftueProvider.isFtueEnabled, isFalse);
      expect(find.byKey(const Key('ftue_replay_button')), findsNothing);
      expect(tester.takeException(), isNull);

      // Aktifkan kembali FTUE
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(ftueProvider.isFtueEnabled, isTrue);
      expect(ftueProvider.shouldShowHomeTour, isTrue);
      expect(ftueProvider.shouldShowScanTour, isTrue);
      expect(ftueProvider.shouldShowHistoryTour, isTrue);
      expect(find.byKey(const Key('ftue_replay_button')), findsOneWidget);

      // Selesaikan tour lagi lalu tekan tombol Ulangi Panduan
      await ftueProvider.completeHomeTour();
      await ftueProvider.completeScanTour();
      await ftueProvider.completeHistoryTour();
      expect(ftueProvider.shouldShowHomeTour, isFalse);
      expect(ftueProvider.shouldShowScanTour, isFalse);
      expect(ftueProvider.shouldShowHistoryTour, isFalse);

      await tester.ensureVisible(find.byKey(const Key('ftue_replay_button')));
      await tester.tap(find.byKey(const Key('ftue_replay_button')));
      await tester.pumpAndSettle();

      expect(ftueProvider.shouldShowHomeTour, isTrue);
      expect(ftueProvider.shouldShowScanTour, isTrue);
      expect(ftueProvider.shouldShowHistoryTour, isTrue);
      expect(
        find.text('Panduan Coach Marks siap ditampilkan kembali.'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
