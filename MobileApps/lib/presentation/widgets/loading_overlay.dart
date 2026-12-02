import 'package:flutter/material.dart';
import '../theme/theme.dart';

/// Indikator loading modern dengan kartu putih melayang & aksen ruby/amber.
class AppLoadingOverlay extends StatelessWidget {
  final String text;
  final VoidCallback? onCancel;

  const AppLoadingOverlay({
    super.key,
    this.text = 'MENGANALISIS GAMBAR...',
    this.onCancel,
  });

  // ─── Overlay management ───────────────────────────────────
  static OverlayEntry? _overlayEntry;
  static int _activeToken = 0;

  /// Apakah loading overlay sedang tampil.
  static bool get isShowing => _overlayEntry != null;

  /// Tampilkan loading overlay di atas layar aktif dan kembalikan token generasi overlay.
  static int show(
    BuildContext context, {
    String text = 'MENGANALISIS GAMBAR...',
    VoidCallback? onCancel,
  }) {
    final previous = _overlayEntry;
    _overlayEntry = null;
    if (previous != null) {
      try {
        previous.remove();
      } catch (_) {}
    }

    final token = ++_activeToken;
    final entry = OverlayEntry(
      builder: (_) => Positioned.fill(
        child: Material(
          color: Colors.transparent,
          child: AppLoadingOverlay(text: text, onCancel: onCancel),
        ),
      ),
    );
    _overlayEntry = entry;
    Overlay.of(context).insert(entry);
    return token;
  }

  /// Sembunyikan loading overlay; bila [token] diberikan, abaikan jika bukan token aktif.
  static void hide({int? token}) {
    if (token != null && token != _activeToken) return;
    final entry = _overlayEntry;
    _overlayEntry = null;
    if (entry != null) {
      try {
        entry.remove();
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ModalBarrier(
          dismissible: false,
          color: AppColors.textPrimary.withValues(alpha: 0.45),
        ),
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xl,
        ),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: [AppShadows.softCard()],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.tertiary],
                ),
                shape: BoxShape.circle,
                boxShadow: [AppShadows.glow(AppColors.primary, alpha: 0.28)],
              ),
              padding: const EdgeInsets.all(16),
              child: const CircularProgressIndicator(
                strokeWidth: 3.5,
                color: AppColors.accent,
                backgroundColor: Color(0x33FFFFFF),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              text.toUpperCase(),
              style: AppTextStyles.labelLg.copyWith(
                color: AppColors.textPrimary,
                letterSpacing: 0.8,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Mohon tunggu sebentar, AI sedang memeriksa warna dan tekstur daging.',
              style: AppTextStyles.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (onCancel != null) ...[
              const SizedBox(height: AppSpacing.md),
              TextButton.icon(
                key: const Key('loading_overlay_cancel_button'),
                onPressed: onCancel,
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('BATALKAN'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: AppTextStyles.labelLg,
                ),
              ),
            ],
          ],
        ),
      ),
      ),
      ],
    );
  }
}
