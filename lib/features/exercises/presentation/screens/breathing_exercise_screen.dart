import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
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

/// Guided breathing screen with 60fps multi-ring organic orb animation
/// supporting Box, 4-7-8, Slow, and Custom patterns.
class BreathingExerciseScreen extends StatefulWidget {
  const BreathingExerciseScreen({super.key});

  @override
  State<BreathingExerciseScreen> createState() =>
      _BreathingExerciseScreenState();
}

class _BreathingExerciseScreenState extends State<BreathingExerciseScreen>
    with TickerProviderStateMixin {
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
  late final AnimationController _ambientController;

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
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breathController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _animatePhase((String, int) phase, int index) {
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
    _animatePhase(phases[_phaseIndex % phases.length], _phaseIndex);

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
          _animatePhase(nextPhase, _phaseIndex);
        }
      });
    });
  }

  void _stop() {
    _timer?.cancel();
    _breathController.animateTo(
      0.25,
      duration: const Duration(milliseconds: 500),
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
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final phases = _phases;
    final currentPhase = phases[_phaseIndex % phases.length];
    final isExhale = currentPhase.$1 == 'Exhale';

    final coreAccent = _running
        ? (isExhale ? colors.accentBlue : colors.primary)
        : colors.primary;
    final secondaryAccent = _running
        ? (isExhale ? colors.secondarySoft : colors.secondary)
        : colors.secondary;

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const MindspaceAppBar(title: 'Guided Breathing'),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppDimensions.xl),
            children: [
              Wrap(
                spacing: AppDimensions.sm,
                runSpacing: AppDimensions.sm,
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
                  padding: const EdgeInsets.all(AppDimensions.md),
                  child: Column(
                    children: [
                      _DurationSlider(
                        label: 'Inhale: ${_customInhale}s',
                        value: _customInhale.toDouble(),
                        min: 2,
                        max: 10,
                        onChanged: (v) {
                          _stop();
                          setState(() {
                            _customInhale = v.round();
                            _secondsLeft = _phases.first.$2;
                          });
                        },
                      ),
                      _DurationSlider(
                        label: 'Hold: ${_customHold}s',
                        value: _customHold.toDouble(),
                        min: 0,
                        max: 10,
                        onChanged: (v) {
                          _stop();
                          setState(() => _customHold = v.round());
                        },
                      ),
                      _DurationSlider(
                        label: 'Exhale: ${_customExhale}s',
                        value: _customExhale.toDouble(),
                        min: 2,
                        max: 12,
                        onChanged: (v) {
                          _stop();
                          setState(() => _customExhale = v.round());
                        },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppDimensions.xl),
              SizedBox(
                height: 260,
                child: Center(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _breathController,
                      _ambientController,
                    ]),
                    builder: (context, _) {
                      final t = _breathController.value;
                      final pulse = _ambientController.value;
                      final coreSize = 124.0 + (t * 88.0);
                      final middleSize = coreSize + 28.0 + (pulse * 8.0);
                      final outerSize = coreSize + 56.0 + (pulse * 14.0);

                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: outerSize,
                            height: outerSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: coreAccent.withValues(
                                alpha: 0.08 + (t * 0.06),
                              ),
                            ),
                          ),
                          Container(
                            width: middleSize,
                            height: middleSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: secondaryAccent.withValues(
                                alpha: 0.16 + (t * 0.1),
                              ),
                              border: Border.all(
                                color: coreAccent.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                          ),
                          Container(
                            width: coreSize,
                            height: coreSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  secondaryAccent.withValues(alpha: 0.55),
                                  coreAccent.withValues(alpha: 0.35),
                                ],
                              ),
                              border: Border.all(
                                color: coreAccent,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: coreAccent.withValues(alpha: 0.25),
                                  blurRadius: 24,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 240),
                                  child: Text(
                                    _running ? currentPhase.$1 : 'Ready',
                                    key: ValueKey(
                                      _running ? currentPhase.$1 : 'Ready',
                                    ),
                                    style:
                                        theme.textTheme.titleLarge?.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_secondsLeft}s',
                                  style:
                                      theme.textTheme.headlineMedium?.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.lg,
                    vertical: AppDimensions.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusPill),
                  ),
                  child: Text(
                    'Completed cycles: $_cyclesCompleted',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.xl),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _running ? null : _start,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start'),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _stop,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('Stop'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xxl),
              Text(
                'Breathing exercises are a relaxation tool. They are not a substitute for professional medical treatment.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DurationSlider extends StatelessWidget {
  const _DurationSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 90, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: (max - min).toInt(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
