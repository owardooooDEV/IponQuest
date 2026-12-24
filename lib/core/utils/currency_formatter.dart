import 'package:intl/intl.dart';

/// Formatting helpers for Philippine Pesos (₱) and ISO date keys.
class CurrencyFormatter {
  static final NumberFormat _wholeFormat = NumberFormat('#,##0', 'en_PH');
  static final NumberFormat _decimalFormat = NumberFormat('#,##0.00', 'en_PH');
  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _shortDateFormat = DateFormat('MMM d');
  static final DateFormat _fullDateFormat = DateFormat('MMM d, yyyy');
  static final DateFormat _headerDateFormat = DateFormat('EEE, MMM d');

  /// Converts a user-entered peso string (e.g. "125.50" or "1,250") to centavos.
  /// Returns null if invalid or <= 0.
  static int? parsePesosToCentavos(String raw) {
    final cleaned = raw.replaceAll(',', '').replaceAll('₱', '').trim();
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || value.isNaN || value.isInfinite) return null;
    final centavos = (value * 100).round();
    return centavos > 0 ? centavos : null;
  }

  /// Formats integer centavos as Philippine Pesos with commas and 2 decimals
  /// (e.g. `₱1,500.00`, `+₱500.00`, `−₱120.00`).
  static String formatCentavos(
    int centavos, {
    bool showSign = false,
    bool alwaysShowDecimals = true,
  }) {
    final isNegative = centavos < 0;
    final absCentavos = centavos.abs();
    final pesos = absCentavos / 100.0;
    final hasDecimals = absCentavos % 100 != 0;

    final formattedNumber = (alwaysShowDecimals || hasDecimals)
        ? _decimalFormat.format(pesos)
        : _wholeFormat.format(pesos);

    if (isNegative) {
      return '−₱$formattedNumber';
    }
    if (showSign && centavos > 0) {
      return '+₱$formattedNumber';
    }
    return '₱$formattedNumber';
  }

  /// Formats a raw typed numeric string (e.g. "1500" or "1500.5") into a
  /// live active part (`₱1,500`) and subtle trailing decimal placeholder (`.00`)
  /// so the amount input always shows `₱#,##0.00` cleanly while typing.
  static ({String typed, String trailingZeros}) formatLiveAmountInput(
    String raw,
  ) {
    if (raw.isEmpty) {
      return (typed: '₱0', trailingZeros: '.00');
    }
    final dotIndex = raw.indexOf('.');
    if (dotIndex == -1) {
      final wholeInt = int.tryParse(raw) ?? 0;
      return (
        typed: '₱${_wholeFormat.format(wholeInt)}',
        trailingZeros: '.00',
      );
    }
    final wholeStr = raw.substring(0, dotIndex);
    final decStr = raw.substring(dotIndex + 1);
    final wholeInt = int.tryParse(wholeStr.isEmpty ? '0' : wholeStr) ?? 0;
    final formattedWhole = _wholeFormat.format(wholeInt);
    if (decStr.isEmpty) {
      return (typed: '₱$formattedWhole.', trailingZeros: '00');
    }
    if (decStr.length == 1) {
      return (typed: '₱$formattedWhole.$decStr', trailingZeros: '0');
    }
    return (
      typed: '₱$formattedWhole.${decStr.substring(0, 2)}',
      trailingZeros: '',
    );
  }

  /// Splits centavos into whole peso display (e.g. `₱1,380` or `−₱120`)
  /// and decimal suffix (e.g. `.00` or `.50`) for hero typography.
  static ({String whole, String decimals}) splitHeroParts(int centavos) {
    final isNegative = centavos < 0;
    final absCentavos = centavos.abs();
    final wholePesos = absCentavos ~/ 100;
    final remCentavos = absCentavos % 100;
    final prefix = isNegative ? '−₱' : '₱';
    return (
      whole: '$prefix${_wholeFormat.format(wholePesos)}',
      decimals: '.${remCentavos.toString().padLeft(2, '0')}',
    );
  }

  /// Formats centavos as plain editable string without currency symbol.
  static String formatEditable(int centavos) {
    final absCentavos = centavos.abs();
    if (absCentavos % 100 == 0) {
      return (absCentavos ~/ 100).toString();
    }
    return (absCentavos / 100.0).toStringAsFixed(2);
  }

  /// Returns ISO-8601 local date string `YYYY-MM-DD`.
  static String toDateKey(DateTime date) => _isoDateFormat.format(date);

  /// Parses `YYYY-MM-DD` into a local DateTime (midnight).
  static DateTime fromDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return DateTime.now();
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Friendly label for grouped Daily Log headers: Today, Yesterday, Dec 22, or Dec 22, 2025.
  static String friendlyDateLabel(String dateKey, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final target = fromDateKey(dateKey);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    if (target.year == today.year) {
      return _shortDateFormat.format(target);
    }
    return _fullDateFormat.format(target);
  }

  static String formatHeaderDate(DateTime date) =>
      _headerDateFormat.format(date);

  static String formatFullDate(DateTime date) => _fullDateFormat.format(date);
}
