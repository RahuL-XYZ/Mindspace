import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

/// Result returned after validating and importing a versioned JSON backup.
@immutable
class RestoreResult {
  const RestoreResult({
    required this.restoredCount,
    required this.skippedCount,
    required this.schemaVersion,
  });

  final int restoredCount;
  final int skippedCount;
  final int schemaVersion;
}

/// Versioned JSON backup/restore and RFC-4180 CSV export for local-only Life OS boxes.
///
/// Uses stable record keys so re-importing the same backup is idempotent.
/// Rejects unknown schema versions without modifying existing data.
class ExportBackupService {
  static const int currentSchemaVersion = 1;
  static const _dateMarker = '__mindspace_datetime__';

  /// Exports a map of `{boxName: box}` into a versioned JSON string.
  String exportJson(Map<String, Box<Map>> boxes, {DateTime? exportedAt}) {
    final stores = <String, Map<String, dynamic>>{};
    for (final entry in boxes.entries) {
      final boxData = <String, dynamic>{};
      for (final key in entry.value.keys) {
        final raw = entry.value.get(key);
        if (raw != null && key is String) {
          boxData[key] = _encodeValue(raw);
        }
      }
      stores[entry.key] = boxData;
    }
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'mindspace',
      'schemaVersion': currentSchemaVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'stores': stores,
    });
  }

  /// Validates and restores a versioned JSON backup idempotently.
  ///
  /// When [overwriteExisting] is false, existing keys are skipped (safe merge).
  Future<RestoreResult> restoreJson(
    String jsonText,
    Map<String, Box<Map>> targetBoxes, {
    bool overwriteExisting = false,
  }) async {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }
    final version = decoded['schemaVersion'];
    if (version is! int || version != currentSchemaVersion) {
      throw FormatException(
        'Unsupported backup schemaVersion: $version. Expected $currentSchemaVersion.',
      );
    }
    final stores = decoded['stores'];
    if (stores is! Map<String, dynamic>) {
      throw const FormatException('Backup is missing the "stores" object.');
    }

    var restored = 0;
    var skipped = 0;
    for (final storeEntry in stores.entries) {
      final box = targetBoxes[storeEntry.key];
      final records = storeEntry.value;
      if (box == null || records is! Map<String, dynamic>) {
        skipped++;
        continue;
      }
      for (final rec in records.entries) {
        if (!overwriteExisting && box.containsKey(rec.key)) {
          skipped++;
          continue;
        }
        final value = _decodeValue(rec.value);
        if (value is! Map) {
          skipped++;
          continue;
        }
        await box.put(rec.key, value);
        restored++;
      }
    }
    return RestoreResult(
      restoredCount: restored,
      skippedCount: skipped,
      schemaVersion: version,
    );
  }

  /// Encodes rows into RFC-4180 compliant CSV with formula-injection neutralization.
  static String encodeCsv(List<String> headers, List<List<Object?>> rows) {
    final buffer = StringBuffer();
    buffer.writeln(headers.map(_escapeCsvCell).join(','));
    for (final row in rows) {
      buffer.writeln(row.map((v) => _escapeCsvCell(v?.toString() ?? '')).join(','));
    }
    return buffer.toString();
  }

  static String _escapeCsvCell(String value) {
    // Neutralize leading spreadsheet formula characters for safety.
    final safe =
        RegExp(r'^[=+\-@\t\r]').hasMatch(value) ? "'$value" : value;
    if (safe.contains(',') || safe.contains('"') || safe.contains('\n')) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }

  static dynamic _encodeValue(dynamic value) {
    if (value is DateTime) {
      return {_dateMarker: value.toIso8601String()};
    }
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), _encodeValue(v)));
    }
    if (value is List) {
      return value.map(_encodeValue).toList();
    }
    return value;
  }

  static dynamic _decodeValue(dynamic value) {
    if (value is Map) {
      if (value.length == 1 && value.containsKey(_dateMarker)) {
        final iso = value[_dateMarker];
        if (iso is String) return DateTime.parse(iso);
      }
      return value.map((k, v) => MapEntry(k.toString(), _decodeValue(v)));
    }
    if (value is List) {
      return value.map(_decodeValue).toList();
    }
    return value;
  }
}
