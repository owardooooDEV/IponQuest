import '../../core/utils/currency_formatter.dart';

class SavingsGoal {
  const SavingsGoal({
    this.id,
    required this.name,
    required this.targetAmountCentavos,
    required this.targetDate,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final int targetAmountCentavos;

  /// ISO-8601 local date string `YYYY-MM-DD`.
  final String targetDate;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  DateTime get targetDateTime => CurrencyFormatter.fromDateKey(targetDate);

  /// Progress clamped to [0.0, 1.0].
  double progressRatio(int currentSavedCentavos) {
    if (targetAmountCentavos <= 0) return 0;
    final effective = currentSavedCentavos < 0 ? 0 : currentSavedCentavos;
    return (effective / targetAmountCentavos).clamp(0.0, 1.0);
  }

  /// Remaining amount needed in centavos (never negative).
  int remainingCentavos(int currentSavedCentavos) {
    final effective = currentSavedCentavos < 0 ? 0 : currentSavedCentavos;
    final diff = targetAmountCentavos - effective;
    return diff > 0 ? diff : 0;
  }

  /// Whole days remaining from [now] until [targetDate]. Can be negative if past due.
  int daysRemaining({DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    return targetDateTime.difference(today).inDays;
  }

  /// Suggested daily savings in centavos to hit the goal by [targetDate].
  /// Returns null if goal is already reached or target date is in the past.
  int? dailyPaceCentavos(int currentSavedCentavos, {DateTime? now}) {
    final remaining = remainingCentavos(currentSavedCentavos);
    if (remaining == 0) return 0;
    final days = daysRemaining(now: now);
    if (days <= 0) return null;
    return (remaining / days).ceil();
  }

  SavingsGoal copyWith({
    int? id,
    String? name,
    int? targetAmountCentavos,
    String? targetDate,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmountCentavos: targetAmountCentavos ?? this.targetAmountCentavos,
      targetDate: targetDate ?? this.targetDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'target_amount_centavos': targetAmountCentavos,
      'target_date': targetDate,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory SavingsGoal.fromMap(Map<String, Object?> map) {
    return SavingsGoal(
      id: map['id'] as int?,
      name: map['name'] as String,
      targetAmountCentavos: map['target_amount_centavos'] as int,
      targetDate: map['target_date'] as String,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
