import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import 'l10n/app_strings.dart';
import 'theme/theme.dart';
import 'home/home_screen.dart';
import 'capture/capture_camera_service.dart';
import 'capture/capture_screen.dart';
import 'history/history_screen.dart';
import 'providers/app_settings_provider.dart';
import 'providers/ftue_provider.dart';
import 'providers/history_provider.dart';
import 'widgets/coach_mark_overlay.dart';
import 'widgets/pressable_scale.dart';

class ShellScreen extends StatefulWidget {
  final CaptureCameraService? captureCameraService;

  /// Key untuk `PageView` utama (dipakai widget test untuk simulasi geser).
  static const Key pageViewKey = Key('shell_page_view');

  /// Key untuk indikator pill bottom navigation yang digerakkan langsung oleh
  /// `PageController` (dipakai widget test untuk memeriksa sinkronisasi animasi).
  static const Key navIndicatorKey = Key('shell_nav_indicator');

  const ShellScreen({super.key, this.captureCameraService});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> with RouteAware {
  int _currentIndex = 0;

  /// Tab asal yang sedang ditinggalkan selama transisi. Dipakai untuk menjaga
  /// kamera Pindai tetap aktif sampai animasi keluar selesai dan untuk menahan
  /// Coach Marks Beranda agar tidak muncul di tengah transisi.
  int? _previousIndex;

  bool _isRouteTop = true;
  ModalRoute<void>? _subscribedRoute;

  static const int _pageCount = 3;
  static const int _historyTabIndex = 2;
  static const Duration _tabTransitionDuration = Duration(milliseconds: 280);

  late final PageController _pageController;
  bool _isProgrammaticScroll = false;
  int _pageAnimationGeneration = 0;

  /// `true` selama pengguna menyeret (`swipe`) `PageView`. Dipakai untuk
  /// menunda efek samping berat sampai gestur benar-benar berhenti.
  bool _isUserSwiping = false;

  /// Indeks halaman asal saat swipe dimulai; `_previousIndex` ditahan pada
  /// nilai ini sampai `ScrollEndNotification` agar kamera Pindai tidak dilepas
  /// di tengah gestur.
  int? _swipeOriginIndex;

  late final Widget _homeScreen;

  final GlobalKey _homeStartCheckKey = GlobalKey();
  final GlobalKey _homeSettingsKey = GlobalKey();
  final GlobalKey _navScanKey = GlobalKey();
  final GlobalKey _navHistoryKey = GlobalKey();

  OverlayEntry? _homeTourOverlay;
  bool _homeTourScheduled = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _homeScreen = HomeScreen(
      onNavigateToTab: _onTabSelected,
      startCheckKey: _homeStartCheckKey,
      settingsButtonKey: _homeSettingsKey,
      onReturnedFromSettings: _handleReturnedFromSubRoute,
    );
  }

  /// Langkah Coach Marks Beranda, dibangun ulang setiap overlay dipasang agar
  /// teksnya mengikuti bahasa aktif (Indonesia / English).
  List<CoachMarkStep> _buildHomeTourSteps() {
    final s = AppStrings.of(context, listen: false);
    return [
      CoachMarkStep(
        targetKey: _homeStartCheckKey,
        title: s.tourHomeTitle,
        description: s.tourHomeBody,
        icon: Icons.photo_camera_rounded,
        borderRadius: AppRadius.md,
      ),
      CoachMarkStep(
        targetKey: _navScanKey,
        title: s.tourScanTitle,
        description: s.tourScanBody,
        icon: Icons.document_scanner_rounded,
      ),
      CoachMarkStep(
        targetKey: _navHistoryKey,
        title: s.tourHistoryTitle,
        description: s.tourHistoryBody,
        icon: Icons.receipt_long_rounded,
      ),
      CoachMarkStep(
        targetKey: _homeSettingsKey,
        title: s.tourSettingsTitle,
        description: s.tourSettingsBody,
        icon: Icons.settings_rounded,
        borderRadius: AppRadius.full,
      ),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        _detachRouteAnimationListeners(_subscribedRoute!);
        appRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
      _attachRouteAnimationListeners(route);
    }
    Provider.of<FtueProvider?>(context);
    // Dengarkan perubahan tema/bahasa agar label & warna bottom navigation
    // ikut diperbarui saat pengguna mengganti preferensi tampilan.
    Provider.of<AppSettingsProvider?>(context);
    _syncHomeTourOverlay();
  }

  void _attachRouteAnimationListeners(ModalRoute<void> route) {
    route.animation?.addStatusListener(_handleRouteAnimationStatus);
    route.secondaryAnimation?.addStatusListener(_handleRouteAnimationStatus);
  }

  void _detachRouteAnimationListeners(ModalRoute<void> route) {
    route.animation?.removeStatusListener(_handleRouteAnimationStatus);
    route.secondaryAnimation?.removeStatusListener(_handleRouteAnimationStatus);
  }

  void _handleRouteAnimationStatus(AnimationStatus status) {
    if (!mounted) return;
    if (_isRouteTransitionSettled) {
      _syncHomeTourOverlay();
    }
  }

  @override
  void didPushNext() {
    if (_isRouteTop) {
      setState(() => _isRouteTop = false);
    }
    _removeHomeTourOverlay();
  }

  @override
  void didPopNext() {
    if (!_isRouteTop) {
      setState(() => _isRouteTop = true);
    }
    _syncHomeTourOverlay();
  }

  void _handleReturnedFromSubRoute() {
    if (!mounted) return;
    if (!_isRouteTop) {
      setState(() => _isRouteTop = true);
    }
    _syncHomeTourOverlay();
  }

  @override
  void dispose() {
    if (_subscribedRoute != null) {
      _detachRouteAnimationListeners(_subscribedRoute!);
    }
    appRouteObserver.unsubscribe(this);
    _removeHomeTourOverlay();
    _pageController.dispose();
    super.dispose();
  }

  void _removeHomeTourOverlay() {
    final entry = _homeTourOverlay;
    _homeTourOverlay = null;
    if (entry != null) {
      try {
        entry.remove();
      } catch (_) {}
    }
  }

  bool get _isRouteTransitionSettled {
    final route = _subscribedRoute ?? ModalRoute.of(context);
    if (route == null) return true;
    final primary = route.animation;
    final secondary = route.secondaryAnimation;
    final primarySettled =
        primary == null || primary.status == AnimationStatus.completed;
    final secondarySettled =
        secondary == null || secondary.status == AnimationStatus.dismissed;
    return primarySettled && secondarySettled;
  }

  bool get _isCurrentRoute =>
      _isRouteTop &&
      (ModalRoute.of(context)?.isCurrent ?? true) &&
      _isRouteTransitionSettled;

  void _syncHomeTourOverlay() {
    final ftueProvider = Provider.of<FtueProvider?>(context, listen: false);
    final canShow =
        ftueProvider != null &&
        ftueProvider.shouldShowHomeTour &&
        _currentIndex == 0 &&
        _previousIndex == null &&
        _isCurrentRoute;

    if (!canShow) {
      _homeTourScheduled = false;
      _removeHomeTourOverlay();
      return;
    }

    if (_homeTourOverlay != null || _homeTourScheduled) return;
    _homeTourScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _homeTourScheduled = false;
      if (!mounted) return;
      final latest = Provider.of<FtueProvider?>(context, listen: false);
      if (latest == null ||
          !latest.shouldShowHomeTour ||
          _currentIndex != 0 ||
          _previousIndex != null ||
          !_isCurrentRoute ||
          _homeTourOverlay != null) {
        return;
      }
      final overlay = Overlay.maybeOf(context);
      if (overlay == null) return;

      final steps = _buildHomeTourSteps();
      final entry = OverlayEntry(
        builder: (_) => CoachMarkOverlay(
          steps: steps,
          onComplete: () {
            _removeHomeTourOverlay();
            unawaited(latest.completeHomeTour());
          },
          onSkip: () {
            _removeHomeTourOverlay();
            unawaited(latest.completeHomeTour());
          },
        ),
      );
      _homeTourOverlay = entry;
      overlay.insert(entry);
    });
  }

  void _onTabSelected(int index) {
    if (index == _currentIndex) {
      if (index == _historyTabIndex) {
        context.read<HistoryProvider>().loadHistory();
      }
      return;
    }

    HapticFeedback.selectionClick();
    _isUserSwiping = false;
    _swipeOriginIndex = null;
    if (index != 0) {
      _removeHomeTourOverlay();
    }
    if (index == _historyTabIndex) {
      context.read<HistoryProvider>().loadHistory();
    }

    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = index;
    });
    unawaited(_animatePageTo(index));
    if (index == 0) {
      _syncHomeTourOverlay();
    }
  }

  /// Geser programatik dari bottom navigation bar.
  Future<void> _animatePageTo(int index) async {
    final generation = ++_pageAnimationGeneration;
    if (!_pageController.hasClients) {
      _finishPageTransition(generation);
      return;
    }
    _isProgrammaticScroll = true;
    _isUserSwiping = false;
    try {
      await _pageController.animateToPage(
        index,
        duration: _tabTransitionDuration,
        curve: Curves.easeOutCubic,
      );
    } catch (_) {
      // Controller dapat terlepas saat widget dibuang; transisi dianggap selesai.
    }
    _finishPageTransition(generation);
  }

  void _finishPageTransition(int generation) {
    if (!mounted || generation != _pageAnimationGeneration) return;
    _isProgrammaticScroll = false;
    if (_previousIndex == null) return;
    setState(() => _previousIndex = null);
    if (_currentIndex == 0) {
      _syncHomeTourOverlay();
    }
  }

  /// Hanya mendengarkan notifikasi scroll milik `PageView` sendiri
  /// (`depth == 0`), bukan scroll vertikal di dalam tiap halaman.
  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification.metrics.axis != Axis.horizontal) return false;

    if (notification is ScrollStartNotification) {
      // `dragDetails` hanya terisi saat pengguna benar-benar menyeret;
      // `animateToPage` dari tap bottom nav tidak dihitung sebagai swipe.
      if (notification.dragDetails != null && !_isProgrammaticScroll) {
        _isUserSwiping = true;
        _swipeOriginIndex = _currentIndex;
        if (_previousIndex == null) {
          setState(() => _previousIndex = _currentIndex);
        }
      }
    } else if (notification is ScrollEndNotification) {
      _finishUserSwipe();
    }
    return false;
  }

  /// Efek samping berat (muat riwayat, Coach Marks) dijalankan sekali setelah
  /// geser berhenti di halaman tujuan, bukan di tengah gestur.
  void _finishUserSwipe() {
    if (!_isUserSwiping) return;
    _isUserSwiping = false;
    _swipeOriginIndex = null;
    if (!mounted) return;

    final shouldLoadHistory = _currentIndex == _historyTabIndex;
    final shouldSyncTour = _currentIndex == 0;
    if (_previousIndex != null) {
      setState(() => _previousIndex = null);
    }
    if (shouldLoadHistory) {
      context.read<HistoryProvider>().loadHistory();
    }
    if (shouldSyncTour) {
      _syncHomeTourOverlay();
    }
  }

  /// Dipanggil saat `PageView` berpindah halaman karena geser/swipe pengguna.
  void _handlePageChanged(int index) {
    if (_isProgrammaticScroll || index == _currentIndex) return;

    HapticFeedback.selectionClick();
    if (index != 0) {
      _removeHomeTourOverlay();
    }

    final isUserSwipe = _isUserSwiping;
    setState(() {
      _currentIndex = index;
      if (isUserSwipe) {
        // Tahan tab asal sampai ScrollEndNotification: kamera Pindai tetap
        // menyala dan Coach Marks tidak muncul di tengah gestur.
        _previousIndex ??= _swipeOriginIndex;
      } else {
        _previousIndex = null;
      }
    });

    if (isUserSwipe) return;
    if (index == _historyTabIndex) {
      context.read<HistoryProvider>().loadHistory();
    }
    if (index == 0) {
      _syncHomeTourOverlay();
    }
  }

  /// Progres halaman real-time dari `PageController`, dengan fallback ke
  /// `_currentIndex` sebelum controller terpasang.
  double get _pageProgress {
    if (_pageController.hasClients) {
      final position = _pageController.position;
      if (position.hasContentDimensions && position.hasPixels) {
        final page = _pageController.page;
        if (page != null && page.isFinite) {
          return page.clamp(0.0, (_pageCount - 1).toDouble()).toDouble();
        }
      }
    }
    return _currentIndex.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final allowTabFtue = _isRouteTop && _previousIndex == null;
    // Pertahankan kamera tetap aktif selama tab Pindai masih tampil pada
    // transisi keluar, namun nonaktifkan saat ShellScreen tertutup sub-rute.
    final isCaptureActive =
        _isRouteTop && (_currentIndex == 1 || _previousIndex == 1);
    final colors = context.appColors;

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          _onTabSelected(0);
        }
      },
      child: Scaffold(
        backgroundColor: colors.bgCanvas,
        body: NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: PageView(
            key: ShellScreen.pageViewKey,
            controller: _pageController,
            onPageChanged: _handlePageChanged,
            physics: const PageScrollPhysics(),
            children: [
              for (var index = 0; index < _pageCount; index++)
                _KeepAlivePage(
                  child: _buildTabContent(index, allowTabFtue, isCaptureActive),
                ),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildTabContent(int index, bool allowTabFtue, bool isCaptureActive) {
    switch (index) {
      case 0:
        return _homeScreen;
      case 1:
        return TickerMode(
          enabled: _currentIndex == 1,
          child: CaptureScreen(
            isActive: isCaptureActive,
            isFtueAllowed: allowTabFtue && _currentIndex == 1,
            cameraService: widget.captureCameraService,
          ),
        );
      case 2:
      default:
        return HistoryScreen(
          isActive: _currentIndex == 2,
          isFtueAllowed: allowTabFtue && _currentIndex == 2,
          onRequestScan: () => _onTabSelected(1),
        );
    }
  }

  Widget _buildBottomNav() {
    const double itemGap = 10;
    final colors = context.appColors;
    final s = AppStrings.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg),
        ),
        border: Border(
          top: BorderSide(color: colors.borderSubtle, width: 1),
        ),
        boxShadow: [AppShadows.navBar()],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            10,
            AppSpacing.margin,
            10,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slotWidth = (constraints.maxWidth - itemGap * 2) / 3;

              return SizedBox(
                height: 56,
                child: Stack(
                  children: [
                    // Posisi, warna, dan glow pill mengikuti `PageController`
                    // secara real-time sehingga tap bottom nav (`animateToPage`)
                    // dan swipe jari memakai animasi yang identik.
                    AnimatedBuilder(
                      animation: _pageController,
                      builder: (context, _) {
                        final page = _pageProgress;
                        final centerWeight = (1 - (page - 1).abs())
                            .clamp(0.0, 1.0)
                            .toDouble();
                        return Positioned(
                          key: ShellScreen.navIndicatorKey,
                          left: page * (slotWidth + itemGap),
                          top: 0,
                          width: slotWidth,
                          height: 56,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color.lerp(
                                colors.primarySoft,
                                AppColors.primary,
                                centerWeight,
                              ),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              boxShadow: centerWeight <= 0.01
                                  ? const <BoxShadow>[]
                                  : [
                                      AppShadows.glow(
                                        AppColors.primary,
                                        alpha: 0.28 * centerWeight,
                                      ),
                                    ],
                            ),
                          ),
                        );
                      },
                    ),
                    Row(
                      children: [
                        _buildNavItem(
                          index: 0,
                          icon: Icons.home_rounded,
                          inactiveIcon: Icons.home_outlined,
                          label: s.navHome,
                        ),
                        const SizedBox(width: itemGap),
                        _buildNavItem(
                          index: 1,
                          itemKey: _navScanKey,
                          icon: Icons.document_scanner_rounded,
                          inactiveIcon: Icons.document_scanner_outlined,
                          label: s.navScan,
                          isCenterPrimary: true,
                        ),
                        const SizedBox(width: itemGap),
                        _buildNavItem(
                          index: 2,
                          itemKey: _navHistoryKey,
                          icon: Icons.receipt_long_rounded,
                          inactiveIcon: Icons.receipt_long_outlined,
                          label: s.navHistory,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData inactiveIcon,
    required String label,
    GlobalKey? itemKey,
    bool isCenterPrimary = false,
  }) {
    final isActive = _currentIndex == index;
    final colors = context.appColors;
    final activeFg = isCenterPrimary ? AppColors.onPrimary : colors.primaryDark;
    final activeIconColor =
        isCenterPrimary ? AppColors.accent : colors.primaryDark;

    return Expanded(
      child: PressableScale(
        pressedScale: 0.94,
        enableHaptic: false,
        onTap: () => _onTabSelected(index),
        child: SizedBox(
          key: itemKey,
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: isActive ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.85, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Icon(
                    isActive ? icon : inactiveIcon,
                    key: ValueKey<bool>(isActive),
                    size: 22,
                    color: isActive ? activeIconColor : colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                style: AppTextStyles.labelSm.copyWith(
                  color: isActive ? activeFg : colors.textSecondary,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: 0.6,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Menjaga state tiap halaman tetap hidup saat `PageView` menggeser halaman
/// keluar dari viewport (mis. kamera & scroll Riwayat tidak di-remount).
class _KeepAlivePage extends StatefulWidget {
  final Widget child;

  const _KeepAlivePage({required this.child});

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // `RepaintBoundary` membuat tiap halaman memiliki layer sendiri sehingga
    // panning horizontal tidak memicu repaint seluruh subtree halaman.
    return RepaintBoundary(child: widget.child);
  }
}
