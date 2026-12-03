import 'package:flutter/material.dart';
import 'presentation/theme/theme.dart';
import 'presentation/splash/splash_screen.dart';

/// Observer rute global agar layar utama di bawah navigator tahu saat tertutup halaman lain.
final RouteObserver<ModalRoute<void>> appRouteObserver =
    RouteObserver<ModalRoute<void>>();

class MeatFreshApp extends StatelessWidget {
  const MeatFreshApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MeatFresh AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorObservers: [appRouteObserver],
      home: const SplashScreen(),
    );
  }
}
