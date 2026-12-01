import 'package:flutter/widgets.dart';

import '../theme/kitchen_palette.dart';

/// A labelled on/off switch drawn like a stove knob slider.
class StoveSwitch extends StatelessWidget {
  const StoveSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      toggled: value,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: KitchenPalette.flour,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: KitchenPalette.butter, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: KitchenType.label, maxLines: 1),
              ),
              Text(
                value ? 'On' : 'Off',
                style: KitchenType.small.copyWith(
                  color: value ? KitchenPalette.basil : KitchenPalette.steel,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 52,
                height: 30,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: value
                      ? KitchenPalette.basil
                      : KitchenPalette.steelLight,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 160),
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: KitchenPalette.flour,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
