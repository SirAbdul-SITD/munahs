import 'package:flutter/widgets.dart';

import '../pantry_logic/kitchen_run.dart';
import '../pantry_logic/recipe_book.dart';
import '../services/cupboard_prefs.dart';
import '../services/kitchen_audio.dart';
import '../theme/kitchen_palette.dart';

/// Bridges the pure [KitchenRun] to the play screen: owns game time, pause,
/// feedback lines and sounds, and notifies listeners after every change.
class StoveController extends ChangeNotifier {
  StoveController({
    required this.book,
    required this.prefs,
    required this.audio,
  }) : run = KitchenRun(book);

  final RecipeBook book;
  final CupboardPrefs prefs;
  final KitchenAudio audio;

  KitchenRun run;
  bool paused = false;
  bool newBest = false;

  /// Game seconds elapsed; frozen while paused.
  double clock = 0;
  String feedback = '';
  Color feedbackColour = KitchenPalette.cocoa;
  Color? slotFlash;
  double _flashUntil = 0;

  /// The word on the board when the pot boiled over.
  String missedWord = '';

  bool get showHint => run.phase == RunPhase.ready;

  void advance(double seconds) {
    if (paused || run.isOver) return;
    clock += seconds;
    if (slotFlash != null && clock >= _flashUntil) slotFlash = null;
    final wasHot = run.heat;
    _react(run.tick(seconds));
    if (wasHot < 0.8 && run.heat >= 0.8 && !run.isOver) {
      _say('Careful, the pot is about to boil over!', KitchenPalette.tomato);
    }
    notifyListeners();
  }

  void tapTile(int id) => _act(() => run.tapTile(id), Clink.tap);
  void undo() => _act(run.undo, Clink.undo);
  void shuffle() => _act(run.shuffle, Clink.shuffle);
  void hint() => _act(run.hint, Clink.hint);

  void _act(KitchenEvent Function() move, Clink sound) {
    if (paused || run.isOver) return;
    final event = move();
    if (event == KitchenEvent.placed ||
        event == KitchenEvent.undone ||
        event == KitchenEvent.shuffled ||
        event == KitchenEvent.hinted) {
      audio.play(sound);
    }
    _react(event);
    notifyListeners();
  }

  void _react(KitchenEvent event) {
    switch (event) {
      case KitchenEvent.solved:
        audio.play(Clink.solve);
        _say('${run.lastSolved}! +${run.lastPoints}', KitchenPalette.basil);
        _flash(KitchenPalette.basil);
      case KitchenEvent.spilled:
        audio.play(Clink.spill);
        _say(
          'Not quite, try again. -${run.curve.spillPenalty.round()}s',
          KitchenPalette.tomato,
        );
        _flash(KitchenPalette.tomato);
      case KitchenEvent.hinted:
        _say('Hint used: half points for this word', KitchenPalette.cinnamon);
      case KitchenEvent.boiledOver:
        _finish();
      case KitchenEvent.none ||
          KitchenEvent.placed ||
          KitchenEvent.undone ||
          KitchenEvent.shuffled:
        break;
    }
  }

  void _say(String text, Color colour) {
    feedback = text;
    feedbackColour = colour;
  }

  void _flash(Color colour) {
    slotFlash = colour;
    _flashUntil = clock + 0.45;
  }

  void _finish() {
    missedWord = run.bowl.target.word;
    audio.play(Clink.boilOver);
    newBest = run.score > prefs.bestScore;
    if (newBest) prefs.offerScore(run.score);
  }

  void setPaused(bool value) {
    if (run.isOver || paused == value) return;
    paused = value;
    audio.hush(value);
    notifyListeners();
  }

  void restart() {
    run = KitchenRun(book);
    paused = false;
    newBest = false;
    clock = 0;
    feedback = '';
    slotFlash = null;
    missedWord = '';
    notifyListeners();
  }
}
