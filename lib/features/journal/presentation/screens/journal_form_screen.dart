import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/models/journal_entry.dart';
import '../../providers/journal_provider.dart';

/// Daily Journal form with guided reflection prompts.
class JournalFormScreen extends ConsumerStatefulWidget {
  const JournalFormScreen({
    super.key,
    this.entryId,
    this.initialPrompt,
    this.day,
  });

  final String? entryId;
  final String? initialPrompt;
  final DateTime? day;

  @override
  ConsumerState<JournalFormScreen> createState() => _JournalFormScreenState();
}

class _JournalFormScreenState extends ConsumerState<JournalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  final _highlightsController = TextEditingController();
  final _challengesController = TextEditingController();
  final _gratitudeController = TextEditingController();
  final _lessonsController = TextEditingController();
  final _botheringController = TextEditingController();
  final _tomorrowController = TextEditingController();

  late DateTime _entryDate;
  JournalEntry? _existing;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _entryDate = widget.day == null
        ? DateTime.now()
        : AppDateUtils.entryTime(widget.day!);

    if (widget.entryId != null) {
      final found = ref
          .read(journalRepositoryProvider)
          .getById(widget.entryId!);
      if (found != null) {
        _existing = found;
        _entryDate = found.createdAt;
        _contentController.text = found.content;
        _highlightsController.text = found.highlights ?? '';
        _challengesController.text = found.challenges ?? '';
        _gratitudeController.text = found.gratitude ?? '';
        _lessonsController.text = found.lessons ?? '';
        _botheringController.text = found.bothering ?? '';
        _tomorrowController.text = found.tomorrow ?? '';
      }
    } else if (widget.initialPrompt != null &&
        widget.initialPrompt!.isNotEmpty) {
      _contentController.text = '${widget.initialPrompt}\n\n';
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    _highlightsController.dispose();
    _challengesController.dispose();
    _gratitudeController.dispose();
    _lessonsController.dispose();
    _botheringController.dispose();
    _tomorrowController.dispose();
    super.dispose();
  }

  String? _cleanOrNull(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _entryDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() {
        _entryDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _entryDate.hour,
          _entryDate.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final now = DateTime.now();
    final entry = JournalEntry(
      id: _existing?.id ?? const Uuid().v4(),
      content: _contentController.text.trim(),
      highlights: _cleanOrNull(_highlightsController),
      challenges: _cleanOrNull(_challengesController),
      gratitude: _cleanOrNull(_gratitudeController),
      lessons: _cleanOrNull(_lessonsController),
      bothering: _cleanOrNull(_botheringController),
      tomorrow: _cleanOrNull(_tomorrowController),
      createdAt: _entryDate,
      updatedAt: now,
    );

    try {
      await ref.read(journalListProvider.notifier).saveEntry(entry);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your journal entry. Try again.'),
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
            _existing != null ? 'Journal updated' : 'Journal entry saved',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _existing != null;
    return Scaffold(
      appBar: MindspaceAppBar(
        title: isEditing ? 'Edit Journal Entry' : 'Daily Journal',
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
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(AppDateUtils.formatFullDate(_entryDate)),
                  ),
                ),
                const SizedBox(height: AppDimensions.xl),
                AppTextField(
                  controller: _contentController,
                  label: "Today's Reflection",
                  hint: 'Write freely about your day...',
                  minLines: 4,
                  maxLines: 8,
                  validator: (v) =>
                      AppValidators.requiredField(v, label: 'Reflection'),
                ),
                const SizedBox(height: AppDimensions.xl),
                Card(
                  child: ExpansionTile(
                    initiallyExpanded: isEditing,
                    maintainState: true,
                    title: const Text('Guided reflection'),
                    subtitle: const Text('Optional prompts'),
                    childrenPadding: const EdgeInsets.fromLTRB(
                      AppDimensions.lg,
                      0,
                      AppDimensions.lg,
                      AppDimensions.lg,
                    ),
                    children: [
                      AppTextField(
                        controller: _highlightsController,
                        label: 'What went well today?',
                        hint: 'Even small moments count...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _challengesController,
                        label: 'What made me uncomfortable?',
                        hint: 'Moments of friction or tension...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _gratitudeController,
                        label: 'What am I grateful for?',
                        hint: 'People, moments, or small comforts...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _lessonsController,
                        label: 'What did I learn today?',
                        hint: 'About yourself or the world...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _botheringController,
                        label: 'What is bothering my mind?',
                        hint: 'Put it on paper so you can rest...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      AppTextField(
                        controller: _tomorrowController,
                        label: 'What can I improve tomorrow?',
                        hint: 'One gentle intention for tomorrow...',
                        minLines: 2,
                        maxLines: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.xxl),
                AppButton(
                  label: isEditing ? 'Update Entry' : 'Save Entry',
                  isLoading: _saving,
                  loadingLabel: 'Saving...',
                  onPressed: _save,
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
