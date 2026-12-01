import 'package:flutter/widgets.dart';

import '../theme/kitchen_palette.dart';

/// A dimmed full-screen veil with a recipe-card style panel in the middle.
/// Blocks taps and screen-reader focus on whatever is underneath.
class KitchenPanel extends StatelessWidget {
  const KitchenPanel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return BlockSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: ColoredBox(
          color: KitchenPalette.veil,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  decoration: BoxDecoration(
                    color: KitchenPalette.flour,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: KitchenPalette.butter, width: 4),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in children)
                        Semantics(container: true, child: child),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
