import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/kitchen_palette.dart';

/// The heat meter: a pot whose water rises and bubbles harder as the run
/// heats up. [clock] is game time in seconds, so it freezes while paused.
class PotGaugePainter extends CustomPainter {
  const PotGaugePainter({required this.heat, required this.clock});

  final double heat;
  final double clock;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final potW = math.min(size.width * 0.62, h * 1.25);
    final potH = h * 0.58;
    final left = (size.width - potW) / 2;
    final top = h - potH - h * 0.06;
    final pot = Rect.fromLTWH(left, top, potW, potH);
    final hot = Color.lerp(KitchenPalette.basil, KitchenPalette.tomato, heat)!;

    // Burner flames under the pot, taller when hotter.
    final flame = Paint()..color = KitchenPalette.copper.withValues(alpha: 0.9);
    for (var i = 0; i < 5; i++) {
      final x = left + potW * (0.18 + i * 0.16);
      final flick = math.sin(clock * 9 + i * 1.7) * 0.25 + 1;
      final fh = h * 0.05 * (0.6 + heat) * flick;
      final path = Path()
        ..moveTo(x - potW * 0.035, pot.bottom + h * 0.055)
        ..quadraticBezierTo(
          x,
          pot.bottom + h * 0.055 - fh * 2,
          x + potW * 0.035,
          pot.bottom + h * 0.055,
        )
        ..close();
      canvas.drawPath(path, flame);
    }

    // Lid jitters when close to boiling over.
    final rattle = heat > 0.75
        ? math.sin(clock * 40) * (heat - 0.75) * h * 0.04
        : 0.0;

    // Pot body with water inside.
    final body = RRect.fromRectAndCorners(
      pot,
      bottomLeft: Radius.circular(potW * 0.12),
      bottomRight: Radius.circular(potW * 0.12),
    );
    canvas.drawRRect(body, Paint()..color = KitchenPalette.steel);
    canvas.save();
    canvas.clipRRect(body.deflate(potW * 0.035));
    final level = pot.bottom - potH * (0.2 + 0.78 * heat);
    final water = Path()..moveTo(pot.left, pot.bottom);
    for (var x = 0.0; x <= potW; x += 4) {
      final wave =
          math.sin(x / potW * math.pi * 4 + clock * (2 + heat * 6)) *
          h *
          0.012 *
          (0.5 + heat);
      water.lineTo(pot.left + x, level + wave);
    }
    water
      ..lineTo(pot.right, pot.bottom)
      ..close();
    canvas.drawPath(water, Paint()..color = hot.withValues(alpha: 0.85));
    final rng = math.Random(11);
    final bubble = Paint()..color = KitchenPalette.flour.withValues(alpha: 0.7);
    final count = (4 + heat * 14).round();
    for (var i = 0; i < count; i++) {
      final bx = pot.left + potW * (0.1 + rng.nextDouble() * 0.8);
      final speed = 0.3 + rng.nextDouble() * 0.7;
      final t = (clock * speed * (0.6 + heat * 1.6) + rng.nextDouble()) % 1.0;
      final by = pot.bottom - (pot.bottom - level) * t;
      canvas.drawCircle(
        Offset(bx, by),
        h * 0.012 * (1 + rng.nextDouble()),
        bubble,
      );
    }
    canvas.restore();

    // Handles and rim.
    final handle = Paint()..color = KitchenPalette.cocoa;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          pot.left - potW * 0.1,
          top + potH * 0.12,
          potW * 0.12,
          potH * 0.12,
        ),
        Radius.circular(potH * 0.06),
      ),
      handle,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          pot.right - potW * 0.02,
          top + potH * 0.12,
          potW * 0.12,
          potH * 0.12,
        ),
        Radius.circular(potH * 0.06),
      ),
      handle,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          pot.left - potW * 0.03,
          top - h * 0.02,
          potW * 1.06,
          h * 0.04,
        ),
        Radius.circular(h * 0.02),
      ),
      Paint()..color = KitchenPalette.steelLight,
    );

    // Lid floating just above the rim.
    final lidY = top - h * 0.07 - rattle.abs();
    canvas.save();
    canvas.translate(size.width / 2, lidY);
    canvas.rotate(rattle / h * 2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: potW * 0.98,
        height: h * 0.07,
      ),
      Paint()..color = KitchenPalette.steel,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -h * 0.045),
          width: potW * 0.16,
          height: h * 0.05,
        ),
        Radius.circular(h * 0.02),
      ),
      handle,
    );
    canvas.restore();

    // Steam wisps: more of them, and taller, as the heat climbs.
    final steam = Paint()
      ..color = KitchenPalette.steelLight.withValues(alpha: 0.35 + heat * 0.5)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = h * 0.025;
    final wisps = 1 + (heat * 4).round();
    for (var i = 0; i < wisps; i++) {
      final x0 = size.width / 2 + (i - (wisps - 1) / 2) * potW * 0.18;
      final rise = (clock * 0.6 + i * 0.37) % 1.0;
      final y0 = lidY - h * 0.08 - rise * h * 0.12;
      final len = h * (0.06 + 0.1 * heat);
      final path = Path()..moveTo(x0, y0);
      path.cubicTo(
        x0 - h * 0.04,
        y0 - len * 0.33,
        x0 + h * 0.04,
        y0 - len * 0.66,
        x0,
        y0 - len,
      );
      if (y0 - len > 0) canvas.drawPath(path, steam);
    }
  }

  @override
  bool shouldRepaint(covariant PotGaugePainter old) =>
      old.heat != heat || old.clock != clock;
}
