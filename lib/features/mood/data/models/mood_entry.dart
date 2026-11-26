import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../../../../core/theme/app_colors.dart';

/// Five core mood levels for daily check-ins.
enum MoodLevel {
  anxious(0, 'Anxious', '😰', AppColors.moodAnxious, 1),
  low(1, 'Low', '😔', AppColors.moodLow, 2),
  okay(2, 'Okay', '😐', AppColors.moodOkay, 3),
  good(3, 'Good', '🙂', AppColors.moodGood, 4),
  great(4, 'Great', '😊', AppColors.moodGreat, 5);

  const MoodLevel(
    this.storageIndex,
    this.label,
    this.emoji,
    this.color,
    this.score,
  );

  final int storageIndex;
  final String label;
  final String emoji;
  final Color color;
  final int score;

  static MoodLevel fromIndex(int index) {
    return MoodLevel.values.firstWhere(
      (e) => e.storageIndex == index,
      orElse: () => MoodLevel.okay,
    );
  }
}

/// Persistent mood check-in record.
class MoodEntry {
  MoodEntry({
    required this.id,
    required this.moodIndex,
    required this.emotionIndices,
    this.note,
    required this.intensity,
    required this.createdAt,
  });

  final String id;
  final int moodIndex;
  final List<int> emotionIndices;
  final String? note;
  final int intensity;
  final DateTime createdAt;

  MoodLevel get mood => MoodLevel.fromIndex(moodIndex);

  MoodEntry copyWith({
    String? id,
    int? moodIndex,
    List<int>? emotionIndices,
    String? note,
    int? intensity,
    DateTime? createdAt,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      moodIndex: moodIndex ?? this.moodIndex,
      emotionIndices: emotionIndices ?? this.emotionIndices,
      note: note ?? this.note,
      intensity: intensity ?? this.intensity,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Explicit Hive TypeAdapter for [MoodEntry] (typeId: 0).
class MoodEntryAdapter extends TypeAdapter<MoodEntry> {
  @override
  final int typeId = 0;

  @override
  MoodEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MoodEntry(
      id: fields[0] as String,
      moodIndex: fields[1] as int,
      emotionIndices: (fields[2] as List).cast<int>(),
      note: fields[3] as String?,
      intensity: fields[4] as int,
      createdAt: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, MoodEntry obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.moodIndex)
      ..writeByte(2)
      ..write(obj.emotionIndices)
      ..writeByte(3)
      ..write(obj.note)
      ..writeByte(4)
      ..write(obj.intensity)
      ..writeByte(5)
      ..write(obj.createdAt);
  }
}
