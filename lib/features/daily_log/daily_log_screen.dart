import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../data/models/money_entry.dart';
import '../../state/finance_provider.dart';
import '../entry_sheet/quick_entry_sheet.dart';
import 'widgets/entry_row_tile.dart';

class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  EntryType? _filter; // null = All

  Future<void> _confirmAndDelete(MoneyEntry entry) async {
    if (entry.id == null) return;
    final confirmed = await showAdaptiveConfirmDialog(
      context: context,
      title: 'Delete entry?',
      message:
          'Remove ${entry.displayCategory} (${CurrencyFormatter.formatCentavos(entry.amountCentavos)})?',
    );
    if (!confirmed || !mounted) return;
    await context.read<FinanceProvider>().deleteEntry(entry.id!);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final provider = context.watch<FinanceProvider>();
    final groups = provider.groupedByDate(typeFilter: _filter);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Log',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Swipe left on any entry to edit or delete',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),

          // Filter Chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _filter == null,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _filter = null);
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Expense',
                    selected: _filter == EntryType.expense,
                    activeColor: palette.expense,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _filter = EntryType.expense);
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Income',
                    selected: _filter == EntryType.income,
                    activeColor: palette.income,
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _filter = EntryType.income);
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
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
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
                      _filter == null
                          ? 'No entries logged yet'
                          : 'No ${_filter!.label.toLowerCase()} entries yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap + to record your first transaction in seconds.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    TactileScale(
                      onTap: () => showQuickEntrySheet(
                        context,
                        initialType: _filter ?? EntryType.expense,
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
    required this.onEdit,
    required this.onDelete,
  });

  final DailyLogGroup group;
  final ValueChanged<MoneyEntry> onEdit;
  final ValueChanged<MoneyEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dateLabel = CurrencyFormatter.friendlyDateLabel(group.dateKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Date Header + Daily Totals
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

        // Entries Card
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
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = activeColor ?? palette.accent;
    return TactileScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : palette.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? color : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}
