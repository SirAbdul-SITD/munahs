import 'package:flutter/widgets.dart';

import 'pantry_logic/recipe_book.dart';
import 'screens/home_screen.dart';
import 'screens/stove_controller.dart';
import 'screens/stove_screen.dart';
import 'services/cupboard_prefs.dart';
import 'services/kitchen_audio.dart';
import 'theme/kitchen_palette.dart';

/// Root widget. Holds the long-lived services and swaps between the home
/// screen and the stove (play) screen with plain setState.
class WhiskwordApp extends StatefulWidget {
  const WhiskwordApp({
    super.key,
    required this.book,
    required this.prefs,
    required this.audio,
  });

  final RecipeBook book;
  final CupboardPrefs prefs;
  final KitchenAudio audio;

  @override
  State<WhiskwordApp> createState() => _WhiskwordAppState();
}

class _WhiskwordAppState extends State<WhiskwordApp> {
  StoveController? _stove;

  @override
  void initState() {
    super.initState();
    widget.audio.cue(Tune.parlour);
  }

  void _start() {
    setState(() {
      _stove = StoveController(
        book: widget.book,
        prefs: widget.prefs,
        audio: widget.audio,
      );
    });
    widget.audio.cue(Tune.stove);
  }

  void _home() {
    setState(() {
      _stove?.dispose();
      _stove = null;
    });
    widget.audio.cue(Tune.parlour);
  }

  Future<void> _music(bool on) async {
    await widget.prefs.setMusicOn(on);
    await widget.audio.setMusicOn(on);
    setState(() {});
  }

  Future<void> _sound(bool on) async {
    await widget.prefs.setSoundOn(on);
    widget.audio.setSoundOn(on);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final stove = _stove;
    return WidgetsApp(
      title: 'Whiskword',
      color: KitchenPalette.tomato,
      debugShowCheckedModeBanner: false,
      builder: (context, _) => DefaultTextStyle(
        style: KitchenType.body,
        child: Listener(
          onPointerDown: (_) => widget.audio.unlock(),
          child: ColoredBox(
            color: KitchenPalette.cream,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: stove == null
                  ? HomeScreen(
                      key: const ValueKey('home'),
                      bestScore: widget.prefs.bestScore,
                      musicOn: widget.prefs.musicOn,
                      soundOn: widget.prefs.soundOn,
                      onStart: _start,
                      onMusic: _music,
                      onSound: _sound,
                    )
                  : StoveScreen(
                      key: ObjectKey(stove),
                      controller: stove,
                      onMainMenu: _home,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
