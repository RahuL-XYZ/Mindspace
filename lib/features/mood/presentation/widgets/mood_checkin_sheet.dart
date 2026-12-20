import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/mood_selector.dart';
import '../../../thought_journal/data/models/thought_entry.dart';
import '../../data/models/mood_entry.dart';
import '../../providers/mood_provider.dart';

/// Modal bottom sheet to record a detailed mood check-in with emotions & note.
class MoodCheckinSheet extends ConsumerStatefulWidget {
  const MoodCheckinSheet({super.key, this.initialMood, this.day, this.entry});

  final MoodLevel? initialMood;
  final DateTime? day;
  final MoodEntry? entry;

  static Future<void> show(
    BuildContext context, {
    MoodLevel? initialMood,
    DateTime? day,
    MoodEntry? entry,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          MoodCheckinSheet(initialMood: initialMood, day: day, entry: entry),
    );
  }

  @override
  ConsumerState<MoodCheckinSheet> createState() => _MoodCheckinSheetState();
}

class _MoodCheckinSheetState extends ConsumerState<MoodCheckinSheet> {
  late MoodLevel _selectedMood;
  final Set<int> _selectedEmotions = {};
  double _intensity = 5;
  final _noteController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _selectedMood = entry?.mood ?? widget.initialMood ?? MoodLevel.okay;
    if (entry != null) {
      _selectedEmotions.addAll(entry.emotionIndices);
      _noteController.text = entry.note ?? '';
      _intensity = entry.intensity.toDouble();
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final notifier = ref.read(moodListProvider.notifier);
      final entry = widget.entry;
      if (entry == null) {
        await notifier.addMood(
          mood: _selectedMood,
          emotionIndices: _selectedEmotions.toList(),
          note: _noteController.text,
          intensity: _intensity.round(),
          createdAt: widget.day == null
              ? null
              : AppDateUtils.entryTime(widget.day!),
        );
      } else {
        await notifier.updateMood(
          MoodEntry(
            id: entry.id,
            moodIndex: _selectedMood.storageIndex,
            emotionIndices: _selectedEmotions.toList(),
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
            intensity: _intensity.round(),
            createdAt: entry.createdAt,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your check-in. Try again.'),
          ),
        );
      }
      return;
    }
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mood check-in saved (${_selectedMood.label})'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppDimensions.xl,
          0,
          AppDimensions.xl,
          AppDimensions.xl + bottomInset,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How are you feeling?', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppDimensions.md),
              MoodSelector(
                selectedMood: _selectedMood,
                onSelected: (m) => setState(() => _selectedMood = m),
              ),
              const SizedBox(height: AppDimensions.xl),
              Text(
                'Associated emotions (optional)',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: AppDimensions.sm),
              Wrap(
                spacing: AppDimensions.sm,
                runSpacing: AppDimensions.sm,
                children: ThoughtEmotion.values.map((emotion) {
                  final selected = _selectedEmotions.contains(
                    emotion.storageIndex,
                  );
                  return FilterChip(
                    label: Text(emotion.label),
                    selected: selected,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _selectedEmotions.add(emotion.storageIndex);
                        } else {
                          _selectedEmotions.remove(emotion.storageIndex);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDimensions.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('Intensity', style: theme.textTheme.labelLarge),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primarySoft,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusPill,
                      ),
                    ),
                    child: Text(
                      '${_intensity.round()} / 10',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _intensity,
                min: 1,
                max: 10,
                divisions: 9,
                label: '${_intensity.round()}',
                onChanged: (v) => setState(() => _intensity = v),
              ),
              const SizedBox(height: AppDimensions.md),
              TextField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Add a quick note about this moment (optional)...',
                ),
              ),
              const SizedBox(height: AppDimensions.xl),
              AppButton(
                label: 'Save Check-in',
                isLoading: _saving,
                loadingLabel: 'Saving...',
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
