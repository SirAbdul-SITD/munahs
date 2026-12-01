import 'package:flutter/widgets.dart';

/// Two rounded bars: the pause symbol, drawn so no icon font is needed.
class PauseGlyphPainter extends CustomPainter {
  const PauseGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width * 0.28;
    for (final x in [size.width * 0.16, size.width * 0.56]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height * 0.12, w, size.height * 0.76),
          Radius.circular(w / 3),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant PauseGlyphPainter old) => old.color != color;
}
