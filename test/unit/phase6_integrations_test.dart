import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/integrations/data/export_backup_service.dart';
import 'package:mindspace/features/integrations/data/integration_contracts.dart';

void main() {
  late Directory tempDir;
  late Box<Map> wellnessBox;
  final service = ExportBackupService();

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p6_');
    Hive.init(tempDir.path);
    wellnessBox = await Hive.openBox<Map>(HiveDatabase.wellnessBoxName);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('exportJson and restoreJson round-trip DateTime and are idempotent', () async {
    final recordedAt = DateTime.utc(2026, 12, 20, 8, 30);
    await wellnessBox.put('meal:m1', {
      'version': 1,
      'id': 'm1',
      'name': 'Oats',
      'recordedAt': recordedAt,
    });

    final backup = service.exportJson(
      {HiveDatabase.wellnessBoxName: wellnessBox},
      exportedAt: recordedAt,
    );

    // Clear and restore into empty box.
    await wellnessBox.clear();
    final first = await service.restoreJson(backup, {
      HiveDatabase.wellnessBoxName: wellnessBox,
    });
    expect(first.restoredCount, 1);
    expect(first.skippedCount, 0);
    expect(wellnessBox.get('meal:m1')!['recordedAt'], recordedAt);

    // Replay same backup: idempotent skip.
    final second = await service.restoreJson(backup, {
      HiveDatabase.wellnessBoxName: wellnessBox,
    });
    expect(second.restoredCount, 0);
    expect(second.skippedCount, 1);
  });

  test('restoreJson rejects unknown schema version without touching existing data', () async {
    await wellnessBox.put('keep', {'version': 1});
    final bad = jsonEncode({'schemaVersion': 99, 'stores': {}});
    await expectLater(
      service.restoreJson(bad, {HiveDatabase.wellnessBoxName: wellnessBox}),
      throwsFormatException,
    );
    expect(wellnessBox.containsKey('keep'), isTrue);
  });

  test('encodeCsv quotes commas and neutralizes formula prefixes', () {
    final csv = ExportBackupService.encodeCsv(
      ['title', 'note'],
      [
        ['Coffee, latte', '=SUM(A1:A2)'],
      ],
    );
    expect(csv, contains('"Coffee, latte"'));
    expect(csv, contains("'=SUM(A1:A2)"));
  });

  test('unavailable integrations and quiet hours behave safely', () async {
    const health = UnavailableHealthIntegration();
    expect(await health.isAvailable(), isFalse);
    expect(await health.requestPermission(), isFalse);
    expect(await health.fetchStepsForDay('2026-12-20'), isNull);

    const usage = UnavailableUsageStatsIntegration();
    expect(await usage.isAvailable(), isFalse);
    expect(await usage.fetchScreenTimeMinutes('2026-12-20'), isNull);

    const quiet = NotificationPrivacySettings(
      quietHoursEnabled: true,
      quietStartHour: 22,
      quietEndHour: 7,
    );
    expect(quiet.isQuietAtHour(23), isTrue);
    expect(quiet.isQuietAtHour(6), isTrue);
    expect(quiet.isQuietAtHour(12), isFalse);

    const snap = HomeWidgetSnapshot(
      dayKey: '2026-12-20',
      habitsCompleted: 3,
      habitsEligible: 5,
      waterMl: 1500,
    );
    final decoded = jsonDecode(snap.toJson()) as Map<String, dynamic>;
    expect(decoded['habitsCompleted'], 3);
    expect(decoded['waterMl'], 1500);
  });
}
