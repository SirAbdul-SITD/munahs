import 'dart:math';

import 'letter_tile.dart';
import 'pantry_word.dart';

/// The letters of one word: the scrambled tiles and the ones the player has
/// already dropped into the answer slots, in order.
class MixingBowl {
  MixingBowl(this.target, Random rng) : tiles = scramble(target.word, rng);

  final PantryWord target;
  List<LetterTile> tiles;
  final List<int> picked = [];

  /// Shuffles [word] into tiles, never leaving the word readable as-is
  /// (unless every letter is the same, which no pantry word is).
  static List<LetterTile> scramble(String word, Random rng) {
    final tiles = [
      for (var i = 0; i < word.length; i++) LetterTile(i, word[i]),
    ];
    if (word.split('').toSet().length < 2) return tiles;
    do {
      tiles.shuffle(rng);
    } while (tiles.map((t) => t.char).join() == word);
    return tiles;
  }

  bool isPicked(int tileId) => picked.contains(tileId);

  bool get isFull => picked.length == target.length;

  /// The word spelled so far in the answer slots.
  String get spelled =>
      picked.map((id) => tiles.firstWhere((t) => t.id == id).char).join();

  /// Drops a tile into the next slot. Returns false if it was already used.
  bool pick(int tileId) {
    if (isFull || isPicked(tileId)) return false;
    if (!tiles.any((t) => t.id == tileId)) return false;
    picked.add(tileId);
    return true;
  }

  /// Takes the most recent letter back out. Returns false if empty.
  bool undo() {
    if (picked.isEmpty) return false;
    picked.removeLast();
    return true;
  }

  void clear() => picked.clear();

  /// Reorders the unpicked tiles; picked letters keep their slots.
  void reshuffle(Random rng) {
    tiles = [...tiles]..shuffle(rng);
  }

  /// The tile that correctly continues the target word, after first
  /// removing any wrong letters already placed. Null when already complete.
  int? nextCorrectTile() {
    while (picked.isNotEmpty && !target.word.startsWith(spelled)) {
      picked.removeLast();
    }
    if (picked.length >= target.length) return null;
    final need = target.word[picked.length];
    for (final t in tiles) {
      if (t.char == need && !isPicked(t.id)) return t.id;
    }
    return null;
  }
}
