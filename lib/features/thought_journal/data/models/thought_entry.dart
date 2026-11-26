import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../../../../core/theme/app_colors.dart';

/// Eight trigger categories for overthinking & stress entries.
enum TriggerCategory {
  career(0, 'Career & Future', Icons.work_outline_rounded),
  financial(1, 'Financial Worries', Icons.account_balance_wallet_outlined),
  pastRegrets(2, 'Past Regrets', Icons.history_rounded),
  relationships(3, 'Relationships', Icons.favorite_border_rounded),
  family(4, 'Family', Icons.home_outlined),
  health(5, 'Health', Icons.health_and_safety_outlined),
  social(6, 'Social Situations', Icons.groups_outlined),
  other(7, 'Other', Icons.bubble_chart_outlined);

  const TriggerCategory(this.storageIndex, this.label, this.icon);

  final int storageIndex;
  final String label;
  final IconData icon;

  static TriggerCategory fromIndex(int index) {
    return TriggerCategory.values.firstWhere(
      (e) => e.storageIndex == index,
      orElse: () => TriggerCategory.other,
    );
  }
}

/// Seven core emotions associated with thoughts.
enum ThoughtEmotion {
  fear(0, 'Fear', Color(0xFF9C89D9)),
  stress(1, 'Stress', Color(0xFFD99B7B)),
  sadness(2, 'Sadness', Color(0xFF7E94B8)),
  anger(3, 'Anger', Color(0xFFD97B7B)),
  guilt(4, 'Guilt', Color(0xFFB39BC8)),
  frustration(5, 'Frustration', Color(0xFFE0A96D)),
  uncertainty(6, 'Uncertainty', AppColors.secondary);

  const ThoughtEmotion(this.storageIndex, this.label, this.color);

  final int storageIndex;
  final String label;
  final Color color;

  static ThoughtEmotion fromIndex(int index) {
    return ThoughtEmotion.values.firstWhere(
      (e) => e.storageIndex == index,
      orElse: () => ThoughtEmotion.uncertainty,
    );
  }
}

/// Thought Journal entry supporting both quick capture and full CBT-style reframing.
class ThoughtEntry {
  ThoughtEntry({
    required this.id,
    required this.title,
    required this.thought,
    required this.triggerIndex,
    required this.emotionIndex,
    required this.intensityBefore,
    this.fearedOutcome,
    this.supportingEvidence,
    this.opposingEvidence,
    this.alternativePerspective,
    this.balancedThought,
    this.intensityAfter,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String thought;
  final int triggerIndex;
  final int emotionIndex;
  final int intensityBefore;
  final String? fearedOutcome;
  final String? supportingEvidence;
  final String? opposingEvidence;
  final String? alternativePerspective;
  final String? balancedThought;
  final int? intensityAfter;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  TriggerCategory get trigger => TriggerCategory.fromIndex(triggerIndex);
  ThoughtEmotion get emotion => ThoughtEmotion.fromIndex(emotionIndex);

  bool get hasReflection =>
      (balancedThought != null && balancedThought!.trim().isNotEmpty) ||
      (opposingEvidence != null && opposingEvidence!.trim().isNotEmpty) ||
      (alternativePerspective != null &&
          alternativePerspective!.trim().isNotEmpty);

  ThoughtEntry copyWith({
    String? id,
    String? title,
    String? thought,
    int? triggerIndex,
    int? emotionIndex,
    int? intensityBefore,
    String? fearedOutcome,
    String? supportingEvidence,
    String? opposingEvidence,
    String? alternativePerspective,
    String? balancedThought,
    int? intensityAfter,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ThoughtEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      thought: thought ?? this.thought,
      triggerIndex: triggerIndex ?? this.triggerIndex,
      emotionIndex: emotionIndex ?? this.emotionIndex,
      intensityBefore: intensityBefore ?? this.intensityBefore,
      fearedOutcome: fearedOutcome ?? this.fearedOutcome,
      supportingEvidence: supportingEvidence ?? this.supportingEvidence,
      opposingEvidence: opposingEvidence ?? this.opposingEvidence,
      alternativePerspective:
          alternativePerspective ?? this.alternativePerspective,
      balancedThought: balancedThought ?? this.balancedThought,
      intensityAfter: intensityAfter ?? this.intensityAfter,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Explicit Hive TypeAdapter for [ThoughtEntry] (typeId: 1).
class ThoughtEntryAdapter extends TypeAdapter<ThoughtEntry> {
  @override
  final int typeId = 1;

  @override
  ThoughtEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ThoughtEntry(
      id: fields[0] as String,
      title: fields[1] as String,
      thought: fields[2] as String,
      triggerIndex: fields[3] as int,
      emotionIndex: fields[4] as int,
      intensityBefore: fields[5] as int,
      fearedOutcome: fields[6] as String?,
      supportingEvidence: fields[7] as String?,
      opposingEvidence: fields[8] as String?,
      alternativePerspective: fields[9] as String?,
      balancedThought: fields[10] as String?,
      intensityAfter: fields[11] as int?,
      notes: fields[12] as String?,
      createdAt: fields[13] as DateTime,
      updatedAt: fields[14] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ThoughtEntry obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.thought)
      ..writeByte(3)
      ..write(obj.triggerIndex)
      ..writeByte(4)
      ..write(obj.emotionIndex)
      ..writeByte(5)
      ..write(obj.intensityBefore)
      ..writeByte(6)
      ..write(obj.fearedOutcome)
      ..writeByte(7)
      ..write(obj.supportingEvidence)
      ..writeByte(8)
      ..write(obj.opposingEvidence)
      ..writeByte(9)
      ..write(obj.alternativePerspective)
      ..writeByte(10)
      ..write(obj.balancedThought)
      ..writeByte(11)
      ..write(obj.intensityAfter)
      ..writeByte(12)
      ..write(obj.notes)
      ..writeByte(13)
      ..write(obj.createdAt)
      ..writeByte(14)
      ..write(obj.updatedAt);
  }
}
