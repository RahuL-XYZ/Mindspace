import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../thought_journal/data/models/thought_entry.dart';
import '../../../thought_journal/presentation/widgets/emotion_selector.dart';
import '../../../thought_journal/presentation/widgets/intensity_slider.dart';
import '../../../thought_journal/presentation/widgets/trigger_selector.dart';
import '../../../thought_journal/providers/thought_provider.dart';

/// 6-step guided CBT-style thought reframing wizard that saves a [ThoughtEntry].
class ThoughtReframeScreen extends ConsumerStatefulWidget {
  const ThoughtReframeScreen({super.key});

  @override
  ConsumerState<ThoughtReframeScreen> createState() =>
      _ThoughtReframeScreenState();
}

class _ThoughtReframeScreenState extends ConsumerState<ThoughtReframeScreen> {
  static const _uuid = Uuid();
  int _step = 0;

  final _thoughtController = TextEditingController();
  final _supportingController = TextEditingController();
  final _opposingController = TextEditingController();
  final _friendAdviceController = TextEditingController();
  final _balancedController = TextEditingController();

  ThoughtEmotion _emotion = ThoughtEmotion.uncertainty;
  TriggerCategory _trigger = TriggerCategory.other;
  int _intensityBefore = 6;
  int _intensityAfter = 4;

  @override
  void dispose() {
    _thoughtController.dispose();
    _supportingController.dispose();
    _opposingController.dispose();
    _friendAdviceController.dispose();
    _balancedController.dispose();
    super.dispose();
  }

  Future<void> _saveAsThoughtEntry() async {
    final thoughtText = _thoughtController.text.trim();
    if (thoughtText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the thought in Step 1 before saving.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() => _step = 0);
      return;
    }

    final now = DateTime.now();
    final title = thoughtText.length > 48
        ? '${thoughtText.substring(0, 48)}...'
        : thoughtText;
    final entry = ThoughtEntry(
      id: _uuid.v4(),
      title: title,
      thought: thoughtText,
      triggerIndex: _trigger.storageIndex,
      emotionIndex: _emotion.storageIndex,
      intensityBefore: _intensityBefore,
      supportingEvidence: _supportingController.text.trim().isEmpty
          ? null
          : _supportingController.text.trim(),
      opposingEvidence: _opposingController.text.trim().isEmpty
          ? null
          : _opposingController.text.trim(),
      alternativePerspective: _friendAdviceController.text.trim().isEmpty
          ? null
          : _friendAdviceController.text.trim(),
      balancedThought: _balancedController.text.trim().isEmpty
          ? null
          : _balancedController.text.trim(),
      intensityAfter: _intensityAfter,
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(thoughtListProvider.notifier).saveThought(entry);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reframed thought saved to your Thought Journal.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    const totalSteps = 6;

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const MindspaceAppBar(title: 'Thought Reframing'),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: (_step + 1) / totalSteps),
                  duration: AppDimensions.transition(context),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                    child: LinearProgressIndicator(value: value, minHeight: 8),
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                Text(
                  'Step ${_step + 1} of $totalSteps',
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: AppDimensions.lg),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: AnimatedSwitcher(
                      duration: AppDimensions.transition(context),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.04, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: _buildStepBody(theme),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back'),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          if (_step < totalSteps - 1) {
                            setState(() => _step++);
                          } else {
                            _saveAsThoughtEntry();
                          }
                        },
                        child: Text(
                          _step < totalSteps - 1 ? 'Next' : 'Save to Journal',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(ThemeData theme) {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What is the thought?', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'Write down the worry or thought that is looping in your mind.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.lg),
            TextField(
              controller: _thoughtController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'e.g., What if I mess up my presentation?',
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            Text('Category (optional)', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppDimensions.sm),
            TriggerSelector(
              selected: _trigger,
              onSelected: (t) => setState(() => _trigger = t),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What emotion does it create?',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.md),
            EmotionSelector(
              selected: _emotion,
              onSelected: (e) => setState(() => _emotion = e),
            ),
            const SizedBox(height: AppDimensions.lg),
            IntensitySlider(
              label: 'Intensity right now',
              value: _intensityBefore,
              onChanged: (v) => setState(() => _intensityBefore = v),
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What evidence supports it?',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'Facts (not assumptions) that make this thought feel true.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.lg),
            TextField(
              controller: _supportingController,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Optional...'),
            ),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What evidence is against it?',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'Facts, past experiences, or strengths that challenge the worry.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.lg),
            TextField(
              controller: _opposingController,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Optional...'),
            ),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What would you tell a friend?',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'If a close friend shared this exact thought, what kind and realistic thing would you say?',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.lg),
            TextField(
              controller: _friendAdviceController,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Optional...'),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Create a more balanced thought',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'A grounded, fair statement that acknowledges both reality and your ability to cope.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.lg),
            TextField(
              controller: _balancedController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'e.g., I have prepared, and even if I stumble, I can recover.',
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            IntensitySlider(
              label: 'Intensity after reflecting',
              value: _intensityAfter,
              onChanged: (v) => setState(() => _intensityAfter = v),
            ),
          ],
        );
    }
  }
}
