import 'package:flutter/material.dart';

import '../../features/mood/data/models/mood_entry.dart';
import '../theme/app_colors.dart';

class MoodFaceIcon extends StatelessWidget {
  const MoodFaceIcon({super.key, required this.mood, this.size = 44});

  final MoodLevel mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MoodFacePainter(mood),
    );
  }
}

class _MoodFacePainter extends CustomPainter {
  const _MoodFacePainter(this.mood);

  final MoodLevel mood;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 40);
    final ink = Paint()
      ..color = AppColors.moodInk
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = AppColors.moodInk;
    canvas.drawCircle(const Offset(20, 20), 20, Paint()..color = mood.color);

    for (final x in [14.0, 26.0]) {
      if (mood == MoodLevel.great) {
        canvas.drawPath(
          Path()
            ..moveTo(x - 2, 17)
            ..quadraticBezierTo(x, 13, x + 2, 17),
          ink,
        );
      } else {
        canvas.drawCircle(
          Offset(x, 17),
          mood == MoodLevel.anxious ? 1.8 : 1.45,
          fill,
        );
      }
    }

    switch (mood) {
      case MoodLevel.great:
        canvas.drawPath(
          Path()
            ..moveTo(13, 22)
            ..quadraticBezierTo(20, 24, 27, 22)
            ..quadraticBezierTo(20, 34, 13, 22),
          ink,
        );
      case MoodLevel.good:
        canvas.drawPath(
          Path()
            ..moveTo(15, 23)
            ..quadraticBezierTo(20, 30, 25, 23),
          ink,
        );
      case MoodLevel.okay:
        canvas.drawLine(const Offset(16, 25), const Offset(24, 25), ink);
      case MoodLevel.low:
        canvas.drawPath(
          Path()
            ..moveTo(15, 27)
            ..quadraticBezierTo(20, 21, 25, 27),
          ink,
        );
      case MoodLevel.anxious:
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(20, 26), width: 5, height: 6),
          ink,
        );
        canvas.drawPath(
          Path()
            ..moveTo(11, 13)
            ..quadraticBezierTo(14, 13, 16, 11)
            ..moveTo(24, 11)
            ..quadraticBezierTo(26, 13, 29, 13),
          ink,
        );
    }
  }

  @override
  bool shouldRepaint(_MoodFacePainter oldDelegate) => oldDelegate.mood != mood;
}
