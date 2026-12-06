import 'package:flutter/material.dart';

enum WellnessMotif { sprig, wind, ridge, branches, stillness, journal }

/// Original line illustrations, drawn with the card's theme accent.
class WellnessIllustration extends StatelessWidget {
  const WellnessIllustration({
    super.key,
    required this.motif,
    required this.color,
    this.size = 48,
  });

  final WellnessMotif motif;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _WellnessPainter(motif, color),
      ),
    );
  }
}

class _WellnessPainter extends CustomPainter {
  const _WellnessPainter(this.motif, this.color);

  final WellnessMotif motif;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final wash = Paint()..color = color.withValues(alpha: 0.12);

    switch (motif) {
      case WellnessMotif.sprig:
        final stem = Path()
          ..moveTo(11, 43)
          ..cubicTo(22, 38, 22, 18, 34, 7);
        canvas.drawPath(stem, line);
        final lowerLeaf = Path()
          ..moveTo(19, 32)
          ..quadraticBezierTo(6, 30, 6, 18)
          ..quadraticBezierTo(20, 19, 19, 32)
          ..close();
        final upperLeaf = Path()
          ..moveTo(24, 24)
          ..quadraticBezierTo(31, 12, 43, 16)
          ..quadraticBezierTo(35, 29, 24, 24)
          ..close();
        for (final leaf in [lowerLeaf, upperLeaf]) {
          canvas.drawPath(leaf, wash);
          canvas.drawPath(leaf, line);
        }
      case WellnessMotif.wind:
        for (final offset in [0.0, 8.0, 16.0]) {
          final wave = Path()
            ..moveTo(4 + offset / 4, 19 + offset)
            ..cubicTo(
              16,
              6 + offset,
              27,
              30 + offset,
              44 - offset / 4,
              13 + offset,
            );
          canvas.drawPath(wave, line);
        }
      case WellnessMotif.ridge:
        final ridge = Path()
          ..moveTo(4, 36)
          ..lineTo(16, 17)
          ..lineTo(23, 26)
          ..lineTo(32, 12)
          ..lineTo(44, 36)
          ..close();
        canvas.drawPath(ridge, wash);
        canvas.drawPath(ridge, line);
        canvas.drawLine(const Offset(10, 41), const Offset(39, 41), line);
      case WellnessMotif.branches:
        final paths = Path()
          ..moveTo(24, 41)
          ..lineTo(24, 26)
          ..quadraticBezierTo(24, 17, 13, 12)
          ..moveTo(24, 30)
          ..quadraticBezierTo(33, 25, 36, 15)
          ..moveTo(24, 23)
          ..lineTo(25, 8);
        canvas.drawPath(paths, line);
        for (final tip in [
          const Offset(13, 12),
          const Offset(36, 15),
          const Offset(25, 8),
        ]) {
          canvas.drawCircle(tip, 3.3, wash);
          canvas.drawCircle(tip, 3.3, line);
        }
      case WellnessMotif.stillness:
        final moon = Path()
          ..moveTo(29, 8)
          ..cubicTo(15, 6, 12, 24, 24, 29)
          ..quadraticBezierTo(31, 32, 37, 25)
          ..cubicTo(26, 26, 22, 16, 29, 8)
          ..close();
        canvas.drawPath(moon, wash);
        canvas.drawPath(moon, line);
        canvas.drawLine(const Offset(9, 36), const Offset(39, 36), line);
        canvas.drawLine(const Offset(15, 41), const Offset(33, 41), line);
      case WellnessMotif.journal:
        final book = Path()
          ..moveTo(24, 15)
          ..quadraticBezierTo(16, 9, 7, 13)
          ..lineTo(7, 34)
          ..quadraticBezierTo(16, 30, 24, 36)
          ..quadraticBezierTo(32, 30, 41, 34)
          ..lineTo(41, 13)
          ..quadraticBezierTo(32, 9, 24, 15)
          ..close();
        canvas.drawPath(book, wash);
        canvas.drawPath(book, line);
        canvas.drawLine(const Offset(24, 15), const Offset(24, 36), line);
        canvas.drawLine(const Offset(30, 21), const Offset(36, 19), line);
        canvas.drawLine(const Offset(30, 26), const Offset(36, 24), line);
    }
  }

  @override
  bool shouldRepaint(_WellnessPainter oldDelegate) =>
      oldDelegate.motif != motif || oldDelegate.color != color;
}
