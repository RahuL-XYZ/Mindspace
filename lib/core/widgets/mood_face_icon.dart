import 'package:flutter/material.dart';
import '../../features/mood/data/models/mood_entry.dart';

/// Custom-painted expressive circular mood face matching the illustrated
/// mood avatars in the Mindspace reference design.
class MoodFaceIcon extends StatelessWidget {
  const MoodFaceIcon({
    super.key,
    required this.mood,
    this.size = 44,
    this.isSelected = false,
  });

  final MoodLevel mood;
  final double size;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: mood.color.withValues(alpha: 0.45),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: _MoodFacePainter(mood: mood),
      ),
    );
  }
}

class _MoodFacePainter extends CustomPainter {
  const _MoodFacePainter({required this.mood});

  final MoodLevel mood;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Base circle
    final bgPaint = Paint()..color = mood.color;
    canvas.drawCircle(center, radius, bgPaint);

    // Subtle top-left highlight
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(center.dx - radius * 0.22, center.dy - radius * 0.25),
      radius * 0.42,
      highlightPaint,
    );

    final ink = Paint()
      ..color = const Color(0xFF1E1E1E)
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final fillInk = Paint()
      ..color = const Color(0xFF1E1E1E)
      ..style = PaintingStyle.fill;

    final eyeY = center.dy - radius * 0.1;
    final eyeDx = radius * 0.32;

    switch (mood) {
      case MoodLevel.great:
        // Happy open/sparkle eyes + big smile
        canvas.drawCircle(
          Offset(center.dx - eyeDx, eyeY),
          radius * 0.1,
          fillInk,
        );
        canvas.drawCircle(
          Offset(center.dx + eyeDx, eyeY),
          radius * 0.1,
          fillInk,
        );
        final smile = Path()
          ..moveTo(center.dx - radius * 0.36, center.dy + radius * 0.14)
          ..quadraticBezierTo(
            center.dx,
            center.dy + radius * 0.56,
            center.dx + radius * 0.36,
            center.dy + radius * 0.14,
          );
        canvas.drawPath(smile, ink);

      case MoodLevel.good:
        // Soft dot eyes + gentle smile
        canvas.drawCircle(
          Offset(center.dx - eyeDx, eyeY),
          radius * 0.09,
          fillInk,
        );
        canvas.drawCircle(
          Offset(center.dx + eyeDx, eyeY),
          radius * 0.09,
          fillInk,
        );
        final smile = Path()
          ..moveTo(center.dx - radius * 0.28, center.dy + radius * 0.18)
          ..quadraticBezierTo(
            center.dx,
            center.dy + radius * 0.42,
            center.dx + radius * 0.28,
            center.dy + radius * 0.18,
          );
        canvas.drawPath(smile, ink);

      case MoodLevel.okay:
        // Calm neutral eyes + straight/gentle line mouth
        canvas.drawCircle(
          Offset(center.dx - eyeDx, eyeY),
          radius * 0.085,
          fillInk,
        );
        canvas.drawCircle(
          Offset(center.dx + eyeDx, eyeY),
          radius * 0.085,
          fillInk,
        );
        canvas.drawLine(
          Offset(center.dx - radius * 0.24, center.dy + radius * 0.24),
          Offset(center.dx + radius * 0.24, center.dy + radius * 0.24),
          ink,
        );

      case MoodLevel.low:
        // Closed squinting > < eyes + small wavy/frown mouth (like Tue in ref)
        final leftEye = Path()
          ..moveTo(center.dx - eyeDx - radius * 0.1, eyeY - radius * 0.08)
          ..lineTo(center.dx - eyeDx + radius * 0.06, eyeY)
          ..lineTo(center.dx - eyeDx - radius * 0.1, eyeY + radius * 0.08);
        final rightEye = Path()
          ..moveTo(center.dx + eyeDx + radius * 0.1, eyeY - radius * 0.08)
          ..lineTo(center.dx + eyeDx - radius * 0.06, eyeY)
          ..lineTo(center.dx + eyeDx + radius * 0.1, eyeY + radius * 0.08);
        canvas.drawPath(leftEye, ink);
        canvas.drawPath(rightEye, ink);
        final mouth = Path()
          ..moveTo(center.dx - radius * 0.2, center.dy + radius * 0.3)
          ..quadraticBezierTo(
            center.dx,
            center.dy + radius * 0.14,
            center.dx + radius * 0.2,
            center.dy + radius * 0.3,
          );
        canvas.drawPath(mouth, ink);

      case MoodLevel.anxious:
        // Furrowed brows + tense eyes + small tense mouth (like Mon in ref)
        canvas.drawLine(
          Offset(center.dx - eyeDx - radius * 0.14, eyeY - radius * 0.22),
          Offset(center.dx - eyeDx + radius * 0.12, eyeY - radius * 0.08),
          ink,
        );
        canvas.drawLine(
          Offset(center.dx + eyeDx + radius * 0.14, eyeY - radius * 0.22),
          Offset(center.dx + eyeDx - radius * 0.12, eyeY - radius * 0.08),
          ink,
        );
        canvas.drawCircle(
          Offset(center.dx - eyeDx, eyeY + radius * 0.04),
          radius * 0.085,
          fillInk,
        );
        canvas.drawCircle(
          Offset(center.dx + eyeDx, eyeY + radius * 0.04),
          radius * 0.085,
          fillInk,
        );
        final frown = Path()
          ..moveTo(center.dx - radius * 0.24, center.dy + radius * 0.34)
          ..quadraticBezierTo(
            center.dx,
            center.dy + radius * 0.16,
            center.dx + radius * 0.24,
            center.dy + radius * 0.34,
          );
        canvas.drawPath(frown, ink);
    }
  }

  @override
  bool shouldRepaint(covariant _MoodFacePainter oldDelegate) =>
      oldDelegate.mood != mood;
}
