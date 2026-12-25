import 'package:flutter_test/flutter_test.dart';
import 'package:iponquest/data/database/app_database.dart';
import 'package:iponquest/data/models/money_entry.dart';
import 'package:iponquest/data/repositories/finance_repository.dart';
import 'package:iponquest/features/gcash_capture/gcash_notification_parser.dart';
import 'package:iponquest/state/finance_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('GCashNotificationParser', () {
    const gcashPkg = GCashNotificationParser.gcashPackageName;
    final sampleTime = DateTime(2026, 12, 25, 14, 30);

    test('parses GCash payment notification as Expense with Food hint', () {
      final draft = GCashNotificationParser.parse(
        packageName: gcashPkg,
        title: 'GCash',
        text: 'You have paid ₱150.00 to Jollibee Ayala. Ref No. 901234567.',
        receivedAt: sampleTime,
      );

      expect(draft, isNotNull);
      expect(draft!.type, EntryType.expense);
      expect(draft.amountCentavos, 15000);
      expect(draft.counterparty, 'Jollibee Ayala');
      expect(draft.suggestedCategory, EntryCategory.food);
      expect(draft.dedupeKey, 'gcash|ref|901234567');
    });

    test('parses GCash received notification as Income with comma amount', () {
      final draft = GCashNotificationParser.parse(
        packageName: gcashPkg,
        title: 'GCash',
        text: 'You have received PHP 1,500.50 from Maria Santos.',
        receivedAt: sampleTime,
      );

      expect(draft, isNotNull);
      expect(draft!.type, EntryType.income);
      expect(draft.amountCentavos, 150050);
      expect(draft.counterparty, 'Maria Santos');
      expect(draft.entryDate, '2026-12-25');
    });

    test('parses GCash send money and suggests Transport for Grab', () {
      final draft = GCashNotificationParser.parse(
        packageName: gcashPkg,
        text: 'You have sent ₱220.00 to Grab PH.',
        receivedAt: sampleTime,
      );

      expect(draft, isNotNull);
      expect(draft!.type, EntryType.expense);
      expect(draft.amountCentavos, 22000);
      expect(draft.suggestedCategory, EntryCategory.transport);
    });

    test('ignores notifications from non-GCash packages', () {
      final draft = GCashNotificationParser.parse(
        packageName: 'com.facebook.orca',
        text: 'You have paid ₱150.00 to Jollibee.',
        receivedAt: sampleTime,
      );
      expect(draft, isNull);
    });

    test('ignores OTPs, promos, and unrecognized formats', () {
      expect(
        GCashNotificationParser.parse(
          packageName: gcashPkg,
          text: 'Your authentication code is 482910. Never share your OTP.',
          receivedAt: sampleTime,
        ),
        isNull,
      );
      expect(
        GCashNotificationParser.parse(
          packageName: gcashPkg,
          text: 'Get ₱100.00 cashback promo when you pay bills today!',
          receivedAt: sampleTime,
        ),
        isNull,
      );
      expect(
        GCashNotificationParser.parse(
          packageName: gcashPkg,
          text: 'Welcome back to GCash! Check your latest offers.',
          receivedAt: sampleTime,
        ),
        isNull,
      );
    });
  });

  group('Draft deduplication & confirmation in SQLite', () {
    late AppDatabase appDb;
    late FinanceProvider provider;

    setUp(() async {
      appDb = AppDatabase(
        databasePathOverride: inMemoryDatabasePath,
        databaseFactoryOverride: databaseFactoryFfi,
      );
      provider = FinanceProvider(FinanceRepository(appDb));
      await provider.loadAll();
    });

    tearDown(() async {
      await appDb.close();
    });

    test('prevents duplicate drafts even after confirm or discard', () async {
      final time = DateTime(2026, 12, 25, 16, 0);
      final draft = GCashNotificationParser.parse(
        packageName: GCashNotificationParser.gcashPackageName,
        text: 'You have paid ₱150.00 to 7-Eleven. Ref No. ABC12345.',
        receivedAt: time,
      )!;

      // First ingest succeeds
      expect(await provider.ingestDraft(draft), isTrue);
      expect(provider.pendingDrafts.length, 1);

      // Duplicate ingest is ignored
      expect(await provider.ingestDraft(draft), isFalse);
      expect(provider.pendingDrafts.length, 1);

      // Confirm draft -> creates GCash expense entry & clears pending draft
      await provider.confirmDraft(provider.pendingDrafts.first);
      expect(provider.pendingDrafts, isEmpty);
      expect(provider.entries.length, 1);
      expect(provider.entries.first.paymentMethod, PaymentMethod.gcash);
      expect(provider.gcashBalanceCentavos, -15000);

      // Re-posting the exact same notification after confirmation is still ignored
      expect(await provider.ingestDraft(draft), isFalse);
      expect(provider.pendingDrafts, isEmpty);
    });

    test('discarded draft does not create entry and stays deduplicated',
        () async {
      final draft = GCashNotificationParser.parse(
        packageName: GCashNotificationParser.gcashPackageName,
        text: 'You have received ₱500.00 from Alex Cruz.',
        receivedAt: DateTime(2026, 12, 25, 17, 15),
      )!;

      expect(await provider.ingestDraft(draft), isTrue);
      await provider.discardDraft(provider.pendingDrafts.first.id!);

      expect(provider.pendingDrafts, isEmpty);
      expect(provider.entries, isEmpty);
      expect(await provider.ingestDraft(draft), isFalse);
    });
  });
}
