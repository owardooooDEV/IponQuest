import 'package:material_ui/material_ui.dart';

enum EntryType {
  income('income', 'Income'),
  expense('expense', 'Expense');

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

/// Future-ready payment method (defaults to cash; GCash UI will be added later).
enum PaymentMethod {
  cash('cash', 'Cash'),
  gcash('gcash', 'GCash');

  const PaymentMethod(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static PaymentMethod fromDb(String? value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => PaymentMethod.cash,
    );
  }
}

enum EntryCategory {
  // Income sources
  schoolMoney('school_money', 'School money', EntryType.income),
  work('work', 'Work', EntryType.income),
  // Expense categories
  transport('transport', 'Transport', EntryType.expense),
  food('food', 'Food', EntryType.expense),
  // Shared "Others" (custom label required/supported)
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
  final PaymentMethod paymentMethod;
  final String? note;

  /// ISO-8601 local date string `YYYY-MM-DD`.
  final String entryDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Display title: uses custom label when category is `others` and customCategory is non-empty.
  String get displayCategory {
    if (category == EntryCategory.others &&
        customCategory != null &&
        customCategory!.trim().isNotEmpty) {
      return customCategory!.trim();
    }
    return category.label;
  }

  /// Signed centavos: positive for income, negative for expense.
  int get signedCentavos =>
      type == EntryType.income ? amountCentavos : -amountCentavos;

  MoneyEntry copyWith({
    int? id,
    EntryType? type,
    int? amountCentavos,
    EntryCategory? category,
    String? customCategory,
    bool clearCustomCategory = false,
    PaymentMethod? paymentMethod,
    String? note,
    bool clearNote = false,
    String? entryDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MoneyEntry(
      id: id ?? this.id,
      type: type ?? this.type,
      amountCentavos: amountCentavos ?? this.amountCentavos,
      category: category ?? this.category,
      customCategory: clearCustomCategory
          ? null
          : (customCategory ?? this.customCategory),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      note: clearNote ? null : (note ?? this.note),
      entryDate: entryDate ?? this.entryDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.dbValue,
      'amount_centavos': amountCentavos,
      'category': category.dbValue,
      'custom_category':
          category == EntryCategory.others ? customCategory?.trim() : null,
      'payment_method': paymentMethod.dbValue,
      'note': (note != null && note!.trim().isNotEmpty) ? note!.trim() : null,
      'entry_date': entryDate,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MoneyEntry.fromMap(Map<String, Object?> map) {
    return MoneyEntry(
      id: map['id'] as int?,
      type: EntryType.fromDb(map['type'] as String),
      amountCentavos: map['amount_centavos'] as int,
      category: EntryCategory.fromDb(map['category'] as String),
      customCategory: map['custom_category'] as String?,
      paymentMethod: PaymentMethod.fromDb(map['payment_method'] as String?),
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
