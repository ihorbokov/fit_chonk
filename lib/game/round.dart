import 'dart:math';

enum Phase { ready, growing, falling, landed, gameOver }

enum Rating {
  tooSmall('Too small'),
  nice('Nice'),
  amazing('Amazing'),
  perfect('Perfect!'),
  oops('Oops!');

  const Rating(this.label);
  final String label;
  static const minimumFit = 80;

  bool get isFit => this != tooSmall && this != oops;

  static Rating forPercent(int percent) => switch (percent) {
    > 100 => oops,
    >= 99 => perfect,
    >= 95 => amazing,
    >= minimumFit => nice,
    _ => tooSmall,
  };
}

/// Widths are fractions of the playfield, independent of screen resolution.
class Run {
  Run({Random? random, this.best = 0}) : _random = random ?? Random();

  static const firstBox = 0.62;
  static const initialWidth = 0.34;
  static const growthPerSecond = 0.23;
  static const fallDuration = 0.42;
  static const resultDuration = 1.35;
  static const streakTarget = 3;
  static const streakPercent = 90;

  final Random _random;
  Phase phase = Phase.ready;
  double elapsed = 0;
  double boxWidth = firstBox;
  double catWidth = initialWidth;
  int score = 0;
  int best;
  int boxIndex = 0;
  int streak = 0;
  bool goldenBox = false;
  int? _pointer;

  // Rounding must never turn a near miss into a successful drop.
  int get percent {
    final ratio = catWidth / boxWidth;
    if (ratio < Rating.minimumFit / 100 - 1e-9) {
      return min(Rating.minimumFit - 1, (100 * ratio).round());
    }
    if (ratio > 1 + 1e-9) return max(101, (100 * ratio).round());
    return (ratio * 100).round();
  }

  Rating get rating => Rating.forPercent(percent);
  int get points {
    if (!rating.isFit) return 0;
    final base = rating == Rating.perfect
        ? 100
        : (100 * pow(percent / 100, 3)).round();
    return goldenBox ? 2 * base : base;
  }

  void _enter(Phase next) {
    phase = next;
    elapsed = 0;
  }

  void hold(int pointer) {
    if (phase != Phase.ready) return;
    _pointer = pointer;
    _enter(Phase.growing);
  }

  void release(int pointer) {
    if (phase != Phase.growing || pointer != _pointer) return;
    _pointer = null;
    _enter(Phase.falling);
  }

  void cancel([int? pointer]) {
    if (phase != Phase.growing || (pointer != null && pointer != _pointer)) {
      return;
    }
    _resetCat();
  }

  void _resetCat() {
    catWidth = initialWidth;
    _pointer = null;
    _enter(Phase.ready);
  }

  void retry() {
    score = 0;
    boxIndex = 0;
    streak = 0;
    goldenBox = false;
    boxWidth = firstBox;
    _resetCat();
  }

  void advance(double dt) {
    elapsed += dt;
    switch (phase) {
      case Phase.ready || Phase.gameOver:
        break;
      case Phase.growing:
        catWidth = min(0.82, initialWidth + elapsed * growthPerSecond);
      case Phase.falling:
        if (elapsed < fallDuration) return;
        if (!rating.isFit) {
          streak = 0;
          _enter(Phase.gameOver);
        } else {
          streak = !goldenBox && percent >= streakPercent ? streak + 1 : 0;
          score += points;
          best = max(score, best);
          _enter(Phase.landed);
        }
      case Phase.landed:
        if (elapsed < resultDuration) return;
        boxIndex++;
        goldenBox = streak == streakTarget;
        if (goldenBox) streak = 0;
        final options = [0.45, 0.50, 0.56, 0.62, 0.68]..remove(boxWidth);
        boxWidth = options[_random.nextInt(options.length)];
        _resetCat();
    }
  }
}
