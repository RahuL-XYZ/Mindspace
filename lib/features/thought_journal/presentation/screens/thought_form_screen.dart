import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/models/thought_entry.dart';
import '../../providers/thought_provider.dart';
import '../widgets/emotion_selector.dart';
import '../widgets/intensity_slider.dart';
import '../widgets/trigger_selector.dart';

/// Supports Quick Capture, Full Thought Entry, and Editing an existing entry.
class ThoughtFormScreen extends ConsumerStatefulWidget {
  const ThoughtFormScreen({
    super.key,
    this.thoughtId,
    this.isQuickCapture = false,
    this.day,
  });

  final String? thoughtId;
  final bool isQuickCapture;
  final DateTime? day;

  @override
  ConsumerState<ThoughtFormScreen> createState() => _ThoughtFormScreenState();
}

class _ThoughtFormScreenState extends ConsumerState<ThoughtFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _thoughtController = TextEditingController();
  final _fearedOutcomeController = TextEditingController();
  final _supportingController = TextEditingController();
  final _opposingController = TextEditingController();
  final _friendAdviceController = TextEditingController();
  final _balancedThoughtController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _entryDateTime;
  TriggerCategory _trigger = TriggerCategory.other;
  ThoughtEmotion _emotion = ThoughtEmotion.uncertainty;
  int _intensityBefore = 5;
  int _intensityAfter = 4;
  bool _trackIntensityAfter = false;
  late bool _showReframeSection;
  ThoughtEntry? _existing;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _entryDateTime = widget.day == null
        ? DateTime.now()
        : AppDateUtils.entryTime(widget.day!);
    _showReframeSection = !widget.isQuickCapture;

    if (widget.thoughtId != null) {
      final found = ref
          .read(thoughtRepositoryProvider)
          .getById(widget.thoughtId!);
      if (found != null) {
        _existing = found;
        _titleController.text = found.title;
        _thoughtController.text = found.thought;
        _entryDateTime = found.createdAt;
        _trigger = found.trigger;
        _emotion = found.emotion;
        _intensityBefore = found.intensityBefore;
        _fearedOutcomeController.text = found.fearedOutcome ?? '';
        _supportingController.text = found.supportingEvidence ?? '';
        _opposingController.text = found.opposingEvidence ?? '';
        _friendAdviceController.text = found.alternativePerspective ?? '';
        _balancedThoughtController.text = found.balancedThought ?? '';
        _notesController.text = found.notes ?? '';
        if (found.intensityAfter != null) {
          _trackIntensityAfter = true;
          _intensityAfter = found.intensityAfter!;
        }
        _showReframeSection = true;
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _thoughtController.dispose();
    _fearedOutcomeController.dispose();
    _supportingController.dispose();
    _opposingController.dispose();
    _friendAdviceController.dispose();
    _balancedThoughtController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _cleanOrNull(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _entryDateTime,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_entryDateTime),
    );
    if (time == null || !mounted) return;
    setState(() {
      _entryDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final now = DateTime.now();
    final entry = ThoughtEntry(
      id: _existing?.id ?? const Uuid().v4(),
      title: _titleController.text.trim(),
      thought: _thoughtController.text.trim(),
      triggerIndex: _trigger.storageIndex,
      emotionIndex: _emotion.storageIndex,
      intensityBefore: _intensityBefore,
      fearedOutcome: _cleanOrNull(_fearedOutcomeController),
      supportingEvidence: _cleanOrNull(_supportingController),
      opposingEvidence: _cleanOrNull(_opposingController),
      alternativePerspective: _cleanOrNull(_friendAdviceController),
      balancedThought: _cleanOrNull(_balancedThoughtController),
      intensityAfter: _trackIntensityAfter ? _intensityAfter : null,
      notes: _cleanOrNull(_notesController),
      createdAt: _entryDateTime,
      updatedAt: now,
    );

    try {
      await ref.read(thoughtListProvider.notifier).saveThought(entry);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your thought. Try again.'),
          ),
        );
      }
      return;
    }
    if (mounted) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _existing != null ? 'Thought updated' : 'Thought captured',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final isEditing = _existing != null;

    return Scaffold(
      appBar: MindspaceAppBar(
        title: isEditing
            ? 'Edit Thought'
            : widget.isQuickCapture
            ? 'Quick Thought Capture'
            : 'Record a Thought',
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: AppContent(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.xl),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _titleController,
                  label: 'Thought Title',
                  hint: 'e.g., Worried about upcoming presentation',
                  validator: (v) =>
                      AppValidators.requiredField(v, label: 'Thought title'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppDimensions.lg),
                AppTextField(
                  controller: _thoughtController,
                  label: 'What is on your mind?',
                  hint: 'Write the thought as it showed up — no need to filter it.',
                  minLines: 3,
                  maxLines: 6,
                  validator: (v) => AppValidators.requiredField(
                    v,
                    label: 'Thought description',
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
                InkWell(
                  onTap: _pickDateTime,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date & Time',
                      prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(AppDateUtils.formatDateTime(_entryDateTime)),
                  ),
                ),
                const SizedBox(height: AppDimensions.xl),
                Text('Trigger', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppDimensions.sm),
                TriggerSelector(
                  selected: _trigger,
                  onSelected: (t) => setState(() => _trigger = t),
                ),
                const SizedBox(height: AppDimensions.xl),
                Text('Primary emotion', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppDimensions.sm),
                EmotionSelector(
                  selected: _emotion,
                  onSelected: (e) => setState(() => _emotion = e),
                ),
                const SizedBox(height: AppDimensions.xl),
                IntensitySlider(
                  label: 'Emotional Intensity',
                  value: _intensityBefore,
                  onChanged: (v) => setState(() => _intensityBefore = v),
                ),
                const SizedBox(height: AppDimensions.lg),

                // Optional Reframe & Reflection Section
                Card(
                  child: ExpansionTile(
                    initiallyExpanded: _showReframeSection,
                    onExpansionChanged: (v) =>
                        setState(() => _showReframeSection = v),
                    title: Text(
                      'Reflect & reframe',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'Explore evidence and find a balanced perspective',
                      style: theme.textTheme.bodySmall,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(
                      AppDimensions.lg,
                      0,
                      AppDimensions.lg,
                      AppDimensions.lg,
                    ),
                    children: [
                      const SizedBox(height: AppDimensions.sm),
                      AppTextField(
                        controller: _fearedOutcomeController,
                        label: 'What am I afraid might happen?',
                        hint: 'Name the worst-case scenario...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _supportingController,
                        label: 'What evidence supports this thought?',
                        hint: 'Facts or past experiences...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _opposingController,
                        label: 'Is there evidence against this thought?',
                        hint: 'Times things went differently or facts that challenge it...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _friendAdviceController,
                        label:
                            'What would I tell a friend in the same situation?',
                        hint: 'Speak with kindness and realism...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _balancedThoughtController,
                        label: 'A more balanced alternative thought',
                        hint: 'A grounded, compassionate perspective...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Record intensity after reflection',
                          style: theme.textTheme.labelLarge,
                        ),
                        value: _trackIntensityAfter,
                        onChanged: (v) =>
                            setState(() => _trackIntensityAfter = v),
                      ),
                      if (_trackIntensityAfter)
                        IntensitySlider(
                          label: 'Emotional Intensity After Reflection',
                          value: _intensityAfter,
                          onChanged: (v) => setState(() => _intensityAfter = v),
                        ),
                      const SizedBox(height: AppDimensions.md),
                      AppTextField(
                        controller: _notesController,
                        label: 'Additional Notes',
                        hint: 'Anything else to remember...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.xxl),
                AppButton(
                  label: isEditing ? 'Update Thought' : 'Save Thought',
                  isLoading: _saving,
                  loadingLabel: 'Saving...',
                  onPressed: _save,
                ),
                const SizedBox(height: AppDimensions.md),
                Text(
                  'You can always return later to add or update your reflection.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppDimensions.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
