import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../data/models/money_entry.dart';

class EntryRowTile extends StatelessWidget {
  const EntryRowTile({
    super.key,
    required this.entry,
    required this.onEdit,
    required this.onDelete,
    this.enableSwipe = true,
  });

  final MoneyEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool enableSwipe;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isIncome = entry.type == EntryType.income;
    final accent = isIncome ? palette.income : palette.expense;
    final tint = isIncome ? palette.incomeTint : palette.expenseTint;

    final content = InkWell(
      onTap: () {
        AppHaptics.light();
        onEdit();
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: accent.withValues(alpha: 0.18),
                ),
              ),
              child: Icon(entry.category.icon, size: 19, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayCategory,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  if (entry.note != null && entry.note!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      entry.note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              CurrencyFormatter.formatCentavos(
                entry.signedCentavos,
                showSign: true,
              ),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isIncome ? palette.income : palette.textPrimary,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
        ),
      ),
    );

    if (!enableSwipe) return content;

    return Slidable(
      key: ValueKey('entry_${entry.id ?? entry.createdAt.toIso8601String()}'),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.42,
        children: [
          SlidableAction(
            onPressed: (_) {
              AppHaptics.light();
              onEdit();
            },
            backgroundColor: palette.accent,
            foregroundColor: Colors.white,
            icon: Icons.edit_outlined,
            label: 'Edit',
          ),
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: palette.destructive,
            foregroundColor: Colors.white,
            icon: Icons.delete_outline_rounded,
            label: 'Delete',
          ),
        ],
      ),
      child: content,
    );
  }
}
