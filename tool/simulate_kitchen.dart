// Tunes the HeatCurve: plays many runs with simple player models and prints
// how long each kind of player lasts. Run: dart run tool/simulate_kitchen.dart
import 'dart:io';
import 'dart:math';

import 'package:whiskword/pantry_logic/kitchen_run.dart';
import 'package:whiskword/pantry_logic/recipe_book.dart';

class Cook {
  const Cook(this.name, this.baseSecs, this.perLetter, this.slipChance);
  final String name;
  final double baseSecs;
  final double perLetter;
  final double slipChance;
}

void main() {
  final book = RecipeBook.fromJson(
    File('assets/data/pantry_words.json').readAsStringSync(),
  );
  const cooks = [
    Cook('sharp', 1.2, 0.55, 0.05),
    Cook('steady', 2.0, 0.9, 0.15),
    Cook('careless', 2.5, 1.3, 0.45),
  ];
  for (final cook in cooks) {
    final rng = Random(7);
    final secs = <double>[], words = <int>[], scores = <int>[];
    for (var i = 0; i < 400; i++) {
      final run = KitchenRun(book, rng: Random(i));
      var clock = 0.0;
      while (!run.isOver && clock < 3600) {
        final think =
            (cook.baseSecs + cook.perLetter * run.bowl.target.length) *
            (0.7 + rng.nextDouble() * 0.6);
        // Thinking time passes, then the player taps the letters.
        run.tick(think);
        clock += think;
        if (run.isOver) break;
        final slip = rng.nextDouble() < cook.slipChance;
        final order = slip ? _wrongOrder(run, rng) : _rightOrder(run);
        for (final id in order) {
          run.tapTile(id);
        }
      }
      secs.add(clock);
      words.add(run.course);
      scores.add(run.score);
    }
    double med(List<num> xs) =>
        (xs.toList()..sort())[xs.length ~/ 2].toDouble();
    stdout.writeln(
      '${cook.name.padRight(9)} median ${med(secs).toStringAsFixed(0)}s, '
      '${med(words).toStringAsFixed(0)} words, score ${med(scores).toStringAsFixed(0)}; '
      'longest ${secs.reduce(max).toStringAsFixed(0)}s',
    );
  }
}

List<int> _rightOrder(KitchenRun run) {
  final ids = <int>[];
  final used = <int>{};
  for (final ch in run.bowl.target.word.split('')) {
    final t = run.bowl.tiles.firstWhere(
      (t) => t.char == ch && !used.contains(t.id),
    );
    used.add(t.id);
    ids.add(t.id);
  }
  return ids;
}

List<int> _wrongOrder(KitchenRun run, Random rng) {
  final right = _rightOrder(run);
  final wrong = [...right];
  while (wrong
          .map((id) => run.bowl.tiles.firstWhere((t) => t.id == id).char)
          .join() ==
      run.bowl.target.word) {
    wrong.shuffle(rng);
  }
  return wrong;
}
