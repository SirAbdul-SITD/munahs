import 'dart:math';

import 'heat_curve.dart';
import 'mixing_bowl.dart';
import 'recipe_book.dart';

/// Where a run is: waiting for the first tap, cooking, or boiled over.
enum RunPhase { ready, cooking, boiledOver }

/// What the last action did, so the screen can play a sound and react.
enum KitchenEvent {
  none,
  placed,
  undone,
  shuffled,
  hinted,
  solved,
  spilled,
  boiledOver,
}

/// The whole state of one Whiskword run. Pure Dart: no Flutter imports.
class KitchenRun {
  KitchenRun(this.book, {Random? rng, this.curve = const HeatCurve()})
    : _rng = rng ?? Random() {
    steam = curve.startSteam;
    _serveNext();
  }

  final RecipeBook book;
  final HeatCurve curve;
  final Random _rng;

  RunPhase phase = RunPhase.ready;
  int score = 0;

  /// Words solved so far; also the difficulty level.
  int course = 0;

  /// Words in a row solved with no spill and no hint.
  int streak = 0;
  late double steam;
  late MixingBowl bowl;
  bool _hintUsedThisWord = false;
  int lastPoints = 0;
  String lastSolved = '';
  final Set<String> served = {};

  bool get isOver => phase == RunPhase.boiledOver;

  /// 0 = cold pot, 1 = boiling over.
  double get heat => 1 - (steam / curve.maxSteam).clamp(0.0, 1.0);

  void _serveNext() {
    final word = book.pick(course, served, _rng);
    served.add(word.word);
    bowl = MixingBowl(word, _rng);
    _hintUsedThisWord = false;
  }

  void _wake() {
    if (phase == RunPhase.ready) phase = RunPhase.cooking;
  }

  /// Advances the clock by [seconds]. Only drains while cooking.
  KitchenEvent tick(double seconds) {
    if (phase != RunPhase.cooking || seconds <= 0) return KitchenEvent.none;
    steam -= curve.drainRate(course) * seconds;
    return _checkBoil();
  }

  KitchenEvent _checkBoil() {
    if (steam <= 0) {
      steam = 0;
      phase = RunPhase.boiledOver;
      return KitchenEvent.boiledOver;
    }
    return KitchenEvent.none;
  }

  /// The player taps a letter tile.
  KitchenEvent tapTile(int tileId) {
    if (isOver) return KitchenEvent.none;
    if (!bowl.pick(tileId)) return KitchenEvent.none;
    _wake();
    if (!bowl.isFull) return KitchenEvent.placed;
    return _judge();
  }

  KitchenEvent _judge() {
    if (book.accepts(bowl.target, bowl.spelled)) {
      if (!_hintUsedThisWord) {
        streak++;
      }
      lastPoints = HeatCurve.points(
        letters: bowl.target.length,
        course: course,
        streak: _hintUsedThisWord ? 0 : streak - 1,
        usedHint: _hintUsedThisWord,
      );
      score += lastPoints;
      steam = min(
        curve.maxSteam,
        steam + curve.solveReward(bowl.target.length),
      );
      lastSolved = bowl.spelled;
      course++;
      _serveNext();
      return KitchenEvent.solved;
    }
    streak = 0;
    steam -= curve.spillPenalty;
    bowl.clear();
    final boiled = _checkBoil();
    return boiled == KitchenEvent.boiledOver ? boiled : KitchenEvent.spilled;
  }

  KitchenEvent undo() {
    if (isOver || !bowl.undo()) return KitchenEvent.none;
    return KitchenEvent.undone;
  }

  KitchenEvent shuffle() {
    if (isOver) return KitchenEvent.none;
    bowl.reshuffle(_rng);
    return KitchenEvent.shuffled;
  }

  /// Places the next correct letter for a steam cost. Halves the word's points.
  KitchenEvent hint() {
    if (isOver) return KitchenEvent.none;
    final id = bowl.nextCorrectTile();
    if (id == null) return KitchenEvent.none;
    _wake();
    _hintUsedThisWord = true;
    streak = 0;
    steam -= curve.hintCost;
    if (_checkBoil() == KitchenEvent.boiledOver) return KitchenEvent.boiledOver;
    bowl.pick(id);
    if (bowl.isFull) return _judge();
    return KitchenEvent.hinted;
  }
}
