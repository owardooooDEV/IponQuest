import 'package:material_ui/material_ui.dart';

enum EntryType {
  income('income', 'Income'),
  expense('expense', 'Expense'),
  transfer('transfer', 'Transfer');

  const EntryType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static EntryType fromDb(String value) {
    return EntryType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => EntryType.expense,
    );
  }
}

/// Wallet / payment method: Cash or E-Wallet (GCash).
enum PaymentMethod {
  cash('cash', 'Cash'),
  gcash('gcash', 'GCash');

  const PaymentMethod(this.dbValue, this.label);
  final String dbValue;
  final String label;

  PaymentMethod get opposite =>
      this == PaymentMethod.cash ? PaymentMethod.gcash : PaymentMethod.cash;

  IconData get icon => this == PaymentMethod.cash
      ? Icons.payments_outlined
      : Icons.account_balance_wallet_outlined;

  static PaymentMethod fromDb(String? value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => PaymentMethod.cash,
    );
  }

  static PaymentMethod? fromDbNullable(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final method in PaymentMethod.values) {
      if (method.dbValue == value) return method;
    }
    return null;
  }
}

enum EntryCategory {
  // Income sources
  schoolMoney('school_money', 'School money', EntryType.income),
  work('work', 'Work', EntryType.income),
  // Expense categories
  transport('transport', 'Transport', EntryType.expense),
  food('food', 'Food', EntryType.expense),
  // Transfer category
  transfer('transfer', 'Transfer', EntryType.transfer),
  // Shared "Others" (custom label supported)
  others('others', 'Others', null);

  const EntryCategory(this.dbValue, this.label, this.exclusiveType);
  final String dbValue;
  final String label;
  final EntryType? exclusiveType;

  static List<EntryCategory> forType(EntryType type) {
    switch (type) {
      case EntryType.income:
        return [schoolMoney, work, others];
      case EntryType.expense:
        return [transport, food, others];
      case EntryType.transfer:
        return [transfer];
    }
  }

  static EntryCategory fromDb(String value) {
    return EntryCategory.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => EntryCategory.others,
    );
  }

  IconData get icon {
    switch (this) {
      case EntryCategory.schoolMoney:
        return Icons.school_outlined;
      case EntryCategory.work:
        return Icons.work_outline_rounded;
      case EntryCategory.transport:
        return Icons.directions_transit_outlined;
      case EntryCategory.food:
        return Icons.restaurant_outlined;
      case EntryCategory.transfer:
        return Icons.swap_horiz_rounded;
      case EntryCategory.others:
        return Icons.label_outline_rounded;
    }
  }
}

class MoneyEntry {
  const MoneyEntry({
    this.id,
    required this.type,
    required this.amountCentavos,
    required this.category,
    this.customCategory,
    this.paymentMethod = PaymentMethod.cash,
    this.toWallet,
    this.note,
    required this.entryDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final EntryType type;
  final int amountCentavos;
  final EntryCategory category;
  final String? customCategory;

  /// Affected wallet for income/expense, or source ("from") wallet for transfer.
  final PaymentMethod paymentMethod;

  /// Destination wallet when [type] is [EntryType.transfer]; null otherwise.
  final PaymentMethod? toWallet;
  final String? note;

  /// ISO-8601 local date string `YYYY-MM-DD`.
  final String entryDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isTransfer => type == EntryType.transfer;

  /// Display title: uses transfer direction for transfers, custom label for `others`.
  String get displayCategory {
    if (isTransfer) {
      final dest = toWallet ?? paymentMethod.opposite;
      if (paymentMethod == PaymentMethod.cash && dest == PaymentMethod.gcash) {
        return 'Cash-in (Cash → GCash)';
      }
      if (paymentMethod == PaymentMethod.gcash && dest == PaymentMethod.cash) {
        return 'Cash-out (GCash → Cash)';
      }
      return '${paymentMethod.label} → ${dest.label}';
    }
    if (category == EntryCategory.others &&
        customCategory != null &&
        customCategory!.trim().isNotEmpty) {
      return customCategory!.trim();
    }
    return category.label;
  }

  /// Signed centavos for net total balance:
  /// +amount for income, -amount for expense, 0 for transfer.
  int get signedCentavos {
    switch (type) {
      case EntryType.income:
        return amountCentavos;
      case EntryType.expense:
        return -amountCentavos;
      case EntryType.transfer:
        return 0;
    }
  }

  /// Signed centavos impact on a specific [wallet].
  int deltaForWallet(PaymentMethod wallet) {
    switch (type) {
      case EntryType.income:
        return paymentMethod == wallet ? amountCentavos : 0;
      case EntryType.expense:
        return paymentMethod == wallet ? -amountCentavos : 0;
      case EntryType.transfer:
        final dest = toWallet ?? paymentMethod.opposite;
        if (paymentMethod == wallet) return -amountCentavos;
        if (dest == wallet) return amountCentavos;
        return 0;
    }
  }

  /// Whether this entry touches [wallet] (including as transfer source or destination).
  bool involvesWallet(PaymentMethod wallet) {
    if (paymentMethod == wallet) return true;
    if (isTransfer && (toWallet ?? paymentMethod.opposite) == wallet) {
      return true;
    }
    return false;
  }

  MoneyEntry copyWith({
    int? id,
    bool clearId = false,
    EntryType? type,
    int? amountCentavos,
    EntryCategory? category,
    String? customCategory,
    bool clearCustomCategory = false,
    PaymentMethod? paymentMethod,
    PaymentMethod? toWallet,
    bool clearToWallet = false,
    String? note,
    bool clearNote = false,
    String? entryDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MoneyEntry(
      id: clearId ? null : (id ?? this.id),
      type: type ?? this.type,
      amountCentavos: amountCentavos ?? this.amountCentavos,
      category: category ?? this.category,
      customCategory: clearCustomCategory
          ? null
          : (customCategory ?? this.customCategory),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      toWallet: clearToWallet ? null : (toWallet ?? this.toWallet),
      note: clearNote ? null : (note ?? this.note),
      entryDate: entryDate ?? this.entryDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    final effectiveToWallet = type == EntryType.transfer
        ? (toWallet ?? paymentMethod.opposite)
        : null;
    return {
      if (id != null) 'id': id,
      'type': type.dbValue,
      'amount_centavos': amountCentavos,
      'category': type == EntryType.transfer
          ? EntryCategory.transfer.dbValue
          : category.dbValue,
      'custom_category':
          (type != EntryType.transfer && category == EntryCategory.others)
              ? customCategory?.trim()
              : null,
      'payment_method': paymentMethod.dbValue,
      'to_wallet': effectiveToWallet?.dbValue,
      'note': (note != null && note!.trim().isNotEmpty) ? note!.trim() : null,
      'entry_date': entryDate,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MoneyEntry.fromMap(Map<String, Object?> map) {
    final parsedType = EntryType.fromDb(map['type'] as String);
    final parsedMethod = PaymentMethod.fromDb(map['payment_method'] as String?);
    return MoneyEntry(
      id: map['id'] as int?,
      type: parsedType,
      amountCentavos: map['amount_centavos'] as int,
      category: EntryCategory.fromDb(map['category'] as String),
      customCategory: map['custom_category'] as String?,
      paymentMethod: parsedMethod,
      toWallet: parsedType == EntryType.transfer
          ? (PaymentMethod.fromDbNullable(map['to_wallet'] as String?) ??
              parsedMethod.opposite)
          : null,
      note: map['note'] as String?,
      entryDate: map['entry_date'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

class DailyLogGroup {
  const DailyLogGroup({
    required this.dateKey,
    required this.entries,
    required this.incomeCentavos,
    required this.expenseCentavos,
  });

  final String dateKey;
  final List<MoneyEntry> entries;
  final int incomeCentavos;
  final int expenseCentavos;

  int get netCentavos => incomeCentavos - expenseCentavos;
}
