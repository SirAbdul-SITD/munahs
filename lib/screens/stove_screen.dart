import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../painters/pause_glyph_painter.dart';
import '../painters/pot_gauge_painter.dart';
import '../theme/kitchen_palette.dart';
import '../widgets/answer_slots.dart';
import '../widgets/kitchen_panel.dart';
import '../widgets/letter_tile_button.dart';
import '../widgets/pantry_button.dart';
import 'stove_controller.dart';

/// The play screen. A [Ticker] drives game time; stopping it on pause
/// freezes the pot, the steam and the countdown together.
class StoveScreen extends StatefulWidget {
  const StoveScreen({
    super.key,
    required this.controller,
    required this.onMainMenu,
  });

  final StoveController controller;
  final VoidCallback onMainMenu;

  @override
  State<StoveScreen> createState() => _StoveScreenState();
}

class _StoveScreenState extends State<StoveScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastBeat = Duration.zero;
  late final AppLifecycleListener _lifecycle;

  StoveController get _stove => widget.controller;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_beat)..start();
    _stove.addListener(_syncTicker);
    _lifecycle = AppLifecycleListener(onHide: () => _stove.setPaused(true));
  }

  void _beat(Duration elapsed) {
    // Cap a single step so a stalled frame never eats a big chunk of steam.
    final dt = math.min((elapsed - _lastBeat).inMicroseconds / 1e6, 0.1);
    _lastBeat = elapsed;
    _stove.advance(dt);
  }

  void _syncTicker() {
    final shouldRun = !_stove.paused && !_stove.run.isOver;
    if (shouldRun && !_ticker.isActive) {
      _lastBeat = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _stove.removeListener(_syncTicker);
    _lifecycle.dispose();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _stove,
      builder: (context, _) {
        final run = _stove.run;
        return Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: LayoutBuilder(
                  builder: (context, box) => _board(box.maxWidth),
                ),
              ),
            ),
            if (_stove.paused) _pausePanel(),
            if (run.isOver) _boilOverPanel(),
          ],
        );
      },
    );
  }

  Widget _board(double width) {
    final run = _stove.run;
    final bowl = run.bowl;
    final tile = math.min(72.0, (width - 3 * 10) / 4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                label: 'Score ${run.score}',
                liveRegion: true,
                excludeSemantics: true,
                child: Text(
                  'Score ${run.score}',
                  style: KitchenType.heading,
                  maxLines: 1,
                ),
              ),
            ),
            Semantics(
              container: true,
              child: Text(
                'Word ${run.course + 1}',
                style: KitchenType.label.copyWith(
                  color: KitchenPalette.cinnamon,
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 104,
              child: PantryButton(
                label: 'Pause',
                height: 44,
                fontSize: 17,
                fill: KitchenPalette.cocoa,
                leading: const SizedBox(
                  width: 14,
                  height: 16,
                  child: CustomPaint(
                    painter: PauseGlyphPainter(KitchenPalette.flour),
                  ),
                ),
                onPressed: () => _stove.setPaused(true),
              ),
            ),
          ],
        ),
        Expanded(
          child: Semantics(
            container: true,
            label: 'Pot heat ${(run.heat * 100).round()} percent',
            excludeSemantics: true,
            child: CustomPaint(
              painter: PotGaugePainter(heat: run.heat, clock: _stove.clock),
              size: Size.infinite,
            ),
          ),
        ),
        Semantics(
          container: true,
          label: 'Shelf: ${bowl.target.shelf}, ${bowl.target.length} letters',
          excludeSemantics: true,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: KitchenPalette.butter,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Shelf: ${bowl.target.shelf}  ·  ${bowl.target.length} letters',
                style: KitchenType.label.copyWith(fontSize: 16),
                maxLines: 1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 62,
          child: Center(
            child: Semantics(container: true, child: _messageLine()),
          ),
        ),
        const SizedBox(height: 6),
        AnswerSlots(
          spelled: bowl.spelled,
          length: bowl.target.length,
          maxWidth: width,
          flash: _stove.slotFlash,
        ),
        const SizedBox(height: 14),
        for (final row in _rowsOf(bowl.tiles.length)) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = row.$1; i < row.$2; i++) ...[
                if (i > row.$1) const SizedBox(width: 10),
                LetterTileButton(
                  key: ValueKey('tile-${bowl.target.word}-${bowl.tiles[i].id}'),
                  char: bowl.tiles[i].char,
                  used: bowl.isPicked(bowl.tiles[i].id),
                  size: tile,
                  onTap: () => _stove.tapTile(bowl.tiles[i].id),
                ),
              ],
            ],
          ),
          if (row.$2 < bowl.tiles.length) const SizedBox(height: 12),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: PantryButton(
                label: 'Undo',
                semanticLabel: 'Undo letter',
                height: 48,
                fontSize: 17,
                fill: KitchenPalette.cinnamon,
                onPressed: bowl.picked.isEmpty ? null : _stove.undo,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PantryButton(
                label: 'Shuffle',
                semanticLabel: 'Shuffle letters',
                height: 48,
                fontSize: 17,
                fill: KitchenPalette.basil,
                onPressed: _stove.shuffle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PantryButton(
                label: 'Hint',
                semanticLabel: 'Hint, costs time',
                height: 48,
                fontSize: 17,
                fill: KitchenPalette.copper,
                onPressed: _stove.hint,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Splits n tiles into one row (up to 4) or two balanced rows.
  static List<(int, int)> _rowsOf(int n) {
    if (n <= 4) return [(0, n)];
    final top = (n + 1) ~/ 2;
    return [(0, top), (top, n)];
  }

  Widget _messageLine() {
    if (_stove.showHint) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: KitchenPalette.flour,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: KitchenPalette.copper, width: 1.5),
        ),
        child: Text(
          'Tap the letters in order to spell the kitchen word. '
          'Each word cools the pot. Let it boil over and the run ends.',
          textAlign: TextAlign.center,
          style: KitchenType.small.copyWith(fontSize: 13.5, height: 1.2),
        ),
      );
    }
    return Semantics(
      liveRegion: true,
      child: Text(
        _stove.feedback,
        textAlign: TextAlign.center,
        maxLines: 2,
        style: KitchenType.label.copyWith(
          color: _stove.feedbackColour,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _pausePanel() {
    return KitchenPanel(
      children: [
        Text('Paused', textAlign: TextAlign.center, style: KitchenType.heading),
        const SizedBox(height: 6),
        Text(
          'The pot is off the heat.',
          textAlign: TextAlign.center,
          style: KitchenType.small.copyWith(color: KitchenPalette.cinnamon),
        ),
        const SizedBox(height: 18),
        PantryButton(
          label: 'Resume',
          fill: KitchenPalette.basil,
          onPressed: () => _stove.setPaused(false),
        ),
        const SizedBox(height: 12),
        PantryButton(
          label: 'Main menu',
          fill: KitchenPalette.cinnamon,
          onPressed: widget.onMainMenu,
        ),
      ],
    );
  }

  Widget _boilOverPanel() {
    final run = _stove.run;
    return KitchenPanel(
      children: [
        Text(
          'Boiled over!',
          textAlign: TextAlign.center,
          style: KitchenType.heading.copyWith(color: KitchenPalette.tomato),
        ),
        const SizedBox(height: 10),
        Text(
          'Final score ${run.score}',
          textAlign: TextAlign.center,
          style: KitchenType.heading,
        ),
        if (_stove.newBest) ...[
          const SizedBox(height: 6),
          Text(
            'New best score!',
            textAlign: TextAlign.center,
            style: KitchenType.label.copyWith(color: KitchenPalette.basil),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Words solved: ${run.course}\nThe last word was ${_stove.missedWord}',
          textAlign: TextAlign.center,
          style: KitchenType.small.copyWith(color: KitchenPalette.cinnamon),
        ),
        const SizedBox(height: 18),
        PantryButton(
          label: 'Play again',
          fill: KitchenPalette.basil,
          onPressed: _stove.restart,
        ),
        const SizedBox(height: 12),
        PantryButton(
          label: 'Main menu',
          fill: KitchenPalette.cinnamon,
          onPressed: widget.onMainMenu,
        ),
      ],
    );
  }
}
