import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short sounds the game can make.
enum Clink { tap, undo, shuffle, hint, solve, spill, boilOver }

/// Which looping track should be playing.
enum Tune { none, parlour, stove }

/// Music and effects. One looping player for music, plus a small round-robin
/// of low-latency players per effect so quick taps can overlap.
class KitchenAudio {
  /// Starts with the saved music and sound switches.
  KitchenAudio(this._musicOn, this._soundOn);

  static const _clinkFiles = {
    Clink.tap: 'sfx/tap.wav',
    Clink.undo: 'sfx/undo.wav',
    Clink.shuffle: 'sfx/shuffle.wav',
    Clink.hint: 'sfx/hint.wav',
    Clink.solve: 'sfx/solve.wav',
    Clink.spill: 'sfx/spill.wav',
    Clink.boilOver: 'sfx/boil_over.wav',
  };
  static const _tuneFiles = {
    Tune.parlour: 'music/parlour_loop.wav',
    Tune.stove: 'music/stove_loop.wav',
  };
  static const _voices = 3;

  bool _musicOn;
  bool _soundOn;

  /// Browsers refuse audio until the player touches the page, so on web the
  /// music waits for [unlock] instead of failing noisily at launch.
  bool _unlocked = !kIsWeb;
  Tune _wanted = Tune.none;
  Tune _loaded = Tune.none;
  final AudioPlayer _music = AudioPlayer(playerId: 'whisk_music');
  final Map<Clink, List<AudioPlayer>> _clinks = {};
  final Map<Clink, int> _nextVoice = {};

  bool get musicOn => _musicOn;
  bool get soundOn => _soundOn;

  Future<void> warmUp() async {
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.45);
      for (final entry in _clinkFiles.entries) {
        final voices = <AudioPlayer>[];
        for (var i = 0; i < _voices; i++) {
          final p = AudioPlayer(playerId: 'whisk_${entry.key.name}_$i');
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setSource(AssetSource(entry.value));
          voices.add(p);
        }
        _clinks[entry.key] = voices;
        _nextVoice[entry.key] = 0;
      }
    } catch (e) {
      debugPrint('Whiskword audio unavailable: $e');
    }
  }

  void unlock() {
    if (_unlocked) return;
    _unlocked = true;
    _sync();
  }

  void play(Clink clink) {
    if (!_soundOn || !_unlocked) return;
    final voices = _clinks[clink];
    if (voices == null || voices.isEmpty) return;
    final i = _nextVoice[clink]!;
    _nextVoice[clink] = (i + 1) % voices.length;
    final p = voices[i];
    p.seek(Duration.zero).then((_) => p.resume()).catchError((Object _) {});
  }

  Future<void> cue(Tune tune) async {
    _wanted = tune;
    await _sync();
  }

  Future<void> setMusicOn(bool on) async {
    _musicOn = on;
    await _sync();
  }

  void setSoundOn(bool on) => _soundOn = on;

  /// Pauses music while the play screen is paused, without forgetting it.
  Future<void> hush(bool quiet) async {
    try {
      if (quiet) {
        await _music.pause();
      } else {
        await _sync();
      }
    } catch (_) {}
  }

  Future<void> _sync() async {
    try {
      if (!_unlocked) return;
      if (!_musicOn || _wanted == Tune.none) {
        await _music.pause();
        return;
      }
      if (_loaded != _wanted) {
        _loaded = _wanted;
        await _music.stop();
        await _music.play(AssetSource(_tuneFiles[_wanted]!));
      } else if (_music.state != PlayerState.playing) {
        await _music.resume();
      }
    } catch (e) {
      // Browsers block audio until the first user gesture; retry on next cue.
      _loaded = Tune.none;
      debugPrint('Whiskword music deferred: $e');
    }
  }
}
