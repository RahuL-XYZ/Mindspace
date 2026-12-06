import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Small, theme-aware line drawing for the wellness feature cards.
class BotanicalIllustration extends StatelessWidget {
  const BotanicalIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size(64, 74),
        painter: _SprigPainter(colors.primary),
      ),
    );
  }
}

class _SprigPainter extends CustomPainter {
  const _SprigPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72, size.height / 84);
    final stroke = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color.withValues(alpha: 0.12);

    final stem = Path()
      ..moveTo(14, 80)
      ..cubicTo(33, 64, 35, 36, 58, 15);
    canvas.drawPath(stem, stroke);

    final leaves = [
      Path()
        ..moveTo(25, 65)
        ..quadraticBezierTo(4, 64, 4, 42)
        ..quadraticBezierTo(27, 45, 25, 65),
      Path()
        ..moveTo(31, 56)
        ..quadraticBezierTo(48, 44, 66, 52)
        ..quadraticBezierTo(49, 68, 31, 56),
      Path()
        ..moveTo(40, 40)
        ..quadraticBezierTo(19, 34, 23, 14)
        ..quadraticBezierTo(43, 21, 40, 40),
      Path()
        ..moveTo(47, 29)
        ..quadraticBezierTo(49, 8, 67, 4)
        ..quadraticBezierTo(68, 21, 47, 29),
    ];
    for (final leaf in leaves) {
      canvas.drawPath(leaf, fill);
      canvas.drawPath(leaf, stroke);
    }
  }

  @override
  bool shouldRepaint(_SprigPainter oldDelegate) => oldDelegate.color != color;
}
