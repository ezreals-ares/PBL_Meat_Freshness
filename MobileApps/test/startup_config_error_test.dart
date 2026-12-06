import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/data/api/dio_client.dart';
import 'package:meatfresh_ai/main.dart';
import 'package:meatfresh_ai/presentation/widgets/startup_config_error_app.dart';

void main() {
  /// Viewport ponsel sempit (360x800) — ukuran layar Android terkecil yang
  /// didukung, dipakai untuk memastikan layar error tidak *overflow*.
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('StartupConfigErrorApp', () {
    testWidgets('menampilkan judul, pesan, & perintah konfigurasi', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(const StartupConfigErrorApp());
      await tester.pumpAndSettle();

      expect(find.byType(StartupConfigErrorScreen), findsOneWidget);
      expect(find.text(StartupConfigErrorScreen.title), findsOneWidget);
      expect(find.text(StartupConfigErrorScreen.message), findsOneWidget);
      expect(find.text(StartupConfigErrorScreen.command), findsOneWidget);
      expect(find.text(StartupConfigErrorScreen.footnote), findsOneWidget);

      // Pesan menyebut variabel konfigurasi yang harus diisi, tanpa detail
      // internal (stack trace / nilai rahasia).
      expect(find.textContaining('API_BASE_URL'), findsWidgets);
      expect(find.textContaining('ArgumentError'), findsNothing);
      expect(find.textContaining('StackTrace'), findsNothing);
    });

    testWidgets('tidak overflow pada viewport sempit 360x800', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(const StartupConfigErrorApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Konten tetap bisa digulir & seluruh teks utama terlihat.
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.text(StartupConfigErrorScreen.title), findsOneWidget);
    });

    testWidgets('tetap rapi saat text scale diperbesar pada 360x800', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(const StartupConfigErrorApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('createStartupApp (startup fallback)', () {
    testWidgets(
      'menangkap kegagalan DioClient.create() & menampilkan layar error',
      (WidgetTester tester) async {
        setNarrowPhoneViewport(tester);

        // Meniru `main()` yang memanggil `DioClient.create()` dengan
        // `API_BASE_URL` kosong: factory melempar `ArgumentError`.
        final app = createStartupApp(
          appFactory: () {
            DioClient.create(baseUrl: '');
            return const MaterialApp(home: Scaffold(body: Text('APLIKASI')));
          },
        );

        await tester.pumpWidget(app);
        await tester.pumpAndSettle();

        expect(find.byType(StartupConfigErrorScreen), findsOneWidget);
        expect(find.text('APLIKASI'), findsNothing);
        // Tidak ada exception yang lolos ke Flutter (layar merah).
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('memakai layar error untuk exception apa pun saat wiring', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        createStartupApp(appFactory: () => throw StateError('wiring gagal')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StartupConfigErrorScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('meneruskan aplikasi utama saat wiring berhasil', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        createStartupApp(
          appFactory: () =>
              const MaterialApp(home: Scaffold(body: Text('APLIKASI UTAMA'))),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('APLIKASI UTAMA'), findsOneWidget);
      expect(find.byType(StartupConfigErrorScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('DioClient.create()', () {
    test('melempar ArgumentError saat API_BASE_URL kosong', () {
      expect(() => DioClient.create(baseUrl: ''), throwsArgumentError);
    });

    test('melempar ArgumentError saat base URL tidak valid', () {
      expect(
        () => DioClient.create(baseUrl: 'bukan-url-valid'),
        throwsArgumentError,
      );
    });
  });
}
