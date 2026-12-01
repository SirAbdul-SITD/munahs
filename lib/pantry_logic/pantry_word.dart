/// One entry from the Whiskword pantry: an uppercase word and the shelf
/// (category) shown to the player as a clue.
class PantryWord {
  const PantryWord(this.word, this.shelf);

  final String word;
  final String shelf;

  int get length => word.length;

  /// Letters sorted A..Z, used to accept any pantry word that is an exact
  /// rearrangement of the target (for example two fruits sharing letters).
  String get letterKey => (word.split('')..sort()).join();

  @override
  String toString() => '$word ($shelf)';
}
