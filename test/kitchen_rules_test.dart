import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:whiskword/pantry_logic/heat_curve.dart';
import 'package:whiskword/pantry_logic/kitchen_run.dart';
import 'package:whiskword/pantry_logic/mixing_bowl.dart';
import 'package:whiskword/pantry_logic/pantry_word.dart';
import 'package:whiskword/pantry_logic/recipe_book.dart';

/// Taps the tiles that spell [word], in order.
List<KitchenEvent> spell(KitchenRun run, String word) {
  final used = <int>{};
  final events = <KitchenEvent>[];
  for (final ch in word.split('')) {
    final tile = run.bowl.tiles.firstWhere(
      (t) => t.char == ch && !used.contains(t.id),
    );
    used.add(tile.id);
    events.add(run.tapTile(tile.id));
  }
  return events;
}

RecipeBook tinyBook() => RecipeBook(const [
  PantryWord('PEA', 'Vegetable'),
  PantryWord('FIG', 'Fruit'),
  PantryWord('EGG', 'Dairy'),
  PantryWord('PEAR', 'Fruit'),
  PantryWord('LIME', 'Fruit'),
  PantryWord('MANGO', 'Fruit'),
  PantryWord('BOWL', 'Kitchen tool'),
]);

void main() {
  group('scoring', () {
    test('points grow with length, level and streak; a hint halves them', () {
      expect(
        HeatCurve.points(letters: 4, course: 0, streak: 0, usedHint: false),
        40,
      );
      expect(
        HeatCurve.points(letters: 4, course: 2, streak: 1, usedHint: false),
        55,
      );
      expect(
        HeatCurve.points(letters: 4, course: 2, streak: 1, usedHint: true),
        27,
      );
      // Streak bonus is capped at 10 words.
      expect(
        HeatCurve.points(letters: 3, course: 0, streak: 50, usedHint: false),
        HeatCurve.points(letters: 3, course: 0, streak: 10, usedHint: false),
      );
    });

    test(
      'solving a word scores, advances the course and serves a new word',
      () {
        final run = KitchenRun(tinyBook(), rng: Random(1));
        final first = run.bowl.target.word;
        final events = spell(run, first);
        expect(events.last, KitchenEvent.solved);
        expect(run.score, 10 * first.length);
        expect(run.course, 1);
        expect(run.streak, 1);
        expect(run.bowl.target.word, isNot(first));
        expect(run.bowl.picked, isEmpty);
      },
    );
  });

  group('losing', () {
    test(
      'the pot boils over when steam runs out, and then nothing changes',
      () {
        final run = KitchenRun(tinyBook(), rng: Random(2));
        // No drain before the first move: the how-to hint is still showing.
        expect(run.tick(500), KitchenEvent.none);
        expect(run.phase, RunPhase.ready);
        final firstTile = run.bowl.tiles.first.id;
        run.tapTile(firstTile);
        expect(run.phase, RunPhase.cooking);
        expect(run.tick(run.curve.startSteam + 1), KitchenEvent.boiledOver);
        expect(run.isOver, isTrue);
        expect(run.steam, 0);
        final score = run.score;
        expect(run.tapTile(run.bowl.tiles.last.id), KitchenEvent.none);
        expect(run.hint(), KitchenEvent.none);
        expect(run.score, score);
      },
    );

    test(
      'a wrong word spills: costs steam, clears slots and breaks the streak',
      () {
        final run = KitchenRun(tinyBook(), rng: Random(3));
        spell(run, run.bowl.target.word);
        expect(run.streak, 1);
        final before = run.steam;
        final target = run.bowl.target.word;
        final wrong = target.split('').reversed.join();
        final events = spell(
          run,
          wrong == target ? target.substring(1) + target[0] : wrong,
        );
        expect(events.last, KitchenEvent.spilled);
        expect(run.steam, closeTo(before - run.curve.spillPenalty, 1e-9));
        expect(run.bowl.picked, isEmpty);
        expect(run.streak, 0);
      },
    );

    test('difficulty only rises: drain grows and word length bands climb', () {
      const curve = HeatCurve();
      for (var c = 0; c < 60; c++) {
        expect(curve.drainRate(c + 1), greaterThan(curve.drainRate(c)));
        final (lo, _) = RecipeBook.lengthBand(c);
        final (nextLo, _) = RecipeBook.lengthBand(c + 1);
        expect(nextLo, greaterThanOrEqualTo(lo));
      }
      // Late in a run the pot drains faster than a long word refills it in
      // a few seconds of thinking, so every run must end eventually.
      expect(curve.drainRate(60) * 6, greaterThan(curve.solveReward(8)));
    });
  });

  group('edge cases', () {
    test('a tile cannot be used twice, and undo gives it back', () {
      final run = KitchenRun(tinyBook(), rng: Random(4));
      final id = run.bowl.tiles.first.id;
      expect(run.tapTile(id), KitchenEvent.placed);
      expect(run.tapTile(id), KitchenEvent.none);
      expect(run.undo(), KitchenEvent.undone);
      expect(run.undo(), KitchenEvent.none);
      expect(run.tapTile(id), KitchenEvent.placed);
    });

    test('hint fixes wrong letters and places the right next one', () {
      final book = RecipeBook(const [PantryWord('MANGO', 'Fruit')]);
      final run = KitchenRun(book, rng: Random(5));
      final o = run.bowl.tiles.firstWhere((t) => t.char == 'O').id;
      run.tapTile(o); // wrong first letter
      expect(run.hint(), KitchenEvent.hinted);
      expect(run.bowl.spelled, 'M');
      expect(
        run.steam,
        closeTo(run.curve.startSteam - run.curve.hintCost, 1e-9),
      );
      spell(run, 'ANGO');
      expect(
        run.score,
        HeatCurve.points(letters: 5, course: 0, streak: 0, usedHint: true),
      );
      expect(run.streak, 0);
    });

    test(
      'a scramble never shows the answer, and repeated letters stay distinct',
      () {
        for (var seed = 0; seed < 200; seed++) {
          final tiles = MixingBowl.scramble('PEPPER', Random(seed));
          expect(tiles.map((t) => t.char).join(), isNot('PEPPER'));
          expect(tiles.map((t) => t.id).toSet().length, 6);
        }
      },
    );

    test('an anagram that is also a pantry word is accepted', () {
      final book = RecipeBook(const [
        PantryWord('LIME', 'Fruit'),
        PantryWord('MILE', 'Fruit'),
      ]);
      expect(book.accepts(book.words.first, 'MILE'), isTrue);
      expect(book.accepts(book.words.first, 'EMIL'), isFalse);
    });

    test('words are not repeated within a run while unused ones remain', () {
      final run = KitchenRun(tinyBook(), rng: Random(6));
      final seen = <String>[];
      for (var i = 0; i < tinyBook().words.length; i++) {
        seen.add(run.bowl.target.word);
        spell(run, run.bowl.target.word);
      }
      expect(seen.toSet().length, seen.length);
    });
  });

  group('data integrity', () {
    final book = RecipeBook.fromJson(
      File('assets/data/pantry_words.json').readAsStringSync(),
    );
    const shelves = {
      'Fruit',
      'Vegetable',
      'Herb or spice',
      'Bakery',
      'Dairy',
      'Pantry staple',
      'Kitchen tool',
      'Kitchen fixture',
    };

    test('every word is 3-8 capital letters, unique, on a known shelf', () {
      expect(book.words.length, greaterThan(200));
      final seen = <String>{};
      for (final w in book.words) {
        expect(
          RegExp(r'^[A-Z]{3,8}$').hasMatch(w.word),
          isTrue,
          reason: w.word,
        );
        expect(seen.add(w.word), isTrue, reason: 'duplicate ${w.word}');
        expect(shelves, contains(w.shelf), reason: w.toString());
        expect(w.word.split('').toSet().length, greaterThan(1));
      }
    });

    test('every difficulty band has plenty of words', () {
      for (final course in [0, 3, 6, 10, 15]) {
        final (lo, hi) = RecipeBook.lengthBand(course);
        final count = book.words
            .where((w) => w.length >= lo && w.length <= hi)
            .length;
        expect(count, greaterThan(30), reason: 'course $course');
      }
    });

    test('no blocked words reached the shipped list', () {
      const blocked = {
        'WINE',
        'BEER',
        'RUM',
        'GIN',
        'VODKA',
        'OREO',
        'MARMITE',
        'TABASCO',
        'STEIN',
        'GOBLET',
      };
      expect(book.words.where((w) => blocked.contains(w.word)), isEmpty);
    });
  });
}
