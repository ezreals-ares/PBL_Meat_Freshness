import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/app.dart';
import 'package:meatfresh_ai/domain/models/app_settings.dart';
import 'package:meatfresh_ai/domain/repositories/app_settings_repository.dart';
import 'package:meatfresh_ai/presentation/home/home_screen.dart';
import 'package:meatfresh_ai/presentation/providers/app_settings_provider.dart';
import 'package:meatfresh_ai/presentation/settings/settings_screen.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _MemoryAppSettingsRepository implements AppSettingsRepository {
  AppSettings stored = const AppSettings();

  @override
  Future<AppSettings> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async {
    stored = settings;
  }
}

/// Cermin `MeatFreshApp`: tema & bahasa mengikuti [AppSettingsProvider].
class _Harness extends StatelessWidget {
  final Widget home;

  const _Harness({required this.home});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<AppSettingsProvider?>(context);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildDarkAppTheme(),
      themeMode: settings?.flutterThemeMode ?? ThemeMode.light,
      home: home,
    );
  }
}

AppSettingsProvider _provider(AppSettings settings) {
  final repo = _MemoryAppSettingsRepository()..stored = settings;
  return AppSettingsProvider(
    repository: repo,
    initialSettings: settings,
    initiallyLoaded: true,
  );
}

Widget _wrap(Widget home, {AppSettingsProvider? settings}) {
  return ChangeNotifierProvider<AppSettingsProvider>.value(
    value: settings ?? _provider(const AppSettings()),
    child: _Harness(home: home),
  );
}

void main() {
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Color scaffoldBackground(WidgetTester tester) =>
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor!;

  group('Mode gelap', () {
    testWidgets('SettingsScreen memakai palet gelap pada 360x800 tanpa overflow',
        (tester) async {
      setNarrowPhoneViewport(tester);
      final provider = _provider(
        const AppSettings(themeMode: AppThemeMode.dark),
      );

      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            loadPermissions: () async =>
                (cameraGranted: true, galleryGranted: true),
          ),
          settings: provider,
        ),
      );
      await tester.pumpAndSettle();

      expect(scaffoldBackground(tester), AppSurfaceColors.dark.bgCanvas);
      expect(
        scaffoldBackground(tester),
        isNot(AppSurfaceColors.light.bgCanvas),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sakelar Mode Gelap mengubah provider dan tema aplikasi',
        (tester) async {
      setNarrowPhoneViewport(tester);
      final provider = _provider(const AppSettings());

      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            loadPermissions: () async =>
                (cameraGranted: true, galleryGranted: true),
          ),
          settings: provider,
        ),
      );
      await tester.pumpAndSettle();

      expect(provider.isDarkMode, isFalse);
      expect(scaffoldBackground(tester), AppSurfaceColors.light.bgCanvas);

      final toggle = find.byKey(const Key('dark_mode_switch'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(provider.isDarkMode, isTrue);
      expect(scaffoldBackground(tester), AppSurfaceColors.dark.bgCanvas);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen gelap memakai palet gelap tanpa overflow',
        (tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        _wrap(
          const HomeScreen(),
          settings: _provider(const AppSettings(themeMode: AppThemeMode.dark)),
        ),
      );
      await tester.pumpAndSettle();

      expect(scaffoldBackground(tester), AppSurfaceColors.dark.bgCanvas);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MeatFreshApp meneruskan tema gelap ke MaterialApp',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettingsProvider>.value(
          value: _provider(const AppSettings(themeMode: AppThemeMode.dark)),
          child: const MeatFreshApp(),
        ),
      );

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(app.darkTheme?.brightness, Brightness.dark);
      expect(app.theme?.brightness, Brightness.light);
    });

    testWidgets('MeatFreshApp tetap memakai tema terang sebagai default',
        (tester) async {
      await tester.pumpWidget(const MeatFreshApp());

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);
    });
  });

  group('Bahasa Indonesia / English', () {
    testWidgets('default tanpa provider tetap berbahasa Indonesia',
        (tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Aksi Cepat'), findsOneWidget);
      expect(find.text('Welcome'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen berbahasa Inggris saat locale = en', (tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        _wrap(
          const HomeScreen(),
          settings: _provider(const AppSettings(locale: AppLocale.en)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('Selamat Datang'), findsNothing);
      expect(find.text('Aksi Cepat'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen mengikuti bahasa Inggris & bisa beralih kembali',
        (tester) async {
      setNarrowPhoneViewport(tester);
      final provider = _provider(const AppSettings(locale: AppLocale.en));

      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            loadPermissions: () async =>
                (cameraGranted: true, galleryGranted: true),
          ),
          settings: provider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SETTINGS'), findsOneWidget);
      expect(find.text('PENGATURAN'), findsNothing);
      expect(find.text('Dark Mode'), findsOneWidget);
      expect(find.text('Mode Gelap'), findsNothing);
      expect(find.text('Language'), findsOneWidget);

      final idButton = find.byKey(const Key('language_id_button'));
      await tester.ensureVisible(idButton);
      await tester.pumpAndSettle();
      await tester.tap(idButton);
      await tester.pumpAndSettle();

      expect(provider.locale, AppLocale.id);
      expect(find.text('PENGATURAN'), findsOneWidget);
      expect(find.text('Mode Gelap'), findsOneWidget);
      expect(find.text('SETTINGS'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kombinasi gelap + English pada 360x800 tidak overflow',
        (tester) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            loadPermissions: () async =>
                (cameraGranted: false, galleryGranted: true),
          ),
          settings: _provider(
            const AppSettings(
              themeMode: AppThemeMode.dark,
              locale: AppLocale.en,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(scaffoldBackground(tester), AppSurfaceColors.dark.bgCanvas);
      expect(find.text('SETTINGS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Palet AppSurfaceColors', () {
    test('mode terang identik dengan AppColors', () {
      const light = AppSurfaceColors.light;
      expect(light.bgCanvas, AppColors.bgCanvas);
      expect(light.bgSurface, AppColors.bgSurface);
      expect(light.textPrimary, AppColors.textPrimary);
      expect(light.textSecondary, AppColors.textSecondary);
      expect(light.borderSubtle, AppColors.borderSubtle);
      expect(light.errorInk, AppColors.error);
      expect(light.tertiaryInk, AppColors.tertiaryDark);
    });

    test('mode gelap memakai permukaan gelap & teks terang', () {
      const dark = AppSurfaceColors.dark;
      expect(dark.bgCanvas, isNot(AppSurfaceColors.light.bgCanvas));
      expect(dark.bgSurface, isNot(AppSurfaceColors.light.bgSurface));
      expect(dark.textPrimary, isNot(AppSurfaceColors.light.textPrimary));
      // Aksen brand tetap sama agar identitas visual terjaga.
      expect(dark.shadowBase, const Color(0xFF000000));
    });

    test('copyWith mempertahankan field yang tidak diubah', () {
      const base = AppSurfaceColors.light;
      final tweaked = base.copyWith(textPrimary: const Color(0xFF010203));
      expect(tweaked.textPrimary, const Color(0xFF010203));
      expect(tweaked.bgCanvas, base.bgCanvas);
      expect(tweaked.borderSubtle, base.borderSubtle);
    });

    test('lerp memilih palet terdekat tanpa mencampur warna', () {
      // Sengaja snap, bukan interpolasi, agar animasi tema tidak menghasilkan
      // warna perantara yang aneh pada teks/permukaan.
      final low = AppSurfaceColors.light.lerp(AppSurfaceColors.dark, 0.49);
      final high = AppSurfaceColors.light.lerp(AppSurfaceColors.dark, 0.5);
      expect(low.bgCanvas, AppSurfaceColors.light.bgCanvas);
      expect(high.bgCanvas, AppSurfaceColors.dark.bgCanvas);
    });
  });
}
