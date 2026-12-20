import 'package:hive/hive.dart';

enum HabitDayOverride { skipped, rest, cleared }

/// Daily completion record for a [Habit].
class HabitCompletion {
  HabitCompletion({
    required this.id,
    required this.habitId,
    required this.date,
    required this.isCompleted,
    this.value,
    this.dayOverride,
  });

  final String id;
  final String habitId;
  final DateTime date;
  final bool isCompleted;
  final double? value;
  final HabitDayOverride? dayOverride;

  HabitCompletion copyWith({
    String? id,
    String? habitId,
    DateTime? date,
    bool? isCompleted,
  }) {
    return HabitCompletion(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      isCompleted: isCompleted ?? this.isCompleted,
      value: value,
      dayOverride: dayOverride,
    );
  }
}

/// Explicit Hive TypeAdapter for [HabitCompletion] (typeId: 4).
class HabitCompletionAdapter extends TypeAdapter<HabitCompletion> {
  @override
  final int typeId = 4;

  @override
  HabitCompletion read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HabitCompletion(
      id: fields[0] as String,
      habitId: fields[1] as String,
      date: fields[2] as DateTime,
      isCompleted: fields[3] as bool? ?? false,
      value: (fields[4] as num?)?.toDouble(),
      dayOverride: fields[5] == null
          ? null
          : HabitDayOverride.values.byName(fields[5] as String),
    );
  }

  @override
  void write(BinaryWriter writer, HabitCompletion obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.habitId)
      ..writeByte(2)
      ..write(obj.date)
      ..writeByte(3)
      ..write(obj.isCompleted)
      ..writeByte(4)
      ..write(obj.value)
      ..writeByte(5)
      ..write(obj.dayOverride?.name);
  }
}
