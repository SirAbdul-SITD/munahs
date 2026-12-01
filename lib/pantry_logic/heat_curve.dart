/// Difficulty numbers for one Whiskword run, kept apart from the run logic
/// so the simulation in tool/simulate_kitchen.dart can tune them.
class HeatCurve {
  const HeatCurve({
    this.startSteam = 40,
    this.maxSteam = 45,
    this.baseDrain = 1.0,
    this.drainPerCourse = 0.04,
    this.solveBase = 3.5,
    this.solvePerLetter = 1.1,
    this.spillPenalty = 4.0,
    this.hintCost = 4.0,
  });

  /// Seconds of steam before the pot boils over, at the start of a run.
  final double startSteam;
  final double maxSteam;
  final double baseDrain;
  final double drainPerCourse;
  final double solveBase;
  final double solvePerLetter;
  final double spillPenalty;
  final double hintCost;

  /// Steam lost per real second once the player has solved [course] words.
  double drainRate(int course) => baseDrain + drainPerCourse * course;

  /// Steam given back for solving a word of [letters] letters.
  double solveReward(int letters) => solveBase + solvePerLetter * letters;

  /// Points for a solved word.
  static int points({
    required int letters,
    required int course,
    required int streak,
    required bool usedHint,
  }) {
    final raw = 10 * letters + 5 * course + 5 * streak.clamp(0, 10);
    return usedHint ? raw ~/ 2 : raw;
  }
}
