import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Aplikasi pengganti yang ditampilkan ketika konfigurasi startup gagal
/// (mis. `API_BASE_URL` kosong sehingga `DioClient.create()` melempar
/// `ArgumentError`).
///
/// Layar ini sengaja **tidak** menyentuh Data Layer, Dio, SQLite, maupun
/// `Provider`, sehingga tetap dapat dirender meskipun seluruh wiring
/// dependency injection gagal dirakit. Pesannya ramah pengguna, memakai
/// bahasa Indonesia, dan tidak pernah menampilkan *stack trace* atau nilai
/// konfigurasi rahasia.
class StartupConfigErrorApp extends StatelessWidget {
  const StartupConfigErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MeatFresh AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildDarkAppTheme(),
      themeMode: ThemeMode.system,
      home: const StartupConfigErrorScreen(),
    );
  }
}

/// Isi layar error konfigurasi startup.
///
/// Struktur dibuat *scrollable* dan seluruh baris teks memakai `Expanded`/
/// pembungkusan, sehingga tidak pernah *overflow* pada viewport sempit
/// `360x800` (maupun saat *text scale* diperbesar).
class StartupConfigErrorScreen extends StatelessWidget {
  const StartupConfigErrorScreen({super.key});

  /// Judul singkat yang ditampilkan di layar.
  static const String title = 'Aplikasi Belum Siap Dijalankan';

  /// Pesan utama untuk pengguna.
  static const String message =
      'Alamat server API (API_BASE_URL) belum diatur, sehingga aplikasi tidak '
      'dapat terhubung ke layanan analisis kesegaran daging.';

  /// Petunjuk singkat cara memperbaiki konfigurasi.
  static const String guidance =
      'Jalankan atau build ulang aplikasi dengan menyertakan berkas '
      'konfigurasi lingkungan:';

  /// Perintah yang perlu dijalankan ulang oleh pengembang/operator.
  static const String command = '--dart-define-from-file=env.json';

  /// Catatan penutup (tanpa detail teknis/rahasia).
  static const String footnote =
      'Salin env.example.json menjadi env.json lalu isi API_BASE_URL. '
      'Hubungi tim pengembang bila masalah ini berlanjut.';

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.bgCanvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const padding = EdgeInsets.symmetric(
              horizontal: AppSpacing.margin,
              vertical: AppSpacing.lg,
            );
            return SingleChildScrollView(
              padding: padding,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  // `SafeArea` sudah mengurangi tinggi tersedia, jadi cukup
                  // kurangi padding milik `SingleChildScrollView`.
                  minHeight: (constraints.maxHeight - padding.vertical).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _StartupErrorBadge(),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: context.appText.headlineMd,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: context.appText.bodyMd,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const _CommandCard(),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          footnote,
                          textAlign: TextAlign.center,
                          style: context.appText.bodySm,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StartupErrorBadge extends StatelessWidget {
  const _StartupErrorBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: colors.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.18),
            width: 1,
          ),
          boxShadow: [AppShadows.softSm(color: AppColors.primary)],
        ),
        child: const Icon(
          Icons.settings_ethernet_rounded,
          color: AppColors.primary,
          size: 34,
        ),
      ),
    );
  }
}

class _CommandCard extends StatelessWidget {
  const _CommandCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.borderSubtle, width: 1),
        boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.terminal_rounded,
                  color: colors.amberInk,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  StartupConfigErrorScreen.guidance,
                  style: AppTextStyles.bodySm.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: colors.borderDefault, width: 1),
            ),
            child: Text(
              StartupConfigErrorScreen.command,
              style: AppTextStyles.bodySm.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
