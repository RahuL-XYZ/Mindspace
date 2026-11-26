import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/mood_face_icon.dart';
import '../../../mood/data/models/mood_entry.dart';
import '../../data/onboarding_pages.dart';

/// Custom-painted, theme-adaptive animated illustration for each onboarding page.
class OnboardingIllustration extends StatefulWidget {
  const OnboardingIllustration({
    super.key,
    required this.type,
    required this.accentColor,
  });

  final OnboardingIllustrationType type;
  final Color accentColor;

  @override
  State<OnboardingIllustration> createState() => _OnboardingIllustrationState();
}

class _OnboardingIllustrationState extends State<OnboardingIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForType(widget.type),
    )..repeat(reverse: widget.type != OnboardingIllustrationType.moodConstellation);
  }

  Duration _durationForType(OnboardingIllustrationType type) {
    switch (type) {
      case OnboardingIllustrationType.breathingOrb:
        return const Duration(seconds: 3);
      case OnboardingIllustrationType.growthSprout:
        return const Duration(milliseconds: 2600);
      case OnboardingIllustrationType.moodConstellation:
        return const Duration(seconds: 4);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft ambient backdrop halo
          Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  widget.accentColor.withValues(alpha: 0.24),
                  colors.backgroundTint.withValues(alpha: 0.08),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.65, 1.0],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              switch (widget.type) {
                case OnboardingIllustrationType.breathingOrb:
                  return _buildBreathingOrb(_controller.value);
                case OnboardingIllustrationType.growthSprout:
                  return _buildGrowthSprout(_controller.value, colors);
                case OnboardingIllustrationType.moodConstellation:
                  return _buildMoodConstellation(_controller.value, colors);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBreathingOrb(double t) {
    final eased = Curves.easeInOut.transform(t);
    return Stack(
      alignment: Alignment.center,
      children: [
        _orbRing(196 + eased * 24, widget.accentColor.withValues(alpha: 0.14)),
        _orbRing(146 + eased * 18, widget.accentColor.withValues(alpha: 0.28)),
        _orbRing(98 + eased * 12, widget.accentColor.withValues(alpha: 0.55)),
        Container(
          width: 68 + eased * 8,
          height: 68 + eased * 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.accentColor,
            boxShadow: [
              BoxShadow(
                color: widget.accentColor.withValues(alpha: 0.4),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(
            Icons.air_rounded,
            color: Color(0xFF1E1E1E),
            size: 32,
          ),
        ),
      ],
    );
  }

  Widget _orbRing(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  Widget _buildGrowthSprout(double t, MindspaceColors colors) {
    final eased = Curves.easeInOutSine.transform(t);
    return CustomPaint(
      size: const Size(200, 200),
      painter: _GrowthSproutPainter(
        accentColor: widget.accentColor,
        surfaceColor: colors.surface,
        sway: (eased - 0.5) * 0.08,
        pulse: eased,
      ),
    );
  }

  Widget _buildMoodConstellation(double t, MindspaceColors colors) {
    const moods = MoodLevel.values;
    const radius = 78.0;

    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 156,
            height: 156,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.accentColor.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
          ),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surface,
              border: Border.all(color: colors.border),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.favorite_rounded,
              color: colors.accentCoral,
              size: 26,
            ),
          ),
          for (var i = 0; i < moods.length; i++)
            _floatingMoodNode(
              mood: moods[i],
              index: i,
              total: moods.length,
              radius: radius,
              t: t,
            ),
        ],
      ),
    );
  }

  Widget _floatingMoodNode({
    required MoodLevel mood,
    required int index,
    required int total,
    required double radius,
    required double t,
  }) {
    final baseAngle = (2 * math.pi * index / total) - (math.pi / 2);
    final bobOffset = math.sin(t * 2 * math.pi + index * 1.2) * 6;
    final dx = math.cos(baseAngle) * radius;
    final dy = math.sin(baseAngle) * radius + bobOffset;

    return Transform.translate(
      offset: Offset(dx, dy),
      child: MoodFaceIcon(
        mood: mood,
        size: 46,
        isSelected: index == 0,
      ),
    );
  }
}

class _GrowthSproutPainter extends CustomPainter {
  const _GrowthSproutPainter({
    required this.accentColor,
    required this.surfaceColor,
    required this.sway,
    required this.pulse,
  });

  final Color accentColor;
  final Color surfaceColor;
  final double sway;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final baseY = size.height * 0.78;

    // Ground mound
    final moundPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, baseY + 6), width: 112, height: 22),
      moundPaint,
    );

    canvas.save();
    canvas.translate(cx, baseY);
    canvas.rotate(sway);

    // Stem
    final stemPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final stemPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-8, -48, 0, -96);
    canvas.drawPath(stemPath, stemPaint);

    // Left leaf
    final leafPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    final leftLeaf = Path()
      ..moveTo(-2, -52)
      ..quadraticBezierTo(-56, -78, -52, -108)
      ..quadraticBezierTo(-16, -96, -2, -52);
    canvas.drawPath(leftLeaf, leafPaint);

    // Right leaf
    final rightLeaf = Path()
      ..moveTo(2, -74)
      ..quadraticBezierTo(58, -102, 50, -132)
      ..quadraticBezierTo(14, -118, 2, -74);
    canvas.drawPath(rightLeaf, leafPaint);

    // Leaf vein highlights
    final veinPaint = Paint()
      ..color = surfaceColor.withValues(alpha: 0.6)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-4, -56), const Offset(-38, -94), veinPaint);
    canvas.drawLine(const Offset(4, -78), const Offset(36, -116), veinPaint);

    // Floating seed/sparkle dots
    final dotPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.4 + pulse * 0.4)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(-46, -124 - pulse * 6), 4.5, dotPaint);
    canvas.drawCircle(Offset(48, -60 - pulse * 5), 3.5, dotPaint);
    canvas.drawCircle(Offset(6, -142 - pulse * 7), 5, dotPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GrowthSproutPainter oldDelegate) =>
      oldDelegate.sway != sway ||
      oldDelegate.pulse != pulse ||
      oldDelegate.accentColor != accentColor;
}
