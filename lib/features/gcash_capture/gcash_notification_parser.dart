import '../../core/utils/currency_formatter.dart';
import '../../data/models/money_entry.dart';
import '../../data/models/notification_draft.dart';

/// Pure on-device parser for official GCash Android notifications.
/// Strictly ignores non-GCash packages and unrecognized/promo/OTP messages.
class GCashNotificationParser {
  static const gcashPackageName = 'com.globe.gcash.android';

  static final RegExp _amountRegex = RegExp(
    r'(?:₱|PHP|Php|P)\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)',
  );

  static final RegExp _refRegex = RegExp(
    r'(?:ref(?:erence)?\s*(?:no\.?|number|#)?[:\s]+)([A-Za-z0-9\-]{5,})',
    caseSensitive: false,
  );

  static final RegExp _expenseRegex = RegExp(
    r'\b(you\s+have\s+paid|you\s+paid|you\s+have\s+sent|you\s+sent|payment\s+of|you\s+have\s+successfully\s+bought|successfully\s+paid|successfully\s+sent)\b',
    caseSensitive: false,
  );

  static final RegExp _incomeRegex = RegExp(
    r'\b(you\s+have\s+received|you\s+received|received\s+(?:₱|php|p)\s*[0-9])\b',
    caseSensitive: false,
  );

  static final RegExp _ignoreRegex = RegExp(
    r'\b(otp|authentication\s+code|verification\s+code|cashback|promo|win\s+up\s+to|voucher|raffle|discount\s+code)\b',
    caseSensitive: false,
  );

  static final RegExp _counterpartyRegex = RegExp(
    r'\b(?:to|at|from)\s+([A-Za-z0-9&\.\-\s]{2,40}?)(?=\s*(?:\.|,|!|\bwith\b|\bon\b|\bref\b|\breference\b|\busing\b|\bvia\b|\bhas\b|\bwas\b|$))',
    caseSensitive: false,
  );

  static const _foodKeywords = [
    'jollibee',
    'mcdo',
    'mcdonald',
    'kfc',
    'starbucks',
    'grabfood',
    'foodpanda',
    'mang inasal',
    'chowking',
    'greenwich',
    '7-eleven',
    '7 eleven',
    'coffee',
    'cafe',
    'bakery',
    'pizza',
    'burger',
    'milk tea',
  ];

  static const _transportKeywords = [
    'grab',
    'angkas',
    'joyride',
    'move it',
    'beep',
    'lrt',
    'mrt',
    'autosweep',
    'easytrip',
    'petron',
    'shell',
    'caltex',
    'taxi',
  ];

  /// Parses a raw notification into a [NotificationDraft], or returns `null`
  /// if it is not from GCash or does not match a recognized transaction format.
  static NotificationDraft? parse({
    required String packageName,
    String? title,
    required String text,
    DateTime? receivedAt,
  }) {
    if (packageName.trim() != gcashPackageName) return null;

    final cleanedText = text.trim();
    if (cleanedText.isEmpty) return null;

    final combined = title != null && title.trim().isNotEmpty
        ? '${title.trim()} $cleanedText'
        : cleanedText;

    // Ignore OTPs, promos, and marketing notifications
    if (_ignoreRegex.hasMatch(combined)) return null;

    EntryType? type;
    if (_incomeRegex.hasMatch(combined)) {
      type = EntryType.income;
    } else if (_expenseRegex.hasMatch(combined)) {
      type = EntryType.expense;
    } else {
      return null;
    }

    final amountMatch = _amountRegex.firstMatch(cleanedText) ??
        _amountRegex.firstMatch(combined);
    if (amountMatch == null) return null;

    final amountCentavos =
        CurrencyFormatter.parsePesosToCentavos(amountMatch.group(1) ?? '');
    if (amountCentavos == null || amountCentavos <= 0) return null;

    final counterpartyMatch = _counterpartyRegex.firstMatch(cleanedText);
    final counterparty = _cleanCounterparty(counterpartyMatch?.group(1));

    final refMatch = _refRegex.firstMatch(combined);
    final refNo = refMatch?.group(1)?.trim().toLowerCase();

    final timestamp = receivedAt ?? DateTime.now();
    final dedupeKey = _buildDedupeKey(
      type: type,
      amountCentavos: amountCentavos,
      counterparty: counterparty,
      refNo: refNo,
      timestamp: timestamp,
    );

    final suggested = _suggestCategory(type, counterparty, cleanedText);

    return NotificationDraft(
      dedupeKey: dedupeKey,
      type: type,
      amountCentavos: amountCentavos,
      suggestedCategory: suggested.category,
      suggestedCustomCategory: suggested.customLabel,
      counterparty: counterparty,
      rawTitle: title?.trim().isEmpty ?? true ? null : title!.trim(),
      rawText: cleanedText,
      entryDate: CurrencyFormatter.toDateKey(timestamp),
      capturedAt: timestamp,
    );
  }

  static String? _cleanCounterparty(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (trimmed.length < 2) return null;
    // Ignore generic stop words like "your" or "GCash"
    final lower = trimmed.toLowerCase();
    if (lower == 'your gcash' || lower == 'gcash' || lower == 'your account') {
      return null;
    }
    return trimmed;
  }

  static String _buildDedupeKey({
    required EntryType type,
    required int amountCentavos,
    required String? counterparty,
    required String? refNo,
    required DateTime timestamp,
  }) {
    if (refNo != null && refNo.isNotEmpty) {
      return 'gcash|ref|$refNo';
    }
    final normalizedParty =
        (counterparty ?? 'unknown').toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final minuteBucket =
        '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')}-${timestamp.hour.toString().padLeft(2, '0')}-${timestamp.minute.toString().padLeft(2, '0')}';
    return 'gcash|${type.dbValue}|$amountCentavos|$normalizedParty|$minuteBucket';
  }

  static ({EntryCategory category, String? customLabel}) _suggestCategory(
    EntryType type,
    String? counterparty,
    String text,
  ) {
    if (type == EntryType.income) {
      return (
        category: EntryCategory.others,
        customLabel: counterparty ?? 'GCash Received',
      );
    }

    final haystack = '${counterparty ?? ''} $text'.toLowerCase();
    // Check food before transport so "GrabFood" matches Food rather than Grab
    for (final keyword in _foodKeywords) {
      if (haystack.contains(keyword)) {
        return (category: EntryCategory.food, customLabel: null);
      }
    }
    for (final keyword in _transportKeywords) {
      if (haystack.contains(keyword)) {
        return (category: EntryCategory.transport, customLabel: null);
      }
    }
    return (
      category: EntryCategory.others,
      customLabel: counterparty ?? 'GCash Payment',
    );
  }
}
