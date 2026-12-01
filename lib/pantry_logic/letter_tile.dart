/// A single scrambled letter on the board. [id] stays unique even when a
/// word repeats a letter (the two Ps in PEPPER are different tiles).
class LetterTile {
  const LetterTile(this.id, this.char);

  final int id;
  final String char;
}
