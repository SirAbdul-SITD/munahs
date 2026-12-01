import 'package:flutter/widgets.dart';

import '../theme/kitchen_palette.dart';

/// One scrambled letter tile. Used tiles fade to an empty socket.
class LetterTileButton extends StatelessWidget {
  const LetterTileButton({
    super.key,
    required this.char,
    required this.used,
    required this.size,
    required this.onTap,
  });

  final String char;
  final bool used;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: !used,
      label: 'Letter $char',
      onTap: used ? null : onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: used ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: used ? KitchenPalette.cream : KitchenPalette.tileFace,
            borderRadius: BorderRadius.circular(size * 0.22),
            border: Border.all(
              color: used ? KitchenPalette.steelLight : KitchenPalette.copper,
              width: 2,
            ),
            boxShadow: used
                ? const []
                : const [
                    BoxShadow(
                      color: KitchenPalette.cinnamon,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: used
              ? null
              : Text(
                  char,
                  style: KitchenType.heading.copyWith(fontSize: size * 0.5),
                ),
        ),
      ),
    );
  }
}
