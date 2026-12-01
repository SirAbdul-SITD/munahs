import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'pantry_logic/recipe_book.dart';
import 'services/cupboard_prefs.dart';
import 'services/kitchen_audio.dart';
import 'whisk_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  if (kIsWeb) {
    // Keep the accessibility tree on so screen readers and test bots can
    // find every labelled control without an extra "enable" click.
    SemanticsBinding.instance.ensureSemantics();
  }

  final prefs = await CupboardPrefs.open();
  final book = RecipeBook.fromJson(
    await rootBundle.loadString('assets/data/pantry_words.json'),
  );
  final audio = KitchenAudio(prefs.musicOn, prefs.soundOn);
  await audio.warmUp();

  runApp(WhiskwordApp(book: book, prefs: prefs, audio: audio));
}
