import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../domain/models/classification_result.dart';
import '../l10n/app_strings.dart';
import '../providers/ftue_provider.dart';
import '../providers/history_provider.dart';
import '../result/result_screen.dart';
import '../theme/theme.dart';
import '../widgets/coach_mark_overlay.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/vector_illustrations.dart';
import 'widgets/history_card.dart';

class HistoryScreen extends StatefulWidget {
  final bool isActive;
  final bool isFtueAllowed;
  final VoidCallback? onRequestScan;

  const HistoryScreen({
    super.key,
    this.isActive = true,
    this.isFtueAllowed = true,
    this.onRequestScan,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final GlobalKey _filterChipsTourKey = GlobalKey();
  final GlobalKey _historyContentTourKey = GlobalKey();

  OverlayEntry? _historyTourOverlay;
  bool _historyTourScheduled = false;

  void _showDeleteFeedback(HistoryProvider provider, String successMessage) {
    final message = provider.errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message ?? successMessage),
        backgroundColor: message == null ? null : context.appColors.errorInk,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<HistoryProvider>().loadHistory();
      if (mounted) {
        _syncHistoryTourOverlay();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Provider.of<FtueProvider?>(context);
    _syncHistoryTourOverlay();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive ||
        oldWidget.isFtueAllowed != widget.isFtueAllowed) {
      _syncHistoryTourOverlay();
    }
  }

  @override
  void dispose() {
    _removeHistoryTourOverlay();
    super.dispose();
  }

  void _removeHistoryTourOverlay() {
    final entry = _historyTourOverlay;
    _historyTourOverlay = null;
    if (entry != null) {
      try {
        entry.remove();
      } catch (_) {}
    }
  }

  List<CoachMarkStep> _buildHistoryTourSteps({required bool hasItems}) {
    final s = AppStrings.of(context, listen: false);
    return [
      CoachMarkStep(
        targetKey: _filterChipsTourKey,
        title: s.historyTourFilterTitle,
        description: s.historyTourFilterBody,
        icon: Icons.filter_list_rounded,
        borderRadius: AppRadius.full,
      ),
      CoachMarkStep(
        targetKey: _historyContentTourKey,
        title: hasItems ? s.historyTourSelectTitle : s.historyTourListTitle,
        description: hasItems
            ? s.historyTourListBody
            : s.historyTourEmptyBody,
        icon: hasItems ? Icons.checklist_rounded : Icons.receipt_long_rounded,
        borderRadius: hasItems ? AppRadius.lg : AppRadius.xl,
      ),
    ];
  }

  void _syncHistoryTourOverlay() {
    final ftueProvider = Provider.of<FtueProvider?>(context, listen: false);
    final historyProvider = Provider.of<HistoryProvider?>(
      context,
      listen: false,
    );
    final isCurrentRoute =
        widget.isActive &&
        widget.isFtueAllowed &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    final canShow =
        ftueProvider != null &&
        ftueProvider.shouldShowHistoryTour &&
        isCurrentRoute &&
        !(historyProvider?.isLoading ?? false);

    if (!canShow) {
      _historyTourScheduled = false;
      if (!isCurrentRoute ||
          ftueProvider == null ||
          !ftueProvider.isFtueEnabled) {
        _removeHistoryTourOverlay();
      }
      return;
    }

    if (_historyTourOverlay != null || _historyTourScheduled) return;
    _historyTourScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _historyTourScheduled = false;
      if (!mounted) return;
      final latestFtue = Provider.of<FtueProvider?>(context, listen: false);
      final latestHistory = Provider.of<HistoryProvider?>(
        context,
        listen: false,
      );
      final currentRoute =
          widget.isActive &&
          widget.isFtueAllowed &&
          (ModalRoute.of(context)?.isCurrent ?? true);
      if (latestFtue == null ||
          !latestFtue.shouldShowHistoryTour ||
          !currentRoute ||
          (latestHistory?.isLoading ?? false) ||
          _historyTourOverlay != null) {
        return;
      }
      final overlay = Overlay.maybeOf(context);
      if (overlay == null) return;

      final steps = _buildHistoryTourSteps(
        hasItems: latestHistory?.items.isNotEmpty ?? false,
      );

      final entry = OverlayEntry(
        builder: (_) => CoachMarkOverlay(
          steps: steps,
          onComplete: () {
            _removeHistoryTourOverlay();
            unawaited(latestFtue.completeHistoryTour());
          },
          onSkip: () {
            _removeHistoryTourOverlay();
            unawaited(latestFtue.completeHistoryTour());
          },
        ),
      );
      _historyTourOverlay = entry;
      overlay.insert(entry);
    });
  }

  void _deleteItem(BuildContext context, ClassificationResult item) {
    final s = AppStrings.of(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteNoteTitle),
        content: Text(s.deleteNoteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (item.id == null) return;
              final provider = context.read<HistoryProvider>();
              await provider.deleteItem(item.id!);
              if (!context.mounted) return;
              _showDeleteFeedback(provider, s.noteDeleted);
            },
            child: Text(
              s.delete,
              style: const TextStyle(
                color: AppColors.statusSpoiled,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteSelected(BuildContext context, int count) {
    if (count == 0) return;
    final s = AppStrings.of(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteSelectedTitle(count)),
        content: Text(s.deleteSelectedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final deleted = await context
                  .read<HistoryProvider>()
                  .deleteSelected();
              if (!context.mounted) return;
              _showDeleteFeedback(
                context.read<HistoryProvider>(),
                s.deletedCount(deleted),
              );
            },
            child: Text(
              s.delete,
              style: const TextStyle(
                color: AppColors.statusSpoiled,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAll(BuildContext context, int totalCount) {
    if (totalCount == 0) return;
    final s = AppStrings.of(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteAllTitle),
        content: Text(s.deleteAllBody(totalCount)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<HistoryProvider>();
              await provider.deleteAll();
              if (!context.mounted) return;
              _showDeleteFeedback(provider, s.allHistoryDeleted);
            },
            child: Text(
              s.deleteAll,
              style: const TextStyle(
                color: AppColors.statusSpoiled,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HistoryProvider>(
      builder: (context, provider, _) {
        final items = provider.items;
        final filtered = provider.filteredItems;
        final colors = context.appColors;

        return PopScope(
          canPop: !provider.isSelectionMode,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && provider.isSelectionMode) {
              provider.exitSelectionMode();
            }
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: colors.bgCanvas,
              body: SafeArea(
                bottom: false,
                child: RefreshIndicator(
                  onRefresh: () => context.read<HistoryProvider>().loadHistory(
                    showLoading: true,
                  ),
                  color: AppColors.primary,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.margin,
                          AppSpacing.md,
                          AppSpacing.margin,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeader(items.length),
                              const SizedBox(height: AppSpacing.md),
                              KeyedSubtree(
                                key: _filterChipsTourKey,
                                child: _buildFilterChips(
                                  context,
                                  provider,
                                  items,
                                ),
                              ),
                              if (items.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                KeyedSubtree(
                                  key: _historyContentTourKey,
                                  child: _buildSelectionActionBar(
                                    context,
                                    provider,
                                    items.length,
                                    filtered.isNotEmpty,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                            ],
                          ),
                        ),
                      ),
                      if (provider.isLoading)
                        const SliverPadding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          sliver: SliverToBoxAdapter(
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        )
                      else if (provider.errorMessage != null)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.margin,
                            0,
                            AppSpacing.margin,
                            32,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _buildErrorState(
                              context,
                              provider.errorMessage!,
                            ),
                          ),
                        )
                      else if (filtered.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.margin,
                            0,
                            AppSpacing.margin,
                            32,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: items.isEmpty
                                ? KeyedSubtree(
                                    key: _historyContentTourKey,
                                    child: _buildEmptyState(
                                      context,
                                      hasItems: items.isNotEmpty,
                                    ),
                                  )
                                : _buildEmptyState(
                                    context,
                                    hasItems: items.isNotEmpty,
                                  ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.margin,
                            0,
                            AppSpacing.margin,
                            32,
                          ),
                          sliver: SliverList.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: HistoryCard(
                                  item: item,
                                  isSelectionMode: provider.isSelectionMode,
                                  isSelected: provider.isSelected(item.id),
                                  onTap: () {
                                    if (provider.isSelectionMode) {
                                      if (item.id != null) {
                                        provider.toggleSelection(item.id!);
                                      }
                                      return;
                                    }
                                    _removeHistoryTourOverlay();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ResultScreen(
                                          result: item,
                                          onScanAgain: widget.onRequestScan,
                                        ),
                                      ),
                                    ).then((_) {
                                      if (mounted) {
                                        _syncHistoryTourOverlay();
                                      }
                                    });
                                  },
                                  onLongPress:
                                      !provider.isSelectionMode &&
                                          item.id != null
                                      ? () {
                                          HapticFeedback.mediumImpact();
                                          provider.enterSelectionMode(
                                            initialId: item.id,
                                          );
                                        }
                                      : null,
                                  onDelete: () => _deleteItem(context, item),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ─── HEADER ───────────────────────────────────────────────
  Widget _buildHeader(int totalCount) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.historyTitle,
          style: context.appText.headlineLgMobile,
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: colors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Text(
            s.samplesAnalyzed(totalCount),
            style: AppTextStyles.labelSm.copyWith(
              color: colors.primaryDark,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }

  // ─── FILTER CHIPS ─────────────────────────────────────────
  Widget _buildFilterChips(
    BuildContext context,
    HistoryProvider provider,
    List<ClassificationResult> items,
  ) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    final filters = [
      ('all', s.filterAll(items.length)),
      ('fresh', s.filterFresh(provider.countByResult('fresh'))),
      ('half_fresh', s.filterHalfFresh(provider.countByResult('half_fresh'))),
      ('spoiled', s.filterSpoiled(provider.countByResult('spoiled'))),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isActive = provider.activeFilter == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                provider.setFilter(f.$1);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primary : colors.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: isActive
                        ? AppColors.primary
                        : colors.borderSubtle,
                    width: 1,
                  ),
                  boxShadow: isActive
                      ? [AppShadows.glow(AppColors.primary, alpha: 0.22)]
                      : [AppShadows.softSm(color: colors.shadowBase)],
                ),
                child: Text(
                  f.$2,
                  style: AppTextStyles.labelSm.copyWith(
                    color: isActive ? Colors.white : colors.textSecondary,
                    fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── SELECTION & BATCH DELETE BAR ─────────────────────────
  Widget _buildSelectionActionBar(
    BuildContext context,
    HistoryProvider provider,
    int totalCount,
    bool hasVisibleItems,
  ) {
    if (!provider.isSelectionMode) {
      final colors = context.appColors;
      final s = AppStrings.of(context);
      return Row(
        children: [
          PressableScale(
            pressedScale: 0.96,
            onTap: () => provider.enterSelectionMode(),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(color: colors.borderSubtle),
                boxShadow: [AppShadows.softSm(color: colors.shadowBase)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.checklist_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.selectMode,
                    style: AppTextStyles.labelSm.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          PressableScale(
            pressedScale: 0.96,
            onTap: () => _confirmDeleteAll(context, totalCount),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: colors.statusSpoiledSoft,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(
                  color: AppColors.statusSpoiled.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.delete_sweep_rounded,
                    size: 16,
                    color: AppColors.statusSpoiled,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.deleteAll,
                    style: AppTextStyles.labelSm.copyWith(
                      color: colors.statusSpoiledInk,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final allSelected = provider.isAllFilteredSelected;
    final selectedCount = provider.selectedCount;
    final colors = context.appColors;
    final s = AppStrings.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        boxShadow: [AppShadows.softSm(color: colors.shadowBase)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(AppRadius.full),
                onTap: hasVisibleItems
                    ? () {
                        HapticFeedback.selectionClick();
                        provider.toggleSelectAllFiltered();
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        allSelected
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 20,
                        color: hasVisibleItems
                            ? AppColors.primary
                            : colors.textTertiary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        allSelected ? s.cancelSelectMode : s.selectAll,
                        style: AppTextStyles.labelSm.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  s.selectedCount(selectedCount),
                  style: AppTextStyles.labelSm.copyWith(
                    color: colors.primaryDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              PressableScale(
                pressedScale: 0.97,
                onTap: provider.exitSelectionMode,
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: colors.borderSubtle,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: colors.textPrimary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.cancel,
                        style: AppTextStyles.labelSm.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PressableScale(
                  pressedScale: 0.98,
                  onTap: selectedCount > 0
                      ? () => _confirmDeleteSelected(context, selectedCount)
                      : () {},
                  child: Opacity(
                    opacity: selectedCount > 0 ? 1.0 : 0.45,
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.statusSpoiled,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.deleteSelected(selectedCount),
                              style: AppTextStyles.labelSm.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── ERROR STATE ──────────────────────────────────────────
  Widget _buildErrorState(BuildContext context, String message) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 36,
            color: colors.errorInk,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: AppTextStyles.bodyMd.copyWith(color: colors.errorInk),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            key: const Key('history_retry_button'),
            onPressed: () =>
                context.read<HistoryProvider>().loadHistory(showLoading: true),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(s.retryButton),
          ),
        ],
      ),
    );
  }

  // ─── EMPTY STATE ──────────────────────────────────────────
  Widget _buildEmptyState(BuildContext context, {required bool hasItems}) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle, width: 1),
        boxShadow: [AppShadows.softCard(color: colors.shadowBase)],
      ),
      child: Column(
        children: [
          const EmptyHistoryIllustration(),
          const SizedBox(height: 12),
          Text(s.emptyHistoryTitle, style: context.appText.headlineSm),
          const SizedBox(height: 6),
          Text(
            s.emptyHistoryMessage,
            style: AppTextStyles.bodySm.copyWith(
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          if (hasItems || widget.onRequestScan != null)
            PressableScale(
              onTap: hasItems
                  ? () => context.read<HistoryProvider>().resetFilters()
                  : widget.onRequestScan!,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  boxShadow: [AppShadows.glow(AppColors.accent, alpha: 0.32)],
                ),
                child: Text(
                  hasItems ? s.resetFilter : s.startScan,
                  style: AppTextStyles.labelMd.copyWith(
                    color: AppColors.onAccent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
