import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_app_bar.dart';

/// Timed mindful pause with ambient breathing aura and smooth progress ring.
class MindfulPauseScreen extends StatefulWidget {
  const MindfulPauseScreen({super.key});

  @override
  State<MindfulPauseScreen> createState() => _MindfulPauseScreenState();
}

class _MindfulPauseScreenState extends State<MindfulPauseScreen>
    with SingleTickerProviderStateMixin {
  static const _durationsMinutes = [1, 3, 5, 10];
  int _selectedMinutes = 3;
  int _secondsLeft = 180;
  bool _running = false;
  bool _completed = false;
  Timer? _timer;
  late final AnimationController _auraController;

  @override
  void initState() {
    super.initState();
    _auraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _auraController.dispose();
    super.dispose();
  }

  void _selectDuration(int minutes) {
    _timer?.cancel();
    setState(() {
      _selectedMinutes = minutes;
      _secondsLeft = minutes * 60;
      _running = false;
      _completed = false;
    });
  }

  void _start() {
    if (_running) return;
    setState(() {
      _running = true;
      _completed = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 1) {
          _secondsLeft--;
        } else {
          _secondsLeft = 0;
          _running = false;
          _completed = true;
          _timer?.cancel();
        }
      });
    });
  }

  void _stop() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _secondsLeft = _selectedMinutes * 60;
      _completed = false;
    });
  }

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final total = (_selectedMinutes * 60).toDouble();
    final progress = total == 0 ? 0.0 : (_secondsLeft / total).clamp(0.0, 1.0);

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const MindspaceAppBar(title: 'Mindful Pause'),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.xl),
            child: Column(
              children: [
                Wrap(
                  spacing: AppDimensions.sm,
                  children: _durationsMinutes.map((mins) {
                    return ChoiceChip(
                      label: Text('$mins min'),
                      selected: _selectedMinutes == mins,
                      onSelected: (_) => _selectDuration(mins),
                    );
                  }).toList(),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _auraController,
                  builder: (context, child) {
                    final pulse = _running ? _auraController.value : 0.2;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 236 + (pulse * 22),
                          height: 236 + (pulse * 22),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.secondary.withValues(
                              alpha: _running ? (0.14 + pulse * 0.12) : 0.08,
                            ),
                          ),
                        ),
                        Container(
                          width: 210,
                          height: 210,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.surface,
                            boxShadow: [
                              BoxShadow(
                                color: colors.shadow,
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                        ),
                        child!,
                      ],
                    );
                  },
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 210,
                        height: 210,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 1.0, end: progress),
                          duration: const Duration(milliseconds: 850),
                          curve: Curves.linear,
                          builder: (context, val, _) =>
                              CircularProgressIndicator(
                            value: val,
                            strokeWidth: 9,
                            strokeCap: StrokeCap.round,
                            color: colors.primary,
                            backgroundColor:
                                colors.primary.withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _completed
                                ? 'Complete'
                                : _formatClock(_secondsLeft),
                            style: theme.textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _completed
                                ? 'Well done taking a pause.'
                                : (_running
                                    ? 'Rest your attention here'
                                    : 'Ready'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _running ? null : _start,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Begin Pause'),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
