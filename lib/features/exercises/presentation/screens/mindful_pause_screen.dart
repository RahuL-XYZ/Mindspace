import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/app_app_bar.dart';

/// Timed mindful pause with a progress ring.
class MindfulPauseScreen extends StatefulWidget {
  const MindfulPauseScreen({super.key});

  @override
  State<MindfulPauseScreen> createState() => _MindfulPauseScreenState();
}

class _MindfulPauseScreenState extends State<MindfulPauseScreen> {
  static const _durationsMinutes = [1, 3, 5, 10];
  int _selectedMinutes = 3;
  int _secondsLeft = 180;
  bool _running = false;
  bool _completed = false;
  Timer? _timer;
  @override
  void dispose() {
    _timer?.cancel();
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
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final progress = _secondsLeft / (_selectedMinutes * 60);

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Mindful Pause'),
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
                  alignment: WrapAlignment.center,
                  spacing: AppDimensions.sm,
                  children: [
                    for (final minutes in _durationsMinutes)
                      ChoiceChip(
                        label: Text('$minutes min'),
                        selected: _selectedMinutes == minutes,
                        onSelected: (_) => _selectDuration(minutes),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xxxl),
                Center(
                  child: SizedBox.square(
                    dimension: 156,
                    child: Stack(
                      alignment: Alignment.center,
                      fit: StackFit.expand,
                      children: [
                        ExcludeSemantics(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: progress),
                            duration: AppDimensions.transition(context),
                            builder: (context, value, _) =>
                                CircularProgressIndicator(
                                  value: value,
                                  strokeWidth: 6,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: colors.surfaceElevated,
                                ),
                          ),
                        ),
                        Center(
                          child: Icon(
                            Icons.spa_outlined,
                            size: 34,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.xxl),
                Text(
                  _formatClock(_secondsLeft),
                  textAlign: TextAlign.center,
                  style: text.displaySmall,
                ),
                const SizedBox(height: AppDimensions.xs),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _completed
                        ? 'Pause complete'
                        : _running
                        ? 'Rest your attention here'
                        : 'Ready',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium,
                  ),
                ),
                const SizedBox(height: AppDimensions.xxl),
                AdaptiveCardGrid(
                  children: [
                    FilledButton.icon(
                      onPressed: _running ? null : _start,
                      icon: const Icon(
                        Icons.play_arrow_rounded,
                        size: AppDimensions.iconSm,
                      ),
                      label: const Text('Begin Pause'),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
