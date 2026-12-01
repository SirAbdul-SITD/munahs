import 'package:shared_preferences/shared_preferences.dart';

/// Saved player settings and record. Backed by SharedPreferencesWithCache so
/// reads are synchronous once [open] has finished.
class CupboardPrefs {
  CupboardPrefs._(this._store);

  static const _musicKey = 'whisk.music_on';
  static const _soundKey = 'whisk.sound_on';
  static const _bestKey = 'whisk.best_score';

  final SharedPreferencesWithCache _store;

  static Future<CupboardPrefs> open() async {
    final store = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_musicKey, _soundKey, _bestKey},
      ),
    );
    return CupboardPrefs._(store);
  }

  bool get musicOn => _store.getBool(_musicKey) ?? true;
  bool get soundOn => _store.getBool(_soundKey) ?? true;
  int get bestScore => _store.getInt(_bestKey) ?? 0;

  Future<void> setMusicOn(bool on) => _store.setBool(_musicKey, on);
  Future<void> setSoundOn(bool on) => _store.setBool(_soundKey, on);

  /// Stores [score] if it beats the record. Returns true when it did.
  Future<bool> offerScore(int score) async {
    if (score <= bestScore) return false;
    await _store.setInt(_bestKey, score);
    return true;
  }
}
