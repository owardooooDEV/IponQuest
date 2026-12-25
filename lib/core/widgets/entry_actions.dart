import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/money_entry.dart';
import '../../state/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/haptics.dart';
import 'adaptive_widgets.dart';

/// Confirms before deleting [entry], deletes it, and shows a snackbar
/// with an Undo action that restores the exact deleted entry.
Future<bool> confirmAndDeleteEntryWithUndo(
  BuildContext context,
  MoneyEntry entry,
) async {
  if (entry.id == null) return false;

  final confirmed = await showAdaptiveConfirmDialog(
    context: context,
    title: 'Delete entry?',
    message:
        'Remove ${entry.displayCategory} (${CurrencyFormatter.formatCentavos(entry.amountCentavos)})?',
  );
  if (!confirmed || !context.mounted) return false;

  final provider = context.read<FinanceProvider>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final palette = context.palette;

  final removed = await provider.deleteEntry(entry.id!);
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
        'Deleted ${removed.displayCategory}',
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
          provider.restoreEntry(removed);
        },
      ),
    ),
  );
  return true;
}
