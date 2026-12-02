import 'package:flutter/material.dart';
import 'presentation/theme/theme.dart';
import 'presentation/splash/splash_screen.dart';

class MeatFreshApp extends StatelessWidget {
  const MeatFreshApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MeatFresh AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const SplashScreen(),
    );
  }
}
