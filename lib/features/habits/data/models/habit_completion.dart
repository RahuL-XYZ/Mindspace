import 'package:hive/hive.dart';

/// Daily completion record for a [Habit].
class HabitCompletion {
  HabitCompletion({
    required this.id,
    required this.habitId,
    required this.date,
    required this.isCompleted,
  });

  final String id;
  final String habitId;
  final DateTime date;
  final bool isCompleted;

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
    );
  }

  @override
  void write(BinaryWriter writer, HabitCompletion obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.habitId)
      ..writeByte(2)
      ..write(obj.date)
      ..writeByte(3)
      ..write(obj.isCompleted);
  }
}
