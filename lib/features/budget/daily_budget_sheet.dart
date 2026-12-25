import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../state/finance_provider.dart';

Future<void> showDailyBudgetSheet(
  BuildContext context, {
  DateTime? initialDate,
}) {
  return showAppBottomSheet<void>(
    context: context,
    builder: (_) => DailyBudgetSheet(initialDate: initialDate),
  );
}

class DailyBudgetSheet extends StatefulWidget {
  const DailyBudgetSheet({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  State<DailyBudgetSheet> createState() => _DailyBudgetSheetState();
}

class _DailyBudgetSheetState extends State<DailyBudgetSheet> {
  late DateTime _selectedDate;
  late final TextEditingController _amountController;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _amountController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadBudgetForSelectedDate();
    });
  }

  void _loadBudgetForSelectedDate() {
    final provider = context.read<FinanceProvider>();
    final key = CurrencyFormatter.toDateKey(_selectedDate);
    final existing = provider.budgetForDate(key);
    _amountController.text = existing != null
        ? CurrencyFormatter.formatEditable(existing.limitCentavos)
        : '';
    setState(() => _error = null);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showAdaptiveDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _loadBudgetForSelectedDate();
    }
  }

  Future<void> _save() async {
    final centavos =
        CurrencyFormatter.parsePesosToCentavos(_amountController.text);
    if (centavos == null) {
      AppHaptics.light();
      setState(() => _error = 'Enter a budget greater than ₱0.00.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await context.read<FinanceProvider>().saveDailyBudget(
            date: _selectedDate,
            limitCentavos: centavos,
          );
      await AppHaptics.medium();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _removeBudget() async {
    final key = CurrencyFormatter.toDateKey(_selectedDate);
    await context.read<FinanceProvider>().deleteDailyBudget(key);
    await AppHaptics.medium();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final provider = context.watch<FinanceProvider>();
    final dateKey = CurrencyFormatter.toDateKey(_selectedDate);
    final existing = provider.budgetForDate(dateKey);
    final spent = provider.spentForDate(dateKey);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Daily Budget',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              if (existing != null)
                IconButton(
                  tooltip: 'Remove budget',
                  onPressed: _removeBudget,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: palette.destructive,
                    size: 20,
                  ),
                ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(
                  Icons.close_rounded,
                  color: palette.textSecondary,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Text('Date', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          TactileScale(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${CurrencyFormatter.friendlyDateLabel(dateKey)} (${CurrencyFormatter.formatFullDate(_selectedDate)})',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: palette.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Spent on this date: ${CurrencyFormatter.formatCentavos(spent)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontFeatures: AppTheme.tabularFigures,
                ),
          ),
          const SizedBox(height: 16),

          Text('Budget Limit (₱)',
              style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              fontFeatures: AppTheme.tabularFigures,
            ),
            decoration: InputDecoration(
              prefixText: '₱ ',
              prefixStyle: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: palette.accent,
              ),
              hintText: '500.00',
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),

          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(
                color: palette.destructive,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 20),

          TactileScale(
            onTap: _isSaving ? null : _save,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      existing != null ? 'Update Budget' : 'Save Daily Budget',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
