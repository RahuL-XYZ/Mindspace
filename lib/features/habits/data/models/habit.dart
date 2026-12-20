import 'package:hive/hive.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../day/data/life_category.dart';
import 'habit_schedule.dart';

/// Persistent wellness habit definition.
class Habit {
  Habit({
    required this.id,
    required this.name,
    this.isActive = true,
    required this.createdAt,
    this.schedules = const [],
    this.description = '',
    this.notes = '',
    this.iconIndex = 0,
    this.colorIndex = 0,
    this.reminderMinute,
  });

  final String id;
  final String name;
  final bool isActive;
  final DateTime createdAt;
  final List<HabitSchedule> schedules;
  final String description;
  final String notes;
  final int iconIndex;
  final int colorIndex;
  final int? reminderMinute;

  HabitSchedule scheduleOn(String day) {
    for (final schedule in schedules.reversed) {
      if (schedule.effectiveDay.compareTo(day) <= 0) return schedule;
    }
    final category = switch (id) {
      'default_habit_1' || 'default_habit_2' => LifeCategory.mental,
      'default_habit_4' => LifeCategory.digital,
      _ => LifeCategory.physical,
    };
    return HabitSchedule(
      effectiveDay: '',
      startDay: AppDateUtils.dayKey(createdAt),
      category: category,
      status: isActive ? HabitStatus.active : HabitStatus.paused,
    );
  }

  Habit copyWith({
    String? id,
    String? name,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      schedules: schedules,
      description: description,
      notes: notes,
      iconIndex: iconIndex,
      colorIndex: colorIndex,
      reminderMinute: reminderMinute,
    );
  }
}

/// Explicit Hive TypeAdapter for [Habit] (typeId: 3).
class HabitAdapter extends TypeAdapter<Habit> {
  @override
  final int typeId = 3;

  @override
  Habit read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Habit(
      id: fields[0] as String,
      name: fields[1] as String,
      isActive: fields[2] as bool? ?? true,
      createdAt: fields[3] as DateTime,
      schedules: (fields[4] as List? ?? const [])
          .map((value) => HabitSchedule.fromMap(value as Map))
          .toList(),
      description: fields[5] as String? ?? '',
      notes: fields[6] as String? ?? '',
      iconIndex: fields[7] as int? ?? 0,
      colorIndex: fields[8] as int? ?? 0,
      reminderMinute: fields[9] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, Habit obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.isActive)
      ..writeByte(3)
      ..write(obj.createdAt)
      ..writeByte(4)
      ..write(obj.schedules.map((schedule) => schedule.toMap()).toList())
      ..writeByte(5)
      ..write(obj.description)
      ..writeByte(6)
      ..write(obj.notes)
      ..writeByte(7)
      ..write(obj.iconIndex)
      ..writeByte(8)
      ..write(obj.colorIndex)
      ..writeByte(9)
      ..write(obj.reminderMinute);
  }
}
