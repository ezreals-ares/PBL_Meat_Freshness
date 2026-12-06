import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'presentation/providers/app_settings_provider.dart';
import 'presentation/splash/splash_screen.dart';
import 'presentation/theme/theme.dart';

/// Observer rute global agar layar utama di bawah navigator tahu saat tertutup halaman lain.
final RouteObserver<ModalRoute<void>> appRouteObserver =
    RouteObserver<ModalRoute<void>>();

class MeatFreshApp extends StatelessWidget {
  const MeatFreshApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Opsional agar `MeatFreshApp` tetap dapat dirender pada widget test
    // terisolasi tanpa `AppSettingsProvider`.
    final settings = Provider.of<AppSettingsProvider?>(context);

    return MaterialApp(
      title: 'MeatFresh AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildDarkAppTheme(),
      themeMode: settings?.flutterThemeMode ?? ThemeMode.light,
      navigatorObservers: [appRouteObserver],
      home: const SplashScreen(),
    );
  }
}
