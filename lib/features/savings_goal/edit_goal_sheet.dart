import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../data/models/savings_goal.dart';
import '../../state/finance_provider.dart';

Future<void> showEditGoalSheet(
  BuildContext context, {
  SavingsGoal? existingGoal,
}) {
  return showAppBottomSheet<void>(
    context: context,
    builder: (_) => EditGoalSheet(existingGoal: existingGoal),
  );
}

Future<bool> confirmAndDeleteGoalWithUndo(
  BuildContext context,
  SavingsGoal goal,
) async {
  if (goal.id == null) return false;

  final confirmed = await showAdaptiveConfirmDialog(
    context: context,
    title: 'Delete goal?',
    message:
        'Remove "${goal.name}" (${CurrencyFormatter.formatCentavos(goal.targetAmountCentavos)})?',
  );
  if (!confirmed || !context.mounted) return false;

  final provider = context.read<FinanceProvider>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final palette = context.palette;

  final removed = await provider.deleteGoal(goal.id!);
  if (removed == null) return false;

  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
      backgroundColor: palette.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.border),
      ),
      duration: const Duration(seconds: 4),
      content: Text(
        'Deleted goal "${removed.name}"',
        style: TextStyle(
          color: palette.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      action: SnackBarAction(
        label: 'Undo',
        textColor: palette.accent,
        onPressed: () {
          AppHaptics.selection();
          provider.restoreGoal(removed);
        },
      ),
    ),
  );
  return true;
}

class EditGoalSheet extends StatefulWidget {
  const EditGoalSheet({super.key, this.existingGoal});

  final SavingsGoal? existingGoal;

  @override
  State<EditGoalSheet> createState() => _EditGoalSheetState();
}

class _EditGoalSheetState extends State<EditGoalSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late DateTime _targetDate;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final goal = widget.existingGoal;
    _nameController = TextEditingController(text: goal?.name ?? '');
    _amountController = TextEditingController(
      text: goal != null
          ? CurrencyFormatter.formatEditable(goal.targetAmountCentavos)
          : '',
    );
    _targetDate = goal?.targetDateTime ??
        DateTime.now().add(const Duration(days: 60));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showAdaptiveDatePicker(
      context: context,
      initialDate: _targetDate.isBefore(today) ? today : _targetDate,
      firstDate: today,
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final targetCentavos =
        CurrencyFormatter.parsePesosToCentavos(_amountController.text);

    if (name.isEmpty) {
      AppHaptics.light();
      setState(() => _error = 'Give your savings goal a name.');
      return;
    }
    if (targetCentavos == null) {
      AppHaptics.light();
      setState(() => _error = 'Enter a target amount greater than ₱0.00.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await context.read<FinanceProvider>().saveGoal(
            id: widget.existingGoal?.id,
            name: name,
            targetAmountCentavos: targetCentavos,
            targetDate: _targetDate,
          );
      await AppHaptics.medium();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteExisting() async {
    final goal = widget.existingGoal;
    if (goal?.id == null) return;
    final deleted = await confirmAndDeleteGoalWithUndo(context, goal!);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isEditing = widget.existingGoal != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                isEditing ? 'Edit Savings Goal' : 'New Savings Goal',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              if (isEditing)
                IconButton(
                  tooltip: 'Delete goal',
                  onPressed: _deleteExisting,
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

          Text('Goal Name', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            autofocus: !isEditing,
            decoration: const InputDecoration(
              hintText: 'e.g., Emergency Fund, New Phone, Laptop',
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 16),

          Text('Target Amount (₱)',
              style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              fontFeatures: AppTheme.tabularFigures,
            ),
            decoration: InputDecoration(
              prefixText: '₱ ',
              prefixStyle: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: palette.accent,
              ),
              hintText: '5,000.00',
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 16),

          Text('Target Date', style: Theme.of(context).textTheme.labelMedium),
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
                    CurrencyFormatter.formatFullDate(_targetDate),
                    style: TextStyle(
                      fontSize: 15,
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
              height: 52,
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
                      isEditing ? 'Update Goal' : 'Add Goal',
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
