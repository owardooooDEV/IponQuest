import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../core/widgets/entry_actions.dart';
import '../../data/models/money_entry.dart';
import '../../state/finance_provider.dart';

Future<void> showQuickEntrySheet(
  BuildContext context, {
  MoneyEntry? existingEntry,
  EntryType initialType = EntryType.expense,
  PaymentMethod initialWallet = PaymentMethod.cash,
  int? initialAmountCentavos,
  EntryCategory? initialCategory,
  String? initialCustomCategory,
  String? initialNote,
  DateTime? initialDate,
  int? sourceDraftId,
}) {
  final palette = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: palette.surface,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => QuickEntrySheet(
      existingEntry: existingEntry,
      initialType: initialType,
      initialWallet: initialWallet,
      initialAmountCentavos: initialAmountCentavos,
      initialCategory: initialCategory,
      initialCustomCategory: initialCustomCategory,
      initialNote: initialNote,
      initialDate: initialDate,
      sourceDraftId: sourceDraftId,
    ),
  );
}

class QuickEntrySheet extends StatefulWidget {
  const QuickEntrySheet({
    super.key,
    this.existingEntry,
    this.initialType = EntryType.expense,
    this.initialWallet = PaymentMethod.cash,
    this.initialAmountCentavos,
    this.initialCategory,
    this.initialCustomCategory,
    this.initialNote,
    this.initialDate,
    this.sourceDraftId,
  });

  final MoneyEntry? existingEntry;
  final EntryType initialType;
  final PaymentMethod initialWallet;
  final int? initialAmountCentavos;
  final EntryCategory? initialCategory;
  final String? initialCustomCategory;
  final String? initialNote;
  final DateTime? initialDate;
  final int? sourceDraftId;

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet>
    with SingleTickerProviderStateMixin {
  late EntryType _type;
  late EntryCategory _category;
  late PaymentMethod _wallet;
  late DateTime _selectedDate;
  late String _amountText;

  late final TextEditingController _customCategoryController;
  late final TextEditingController _noteController;
  late final FocusNode _customCategoryFocus;
  late final FocusNode _noteFocus;
  late final AnimationController _cursorController;

  bool _showNoteField = false;
  bool _isSaving = false;
  String? _validationError;

  bool get _isEditing => widget.existingEntry != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    if (existing != null) {
      _type = existing.type;
      _category = existing.category;
      _wallet = existing.paymentMethod;
      _selectedDate = CurrencyFormatter.fromDateKey(existing.entryDate);
      _amountText = CurrencyFormatter.formatEditable(existing.amountCentavos);
      _customCategoryController = TextEditingController(
        text: existing.customCategory ?? '',
      );
      _noteController = TextEditingController(text: existing.note ?? '');
      _showNoteField = existing.note != null && existing.note!.trim().isNotEmpty;
    } else {
      _type = widget.initialType;
      _wallet = widget.initialWallet;
      final allowed = EntryCategory.forType(_type);
      _category = (widget.initialCategory != null &&
              allowed.contains(widget.initialCategory))
          ? widget.initialCategory!
          : allowed.first;
      _selectedDate = widget.initialDate ?? DateTime.now();
      _amountText = widget.initialAmountCentavos != null
          ? CurrencyFormatter.formatEditable(widget.initialAmountCentavos!)
          : '';
      _customCategoryController = TextEditingController(
        text: widget.initialCustomCategory ?? '',
      );
      _noteController = TextEditingController(text: widget.initialNote ?? '');
      _showNoteField =
          widget.initialNote != null && widget.initialNote!.trim().isNotEmpty;
    }

    _customCategoryFocus = FocusNode()..addListener(_onFocusChange);
    _noteFocus = FocusNode()..addListener(_onFocusChange);

    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..repeat(reverse: true);
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _customCategoryFocus.removeListener(_onFocusChange);
    _noteFocus.removeListener(_onFocusChange);
    _customCategoryFocus.dispose();
    _noteFocus.dispose();
    _customCategoryController.dispose();
    _noteController.dispose();
    _cursorController.dispose();
    super.dispose();
  }

  bool get _isTextKeyboardFocused =>
      _customCategoryFocus.hasFocus || _noteFocus.hasFocus;

  int get _parsedCentavos =>
      CurrencyFormatter.parsePesosToCentavos(_amountText) ?? 0;

  void _onTypeChanged(EntryType newType) {
    if (_type == newType) return;
    AppHaptics.selection();
    setState(() {
      _type = newType;
      final allowed = EntryCategory.forType(newType);
      if (!allowed.contains(_category)) {
        _category = allowed.first;
      }
      _validationError = null;
    });
  }

  void _onKeyTap(String key) {
    AppHaptics.light();
    setState(() {
      _validationError = null;
      if (key == 'BACK') {
        if (_amountText.isNotEmpty) {
          _amountText = _amountText.substring(0, _amountText.length - 1);
        }
        return;
      }

      if (key == '.') {
        if (_amountText.contains('.')) return;
        _amountText = _amountText.isEmpty ? '0.' : '$_amountText.';
        return;
      }

      final dotIndex = _amountText.indexOf('.');
      if (dotIndex != -1 && _amountText.length - dotIndex > 2) return;
      if (dotIndex == -1 && _amountText.length >= 8) return;

      if (_amountText == '0') {
        _amountText = key;
      } else {
        _amountText = '$_amountText$key';
      }
    });
  }

  void _clearAmount() {
    AppHaptics.medium();
    setState(() {
      _amountText = '';
      _validationError = null;
    });
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showAdaptiveDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final centavos = CurrencyFormatter.parsePesosToCentavos(_amountText);
    if (centavos == null) {
      AppHaptics.light();
      setState(() => _validationError = 'Enter an amount greater than ₱0.00.');
      return;
    }

    if (_type != EntryType.transfer &&
        _category == EntryCategory.others &&
        _customCategoryController.text.trim().isEmpty) {
      AppHaptics.light();
      setState(() {
        _validationError = _type == EntryType.income
            ? 'Please specify the income source.'
            : 'Please specify the expense category.';
      });
      _customCategoryFocus.requestFocus();
      return;
    }

    final provider = context.read<FinanceProvider>();
    final balanceError = provider.validateSufficientBalance(
      type: _type,
      wallet: _wallet,
      amountCentavos: centavos,
      excludingEntry: _isEditing ? widget.existingEntry : null,
    );
    if (balanceError != null) {
      AppHaptics.light();
      setState(() => _validationError = balanceError);
      return;
    }

    setState(() {
      _isSaving = true;
      _validationError = null;
    });

    final messenger = ScaffoldMessenger.maybeOf(context);
    final palette = context.palette;

    try {
      final dateKey = CurrencyFormatter.toDateKey(_selectedDate);
      if (_isEditing) {
        final existing = widget.existingEntry!;
        await provider.updateEntry(
          existing.copyWith(
            type: _type,
            amountCentavos: centavos,
            category:
                _type == EntryType.transfer ? EntryCategory.transfer : _category,
            customCategory: (_type != EntryType.transfer &&
                    _category == EntryCategory.others)
                ? _customCategoryController.text.trim()
                : null,
            clearCustomCategory: _type == EntryType.transfer ||
                _category != EntryCategory.others,
            paymentMethod: _wallet,
            toWallet: _type == EntryType.transfer ? _wallet.opposite : null,
            clearToWallet: _type != EntryType.transfer,
            note: _noteController.text.trim(),
            clearNote: _noteController.text.trim().isEmpty,
            entryDate: dateKey,
          ),
        );
      } else {
        await provider.addEntry(
          type: _type,
          amountCentavos: centavos,
          category:
              _type == EntryType.transfer ? EntryCategory.transfer : _category,
          customCategory: (_type != EntryType.transfer &&
                  _category == EntryCategory.others)
              ? _customCategoryController.text.trim()
              : null,
          paymentMethod: _wallet,
          toWallet: _type == EntryType.transfer ? _wallet.opposite : null,
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          date: _selectedDate,
        );
        if (widget.sourceDraftId != null) {
          await provider.markDraftConfirmed(widget.sourceDraftId!);
        }
      }

      // Non-blocking Daily Budget exceeded notice when saving an expense
      if (_type == EntryType.expense) {
        final budget = provider.budgetForDate(dateKey);
        if (budget != null) {
          final spent = provider.spentForDate(dateKey);
          if (budget.isOverBudget(spent)) {
            final overBy = budget.overByCentavos(spent);
            messenger?.hideCurrentSnackBar();
            messenger?.showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
                backgroundColor: palette.expenseTint,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: palette.expense),
                ),
                duration: const Duration(seconds: 4),
                content: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: palette.expense,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Over daily budget by ${CurrencyFormatter.formatCentavos(overBy)}',
                        style: TextStyle(
                          color: palette.expense,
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
      }

      await AppHaptics.medium();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteExisting() async {
    final existing = widget.existingEntry;
    if (existing?.id == null) return;
    final deleted = await confirmAndDeleteEntryWithUndo(context, existing!);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final categories = EntryCategory.forType(_type);
    final provider = context.watch<FinanceProvider>();

    final activeTypeColor = switch (_type) {
      EntryType.income => palette.income,
      EntryType.expense => palette.expense,
      EntryType.transfer => palette.accent,
    };
    final activeTypeTint = switch (_type) {
      EntryType.income => palette.incomeTint,
      EntryType.expense => palette.expenseTint,
      EntryType.transfer => palette.accent.withValues(alpha: 0.14),
    };

    final formattedLive = CurrencyFormatter.formatLiveAmountInput(_amountText);
    final availableWalletBalance = provider.availableBalanceForWallet(
      _wallet,
      excludingEntry: _isEditing ? widget.existingEntry : null,
    );
    final newWalletDelta = switch (_type) {
      EntryType.income => _parsedCentavos,
      EntryType.expense => -_parsedCentavos,
      EntryType.transfer => -_parsedCentavos,
    };
    final projectedWalletBalance = availableWalletBalance + newWalletDelta;
    final hasInsufficientFunds = _type != EntryType.income &&
        _parsedCentavos > 0 &&
        projectedWalletBalance < 0;

    final selectedDateKey = CurrencyFormatter.toDateKey(_selectedDate);
    final dateBudget = provider.budgetForDate(selectedDateKey);
    int? projectedOverBudgetBy;
    if (_type == EntryType.expense && dateBudget != null && _parsedCentavos > 0) {
      final existingExpenseOnDate = (_isEditing &&
              widget.existingEntry!.type == EntryType.expense &&
              widget.existingEntry!.entryDate == selectedDateKey)
          ? widget.existingEntry!.amountCentavos
          : 0;
      final projectedDateSpent =
          provider.spentForDate(selectedDateKey) -
              existingExpenseOnDate +
              _parsedCentavos;
      if (dateBudget.isOverBudget(projectedDateSpent)) {
        projectedOverBudgetBy = dateBudget.overByCentavos(projectedDateSpent);
      }
    }

    final showCustomKeypad =
        !_isTextKeyboardFocused && MediaQuery.viewInsetsOf(context).bottom == 0;

    final ctaLabel = _isEditing
        ? 'Save Changes'
        : switch (_type) {
            EntryType.income => 'Add Income',
            EntryType.expense => 'Add Expense',
            EntryType.transfer => 'Transfer Funds',
          };

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),

            // Top Navigation Row: Back arrow + Date pill dropdown
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: palette.textPrimary,
                      size: 22,
                    ),
                  ),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: _deleteExisting,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: palette.destructive,
                        size: 20,
                      ),
                    ),
                  const Spacer(),
                  TactileScale(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            CurrencyFormatter.friendlyDateLabel(
                              CurrencyFormatter.toDateKey(_selectedDate),
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: palette.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable middle content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Distinct Semantic Pill Switcher (Expense | Income | Transfer)
                    _CompactTypePill(
                      selected: _type,
                      onChanged: _onTypeChanged,
                    ),
                    const SizedBox(height: 14),

                    // Oversized ₱#,##0.00 Amount Display + Animated Cursor
                    GestureDetector(
                      onTap: () => FocusScope.of(context).unfocus(),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              formattedLive.typed,
                              style: TextStyle(
                                fontFamily: AppTheme.displayFont,
                                fontSize: 50,
                                fontWeight: FontWeight.w600,
                                fontVariations: AppTheme.semiBoldVariation,
                                letterSpacing: -1.8,
                                height: 1.05,
                                color: _amountText.isEmpty
                                    ? palette.textMuted
                                    : palette.textPrimary,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                            FadeTransition(
                              opacity: _cursorController,
                              child: Container(
                                width: 2.5,
                                height: 40,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: activeTypeColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            if (formattedLive.trailingZeros.isNotEmpty)
                              Text(
                                formattedLive.trailingZeros,
                                style: TextStyle(
                                  fontFamily: AppTheme.displayFont,
                                  fontSize: 40,
                                  fontWeight: FontWeight.w500,
                                  fontVariations: AppTheme.mediumVariation,
                                  letterSpacing: -1.2,
                                  height: 1.05,
                                  color: palette.textMuted.withValues(
                                    alpha: 0.65,
                                  ),
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Live Wallet Balance Preview Subtitle
                    Row(
                      children: [
                        Icon(
                          hasInsufficientFunds
                              ? Icons.error_outline_rounded
                              : Icons.swap_vert_rounded,
                          size: 14,
                          color: hasInsufficientFunds
                              ? palette.destructive
                              : activeTypeColor,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            hasInsufficientFunds
                                ? 'Insufficient ${_wallet.label} balance (${CurrencyFormatter.formatCentavos(availableWalletBalance > 0 ? availableWalletBalance : 0)} available)'
                                : (_type == EntryType.transfer
                                    ? '${_wallet.label} → ${_wallet.opposite.label} · ${CurrencyFormatter.formatCentavos(availableWalletBalance)} available'
                                    : (_parsedCentavos > 0
                                        ? '${_wallet.label} after: ${CurrencyFormatter.formatCentavos(projectedWalletBalance)}'
                                        : '${_wallet.label} balance: ${CurrencyFormatter.formatCentavos(availableWalletBalance)}')),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: hasInsufficientFunds
                                  ? palette.destructive
                                  : activeTypeColor,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (projectedOverBudgetBy != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: palette.expenseTint,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.expense),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 15,
                              color: palette.expense,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Exceeds daily budget by ${CurrencyFormatter.formatCentavos(projectedOverBudgetBy)} (you can still save)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: palette.expense,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Wallet Selector (Cash | GCash) or Transfer Direction Selector
                    if (_type == EntryType.transfer)
                      _TransferDirectionCard(
                        fromWallet: _wallet,
                        cashBalance: provider.cashBalanceCentavos,
                        gcashBalance: provider.gcashBalanceCentavos,
                        onSwap: () {
                          AppHaptics.selection();
                          setState(() => _wallet = _wallet.opposite);
                        },
                      )
                    else ...[
                      Text(
                        'Wallet',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: PaymentMethod.values.map((method) {
                          final selected = _wallet == method;
                          final isCash = method == PaymentMethod.cash;
                          final walletAccent =
                              isCash ? palette.income : palette.accent;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: isCash ? 8 : 0),
                              child: TactileScale(
                                onTap: () {
                                  AppHaptics.selection();
                                  setState(() => _wallet = method);
                                },
                                child: AnimatedContainer(
                                  key: Key('wallet_option_${method.dbValue}'),
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? walletAccent.withValues(alpha: 0.14)
                                        : palette.surfaceAlt,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected
                                          ? walletAccent
                                          : palette.border,
                                      width: selected ? 1.4 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        method.icon,
                                        size: 16,
                                        color: selected
                                            ? walletAccent
                                            : palette.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        method.label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? walletAccent
                                              : palette.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Category / Source Label + Fast 1-tap Chips
                      Text(
                        _type == EntryType.income ? 'Source' : 'Category',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: categories.map((cat) {
                          final selected = _category == cat;
                          return TactileScale(
                            onTap: () {
                              AppHaptics.selection();
                              setState(() {
                                _category = cat;
                                _validationError = null;
                              });
                              if (cat == EntryCategory.others) {
                                _customCategoryFocus.requestFocus();
                              } else {
                                FocusScope.of(context).unfocus();
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? activeTypeTint
                                    : palette.surfaceAlt,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: selected
                                      ? activeTypeColor
                                      : palette.border,
                                  width: selected ? 1.4 : 1,
                                ),
                              ),
                              child: Text(
                                cat.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected
                                      ? activeTypeColor
                                      : palette.textPrimary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      // Animated Custom "Others" TextField
                      AnimatedSize(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        child: _category == EntryCategory.others
                            ? Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: TextField(
                                  controller: _customCategoryController,
                                  focusNode: _customCategoryFocus,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) =>
                                      FocusScope.of(context).unfocus(),
                                  decoration: InputDecoration(
                                    hintText: _type == EntryType.income
                                        ? 'Specify source (e.g., Allowance, Freelance)'
                                        : 'Specify category (e.g., Load, Coffee)',
                                    isDense: true,
                                  ),
                                  onChanged: (_) {
                                    if (_validationError != null) {
                                      setState(() => _validationError = null);
                                    } else {
                                      setState(() {});
                                    }
                                  },
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // Optional Note Row
                    if (!_showNoteField)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          AppHaptics.selection();
                          setState(() => _showNoteField = true);
                          _noteFocus.requestFocus();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: palette.surfaceAlt,
                                  border: Border.all(color: palette.border),
                                ),
                                child: Icon(
                                  Icons.notes_rounded,
                                  size: 16,
                                  color: palette.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Add a note (optional)',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: palette.textMuted,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      TextField(
                        controller: _noteController,
                        focusNode: _noteFocus,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        decoration: const InputDecoration(
                          hintText: 'Add a short note (optional)',
                          isDense: true,
                        ),
                      ),

                    if (_validationError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _validationError!,
                        style: TextStyle(
                          color: palette.destructive,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Full-width Rounded Pill Primary CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 8),
              child: TactileScale(
                onTap: _isSaving ? null : _save,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 50,
                  decoration: BoxDecoration(
                    color: activeTypeColor,
                    borderRadius: BorderRadius.circular(99),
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
                          ctaLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                ),
              ),
            ),

            // Built-in Custom Numeric Keypad
            if (showCustomKeypad)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                child: _NumericKeypad(
                  onKeyTap: _onKeyTap,
                  onBackspaceLongPress: _clearAmount,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TransferDirectionCard extends StatelessWidget {
  const _TransferDirectionCard({
    required this.fromWallet,
    required this.cashBalance,
    required this.gcashBalance,
    required this.onSwap,
  });

  final PaymentMethod fromWallet;
  final int cashBalance;
  final int gcashBalance;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final toWallet = fromWallet.opposite;
    final fromBalance =
        fromWallet == PaymentMethod.cash ? cashBalance : gcashBalance;
    final toBalance =
        toWallet == PaymentMethod.cash ? cashBalance : gcashBalance;
    final directionTag = fromWallet == PaymentMethod.cash
        ? 'Cash-in to GCash'
        : 'Cash-out to Cash';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            directionTag,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: palette.accent,
                ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('From', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text(
                      fromWallet.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      CurrencyFormatter.formatCentavos(fromBalance),
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              TactileScale(
                onTap: onSwap,
                child: Container(
                  key: const Key('swap_transfer_direction'),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.surface,
                    border: Border.all(color: palette.border),
                  ),
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    color: palette.accent,
                    size: 20,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('To', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text(
                      toWallet.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      CurrencyFormatter.formatCentavos(toBalance),
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactTypePill extends StatelessWidget {
  const _CompactTypePill({
    required this.selected,
    required this.onChanged,
  });

  final EntryType selected;
  final ValueChanged<EntryType> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          EntryType.expense,
          EntryType.income,
          EntryType.transfer,
        ].map((type) {
          final isSelected = selected == type;
          final semanticColor = switch (type) {
            EntryType.income => palette.income,
            EntryType.expense => palette.expense,
            EntryType.transfer => palette.accent,
          };
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? semanticColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                ),
                alignment: Alignment.center,
                child: Text(
                  type.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : semanticColor,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  const _NumericKeypad({
    required this.onKeyTap,
    required this.onBackspaceLongPress,
  });

  final ValueChanged<String> onKeyTap;
  final VoidCallback onBackspaceLongPress;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['.', '0', 'BACK'],
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: _rows.map((row) {
        return Row(
          children: row.map((key) {
            final isBackspace = key == 'BACK';
            return Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onKeyTap(key),
                onLongPress: isBackspace ? onBackspaceLongPress : null,
                child: SizedBox(
                  height: 48,
                  child: Center(
                    child: isBackspace
                        ? Icon(
                            Icons.arrow_back_rounded,
                            size: 22,
                            color: palette.textPrimary,
                          )
                        : Text(
                            key,
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w500,
                              color: palette.textPrimary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
