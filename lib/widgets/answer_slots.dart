import 'package:flutter/widgets.dart';

import '../theme/kitchen_palette.dart';

/// The row of blanks the player fills, one per letter of the target word.
class AnswerSlots extends StatelessWidget {
  const AnswerSlots({
    super.key,
    required this.spelled,
    required this.length,
    required this.maxWidth,
    this.flash,
  });

  final String spelled;
  final int length;
  final double maxWidth;

  /// Tints the slots briefly after a solve (green) or a spill (red).
  final Color? flash;

  @override
  Widget build(BuildContext context) {
    const gap = 6.0;
    final w = ((maxWidth - gap * (length - 1)) / length).clamp(24.0, 42.0);
    final shown = List.generate(
      length,
      (i) => i < spelled.length ? spelled[i] : '_',
    );
    return Semantics(
      label: 'Your word: ${shown.join(' ')}',
      liveRegion: true,
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < length; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: w,
              height: w * 1.2,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: flash?.withValues(alpha: 0.25) ?? KitchenPalette.flour,
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  bottom: BorderSide(
                    color: flash ?? KitchenPalette.cocoa,
                    width: 3,
                  ),
                ),
              ),
              child: Text(
                i < spelled.length ? spelled[i] : '',
                style: KitchenType.heading.copyWith(fontSize: w * 0.6),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
