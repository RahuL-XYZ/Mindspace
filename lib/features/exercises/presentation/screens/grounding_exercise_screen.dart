import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';

class _GroundingPrompt {
  const _GroundingPrompt({
    required this.count,
    required this.sense,
    required this.icon,
    required this.instruction,
    required this.hint,
  });

  final int count;
  final String sense;
  final IconData icon;
  final String instruction;
  final String hint;
}

/// 5-4-3-2-1 sensory grounding exercise with smooth step transitions.
class GroundingExerciseScreen extends StatefulWidget {
  const GroundingExerciseScreen({super.key});

  @override
  State<GroundingExerciseScreen> createState() =>
      _GroundingExerciseScreenState();
}

class _GroundingExerciseScreenState extends State<GroundingExerciseScreen> {
  static const _steps = [
    _GroundingPrompt(
      count: 5,
      sense: 'See',
      icon: Icons.visibility_outlined,
      instruction: 'Notice 5 things you can see around you right now.',
      hint: 'Optional: list a few things you notice...',
    ),
    _GroundingPrompt(
      count: 4,
      sense: 'Touch',
      icon: Icons.touch_app_outlined,
      instruction: 'Notice 4 things you can physically feel or touch.',
      hint: 'Optional: chair beneath you, fabric, cool air...',
    ),
    _GroundingPrompt(
      count: 3,
      sense: 'Hear',
      icon: Icons.hearing_outlined,
      instruction: 'Listen for 3 distinct sounds in your environment.',
      hint: 'Optional: distant traffic, fan, birds...',
    ),
    _GroundingPrompt(
      count: 2,
      sense: 'Smell',
      icon: Icons.air_rounded,
      instruction: 'Notice 2 scents you can smell, or recall 2 favorite scents.',
      hint: 'Optional: fresh air, coffee, soap...',
    ),
    _GroundingPrompt(
      count: 1,
      sense: 'Taste',
      icon: Icons.local_cafe_outlined,
      instruction: 'Notice 1 taste in your mouth, or take a slow sip of water.',
      hint: 'Optional: tea, mint, neutral...',
    ),
  ];

  int _stepIndex = 0;
  bool _completed = false;
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_steps.length, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final step = _steps[_stepIndex];

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: MindspaceAppBar(
          title: '5-4-3-2-1 Grounding',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Exit'),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.xl),
            child: _completed
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: colors.secondarySoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.spa_rounded,
                          size: 64,
                          color: colors.textPrimary,
                        ),
                      )
                          .animate()
                          .scale(
                            begin: const Offset(0.7, 0.7),
                            end: const Offset(1.0, 1.0),
                            duration: 450.ms,
                            curve: Curves.easeOutBack,
                          )
                          .fadeIn(duration: 350.ms),
                      const SizedBox(height: AppDimensions.lg),
                      Text(
                        'Grounding Complete',
                        style: theme.textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        'Take one more slow breath and notice how your body feels in this moment.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppDimensions.xxl),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Done'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: (_stepIndex + 1) / _steps.length,
                        ),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusPill),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 8,
                            backgroundColor: colors.surfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.xl),
                      Expanded(
                        child: SingleChildScrollView(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.05, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            ),
                            child: AppCard(
                              key: ValueKey(_stepIndex),
                              padding: const EdgeInsets.all(AppDimensions.xl),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: colors.primarySoft,
                                          borderRadius: BorderRadius.circular(
                                            AppDimensions.radiusCommon,
                                          ),
                                        ),
                                        child: Icon(
                                          step.icon,
                                          color: colors.textPrimary,
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: AppDimensions.md),
                                      Expanded(
                                        child: Text(
                                          '${step.count} Things You ${step.sense}',
                                          style: theme.textTheme.headlineSmall
                                              ?.copyWith(
                                            color: colors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppDimensions.md),
                                  Text(
                                    step.instruction,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppDimensions.lg),
                                  TextField(
                                    controller: _controllers[_stepIndex],
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      hintText: step.hint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.md),
                      Row(
                        children: [
                          if (_stepIndex > 0) ...[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => setState(() => _stepIndex--),
                                child: const Text('Back'),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.md),
                          ],
                          Expanded(
                            child: FilledButton(
                              onPressed: () {
                                if (_stepIndex < _steps.length - 1) {
                                  setState(() => _stepIndex++);
                                } else {
                                  setState(() => _completed = true);
                                }
                              },
                              child: Text(
                                _stepIndex < _steps.length - 1
                                    ? 'Next'
                                    : 'Finish',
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
}
