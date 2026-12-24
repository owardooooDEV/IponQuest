import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../data/models/money_entry.dart';
import '../../state/finance_provider.dart';

Future<void> showQuickEntrySheet(
  BuildContext context, {
  MoneyEntry? existingEntry,
  EntryType initialType = EntryType.expense,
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
    ),
  );
}

class QuickEntrySheet extends StatefulWidget {
  const QuickEntrySheet({
    super.key,
    this.existingEntry,
    this.initialType = EntryType.expense,
  });

  final MoneyEntry? existingEntry;
  final EntryType initialType;

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet>
    with SingleTickerProviderStateMixin {
  late EntryType _type;
  late EntryCategory _category;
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
      _selectedDate = CurrencyFormatter.fromDateKey(existing.entryDate);
      _amountText = CurrencyFormatter.formatEditable(existing.amountCentavos);
      _customCategoryController = TextEditingController(
        text: existing.customCategory ?? '',
      );
      _noteController = TextEditingController(text: existing.note ?? '');
      _showNoteField = existing.note != null && existing.note!.trim().isNotEmpty;
    } else {
      _type = widget.initialType;
      _category = EntryCategory.forType(_type).first;
      _selectedDate = DateTime.now();
      _amountText = '';
      _customCategoryController = TextEditingController();
      _noteController = TextEditingController();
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

      // Limit to 2 decimal places
      final dotIndex = _amountText.indexOf('.');
      if (dotIndex != -1 && _amountText.length - dotIndex > 2) return;

      // Limit whole digits to 8 (up to ₱99,999,999.99)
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
      setState(() => _validationError = 'Enter an amount greater than ₱0.');
      return;
    }

    if (_category == EntryCategory.others &&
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

    setState(() {
      _isSaving = true;
      _validationError = null;
    });

    final provider = context.read<FinanceProvider>();
    try {
      if (_isEditing) {
        final existing = widget.existingEntry!;
        await provider.updateEntry(
          existing.copyWith(
            type: _type,
            amountCentavos: centavos,
            category: _category,
            customCategory: _category == EntryCategory.others
                ? _customCategoryController.text.trim()
                : null,
            clearCustomCategory: _category != EntryCategory.others,
            note: _noteController.text.trim(),
            clearNote: _noteController.text.trim().isEmpty,
            entryDate: CurrencyFormatter.toDateKey(_selectedDate),
          ),
        );
      } else {
        await provider.addEntry(
          type: _type,
          amountCentavos: centavos,
          category: _category,
          customCategory: _category == EntryCategory.others
              ? _customCategoryController.text.trim()
              : null,
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          date: _selectedDate,
        );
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
    final confirmed = await showAdaptiveConfirmDialog(
      context: context,
      title: 'Delete entry?',
      message:
          'Remove ${existing!.displayCategory} (${CurrencyFormatter.formatCentavos(existing.amountCentavos)})?',
    );
    if (!confirmed || !mounted) return;
    await context.read<FinanceProvider>().deleteEntry(existing.id!);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final categories = EntryCategory.forType(_type);
    final provider = context.watch<FinanceProvider>();
    final activeTypeColor =
        _type == EntryType.income ? palette.income : palette.expense;
    final activeTypeTint =
        _type == EntryType.income ? palette.incomeTint : palette.expenseTint;
    final formattedLive = CurrencyFormatter.formatLiveAmountInput(_amountText);

    final deltaCentavos =
        _type == EntryType.income ? _parsedCentavos : -_parsedCentavos;
    final projectedBalance = provider.moneyLeftCentavos +
        (_isEditing
            ? (deltaCentavos - widget.existingEntry!.signedCentavos)
            : deltaCentavos);

    final showCustomKeypad =
        !_isTextKeyboardFocused && MediaQuery.viewInsetsOf(context).bottom == 0;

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

            // Scrollable middle content (compact, clean, Coinbase-inspired)
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Distinct Semantic Pill Switcher (Red Expense | Green Income)
                    _CompactTypePill(
                      selected: _type,
                      onChanged: _onTypeChanged,
                    ),
                    const SizedBox(height: 16),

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
                                fontSize: 52,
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
                                height: 42,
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
                                  fontSize: 42,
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

                    // Live Balance Preview Subtitle
                    Row(
                      children: [
                        Icon(
                          Icons.swap_vert_rounded,
                          size: 14,
                          color: activeTypeColor,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _parsedCentavos > 0
                                ? 'Money left after: ${CurrencyFormatter.formatCentavos(projectedBalance)}'
                                : 'Available: ${CurrencyFormatter.formatCentavos(provider.moneyLeftCentavos)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: activeTypeColor,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Selector Row 1: Category / Source + Quick Chips
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _type == EntryType.income
                                ? palette.incomeTint
                                : palette.expenseTint,
                            border: Border.all(
                              color: (_type == EntryType.income
                                      ? palette.income
                                      : palette.expense)
                                  .withValues(alpha: 0.28),
                            ),
                          ),
                          child: Icon(
                            _category.icon,
                            size: 18,
                            color: _type == EntryType.income
                                ? palette.income
                                : palette.expense,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _type == EntryType.income
                                    ? 'Source'
                                    : 'Category',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontSize: 15),
                              ),
                              Text(
                                _category == EntryCategory.others &&
                                        _customCategoryController.text
                                            .trim()
                                            .isNotEmpty
                                    ? _customCategoryController.text.trim()
                                    : _category.label,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Fast 1-tap Category / Source Chips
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
                    const SizedBox(height: 12),

                    // Selector Row 2: Optional Note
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
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: palette.surfaceAlt,
                                  border: Border.all(color: palette.border),
                                ),
                                child: Icon(
                                  Icons.notes_rounded,
                                  size: 17,
                                  color: palette.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Note',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontSize: 15),
                                    ),
                                    Text(
                                      'Optional description',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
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

            // Full-width Rounded Pill Primary CTA (Green for Income, Red for Expense)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 8),
              child: TactileScale(
                onTap: _isSaving ? null : _save,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 52,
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
                          _isEditing
                              ? 'Save Changes'
                              : (_type == EntryType.income
                                  ? 'Add Income'
                                  : 'Add Expense'),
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

            // Built-in Custom Numeric Keypad (hidden automatically when typing text)
            if (showCustomKeypad)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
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
        mainAxisSize: MainAxisSize.min,
        children: [EntryType.expense, EntryType.income].map((type) {
          final isSelected = selected == type;
          final semanticColor =
              type == EntryType.income ? palette.income : palette.expense;
          return GestureDetector(
            onTap: () => onChanged(type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? semanticColor : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                type.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : semanticColor,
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
                  height: 52,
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
                              fontSize: 24,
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
