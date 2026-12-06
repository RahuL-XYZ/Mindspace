import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';

class BreathingPattern {
  const BreathingPattern({
    required this.name,
    required this.inhale,
    required this.holdIn,
    required this.exhale,
    required this.holdOut,
  });

  final String name;
  final int inhale;
  final int holdIn;
  final int exhale;
  final int holdOut;
}

/// Guided breathing with timed phases and configurable durations.
class BreathingExerciseScreen extends StatefulWidget {
  const BreathingExerciseScreen({super.key});

  @override
  State<BreathingExerciseScreen> createState() =>
      _BreathingExerciseScreenState();
}

class _BreathingExerciseScreenState extends State<BreathingExerciseScreen>
    with SingleTickerProviderStateMixin {
  static const _presets = [
    BreathingPattern(
      name: 'Box (4-4-4-4)',
      inhale: 4,
      holdIn: 4,
      exhale: 4,
      holdOut: 4,
    ),
    BreathingPattern(
      name: '4-7-8 Calm',
      inhale: 4,
      holdIn: 7,
      exhale: 8,
      holdOut: 0,
    ),
    BreathingPattern(
      name: 'Slow (6-6)',
      inhale: 6,
      holdIn: 0,
      exhale: 6,
      holdOut: 0,
    ),
  ];

  int _selectedPresetIndex = 0;
  bool _isCustom = false;
  int _customInhale = 4;
  int _customHold = 2;
  int _customExhale = 6;

  Timer? _timer;
  bool _running = false;
  int _phaseIndex = 0;
  int _secondsLeft = 4;
  int _cyclesCompleted = 0;

  late final AnimationController _breathController;

  BreathingPattern get _activePattern => _isCustom
      ? BreathingPattern(
          name: 'Custom',
          inhale: _customInhale,
          holdIn: _customHold,
          exhale: _customExhale,
          holdOut: 0,
        )
      : _presets[_selectedPresetIndex];

  List<(String, int)> get _phases {
    final p = _activePattern;
    return [
      ('Inhale', p.inhale),
      if (p.holdIn > 0) ('Hold', p.holdIn),
      ('Exhale', p.exhale),
      if (p.holdOut > 0) ('Hold', p.holdOut),
    ];
  }

  @override
  void initState() {
    super.initState();
    _secondsLeft = _phases.first.$2;
    _breathController = AnimationController(
      vsync: this,
      value: 0.25,
      duration: Duration(seconds: _phases.first.$2),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breathController.dispose();
    super.dispose();
  }

  void _animatePhase((String, int) phase) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final duration = Duration(seconds: phase.$2.clamp(1, 20));
    _breathController.duration = duration;
    if (phase.$1 == 'Inhale') {
      _breathController.animateTo(1.0, curve: Curves.easeInOutSine);
    } else if (phase.$1 == 'Exhale') {
      _breathController.animateTo(0.0, curve: Curves.easeInOutSine);
    }
    // During 'Hold', keep the orb at its current expanded or contracted state
  }

  void _start() {
    if (_running) return;
    final phases = _phases;
    setState(() => _running = true);
    _animatePhase(phases[_phaseIndex % phases.length]);

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 1) {
          _secondsLeft--;
        } else {
          final currentPhases = _phases;
          final nextIndex = (_phaseIndex + 1) % currentPhases.length;
          if (nextIndex == 0) _cyclesCompleted++;
          _phaseIndex = nextIndex;
          final nextPhase = currentPhases[_phaseIndex];
          _secondsLeft = nextPhase.$2;
          _animatePhase(nextPhase);
        }
      });
    });
  }

  void _stop() {
    _timer?.cancel();
    _breathController.animateTo(
      0.25,
      duration: AppDimensions.transition(context),
      curve: Curves.easeOutCubic,
    );
    setState(() {
      _running = false;
      _phaseIndex = 0;
      _secondsLeft = _phases.first.$2;
    });
  }

  void _selectPreset(int index) {
    _stop();
    setState(() {
      _isCustom = false;
      _selectedPresetIndex = index;
      _secondsLeft = _phases.first.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final phase = _running ? _phases[_phaseIndex].$1 : 'Ready';
    final accent = phase == 'Exhale' ? colors.accentBlue : colors.primary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Guided Breathing'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppDimensions.contentMaxWidth,
            ),
            child: ListView(
              padding: AppDimensions.pagePadding,
              children: [
                Wrap(
                  spacing: AppDimensions.sm,
                  children: [
                    for (var i = 0; i < _presets.length; i++)
                      ChoiceChip(
                        label: Text(_presets[i].name),
                        selected: !_isCustom && _selectedPresetIndex == i,
                        onSelected: (_) => _selectPreset(i),
                      ),
                    ChoiceChip(
                      label: const Text('Custom'),
                      selected: _isCustom,
                      onSelected: (_) {
                        _stop();
                        setState(() {
                          _isCustom = true;
                          _secondsLeft = _phases.first.$2;
                        });
                      },
                    ),
                  ],
                ),
                if (_isCustom) ...[
                  const SizedBox(height: AppDimensions.md),
                  AppCard(
                    child: Column(
                      children: [
                        _DurationSlider(
                          label: 'Inhale',
                          seconds: _customInhale,
                          min: 2,
                          max: 10,
                          onChanged: (value) {
                            _stop();
                            setState(() {
                              _customInhale = value;
                              _secondsLeft = _phases.first.$2;
                            });
                          },
                        ),
                        _DurationSlider(
                          label: 'Hold',
                          seconds: _customHold,
                          min: 0,
                          max: 10,
                          onChanged: (value) {
                            _stop();
                            setState(() => _customHold = value);
                          },
                        ),
                        _DurationSlider(
                          label: 'Exhale',
                          seconds: _customExhale,
                          min: 2,
                          max: 12,
                          onChanged: (value) {
                            _stop();
                            setState(() => _customExhale = value);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppDimensions.xxl),
                Center(
                  child: SizedBox.square(
                    dimension: 184,
                    child: AnimatedBuilder(
                      animation: reduceMotion
                          ? const AlwaysStoppedAnimation(0.5)
                          : _breathController,
                      builder: (context, child) {
                        final expansion = reduceMotion
                            ? 0.5
                            : _breathController.value;
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.border),
                          ),
                          child: Center(
                            child: Container(
                              width: 100 + expansion * 66,
                              height: 100 + expansion * 66,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.primarySoft,
                                border: Border.all(color: accent, width: 1.5),
                              ),
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: Icon(Icons.air_rounded, color: accent, size: 32),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    phase,
                    textAlign: TextAlign.center,
                    style: text.titleLarge,
                  ),
                ),
                Text(
                  '${_secondsLeft}s',
                  textAlign: TextAlign.center,
                  style: text.displaySmall,
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  'Completed cycles: $_cyclesCompleted',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
                const SizedBox(height: AppDimensions.lg),
                AdaptiveCardGrid(
                  children: [
                    FilledButton.icon(
                      onPressed: _running ? null : _start,
                      icon: const Icon(
                        Icons.play_arrow_rounded,
                        size: AppDimensions.iconSm,
                      ),
                      label: const Text('Start'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _stop,
                      icon: const Icon(
                        Icons.stop_rounded,
                        size: AppDimensions.iconSm,
                      ),
                      label: const Text('Stop'),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xxl),
                Text(
                  'Breathing exercises are a relaxation tool. They are not a substitute for professional medical treatment.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DurationSlider extends StatelessWidget {
  const _DurationSlider({
    required this.label,
    required this.seconds,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int seconds;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label · ${seconds}s',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        Slider(
          value: seconds.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          label: '${seconds}s',
          semanticFormatterCallback: (value) =>
              '$label, ${value.round()} seconds',
          onChanged: (value) => onChanged(value.round()),
        ),
      ],
    );
  }
}
