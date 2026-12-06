import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/theme.dart';

/// Definisi satu langkah sorotan Coach Mark / tooltip FTUE.
class CoachMarkStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;
  final double borderRadius;
  final EdgeInsets highlightPadding;

  const CoachMarkStep({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
    this.borderRadius = AppRadius.lg,
    this.highlightPadding = const EdgeInsets.all(6),
  });
}

/// Overlay spotlight interaktif untuk panduan pengguna pertama kali (FTUE).
class CoachMarkOverlay extends StatefulWidget {
  final List<CoachMarkStep> steps;
  final VoidCallback onComplete;
  final VoidCallback onSkip;
  final String finishLabel;

  const CoachMarkOverlay({
    super.key,
    required this.steps,
    required this.onComplete,
    required this.onSkip,
    this.finishLabel = 'SELESAI',
  });

  @override
  State<CoachMarkOverlay> createState() => _CoachMarkOverlayState();
}

class _CoachMarkOverlayState extends State<CoachMarkOverlay>
    with WidgetsBindingObserver {
  final GlobalKey _overlayKey = GlobalKey();
  int _currentIndex = 0;
  Rect? _targetRect;
  Rect? _previousRect;
  bool _isResolvingTarget = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resolveStep(_currentIndex);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolveStep(_currentIndex);
    });
  }

  @override
  void didUpdateWidget(covariant CoachMarkOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_haveStepsChanged(oldWidget.steps, widget.steps)) {
      _currentIndex = 0;
      _previousRect = null;
      _targetRect = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _resolveStep(_currentIndex);
      });
    }
  }

  bool _haveStepsChanged(List<CoachMarkStep> a, List<CoachMarkStep> b) {
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i].targetKey != b[i].targetKey || a[i].title != b[i].title) {
        return true;
      }
    }
    return false;
  }

  Future<void> _resolveStep(int index, {int stepDirection = 1}) async {
    if (!mounted || _isResolvingTarget) return;
    if (widget.steps.isEmpty || index >= widget.steps.length) {
      widget.onComplete();
      return;
    }
    if (index < 0) return;

    _isResolvingTarget = true;
    try {
      final screenSize = MediaQuery.sizeOf(context);
      final viewPadding = MediaQuery.paddingOf(context);
      final safeTop = viewPadding.top + 12;
      final safeBottom = screenSize.height - viewPadding.bottom - 12;

      var candidateIndex = index;
      while (candidateIndex >= 0 && candidateIndex < widget.steps.length) {
        final step = widget.steps[candidateIndex];
        final targetContext = step.targetKey.currentContext;
        if (targetContext != null && targetContext.mounted) {
          var measured = _measureTargetRect(step);
          final needsScroll =
              measured == null ||
              measured.isEmpty ||
              measured.top < safeTop ||
              measured.bottom > safeBottom;

          if (needsScroll && Scrollable.maybeOf(targetContext) != null) {
            try {
              await Scrollable.ensureVisible(
                targetContext,
                duration: const Duration(milliseconds: 220),
                alignment: 0.35,
              );
            } catch (_) {}
            if (!mounted) return;
            measured = _measureTargetRect(step);
          }

          if (measured != null && !measured.isEmpty) {
            setState(() {
              _previousRect = _targetRect ?? measured;
              _currentIndex = candidateIndex;
              _targetRect = measured;
            });
            return;
          }
        }
        candidateIndex += stepDirection;
      }

      if (mounted) {
        widget.onComplete();
      }
    } finally {
      _isResolvingTarget = false;
    }
  }

  Rect? _measureTargetRect(CoachMarkStep step) {
    final targetContext = step.targetKey.currentContext;
    final overlayContext = _overlayKey.currentContext;
    if (targetContext == null || overlayContext == null) return null;

    final targetRender = targetContext.findRenderObject();
    final overlayRender = overlayContext.findRenderObject();
    if (targetRender is! RenderBox ||
        overlayRender is! RenderBox ||
        !targetRender.hasSize ||
        !overlayRender.hasSize) {
      return null;
    }

    final topLeft = targetRender.localToGlobal(
      Offset.zero,
      ancestor: overlayRender,
    );
    final rawRect = topLeft & targetRender.size;
    if (rawRect.isEmpty) return null;

    return Rect.fromLTRB(
      rawRect.left - step.highlightPadding.left,
      rawRect.top - step.highlightPadding.top,
      rawRect.right + step.highlightPadding.right,
      rawRect.bottom + step.highlightPadding.bottom,
    );
  }

  void _handleNext() {
    if (_currentIndex + 1 >= widget.steps.length) {
      widget.onComplete();
      return;
    }
    _resolveStep(_currentIndex + 1);
  }

  void _handlePrevious() {
    if (_currentIndex <= 0) return;
    _resolveStep(_currentIndex - 1, stepDirection: -1);
  }

  @override
  Widget build(BuildContext context) {
    final currentStep =
        widget.steps.isNotEmpty && _currentIndex < widget.steps.length
        ? widget.steps[_currentIndex]
        : null;
    final targetRect = _targetRect;
    final hasTarget = targetRect != null && currentStep != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onSkip();
      },
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Material(
          key: _overlayKey,
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ModalBarrier(
                dismissible: false,
                color: hasTarget
                    ? Colors.transparent
                    : Colors.black.withValues(alpha: 0.72),
              ),
              if (hasTarget)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final size = constraints.biggest;
                    final viewPadding = MediaQuery.paddingOf(context);
                    final safeTop = viewPadding.top + 12;
                    final safeBottom = size.height - viewPadding.bottom - 12;

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {},
                          child: TweenAnimationBuilder<Rect?>(
                            tween: RectTween(
                              begin: _previousRect ?? targetRect,
                              end: targetRect,
                            ),
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            builder: (context, animatedRect, _) {
                              return CustomPaint(
                                painter: _SpotlightBackdropPainter(
                                  spotlightRect: animatedRect ?? targetRect,
                                  borderRadius: currentStep.borderRadius,
                                ),
                              );
                            },
                          ),
                        ),
                        _buildTooltipOverlay(
                          size: size,
                          targetRect: targetRect,
                          step: currentStep,
                          safeTop: safeTop,
                          safeBottom: safeBottom,
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTooltipOverlay({
    required Size size,
    required Rect targetRect,
    required CoachMarkStep step,
    required double safeTop,
    required double safeBottom,
  }) {
    const horizontalMargin = 20.0;
    const arrowHeight = 8.0;
    const arrowGap = 10.0;

    final clampedTargetTop = targetRect.top.clamp(safeTop, safeBottom);
    final clampedTargetBottom = targetRect.bottom.clamp(safeTop, safeBottom);
    final spaceAbove = math.max(0.0, clampedTargetTop - safeTop - arrowGap);
    final spaceBelow = math.max(
      0.0,
      safeBottom - clampedTargetBottom - arrowGap,
    );

    final placeBelow = spaceBelow >= 260 || spaceBelow >= spaceAbove;
    final preferredSpace = placeBelow ? spaceBelow : spaceAbove;
    final hasRoomBesideTarget = preferredSpace >= 210.0;
    final availableSpace = hasRoomBesideTarget
        ? math.min(340.0, preferredSpace)
        : math.min(300.0, math.max(140.0, safeBottom - safeTop));

    final cardMaxWidth = math.min(360.0, size.width - horizontalMargin * 2);
    final arrowCenterX = targetRect.center.dx.clamp(
      horizontalMargin + 22.0,
      size.width - horizontalMargin - 22.0,
    );

    final double? topPos;
    final double? bottomPos;
    if (!hasRoomBesideTarget) {
      topPos = null;
      bottomPos = size.height - safeBottom;
    } else if (placeBelow) {
      topPos = clampedTargetBottom + arrowGap;
      bottomPos = null;
    } else {
      topPos = null;
      bottomPos = size.height - clampedTargetTop + arrowGap;
    }

    return Positioned(
      left: horizontalMargin,
      right: horizontalMargin,
      top: topPos,
      bottom: bottomPos,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: cardMaxWidth,
            maxHeight: availableSpace,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasRoomBesideTarget && placeBelow)
                _buildArrow(
                  arrowCenterX: arrowCenterX,
                  horizontalMargin: horizontalMargin,
                  cardMaxWidth: cardMaxWidth,
                  screenWidth: size.width,
                  pointUp: true,
                  arrowHeight: arrowHeight,
                ),
              Flexible(child: _buildTooltipCard(step)),
              if (hasRoomBesideTarget && !placeBelow)
                _buildArrow(
                  arrowCenterX: arrowCenterX,
                  horizontalMargin: horizontalMargin,
                  cardMaxWidth: cardMaxWidth,
                  screenWidth: size.width,
                  pointUp: false,
                  arrowHeight: arrowHeight,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArrow({
    required double arrowCenterX,
    required double horizontalMargin,
    required double cardMaxWidth,
    required double screenWidth,
    required bool pointUp,
    required double arrowHeight,
  }) {
    final cardLeft = math.max(
      horizontalMargin,
      (screenWidth - cardMaxWidth) / 2,
    );
    final localArrowLeft = (arrowCenterX - cardLeft - 8)
        .clamp(14.0, math.max(14.0, cardMaxWidth - 30.0))
        .toDouble();

    return SizedBox(
      height: arrowHeight,
      child: Stack(
        children: [
          Positioned(
            left: localArrowLeft,
            top: 0,
            child: CustomPaint(
              size: Size(16, arrowHeight),
              painter: _TooltipArrowPainter(
                pointUp: pointUp,
                color: context.appColors.bgSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTooltipCard(CoachMarkStep step) {
    final isFirst = _currentIndex == 0;
    final isLast = _currentIndex + 1 >= widget.steps.length;
    final colors = context.appColors;
    final s = AppStrings.of(context);

    return Container(
      key: const Key('coach_mark_card'),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.borderSubtle, width: 1.2),
        boxShadow: [AppShadows.softCard(color: Colors.black)],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(step.icon, size: 18, color: colors.amberInk),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    '${_currentIndex + 1} / ${widget.steps.length}',
                    style: AppTextStyles.labelSm.copyWith(
                      color: colors.primaryDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  key: const Key('coach_mark_skip_button'),
                  onPressed: widget.onSkip,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.textSecondary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    s.coachSkip,
                    style: AppTextStyles.labelMd.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: AppTextStyles.headlineSm.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.description,
                      style: AppTextStyles.bodySm.copyWith(
                        color: colors.textSecondary,
                        fontSize: 12.5,
                        height: 1.42,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: List.generate(widget.steps.length, (idx) {
                      final active = idx == _currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: active ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary
                              : colors.borderDefault,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                if (!isFirst) ...[
                  TextButton(
                    onPressed: _handlePrevious,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.textSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      s.coachBack,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: 12,
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                ElevatedButton(
                  key: const Key('coach_mark_next_button'),
                  onPressed: _handleNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: Text(
                    isLast ? widget.finishLabel : s.coachNext,
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightBackdropPainter extends CustomPainter {
  final Rect spotlightRect;
  final double borderRadius;

  const _SpotlightBackdropPainter({
    required this.spotlightRect,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final screenPath = Path()..addRect(Offset.zero & size);
    final rrect = RRect.fromRectAndRadius(
      spotlightRect,
      Radius.circular(borderRadius),
    );
    final holePath = Path()..addRRect(rrect);
    final scrimPath = Path.combine(
      PathOperation.difference,
      screenPath,
      holePath,
    );

    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.72),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightBackdropPainter oldDelegate) {
    return oldDelegate.spotlightRect != spotlightRect ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _TooltipArrowPainter extends CustomPainter {
  final bool pointUp;
  final Color color;

  const _TooltipArrowPainter({required this.pointUp, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (pointUp) {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TooltipArrowPainter oldDelegate) =>
      oldDelegate.pointUp != pointUp || oldDelegate.color != color;
}
