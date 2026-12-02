import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../app.dart';
import 'theme/theme.dart';
import 'home/home_screen.dart';
import 'capture/capture_camera_service.dart';
import 'capture/capture_screen.dart';
import 'history/history_screen.dart';
import 'providers/ftue_provider.dart';
import 'providers/history_provider.dart';
import 'widgets/coach_mark_overlay.dart';
import 'widgets/pressable_scale.dart';

class ShellScreen extends StatefulWidget {
  final CaptureCameraService? captureCameraService;

  const ShellScreen({super.key, this.captureCameraService});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen>
    with SingleTickerProviderStateMixin, RouteAware {
  int _currentIndex = 0;
  int? _previousIndex;
  int _transitionDirection = 1;
  bool _isRouteTop = true;
  ModalRoute<void>? _subscribedRoute;

  static const int _historyTabIndex = 2;
  static const Duration _tabTransitionDuration = Duration(milliseconds: 280);
  static const Duration _navIndicatorDuration = Duration(milliseconds: 300);

  late final Widget _homeScreen;

  final GlobalKey _homeStartCheckKey = GlobalKey();
  final GlobalKey _homeSettingsKey = GlobalKey();
  final GlobalKey _navScanKey = GlobalKey();
  final GlobalKey _navHistoryKey = GlobalKey();

  late final List<CoachMarkStep> _homeTourSteps;

  OverlayEntry? _homeTourOverlay;
  bool _homeTourScheduled = false;

  late final AnimationController _tabController;

  @override
  void initState() {
    super.initState();
    _homeScreen = HomeScreen(
      onNavigateToTab: _onTabSelected,
      startCheckKey: _homeStartCheckKey,
      settingsButtonKey: _homeSettingsKey,
      onReturnedFromSettings: _handleReturnedFromSubRoute,
    );
    _homeTourSteps = [
      CoachMarkStep(
        targetKey: _homeStartCheckKey,
        title: 'Mulai Pindai Kesegaran',
        description:
            'Ketuk tombol ini untuk langsung memotret daging dan menganalisis kesegarannya.',
        icon: Icons.photo_camera_rounded,
        borderRadius: AppRadius.md,
      ),
      CoachMarkStep(
        targetKey: _navScanKey,
        title: 'Tab Pindai Cepat',
        description:
            'Buka tab Pindai kapan saja untuk mengaktifkan kamera pemindai atau memilih foto dari galeri.',
        icon: Icons.document_scanner_rounded,
      ),
      CoachMarkStep(
        targetKey: _navHistoryKey,
        title: 'Riwayat Hasil Scan',
        description:
            'Semua hasil analisis daging tersimpan otomatis di tab Riwayat agar mudah dicek ulang.',
        icon: Icons.receipt_long_rounded,
      ),
      CoachMarkStep(
        targetKey: _homeSettingsKey,
        title: 'Pengaturan & Panduan',
        description:
            'Ubah model AI default, cek server, atau aktif/nonaktifkan panduan FTUE di sini.',
        icon: Icons.settings_rounded,
        borderRadius: AppRadius.full,
      ),
    ];
    _tabController = AnimationController(
      vsync: this,
      duration: _tabTransitionDuration,
      value: 1.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _previousIndex != null) {
          setState(() => _previousIndex = null);
          if (_currentIndex == 0) {
            _syncHomeTourOverlay();
          }
        }
      });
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
    _tabController.dispose();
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
    final canShow = ftueProvider != null &&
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

      final entry = OverlayEntry(
        builder: (_) => CoachMarkOverlay(
          steps: _homeTourSteps,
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
    if (index != 0) {
      _removeHomeTourOverlay();
    }
    if (index == _historyTabIndex) {
      context.read<HistoryProvider>().loadHistory();
    }

    setState(() {
      _previousIndex = _currentIndex;
      _transitionDirection = index > _currentIndex ? 1 : -1;
      _currentIndex = index;
    });
    _tabController.forward(from: 0.0);
    if (index == 0) {
      _syncHomeTourOverlay();
    }
  }

  @override
  Widget build(BuildContext context) {
    final allowTabFtue = _isRouteTop && _previousIndex == null;
    // Pertahankan kamera tetap aktif saat tab Pindai masih tampil selama animasi keluar,
    // namun tetap nonaktifkan saat ShellScreen tertutup sub-rute (Preview/Result).
    final isCaptureActive =
        _isRouteTop && (_currentIndex == 1 || _previousIndex == 1);
    final tabOrder = <int>[
      for (var i = 0; i < 3; i++)
        if (i != _currentIndex) i,
      _currentIndex,
    ];

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          _onTabSelected(0);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: Stack(
          fit: StackFit.expand,
          children: [
            for (final index in tabOrder)
              _buildTabLayer(
                index,
                _buildTabContent(index, allowTabFtue, isCaptureActive),
              ),
          ],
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

  Widget _buildTabLayer(int index, Widget child) {
    final isCurrent = _currentIndex == index;
    final isPrevious = _previousIndex == index;
    final isVisible = isCurrent || isPrevious;

    return Offstage(
      key: ValueKey<int>(index),
      offstage: !isVisible,
      child: IgnorePointer(
        ignoring: !isCurrent,
        child: ExcludeSemantics(
          excluding: !isCurrent,
          child: AnimatedBuilder(
            animation: _tabController,
            child: child,
            builder: (context, builtChild) {
              var opacity = 1.0;
              var slideX = 0.0;
              var scale = 1.0;

              if (_previousIndex != null) {
                final t = _tabController.value;
                final eased = Curves.easeOutCubic.transform(t);
                if (isCurrent) {
                  opacity = eased;
                  slideX = (1.0 - eased) * 0.045 * _transitionDirection;
                  scale = 0.985 + (0.015 * eased);
                } else if (isPrevious) {
                  slideX = -eased * 0.035 * _transitionDirection;
                }
              }

              return FractionalTranslation(
                translation: Offset(slideX, 0),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity.clamp(0.0, 1.0),
                    child: builtChild,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    const double itemGap = 10;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg),
        ),
        border: const Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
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
              final indicatorLeft = _currentIndex * (slotWidth + itemGap);
              final isCenterActive = _currentIndex == 1;

              return SizedBox(
                height: 56,
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: _navIndicatorDuration,
                      curve: Curves.easeOutCubic,
                      left: indicatorLeft,
                      top: 0,
                      width: slotWidth,
                      height: 56,
                      child: AnimatedContainer(
                        duration: _tabTransitionDuration,
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: isCenterActive
                              ? AppColors.primary
                              : AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          boxShadow: isCenterActive
                              ? [
                                  AppShadows.glow(
                                    AppColors.primary,
                                    alpha: 0.28,
                                  ),
                                ]
                              : const [],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _buildNavItem(
                          index: 0,
                          icon: Icons.home_rounded,
                          inactiveIcon: Icons.home_outlined,
                          label: 'BERANDA',
                        ),
                        const SizedBox(width: itemGap),
                        _buildNavItem(
                          index: 1,
                          itemKey: _navScanKey,
                          icon: Icons.document_scanner_rounded,
                          inactiveIcon: Icons.document_scanner_outlined,
                          label: 'PINDAI',
                          isCenterPrimary: true,
                        ),
                        const SizedBox(width: itemGap),
                        _buildNavItem(
                          index: 2,
                          itemKey: _navHistoryKey,
                          icon: Icons.receipt_long_rounded,
                          inactiveIcon: Icons.receipt_long_outlined,
                          label: 'RIWAYAT',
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
    final activeFg = isCenterPrimary ? AppColors.onPrimary : AppColors.primary;
    final activeIconColor =
        isCenterPrimary ? AppColors.accent : AppColors.primary;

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
                    color: isActive ? activeIconColor : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                style: AppTextStyles.labelSm.copyWith(
                  color: isActive ? activeFg : AppColors.textSecondary,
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
