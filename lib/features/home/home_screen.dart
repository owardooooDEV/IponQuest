import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../core/widgets/entry_actions.dart';
import '../../data/models/daily_budget.dart';
import '../../data/models/money_entry.dart';
import '../../data/models/savings_goal.dart';
import '../../state/finance_provider.dart';
import '../../state/theme_provider.dart';
import '../budget/daily_budget_sheet.dart';
import '../daily_log/widgets/entry_row_tile.dart';
import '../entry_sheet/quick_entry_sheet.dart';
import '../gcash_capture/gcash_capture_service.dart';
import '../gcash_capture/gcash_drafts_sheet.dart';
import '../savings_goal/edit_goal_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenDailyLog,
    required this.onOpenGoal,
  });

  final VoidCallback onOpenDailyLog;
  final VoidCallback onOpenGoal;

  Future<void> _confirmAndDelete(BuildContext context, MoneyEntry entry) async {
    await confirmAndDeleteEntryWithUndo(context, entry);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final provider = context.watch<FinanceProvider>();
    final todayEntries = provider.todayEntries;
    final recentToday = todayEntries.take(3).toList();

    final heroPrimaryText = isDark ? Colors.white : palette.textPrimary;
    final heroSecondaryText = isDark
        ? Colors.white.withValues(alpha: 0.78)
        : palette.textSecondary;
    final heroPillBg = isDark
        ? Colors.white.withValues(alpha: 0.15)
        : Colors.white.withValues(alpha: 0.72);
    final heroPillBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : palette.border;

    return Stack(
      children: [
        // Atmospheric cobalt-to-midnight (dark) or cobalt-mist-to-alabaster (light)
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.34, 0.56],
                colors: isDark
                    ? const [
                        AppColors.heroGradientTop,
                        AppColors.heroGradientMid,
                        AppColors.heroGradientBottom,
                      ]
                    : const [
                        AppColors.lightHeroGradientTop,
                        AppColors.lightHeroGradientMid,
                        AppColors.lightHeroGradientBottom,
                      ],
              ),
            ),
          ),
        ),

        SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              // Top bar: Wordmark + Date pill + Light/Dark Mode Toggle
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'IponQuest',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.displayFont,
                            color: heroPrimaryText,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            fontVariations: AppTheme.boldVariation,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: heroPillBg,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: heroPillBorder),
                        ),
                        child: Text(
                          CurrencyFormatter.formatHeaderDate(DateTime.now()),
                          style: TextStyle(
                            color: heroPrimaryText.withValues(alpha: 0.92),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (GCashCaptureService.isSupportedPlatform) ...[
                        TactileScale(
                          onTap: () => showGCashDraftsSheet(context),
                          child: Tooltip(
                            message: 'GCash Auto-Drafts',
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  key: const Key('gcash_drafts_button'),
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: heroPillBg,
                                    border: Border.all(color: heroPillBorder),
                                  ),
                                  child: Icon(
                                    Icons.notifications_none_rounded,
                                    size: 16,
                                    color: heroPrimaryText,
                                  ),
                                ),
                                if (provider.pendingDrafts.isNotEmpty)
                                  Positioned(
                                    right: -1,
                                    top: -1,
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: palette.income,
                                        border: Border.all(
                                          color: palette.canvas,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      TactileScale(
                        onTap: () {
                          AppHaptics.selection();
                          context
                              .read<ThemeProvider>()
                              .toggleLightDark(brightness);
                        },
                        child: Tooltip(
                          message: isDark
                              ? 'Switch to Light Mode'
                              : 'Switch to Dark Mode',
                          child: Container(
                            key: const Key('theme_toggle_button'),
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: heroPillBg,
                              border: Border.all(color: heroPillBorder),
                            ),
                            child: Icon(
                              isDark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              size: 16,
                              color: heroPrimaryText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Centered Hero Balance ("Money Left") + Today's Spending Pill
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  child: Column(
                    children: [
                      Text(
                        'Personal · Money Left',
                        style: TextStyle(
                          color: heroSecondaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.1,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Animated oversized balance with consistent ₱#,##0.00 format
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: provider.moneyLeftCentavos.toDouble(),
                        ),
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          final parts = CurrencyFormatter.splitHeroParts(
                            value.round(),
                          );
                          return RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: parts.whole,
                                  style: TextStyle(
                                    fontFamily: AppTheme.displayFont,
                                    color: heroPrimaryText,
                                    fontSize: 48,
                                    fontWeight: FontWeight.w700,
                                    fontVariations: AppTheme.boldVariation,
                                    letterSpacing: -1.8,
                                    height: 1.05,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                                TextSpan(
                                  text: parts.decimals,
                                  style: TextStyle(
                                    fontFamily: AppTheme.displayFont,
                                    color: heroPrimaryText.withValues(
                                      alpha: 0.74,
                                    ),
                                    fontSize: 24,
                                    fontWeight: FontWeight.w600,
                                    fontVariations: AppTheme.semiBoldVariation,
                                    letterSpacing: -0.5,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // Frosted Today's Spending pill (tappable -> Daily Log)
                      TactileScale(
                        onTap: onOpenDailyLog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: heroPillBg,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: heroPillBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "Today's Spending",
                                style: TextStyle(
                                  color: heroSecondaryText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                CurrencyFormatter.formatCentavos(
                                  provider.todaySpendingCentavos,
                                ),
                                style: TextStyle(
                                  color: heroPrimaryText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Distinct Semantic Quick Actions: Green Income & Red Expense
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SemanticQuickButton(
                          label: 'Income',
                          icon: Icons.south_west_rounded,
                          accentColor: palette.income,
                          surfaceColor: isDark
                              ? palette.income.withValues(alpha: 0.22)
                              : palette.incomeTint,
                          borderColor: palette.income.withValues(
                            alpha: isDark ? 0.45 : 0.32,
                          ),
                          textColor: isDark ? Colors.white : palette.income,
                          onTap: () => showQuickEntrySheet(
                            context,
                            initialType: EntryType.income,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SemanticQuickButton(
                          label: 'Expense',
                          icon: Icons.north_east_rounded,
                          accentColor: palette.expense,
                          surfaceColor: isDark
                              ? palette.expense.withValues(alpha: 0.22)
                              : palette.expenseTint,
                          borderColor: palette.expense.withValues(
                            alpha: isDark ? 0.45 : 0.32,
                          ),
                          textColor: isDark ? Colors.white : palette.expense,
                          onTap: () => showQuickEntrySheet(
                            context,
                            initialType: EntryType.expense,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Main Content Cards (extra bottom clearance so FAB never covers content)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 160),
                sliver: SliverList.list(
                  children: [
                    // Android-only Pending GCash Drafts Banner (hidden on iOS & Web)
                    if (GCashCaptureService.isSupportedPlatform &&
                        provider.pendingDrafts.isNotEmpty) ...[
                      TactileScale(
                        onTap: () => showGCashDraftsSheet(context),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: palette.accent.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                color: palette.accent,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${provider.pendingDrafts.length} GCash ${provider.pendingDrafts.length == 1 ? 'draft' : 'drafts'} ready to review',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                'Review',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Wallets Card: Cash & GCash balances + 1-tap Transfer
                    _WalletsBreakdownCard(
                      cashBalance: provider.cashBalanceCentavos,
                      gcashBalance: provider.gcashBalanceCentavos,
                      onTransferTap: () => showQuickEntrySheet(
                        context,
                        initialType: EntryType.transfer,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Daily Budget Card (Today's budget + non-blocking over-budget warning)
                    _DailyBudgetCard(
                      budget: provider.todayBudget,
                      todaySpentCentavos: provider.todaySpendingCentavos,
                      onTap: () => showDailyBudgetSheet(context),
                    ),
                    const SizedBox(height: 14),

                    // Today's Activity Card with centered "See all"
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: palette.border),
                      ),
                      child: recentToday.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(20),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: palette.surfaceAlt,
                                      borderRadius: BorderRadius.circular(14),
                                      border:
                                          Border.all(color: palette.border),
                                    ),
                                    child: Icon(
                                      Icons.schedule_rounded,
                                      size: 20,
                                      color: palette.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'No entries today yet',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(fontSize: 15),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Tap Income, Expense, or + to log.',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  itemCount: recentToday.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(indent: 66),
                                  itemBuilder: (context, index) {
                                    final entry = recentToday[index];
                                    return EntryRowTile(
                                      entry: entry,
                                      onEdit: () => showQuickEntrySheet(
                                        context,
                                        existingEntry: entry,
                                      ),
                                      onDelete: () =>
                                          _confirmAndDelete(context, entry),
                                    );
                                  },
                                ),
                                const Divider(),
                                InkWell(
                                  onTap: onOpenDailyLog,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'See all',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: palette.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 14),

                    // Savings Goals Progress Card (supports multiple goals)
                    _SavingsGoalsCard(
                      goals: provider.goals,
                      savedCentavos: provider.currentSavedCentavos,
                      onTap: provider.goals.isEmpty
                          ? () => showEditGoalSheet(context)
                          : onOpenGoal,
                    ),
                    const SizedBox(height: 14),

                    // Compact Total In / Total Out Summary Row
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryMiniCard(
                            label: 'Total Income',
                            amount: CurrencyFormatter.formatCentavos(
                              provider.totalIncomeCentavos,
                            ),
                            color: palette.income,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SummaryMiniCard(
                            label: 'Total Expenses',
                            amount: CurrencyFormatter.formatCentavos(
                              provider.totalExpenseCentavos,
                            ),
                            color: palette.expense,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyBudgetCard extends StatelessWidget {
  const _DailyBudgetCard({
    required this.budget,
    required this.todaySpentCentavos,
    required this.onTap,
  });

  final DailyBudget? budget;
  final int todaySpentCentavos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (budget == null) {
      return TactileScale(
        onTap: onTap,
        child: Container(
          key: const Key('set_daily_budget_card'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: palette.border),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: 19,
                  color: palette.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Set Daily Budget',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Set a spending limit for today or any date',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: palette.textSecondary,
              ),
            ],
          ),
        ),
      );
    }

    final isOver = budget!.isOverBudget(todaySpentCentavos);
    final remaining = budget!.remainingCentavos(todaySpentCentavos);
    final overBy = budget!.overByCentavos(todaySpentCentavos);
    final ratio = budget!.usageRatio(todaySpentCentavos);
    final barColor = isOver ? palette.expense : palette.income;

    return TactileScale(
      onTap: onTap,
      child: Container(
        key: const Key('daily_budget_card'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isOver ? palette.expenseTint : palette.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isOver ? palette.expense : palette.border,
            width: isOver ? 1.3 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isOver) ...[
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: palette.expense,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  "Today's Budget",
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: isOver ? palette.expense : palette.textSecondary,
                      ),
                ),
                const Spacer(),
                Text(
                  isOver
                      ? 'Over by ${CurrencyFormatter.formatCentavos(overBy)}'
                      : '${CurrencyFormatter.formatCentavos(remaining)} left',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isOver ? palette.expense : palette.income,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Container(
                height: 7,
                color: isOver
                    ? palette.expense.withValues(alpha: 0.2)
                    : palette.surfaceAlt,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: ratio,
                  child: Container(color: barColor),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${CurrencyFormatter.formatCentavos(todaySpentCentavos)} of ${CurrencyFormatter.formatCentavos(budget!.limitCentavos)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const Spacer(),
                Text(
                  'Edit',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.accent,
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

class _WalletsBreakdownCard extends StatelessWidget {
  const _WalletsBreakdownCard({
    required this.cashBalance,
    required this.gcashBalance,
    required this.onTransferTap,
  });

  final int cashBalance;
  final int gcashBalance;
  final VoidCallback onTransferTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text('Wallets', style: Theme.of(context).textTheme.labelMedium),
              const Spacer(),
              TactileScale(
                onTap: onTransferTap,
                child: Container(
                  key: const Key('home_transfer_button'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: palette.accent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 14,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Transfer',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _WalletMiniTile(
                  label: 'Cash',
                  amount: CurrencyFormatter.formatCentavos(cashBalance),
                  icon: Icons.payments_outlined,
                  accent: palette.income,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WalletMiniTile(
                  label: 'GCash',
                  amount: CurrencyFormatter.formatCentavos(gcashBalance),
                  icon: Icons.account_balance_wallet_outlined,
                  accent: palette.accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletMiniTile extends StatelessWidget {
  const _WalletMiniTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String amount;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _SemanticQuickButton extends StatelessWidget {
  const _SemanticQuickButton({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactileScale(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor,
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 5),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingsGoalsCard extends StatelessWidget {
  const _SavingsGoalsCard({
    required this.goals,
    required this.savedCentavos,
    required this.onTap,
  });

  final List<SavingsGoal> goals;
  final int savedCentavos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (goals.isEmpty) {
      return TactileScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Icon(
                  Icons.flag_outlined,
                  color: palette.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Set a Savings Goal',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Track one or more targets, dates, and progress',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: palette.textSecondary,
              ),
            ],
          ),
        ),
      );
    }

    final previewGoals = goals.take(3).toList();

    return TactileScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  goals.length == 1
                      ? 'Savings Goal'
                      : 'Savings Goals (${goals.length})',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const Spacer(),
                Text(
                  goals.length > 3 ? 'See all' : 'Manage',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(previewGoals.length, (index) {
              final goal = previewGoals[index];
              final progress = goal.progressRatio(savedCentavos);
              final percent = (progress * 100).round();
              final remaining = goal.remainingCentavos(savedCentavos);
              final reached = remaining == 0;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == previewGoals.length - 1 ? 0 : 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            goal.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$percent%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: reached ? palette.income : palette.accent,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        height: 6,
                        color: palette.surfaceAlt,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) {
                            return FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: value.clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: reached
                                      ? palette.income
                                      : palette.accent,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${CurrencyFormatter.formatCentavos(savedCentavos)} / ${CurrencyFormatter.formatCentavos(goal.targetAmountCentavos)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: palette.textSecondary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          reached
                              ? 'Goal reached!'
                              : 'Need ${CurrencyFormatter.formatCentavos(remaining)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: reached
                                ? palette.income
                                : palette.textSecondary,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
