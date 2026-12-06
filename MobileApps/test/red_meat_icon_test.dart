import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/presentation/preview/widgets/meat_type_selector.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/guide_and_about_cards.dart';
import 'package:meatfresh_ai/presentation/widgets/red_meat_notice.dart';

/// Codepoint seluruh varian Material `Icons.set_meal*`.
///
/// Ikon ini bergambar **ikan**, sehingga tidak boleh dipakai lagi pada aplikasi
/// daging merah. Daftar ini dipakai untuk memastikan tidak ada varian yang
/// lolos (mis. `set_meal_rounded` vs `set_meal_outlined`).
final Set<int> _fishIconCodePoints = <int>{
  Icons.set_meal.codePoint,
  Icons.set_meal_rounded.codePoint,
  Icons.set_meal_outlined.codePoint,
  Icons.set_meal_sharp.codePoint,
};

void _expectNoFishIcon(WidgetTester tester, String where) {
  final icons = tester.widgetList<Icon>(find.byType(Icon));
  for (final icon in icons) {
    final data = icon.icon;
    expect(
      data == null || !_fishIconCodePoints.contains(data.codePoint),
      isTrue,
      reason: '$where masih memakai ikon ikan Icons.set_meal*: $data',
    );
  }
}

void setNarrowPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Ikon non-ikan (bukan Icons.set_meal*)', () {
    test('tidak ada referensi set_meal di seluruh MobileApps/lib', () {
      final libDir = Directory('lib');
      expect(
        libDir.existsSync(),
        isTrue,
        reason: 'Direktori lib/ tidak ditemukan dari ${Directory.current.path}',
      );

      final offenders = <String>[];
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.readAsStringSync().contains('set_meal')) {
          offenders.add(entity.path);
        }
      }

      expect(
        offenders,
        isEmpty,
        reason: 'Ikon ikan set_meal* masih dipakai di: $offenders',
      );
    });

    testWidgets('PhotoGuideCard memakai ikon verifikasi, bukan ikan', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: PhotoGuideCard()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoFishIcon(tester, 'PhotoGuideCard');
      expect(find.byIcon(Icons.verified_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('RedMeatNoticeCard memakai ikon info, bukan ikan', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: RedMeatNoticeCard()),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoFishIcon(tester, 'RedMeatNoticeCard');
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MeatTypeSelector (trigger + bottom sheet) bebas ikon ikan', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: MeatTypeSelector(
                selectedMeatType: null,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger dropdown.
      _expectNoFishIcon(tester, 'MeatTypeSelector trigger');
      expect(find.byIcon(Icons.restaurant_rounded), findsNothing);
      expect(find.byIcon(Icons.edit_rounded), findsNothing);

      // Bottom sheet berisi seluruh opsi daging merah + Custom.
      await tester.tap(find.byKey(kMeatTypeSelectorKey));
      await tester.pumpAndSettle();

      expect(find.byKey(kMeatTypeSheetKey), findsOneWidget);
      _expectNoFishIcon(tester, 'MeatTypeSelector bottom sheet');
      expect(find.byIcon(Icons.set_meal_rounded), findsNothing);
      expect(find.byIcon(Icons.restaurant_rounded), findsNothing);
      expect(find.byIcon(Icons.edit_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AboutAppCard (Beranda & Pengaturan) bebas ikon ikan', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: AboutAppCard()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoFishIcon(tester, 'AboutAppCard');
      expect(tester.takeException(), isNull);
    });
  });
}
