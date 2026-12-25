import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../data/models/money_entry.dart';
import '../../data/models/notification_draft.dart';
import '../../state/finance_provider.dart';
import '../entry_sheet/quick_entry_sheet.dart';
import 'gcash_capture_service.dart';

Future<void> showGCashDraftsSheet(BuildContext context) {
  if (!GCashCaptureService.isSupportedPlatform) {
    return Future.value();
  }
  return showAppBottomSheet<void>(
    context: context,
    builder: (_) => const GCashDraftsSheet(),
  );
}

class GCashDraftsSheet extends StatefulWidget {
  const GCashDraftsSheet({super.key});

  @override
  State<GCashDraftsSheet> createState() => _GCashDraftsSheetState();
}

class _GCashDraftsSheetState extends State<GCashDraftsSheet> {
  bool _hasPermission = false;
  bool _captureEnabled = false;
  bool _isLoadingStatus = true;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    final provider = context.read<FinanceProvider>();
    final granted = await GCashCaptureService.isNotificationAccessGranted();
    final enabled = await GCashCaptureService.isCaptureEnabled();
    await GCashCaptureService.syncCapturedDrafts(provider);
    if (!mounted) return;
    setState(() {
      _hasPermission = granted;
      _captureEnabled = enabled;
      _isLoadingStatus = false;
    });
  }

  Future<void> _requestPermissionWithExplanation() async {
    final palette = context.palette;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
        title: const Text('Enable GCash Notification Access'),
        content: const Text(
          'IponQuest will ONLY read notifications from the GCash app to create draft transactions.\n\n'
          '• All other app notifications are ignored immediately.\n'
          '• Everything is processed 100% offline on your device.\n'
          '• Nothing is auto-saved without your review—you can confirm, edit, or discard every draft.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    await GCashCaptureService.setCaptureEnabled(true);
    await GCashCaptureService.openNotificationAccessSettings();
    if (mounted) {
      setState(() => _captureEnabled = true);
    }
  }

  Future<void> _toggleCapture(bool value) async {
    AppHaptics.selection();
    if (value && !_hasPermission) {
      await _requestPermissionWithExplanation();
      return;
    }
    await GCashCaptureService.setCaptureEnabled(value);
    if (mounted) setState(() => _captureEnabled = value);
  }

  Future<void> _confirmDraft(NotificationDraft draft) async {
    AppHaptics.medium();
    await context.read<FinanceProvider>().confirmDraft(draft);
  }

  Future<void> _editDraft(NotificationDraft draft) async {
    AppHaptics.light();
    await showQuickEntrySheet(
      context,
      initialType: draft.type,
      initialWallet: PaymentMethod.gcash,
      initialAmountCentavos: draft.amountCentavos,
      initialCategory: draft.suggestedCategory,
      initialCustomCategory: draft.suggestedCustomCategory ?? draft.displayLabel,
      initialNote: draft.rawText,
      initialDate: CurrencyFormatter.fromDateKey(draft.entryDate),
      sourceDraftId: draft.id,
    );
  }

  Future<void> _discardDraft(NotificationDraft draft) async {
    if (draft.id == null) return;
    AppHaptics.light();
    await context.read<FinanceProvider>().discardDraft(draft.id!);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final drafts = context.watch<FinanceProvider>().pendingDrafts;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'GCash Auto-Drafts',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _refreshStatus,
                icon: Icon(
                  Icons.refresh_rounded,
                  color: palette.textSecondary,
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
          const SizedBox(height: 10),

          // Permission & Opt-in Status Card
          Container(
            padding: const EdgeInsets.all(14),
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
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Capture GCash Notifications',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontSize: 14),
                      ),
                    ),
                    if (!_isLoadingStatus)
                      Switch(
                        value: _hasPermission && _captureEnabled,
                        onChanged: _toggleCapture,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'On-device only. Reads only GCash payment & receive notifications and saves them here as drafts for you to confirm, edit, or discard.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (!_isLoadingStatus && !_hasPermission) ...[
                  const SizedBox(height: 12),
                  TactileScale(
                    onTap: _requestPermissionWithExplanation,
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Grant Notification Access',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'Pending Drafts (${drafts.length})',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 10),

          if (drafts.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.border),
              ),
              child: Text(
                'No pending GCash drafts right now. Recognized GCash notifications will appear here for review.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: drafts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final draft = drafts[index];
                final isIncome = draft.type == EntryType.income;
                final accent = isIncome ? palette.income : palette.expense;

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isIncome
                                  ? palette.incomeTint
                                  : palette.expenseTint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isIncome ? 'Income' : 'Expense',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              draft.displayLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 15),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatCentavos(
                              isIncome
                                  ? draft.amountCentavos
                                  : -draft.amountCentavos,
                              showSign: true,
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: accent,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        draft.rawText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TactileScale(
                              onTap: () => _confirmDraft(draft),
                              child: Container(
                                height: 36,
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  'Confirm',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TactileScale(
                              onTap: () => _editDraft(draft),
                              child: Container(
                                height: 36,
                                decoration: BoxDecoration(
                                  color: palette.surfaceAlt,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: palette.border),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Edit',
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TactileScale(
                            onTap: () => _discardDraft(draft),
                            child: Container(
                              height: 36,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: palette.surfaceAlt,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: palette.border),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Discard',
                                style: TextStyle(
                                  color: palette.destructive,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
