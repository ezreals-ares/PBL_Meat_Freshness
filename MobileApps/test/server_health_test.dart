import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/domain/repositories/server_health_repository.dart';
import 'package:meatfresh_ai/presentation/home/home_screen.dart';
import 'package:meatfresh_ai/presentation/providers/server_health_provider.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:provider/provider.dart';

class _FakeServerHealthRepository implements ServerHealthRepository {
  _FakeServerHealthRepository({
    this.latencyToReturn = 38,
    this.failureToReturn,
  });

  int? latencyToReturn;
  Failure? failureToReturn;

  @override
  Future<({Failure? failure, int? latencyMs})> checkHealth() async {
    if (failureToReturn != null) {
      return (latencyMs: null, failure: failureToReturn);
    }
    return (latencyMs: latencyToReturn, failure: null);
  }
}

class _ControlledServerHealthRepository implements ServerHealthRepository {
  final Completer<({Failure? failure, int? latencyMs})> completer = Completer();

  @override
  Future<({Failure? failure, int? latencyMs})> checkHealth() =>
      completer.future;
}

void main() {
  void setNarrowPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget buildHome(ServerHealthProvider? provider) {
    final app = MaterialApp(theme: buildAppTheme(), home: const HomeScreen());
    if (provider == null) return app;
    return ChangeNotifierProvider<ServerHealthProvider>.value(
      value: provider,
      child: app,
    );
  }

  group('ServerHealthProvider', () {
    test('transisi idle -> checking -> connected menyimpan latency', () async {
      final repository = _ControlledServerHealthRepository();
      final provider = ServerHealthProvider(repository: repository);
      addTearDown(provider.dispose);

      expect(provider.status, ServerCheckStatus.idle);
      expect(provider.isOnline, isFalse);
      expect(provider.isOffline, isFalse);

      final future = provider.checkHealth();

      expect(provider.status, ServerCheckStatus.checking);
      expect(provider.isChecking, isTrue);

      repository.completer.complete((latencyMs: 42, failure: null));
      await future;

      expect(provider.status, ServerCheckStatus.connected);
      expect(provider.isOnline, isTrue);
      expect(provider.latencyMs, 42);
      expect(provider.errorMessage, isNull);
    });

    test(
      'transisi idle -> checking -> error menyimpan pesan failure',
      () async {
        final repository = _ControlledServerHealthRepository();
        final provider = ServerHealthProvider(repository: repository);
        addTearDown(provider.dispose);

        final future = provider.checkHealth();
        expect(provider.status, ServerCheckStatus.checking);

        repository.completer.complete((
          latencyMs: null,
          failure: const NetworkFailure('Server tidak dapat dijangkau.'),
        ));
        await future;

        expect(provider.status, ServerCheckStatus.error);
        expect(provider.isOffline, isTrue);
        expect(provider.latencyMs, isNull);
        expect(provider.errorMessage, 'Server tidak dapat dijangkau.');
      },
    );

    test('checkHealth mendeduplikasi panggilan yang bersamaan', () async {
      final repository = _ControlledServerHealthRepository();
      final provider = ServerHealthProvider(repository: repository);
      addTearDown(provider.dispose);

      final first = provider.checkHealth();
      final second = provider.checkHealth();

      expect(identical(first, second), isTrue);

      repository.completer.complete((latencyMs: 12, failure: null));
      await first;

      expect(provider.isOnline, isTrue);
      expect(provider.latencyMs, 12);
    });
  });

  group('HomeScreen status badge', () {
    testWidgets('menampilkan ONLINE pada 360x800 tanpa overflow', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      final repository = _FakeServerHealthRepository(latencyToReturn: 38);
      final provider = ServerHealthProvider(repository: repository);
      addTearDown(provider.dispose);
      await provider.checkHealth();

      await tester.pumpWidget(buildHome(provider));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_server_status_badge')), findsOneWidget);
      expect(find.text('ONLINE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('menampilkan OFFLINE pada 360x800 tanpa overflow', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);
      final repository = _FakeServerHealthRepository(
        failureToReturn: const NetworkFailure('Server tidak dapat dijangkau.'),
      );
      final provider = ServerHealthProvider(repository: repository);
      addTearDown(provider.dispose);
      await provider.checkHealth();

      await tester.pumpWidget(buildHome(provider));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_server_status_badge')), findsOneWidget);
      expect(find.text('OFFLINE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tetap render bersih tanpa ServerHealthProvider', (
      WidgetTester tester,
    ) async {
      setNarrowPhoneViewport(tester);

      await tester.pumpWidget(buildHome(null));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_server_status_badge')), findsOneWidget);
      expect(find.text('OFFLINE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
