import 'package:flutter/widgets.dart';

import '../painters/emblem_painter.dart';
import '../theme/kitchen_palette.dart';
import '../widgets/pantry_button.dart';
import '../widgets/stove_switch.dart';

/// Title screen: emblem, record, Start, and the two audio switches.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.bestScore,
    required this.musicOn,
    required this.soundOn,
    required this.onStart,
    required this.onMusic,
    required this.onSound,
  });

  final int bestScore;
  final bool musicOn;
  final bool soundOn;
  final VoidCallback onStart;
  final ValueChanged<bool> onMusic;
  final ValueChanged<bool> onSound;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Semantics(
                container: true,
                image: true,
                label: 'Whiskword emblem: a whisk and letter tiles in a mixing bowl',
                child: const CustomPaint(painter: EmblemPainter()),
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              container: true,
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Whiskword', style: KitchenType.title, maxLines: 1),
              ),
            ),
            Text(
              'Unscramble the kitchen before the pot boils over',
              textAlign: TextAlign.center,
              style: KitchenType.small.copyWith(color: KitchenPalette.cinnamon),
            ),
            const SizedBox(height: 14),
            Center(
              child: Semantics(
                container: true,
                label: 'Best score: $bestScore',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: KitchenPalette.butter,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Best score: $bestScore',
                    style: KitchenType.label,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            PantryButton(
              label: 'Start',
              onPressed: onStart,
              height: 64,
              fontSize: 26,
            ),
            const SizedBox(height: 14),
            StoveSwitch(label: 'Music', value: musicOn, onChanged: onMusic),
            const SizedBox(height: 10),
            StoveSwitch(label: 'Sound', value: soundOn, onChanged: onSound),
          ],
        ),
      ),
    );
  }
}
