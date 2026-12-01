import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/kitchen_palette.dart';

/// Home-screen emblem: a mixing bowl, a balloon whisk and letter tiles
/// tumbling out of the batter.
class EmblemPainter extends CustomPainter {
  const EmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    final c = Offset(s / 2, s / 2);

    // Plate disc behind everything.
    canvas.drawCircle(c, s * 0.48, Paint()..color = KitchenPalette.butter);
    canvas.drawCircle(
      c,
      s * 0.48,
      Paint()
        ..color = KitchenPalette.copper
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025,
    );

    // Whisk handle and wires, leaning into the bowl.
    canvas.save();
    canvas.translate(s * 0.56, s * 0.46);
    canvas.rotate(math.pi / 7);
    final handle = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, -s * 0.30),
        width: s * 0.07,
        height: s * 0.22,
      ),
      Radius.circular(s * 0.035),
    );
    canvas.drawRRect(handle, Paint()..color = KitchenPalette.cocoa);
    final wire = Paint()
      ..color = KitchenPalette.steel
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018;
    for (final spread in [0.05, 0.11, 0.17]) {
      final path = Path()
        ..moveTo(-s * 0.02, -s * 0.19)
        ..cubicTo(
          -s * spread * 1.4,
          -s * 0.05,
          -s * spread,
          s * 0.12,
          0,
          s * 0.14,
        )
        ..cubicTo(
          s * spread,
          s * 0.12,
          s * spread * 1.4,
          -s * 0.05,
          s * 0.02,
          -s * 0.19,
        );
      canvas.drawPath(path, wire);
    }
    canvas.restore();

    // Bowl.
    final bowlRect = Rect.fromLTWH(s * 0.16, s * 0.48, s * 0.68, s * 0.34);
    final bowl = Path()
      ..moveTo(bowlRect.left, bowlRect.top)
      ..lineTo(bowlRect.right, bowlRect.top)
      ..arcToPoint(
        Offset(bowlRect.left, bowlRect.top),
        radius: Radius.elliptical(bowlRect.width / 2, bowlRect.height),
        clockwise: true,
      );
    canvas.drawPath(bowl, Paint()..color = KitchenPalette.tomato);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bowlRect.left - s * 0.03,
          bowlRect.top - s * 0.035,
          bowlRect.width + s * 0.06,
          s * 0.07,
        ),
        Radius.circular(s * 0.035),
      ),
      Paint()..color = KitchenPalette.cream,
    );
    // Batter swirl on the rim.
    canvas.drawOval(
      Rect.fromLTWH(
        bowlRect.left + s * 0.02,
        bowlRect.top - s * 0.02,
        bowlRect.width - s * 0.04,
        s * 0.04,
      ),
      Paint()..color = KitchenPalette.tileFace,
    );
    // Highlight arc on the left of the bowl.
    canvas.drawArc(
      Rect.fromLTWH(
        bowlRect.left + s * 0.05,
        bowlRect.top - bowlRect.height + s * 0.05,
        bowlRect.width - s * 0.1,
        bowlRect.height * 2 - s * 0.1,
      ),
      math.pi * 0.72,
      math.pi * 0.18,
      false,
      Paint()
        ..color = KitchenPalette.flour.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.025,
    );

    // Letter tiles hopping out of the bowl.
    _tile(canvas, Offset(s * 0.27, s * 0.30), s * 0.17, -0.25, 'W');
    _tile(canvas, Offset(s * 0.43, s * 0.19), s * 0.13, 0.18, 'O');
    _tile(canvas, Offset(s * 0.30, s * 0.10), s * 0.10, -0.1, 'R');
  }

  void _tile(
    Canvas canvas,
    Offset centre,
    double side,
    double turn,
    String letter,
  ) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(turn);
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: side, height: side),
      Radius.circular(side * 0.22),
    );
    canvas.drawRRect(
      r.shift(Offset(0, side * 0.08)),
      Paint()..color = KitchenPalette.cinnamon,
    );
    canvas.drawRRect(r, Paint()..color = KitchenPalette.tileFace);
    canvas.drawRRect(
      r,
      Paint()
        ..color = KitchenPalette.copper
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.06,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: letter,
        style: TextStyle(
          color: KitchenPalette.cocoa,
          fontSize: side * 0.62,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant EmblemPainter oldDelegate) => false;
}
