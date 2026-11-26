import 'package:hive/hive.dart';

/// Daily reflection journal entry with guided prompts.
class JournalEntry {
  JournalEntry({
    required this.id,
    required this.content,
    this.gratitude,
    this.highlights,
    this.challenges,
    this.lessons,
    this.bothering,
    this.tomorrow,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String content;
  final String? gratitude;
  final String? highlights;
  final String? challenges;
  final String? lessons;
  final String? bothering;
  final String? tomorrow;
  final DateTime createdAt;
  final DateTime updatedAt;

  JournalEntry copyWith({
    String? id,
    String? content,
    String? gratitude,
    String? highlights,
    String? challenges,
    String? lessons,
    String? bothering,
    String? tomorrow,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      content: content ?? this.content,
      gratitude: gratitude ?? this.gratitude,
      highlights: highlights ?? this.highlights,
      challenges: challenges ?? this.challenges,
      lessons: lessons ?? this.lessons,
      bothering: bothering ?? this.bothering,
      tomorrow: tomorrow ?? this.tomorrow,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Explicit Hive TypeAdapter for [JournalEntry] (typeId: 2).
class JournalEntryAdapter extends TypeAdapter<JournalEntry> {
  @override
  final int typeId = 2;

  @override
  JournalEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return JournalEntry(
      id: fields[0] as String,
      content: fields[1] as String,
      gratitude: fields[2] as String?,
      highlights: fields[3] as String?,
      challenges: fields[4] as String?,
      lessons: fields[5] as String?,
      bothering: fields[6] as String?,
      tomorrow: fields[7] as String?,
      createdAt: fields[8] as DateTime,
      updatedAt: fields[9] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, JournalEntry obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.content)
      ..writeByte(2)
      ..write(obj.gratitude)
      ..writeByte(3)
      ..write(obj.highlights)
      ..writeByte(4)
      ..write(obj.challenges)
      ..writeByte(5)
      ..write(obj.lessons)
      ..writeByte(6)
      ..write(obj.bothering)
      ..writeByte(7)
      ..write(obj.tomorrow)
      ..writeByte(8)
      ..write(obj.createdAt)
      ..writeByte(9)
      ..write(obj.updatedAt);
  }
}
