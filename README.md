# Whiskword

Whiskword is an original offline word puzzle for Android. A pot is heating on the stove and the name of a kitchen item or ingredient (MANGO, LADLE, CINNAMON, TOASTER and 260+ more) is scrambled into letter tiles. A shelf clue such as "Fruit, 5 letters" helps you. Tap the tiles in order to spell the word. Each solved word cools the pot and scores points, with more for longer words, higher levels and a clean streak. Wrong guesses spill time, hints cost time and halve the points, and the pot heats faster with every word while the words grow from 3 to 8 letters. Sooner or later the pot boils over and the run ends, so chase your best score.

## Code structure

| File | What it does |
| --- | --- |
| `lib/main.dart` | Loads the settings, word list and audio, then runs the app. |
| `lib/whisk_app.dart` | Root `WidgetsApp`; swaps the home and play screens and wires the switches to settings and audio. |
| `lib/pantry_logic/pantry_word.dart` | A word and its shelf (category clue). |
| `lib/pantry_logic/recipe_book.dart` | Parses the word list, picks words by difficulty band, and accepts valid anagrams. |
| `lib/pantry_logic/letter_tile.dart` | One scrambled letter with a unique id. |
| `lib/pantry_logic/mixing_bowl.dart` | One word's tiles: scramble, pick, undo, reshuffle, and next-correct-letter hint. |
| `lib/pantry_logic/heat_curve.dart` | Difficulty and scoring numbers (steam, drain rate, rewards, penalties, points). |
| `lib/pantry_logic/kitchen_run.dart` | A whole run: phases, score, streak, steam clock, solve/spill/hint/boil-over. Pure Dart. |
| `lib/services/cupboard_prefs.dart` | Music, sound and best score via `SharedPreferencesWithCache`. |
| `lib/services/kitchen_audio.dart` | Looping music player plus low-latency effect voices (audioplayers). |
| `lib/screens/home_screen.dart` | Title, emblem, `Best score`, Start, and the Music and Sound switches. |
| `lib/screens/stove_controller.dart` | `ChangeNotifier` bridging the run to the UI: game clock, pause, feedback, sounds, best score. |
| `lib/screens/stove_screen.dart` | Play screen, driven by a `Ticker`; also holds the pause and game-over panels. |
| `lib/widgets/*.dart` | Pantry button, stove switch, letter tile, answer slots, and the modal kitchen panel. |
| `lib/painters/emblem_painter.dart` | Home emblem (bowl, whisk, letter tiles). |
| `lib/painters/pot_gauge_painter.dart` | The animated pot that shows the heat. |
| `lib/painters/pause_glyph_painter.dart` | Pause symbol (no icon font needed). |
| `lib/theme/kitchen_palette.dart` | Colours and text styles. |
| `test/kitchen_rules_test.dart` | Unit tests: scoring, advancing, losing, edge cases, word-list integrity. |
| `assets/data/pantry_words.json` | 266 words from WordNet, frequency-filtered and hand-reviewed. |
| `assets/sfx/`, `assets/music/` | 7 effects and 2 looping tracks, synthesised in code. |
| `assets/icon/` | Launcher icon and adaptive-icon foreground, drawn in code. |
| `tool/build_words.py` | Regenerates the word list (WordNet + wordfreq + `rejected_words.txt`). |
| `tool/synth_audio.py` | Regenerates every sound (Karplus-Strong, FM, filtered noise). |
| `tool/draw_icon.py`, `tool/draw_store_art.py` | Draw the icon, feature graphic and 512 px store icon. |
| `tool/simulate_kitchen.dart` | Difficulty simulation used to tune `HeatCurve`. |
| `tool/playtest/bot.js` | Accessibility-driven Playwright playtest of the web build. |
| `store/` | Play listing text, privacy policy, screenshots, feature graphic, 512 icon. |
| `release/` | Signed release APK and AAB. |

## Build

```bash
flutter pub get
```

```bash
flutter analyze
```

```bash
flutter test
```

```bash
flutter build apk --release
```

```bash
flutter build appbundle --release
```

Optional checks:

```bash
dart run tool/simulate_kitchen.dart
```

```bash
flutter build web --release && (cd build/web && python3 -m http.server 8765) & node tool/playtest/bot.js http://localhost:8765/ /tmp/shots
```

## Signing

Release builds are signed by `android/app/build.gradle.kts`, which reads `android/key.properties`. The keystore is `key.jks` in the project root, with alias `whiskword`; the store and key passwords are also `whiskword`. Both files are committed so the project owner keeps the upload key with the source. Keep a private backup: losing this key means you can't update the app on Google Play.

## Publisher

MUNAHS CAKES PATRY & CATERING SERVICES, Abuja, Nigeria. Developer: Muhammad Ibrahim.
