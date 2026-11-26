import 'package:hive/hive.dart';

/// Persistent sleep log record.
class SleepEntry {
  SleepEntry({
    required this.id,
    required this.sleepTime,
    required this.wakeTime,
    required this.duration,
    required this.quality,
    required this.date,
  });

  final String id;
  final DateTime sleepTime;
  final DateTime wakeTime;

  /// Sleep duration in hours.
  final double duration;

  /// Self-rated sleep quality from 1 to 5.
  final int quality;

  /// Calendar date for the sleep record (normalized to midnight).
  final DateTime date;

  static double calculateDurationHours(DateTime sleepTime, DateTime wakeTime) {
    var diff = wakeTime.difference(sleepTime);
    if (diff.isNegative) {
      diff += const Duration(days: 1);
    }
    return double.parse((diff.inMinutes / 60.0).toStringAsFixed(1));
  }

  SleepEntry copyWith({
    String? id,
    DateTime? sleepTime,
    DateTime? wakeTime,
    double? duration,
    int? quality,
    DateTime? date,
  }) {
    return SleepEntry(
      id: id ?? this.id,
      sleepTime: sleepTime ?? this.sleepTime,
      wakeTime: wakeTime ?? this.wakeTime,
      duration: duration ?? this.duration,
      quality: quality ?? this.quality,
      date: date ?? this.date,
    );
  }
}

/// Explicit Hive TypeAdapter for [SleepEntry] (typeId: 5).
class SleepEntryAdapter extends TypeAdapter<SleepEntry> {
  @override
  final int typeId = 5;

  @override
  SleepEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SleepEntry(
      id: fields[0] as String,
      sleepTime: fields[1] as DateTime,
      wakeTime: fields[2] as DateTime,
      duration: (fields[3] as num).toDouble(),
      quality: fields[4] as int,
      date: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, SleepEntry obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.sleepTime)
      ..writeByte(2)
      ..write(obj.wakeTime)
      ..writeByte(3)
      ..write(obj.duration)
      ..writeByte(4)
      ..write(obj.quality)
      ..writeByte(5)
      ..write(obj.date);
  }
}
