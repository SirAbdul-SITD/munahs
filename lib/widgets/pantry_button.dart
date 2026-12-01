import 'package:flutter/widgets.dart';

import '../theme/kitchen_palette.dart';

/// A chunky rounded button that sinks slightly when pressed. Exposes a
/// button node to screen readers with [label].
class PantryButton extends StatefulWidget {
  const PantryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.fill = KitchenPalette.tomato,
    this.ink = KitchenPalette.flour,
    this.height = 56,
    this.fontSize = 20,
    this.leading,
  });

  final String label;
  final String? semanticLabel;
  final VoidCallback? onPressed;
  final Color fill;
  final Color ink;
  final double height;
  final double fontSize;
  final Widget? leading;

  @override
  State<PantryButton> createState() => _PantryButtonState();
}

class _PantryButtonState extends State<PantryButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final depth = _down ? 1.0 : 4.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          height: widget.height,
          margin: EdgeInsets.only(top: 4 - depth),
          decoration: BoxDecoration(
            color: enabled ? widget.fill : KitchenPalette.steelLight,
            borderRadius: BorderRadius.circular(widget.height / 2.6),
            boxShadow: [
              BoxShadow(
                color: KitchenPalette.cocoa.withValues(alpha: 0.35),
                offset: Offset(0, depth),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.leading != null) ...[
                  widget.leading!,
                  const SizedBox(width: 8),
                ],
                Text(
                  widget.label,
                  maxLines: 1,
                  style: KitchenType.label.copyWith(
                    color: widget.ink,
                    fontSize: widget.fontSize,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
