import 'money_entry.dart';

enum DraftStatus {
  pending('pending'),
  confirmed('confirmed'),
  discarded('discarded');

  const DraftStatus(this.dbValue);
  final String dbValue;

  static DraftStatus fromDb(String value) {
    return DraftStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => DraftStatus.pending,
    );
  }
}

class NotificationDraft {
  const NotificationDraft({
    this.id,
    required this.dedupeKey,
    required this.type,
    required this.amountCentavos,
    this.suggestedCategory = EntryCategory.others,
    this.suggestedCustomCategory,
    this.counterparty,
    this.rawTitle,
    required this.rawText,
    required this.entryDate,
    required this.capturedAt,
    this.status = DraftStatus.pending,
  });

  final int? id;
  final String dedupeKey;
  final EntryType type;
  final int amountCentavos;
  final EntryCategory suggestedCategory;
  final String? suggestedCustomCategory;
  final String? counterparty;
  final String? rawTitle;
  final String rawText;
  final String entryDate;
  final DateTime capturedAt;
  final DraftStatus status;

  String get displayLabel {
    if (counterparty != null && counterparty!.trim().isNotEmpty) {
      return counterparty!.trim();
    }
    if (suggestedCustomCategory != null &&
        suggestedCustomCategory!.trim().isNotEmpty) {
      return suggestedCustomCategory!.trim();
    }
    return type == EntryType.income ? 'GCash Received' : 'GCash Payment';
  }

  NotificationDraft copyWith({
    int? id,
    String? dedupeKey,
    EntryType? type,
    int? amountCentavos,
    EntryCategory? suggestedCategory,
    String? suggestedCustomCategory,
    String? counterparty,
    String? rawTitle,
    String? rawText,
    String? entryDate,
    DateTime? capturedAt,
    DraftStatus? status,
  }) {
    return NotificationDraft(
      id: id ?? this.id,
      dedupeKey: dedupeKey ?? this.dedupeKey,
      type: type ?? this.type,
      amountCentavos: amountCentavos ?? this.amountCentavos,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
      suggestedCustomCategory:
          suggestedCustomCategory ?? this.suggestedCustomCategory,
      counterparty: counterparty ?? this.counterparty,
      rawTitle: rawTitle ?? this.rawTitle,
      rawText: rawText ?? this.rawText,
      entryDate: entryDate ?? this.entryDate,
      capturedAt: capturedAt ?? this.capturedAt,
      status: status ?? this.status,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'dedupe_key': dedupeKey,
      'type': type.dbValue,
      'amount_centavos': amountCentavos,
      'suggested_category': suggestedCategory.dbValue,
      'suggested_custom_category': suggestedCustomCategory,
      'counterparty': counterparty,
      'raw_title': rawTitle,
      'raw_text': rawText,
      'entry_date': entryDate,
      'captured_at': capturedAt.toIso8601String(),
      'status': status.dbValue,
    };
  }

  factory NotificationDraft.fromMap(Map<String, Object?> map) {
    return NotificationDraft(
      id: map['id'] as int?,
      dedupeKey: map['dedupe_key'] as String,
      type: EntryType.fromDb(map['type'] as String),
      amountCentavos: map['amount_centavos'] as int,
      suggestedCategory:
          EntryCategory.fromDb(map['suggested_category'] as String? ?? 'others'),
      suggestedCustomCategory: map['suggested_custom_category'] as String?,
      counterparty: map['counterparty'] as String?,
      rawTitle: map['raw_title'] as String?,
      rawText: map['raw_text'] as String,
      entryDate: map['entry_date'] as String,
      capturedAt: DateTime.parse(map['captured_at'] as String),
      status: DraftStatus.fromDb(map['status'] as String? ?? 'pending'),
    );
  }
}
