import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../state/finance_provider.dart';
import 'gcash_notification_parser.dart';

/// Platform bridge for optional Android-only GCash notification capture.
/// Safely returns unsupported/no-op on iOS and Web.
class GCashCaptureService {
  static const _channel = MethodChannel(
    'com.iponquest.iponquest/gcash_capture',
  );

  /// Only visible and active on Android. Hidden on iOS and Web/PWA.
  static bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> isNotificationAccessGranted() async {
    if (!isSupportedPlatform) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('isNotificationAccessGranted');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> isCaptureEnabled() async {
    if (!isSupportedPlatform) return false;
    try {
      final result = await _channel.invokeMethod<bool>('isCaptureEnabled');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> setCaptureEnabled(bool enabled) async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<bool>(
        'setCaptureEnabled',
        {'enabled': enabled},
      );
    } on PlatformException {
      // Ignore safely if channel unavailable
    } on MissingPluginException {
      // Ignore safely in unit/widget tests
    }
  }

  static Future<void> openNotificationAccessSettings() async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<bool>('openNotificationAccessSettings');
    } on PlatformException {
      // Ignore safely
    } on MissingPluginException {
      // Ignore safely
    }
  }

  /// Drains any buffered raw GCash notifications from Android SharedPreferences,
  /// parses them strictly on-device, and saves valid non-duplicate drafts.
  static Future<int> syncCapturedDrafts(FinanceProvider provider) async {
    if (!isSupportedPlatform) return 0;
    try {
      final rawList = await _channel.invokeMethod<List<dynamic>>(
        'drainCapturedNotifications',
      );
      if (rawList == null || rawList.isEmpty) return 0;

      int addedCount = 0;
      for (final item in rawList) {
        if (item is! Map) continue;
        final packageName = (item['packageName'] as String?) ?? '';
        final title = item['title'] as String?;
        final text = (item['text'] as String?) ?? '';
        final postTimeMs = (item['postTime'] as num?)?.toInt() ?? 0;
        final receivedAt = postTimeMs > 0
            ? DateTime.fromMillisecondsSinceEpoch(postTimeMs)
            : DateTime.now();

        final draft = GCashNotificationParser.parse(
          packageName: packageName,
          title: title,
          text: text,
          receivedAt: receivedAt,
        );
        if (draft == null) continue;

        final inserted = await provider.ingestDraft(draft);
        if (inserted) addedCount++;
      }
      return addedCount;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }
}
