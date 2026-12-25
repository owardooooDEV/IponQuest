import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../core/widgets/entry_actions.dart';
import '../../data/models/daily_budget.dart';
import '../../data/models/money_entry.dart';
import '../../state/finance_provider.dart';
import '../budget/daily_budget_sheet.dart';
import '../entry_sheet/quick_entry_sheet.dart';
import 'widgets/entry_row_tile.dart';

class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  EntryType? _typeFilter; // null = All
  PaymentMethod? _walletFilter; // null = All Wallets

  Future<void> _confirmAndDelete(MoneyEntry entry) async {
    await confirmAndDeleteEntryWithUndo(context, entry);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final provider = context.watch<FinanceProvider>();
    final groups = provider.groupedByDate(
      typeFilter: _typeFilter,
      walletFilter: _walletFilter,
    );

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Log',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap or swipe left to edit or delete',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TactileScale(
                    onTap: () => showDailyBudgetSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            size: 15,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Budget',
                            style: TextStyle(
                              fontSize: 13,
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
            ),
          ),

          // Type Filter Chips (All, Expense, Income, Transfer)
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _typeFilter == null,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _typeFilter = null);
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Expense',
                    selected: _typeFilter == EntryType.expense,
                    activeColor: palette.expense,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _typeFilter = EntryType.expense);
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Income',
                    selected: _typeFilter == EntryType.income,
                    activeColor: palette.income,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _typeFilter = EntryType.income);
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Transfer',
                    selected: _typeFilter == EntryType.transfer,
                    activeColor: palette.accent,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _typeFilter = EntryType.transfer);
                    },
                  ),
                ],
              ),
            ),
          ),

          // Wallet Filter Chips (All Wallets, Cash, GCash)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All Wallets',
                    selected: _walletFilter == null,
                    compact: true,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _walletFilter = null);
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Cash',
                    icon: Icons.payments_outlined,
                    selected: _walletFilter == PaymentMethod.cash,
                    activeColor: palette.income,
                    compact: true,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _walletFilter = PaymentMethod.cash);
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'GCash',
                    icon: Icons.account_balance_wallet_outlined,
                    selected: _walletFilter == PaymentMethod.gcash,
                    activeColor: palette.accent,
                    compact: true,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _walletFilter = PaymentMethod.gcash);
                    },
                  ),
                ],
              ),
            ),
          ),

          if (groups.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 140),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.border),
                      ),
                      child: Icon(
                        Icons.receipt_long_outlined,
                        color: palette.textMuted,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No matching entries',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap + to record an income, expense, or wallet transfer.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    TactileScale(
                      onTap: () => showQuickEntrySheet(
                        context,
                        initialType: _typeFilter ?? EntryType.expense,
                        initialWallet: _walletFilter ?? PaymentMethod.cash,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Add Entry',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 160),
              sliver: SliverList.separated(
                itemCount: groups.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final group = groups[index];
                  return _DateGroupCard(
                    group: group,
                    budget: provider.budgetForDate(group.dateKey),
                    totalDateSpentCentavos:
                        provider.spentForDate(group.dateKey),
                    onTapBudget: () => showDailyBudgetSheet(
                      context,
                      initialDate:
                          CurrencyFormatter.fromDateKey(group.dateKey),
                    ),
                    onEdit: (entry) => showQuickEntrySheet(
                      context,
                      existingEntry: entry,
                    ),
                    onDelete: _confirmAndDelete,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DateGroupCard extends StatelessWidget {
  const _DateGroupCard({
    required this.group,
    required this.budget,
    required this.totalDateSpentCentavos,
    required this.onTapBudget,
    required this.onEdit,
    required this.onDelete,
  });

  final DailyLogGroup group;
  final DailyBudget? budget;
  final int totalDateSpentCentavos;
  final VoidCallback onTapBudget;
  final ValueChanged<MoneyEntry> onEdit;
  final ValueChanged<MoneyEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dateLabel = CurrencyFormatter.friendlyDateLabel(group.dateKey);
    final isOverBudget =
        budget != null && budget!.isOverBudget(totalDateSpentCentavos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Row(
            children: [
              Text(
                dateLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      color: dateLabel == 'Today'
                          ? palette.accent
                          : palette.textSecondary,
                    ),
              ),
              const Spacer(),
              if (group.incomeCentavos > 0) ...[
                Text(
                  CurrencyFormatter.formatCentavos(
                    group.incomeCentavos,
                    showSign: true,
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.income,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                if (group.expenseCentavos > 0) const SizedBox(width: 10),
              ],
              if (group.expenseCentavos > 0)
                Text(
                  CurrencyFormatter.formatCentavos(-group.expenseCentavos),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
            ],
          ),
        ),
        if (budget != null)
          GestureDetector(
            onTap: onTapBudget,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isOverBudget ? palette.expenseTint : palette.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isOverBudget ? palette.expense : palette.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isOverBudget
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 15,
                    color: isOverBudget ? palette.expense : palette.income,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isOverBudget
                          ? 'Over budget by ${CurrencyFormatter.formatCentavos(budget!.overByCentavos(totalDateSpentCentavos))} (limit ${CurrencyFormatter.formatCentavos(budget!.limitCentavos)})'
                          : 'Budget: ${CurrencyFormatter.formatCentavos(budget!.remainingCentavos(totalDateSpentCentavos))} left of ${CurrencyFormatter.formatCentavos(budget!.limitCentavos)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isOverBudget
                            ? palette.expense
                            : palette.textSecondary,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.border),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: group.entries.length,
            separatorBuilder: (_, _) => const Divider(indent: 66),
            itemBuilder: (context, index) {
              final entry = group.entries[index];
              return EntryRowTile(
                entry: entry,
                onEdit: () => onEdit(entry),
                onDelete: () => onDelete(entry),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor,
    this.icon,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = activeColor ?? palette.accent;
    return TactileScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 11 : 14,
          vertical: compact ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : palette.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? color : palette.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? color : palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
