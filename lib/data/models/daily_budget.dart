import '../../core/utils/currency_formatter.dart';

class DailyBudget {
  const DailyBudget({
    required this.budgetDate,
    required this.limitCentavos,
    required this.createdAt,
    required this.updatedAt,
  });

  /// ISO-8601 local date string `YYYY-MM-DD`.
  final String budgetDate;
  final int limitCentavos;
  final DateTime createdAt;
  final DateTime updatedAt;

  DateTime get dateTime => CurrencyFormatter.fromDateKey(budgetDate);

  /// Remaining budget in centavos (can be negative when over budget).
  int remainingCentavos(int spentCentavos) => limitCentavos - spentCentavos;

  /// True strictly when spending exceeds the set daily budget.
  bool isOverBudget(int spentCentavos) => spentCentavos > limitCentavos;

  /// Amount exceeded over the budget (0 if within or equal to budget).
  int overByCentavos(int spentCentavos) {
    final diff = spentCentavos - limitCentavos;
    return diff > 0 ? diff : 0;
  }

  /// Ratio clamped to [0.0, 1.0] for progress bars.
  double usageRatio(int spentCentavos) {
    if (limitCentavos <= 0) return 0;
    return (spentCentavos / limitCentavos).clamp(0.0, 1.0);
  }

  DailyBudget copyWith({
    String? budgetDate,
    int? limitCentavos,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyBudget(
      budgetDate: budgetDate ?? this.budgetDate,
      limitCentavos: limitCentavos ?? this.limitCentavos,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'budget_date': budgetDate,
      'limit_centavos': limitCentavos,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory DailyBudget.fromMap(Map<String, Object?> map) {
    return DailyBudget(
      budgetDate: map['budget_date'] as String,
      limitCentavos: map['limit_centavos'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
