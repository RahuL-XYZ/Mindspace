import 'package:flutter/material.dart';

import '../../data/models/soundscape.dart';

/// Displays the soundscape photography asset when bundled, falling back to an
/// intentional nature-inspired layered gradient and motif without asset errors.
class SoundscapeArtwork extends StatelessWidget {
  const SoundscapeArtwork({
    super.key,
    required this.soundscape,
    this.showFallbackMotif = true,
  });

  final Soundscape soundscape;
  final bool showFallbackMotif;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      soundscape.imageAsset,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _FallbackNatureBackdrop(
        palette: soundscape.palette,
        showMotif: showFallbackMotif,
      ),
    );
  }
}

class _FallbackNatureBackdrop extends StatelessWidget {
  const _FallbackNatureBackdrop({
    required this.palette,
    required this.showMotif,
  });

  final SoundscapePalette palette;
  final bool showMotif;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.topColor, palette.bottomColor],
        ),
      ),
      child: showMotif
          ? CustomPaint(
              painter: _OrganicBackdropPainter(palette.accentColor),
              child: Center(
                child: Icon(
                  palette.icon,
                  size: 42,
                  color: palette.accentColor.withValues(alpha: 0.24),
                ),
              ),
            )
          : CustomPaint(painter: _OrganicBackdropPainter(palette.accentColor)),
    );
  }
}

class _OrganicBackdropPainter extends CustomPainter {
  const _OrganicBackdropPainter(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final haloPaint = Paint()
      ..color = accent.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.22),
      size.shortestSide * 0.36,
      haloPaint,
    );

    final hillPaint = Paint()
      ..color = accent.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.56,
        size.width * 0.68,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.75,
        size.width,
        size.height * 0.66,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, hillPaint);
  }

  @override
  bool shouldRepaint(covariant _OrganicBackdropPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
