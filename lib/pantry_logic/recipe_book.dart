import 'dart:convert';
import 'dart:math';

import 'pantry_word.dart';

/// The full word list plus the rules for picking a fair next word.
class RecipeBook {
  RecipeBook(List<PantryWord> words)
    : _words = List.unmodifiable(words),
      _byKey = _indexByLetters(words);

  /// Parses the JSON shipped in assets/data/pantry_words.json.
  factory RecipeBook.fromJson(String source) {
    final decoded = jsonDecode(source) as Map<String, dynamic>;
    final raw = decoded['words'] as List<dynamic>;
    return RecipeBook([
      for (final item in raw.cast<Map<String, dynamic>>())
        PantryWord(item['word'] as String, item['shelf'] as String),
    ]);
  }

  final List<PantryWord> _words;
  final Map<String, Set<String>> _byKey;

  List<PantryWord> get words => _words;

  static Map<String, Set<String>> _indexByLetters(List<PantryWord> words) {
    final map = <String, Set<String>>{};
    for (final w in words) {
      map.putIfAbsent(w.letterKey, () => <String>{}).add(w.word);
    }
    return map;
  }

  /// True when [guess] is a pantry word made of exactly the target's letters.
  bool accepts(PantryWord target, String guess) {
    if (guess == target.word) return true;
    return _byKey[target.letterKey]?.contains(guess) ?? false;
  }

  /// Shortest and longest word length served at a given course (level).
  static (int, int) lengthBand(int course) {
    if (course < 3) return (3, 4);
    if (course < 6) return (4, 5);
    if (course < 10) return (5, 6);
    if (course < 15) return (6, 7);
    return (7, 8);
  }

  /// Picks an unused word for [course]. Widens the band if every word in it
  /// was already served, and finally allows repeats so a run never stalls.
  PantryWord pick(int course, Set<String> served, Random rng) {
    final (lo, hi) = lengthBand(course);
    for (var widen = 0; widen <= 5; widen++) {
      final pool = _words
          .where(
            (w) =>
                w.length >= lo - widen &&
                w.length <= hi + widen &&
                !served.contains(w.word),
          )
          .toList();
      if (pool.isNotEmpty) return pool[rng.nextInt(pool.length)];
    }
    return _words[rng.nextInt(_words.length)];
  }
}
