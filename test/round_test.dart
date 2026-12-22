import 'dart:math';
import 'package:fit_chonk/game/round.dart';
import 'package:flutter_test/flutter_test.dart';

void drop(Run run, double percent) {
  run.hold(1);
  run.advance(
    (run.boxWidth * percent / 100 - Run.initialWidth) / Run.growthPerSecond,
  );
  run.release(1);
  expect(run.phase, Phase.falling);
  run.advance(Run.fallDuration);
}

void main() {
  for (final (percent, rating) in [
    (65, Rating.tooSmall),
    (79, Rating.tooSmall),
    (80, Rating.nice),
    (85, Rating.nice),
    (95, Rating.amazing),
    (99, Rating.perfect),
    (100, Rating.perfect),
    (101, Rating.oops),
  ]) {
    test('$percent% gives ${rating.label}', () {
      final run = Run();
      drop(run, percent.toDouble());
      expect(run.percent, percent);
      expect(run.rating, rating);
      final fits = percent >= 80 && percent <= 100;
      expect(run.phase, fits ? Phase.landed : Phase.gameOver);
      expect(run.points, fits ? greaterThan(0) : equals(0));
    });
  }

  test('a near miss below 80% ends the run without changing the score', () {
    final run = Run();
    drop(run, 99);
    run.advance(Run.resultDuration);
    drop(run, 79.99);
    expect(run.phase, Phase.gameOver);
    expect(run.percent, 79);
    expect(run.points, 0);
    expect(run.streak, 0);
    run.hold(1);
    run.advance(5);
    expect(run.phase, Phase.gameOver);
    expect(run.score, 100);
    expect(run.best, 100);
  });

  test('an overshoot smaller than half a percent still fails', () {
    final run = Run();
    drop(run, 100.1);
    expect(run.phase, Phase.gameOver);
    expect(run.percent, 101);
    expect(run.score, 0);
  });

  test(
    'score increases with fit, never repeats on landing, best survives restart',
    () {
      final run = Run(random: Random(3));
      var lastPoints = 0;
      for (final percent in [80, 85, 95, 99]) {
        final oldBox = run.boxWidth;
        final oldScore = run.score;
        drop(run, percent.toDouble());
        expect(run.points, greaterThan(lastPoints));
        lastPoints = run.points;
        run.hold(1);
        run.advance(Run.resultDuration);
        expect(run.score, oldScore + lastPoints);
        expect(run.boxWidth, isNot(oldBox));
        expect(run.phase, Phase.ready);
      }
      final record = run.score;
      drop(run, 110);
      run.advance(20);
      expect(run.phase, Phase.gameOver);
      run.retry();
      expect(run.best, record);
      expect(run.score, 0);
      expect(run.phase, Phase.ready);
    },
  );

  test('second finger and cancelled gestures cannot trigger a drop', () {
    final run = Run();
    run.hold(1);
    run.advance(0.2);
    run.hold(2);
    run.release(2);
    run.cancel(2);
    expect(run.phase, Phase.growing);
    run.cancel(1);
    run.release(1);
    expect(run.phase, Phase.ready);
    expect(run.catWidth, Run.initialWidth);
  });

  test('three accurate fits unlock double points for just the next box', () {
    final run = Run();
    for (var i = 0; i < 3; i++) {
      drop(run, 90);
      expect(run.boxIndex, i);
      expect(run.streak, i + 1);
      expect(run.goldenBox, isFalse);
      expect(run.points, 73);
      run.advance(Run.resultDuration);
    }
    expect(run.goldenBox, isTrue);
    run.hold(1);
    run.cancel();
    expect(run.boxIndex, 3);
    expect(run.goldenBox, isTrue);
    drop(run, 99);
    expect(run.points, 200);
    expect(run.score, 419);
    expect(run.best, 419);
    expect(run.streak, 0);
    run.advance(Run.resultDuration);
    expect(run.goldenBox, isFalse);
    drop(run, 99);
    expect(run.points, 100);
    expect(run.streak, 1);
  });

  test('an 89% fit breaks the streak without ending the run', () {
    final run = Run();
    for (final percent in [95, 95, 89]) {
      drop(run, percent.toDouble());
      run.advance(Run.resultDuration);
    }
    expect(run.streak, 0);
    expect(run.goldenBox, isFalse);
    expect(run.boxIndex, 3);
    expect(run.phase, Phase.ready);
  });

  for (final percent in [79, 101]) {
    test(
      '$percent% in a golden box awards nothing and retry resets the cycle',
      () {
        final run = Run();
        for (var i = 0; i < 3; i++) {
          drop(run, 100);
          run.advance(Run.resultDuration);
        }
        expect(run.goldenBox, isTrue);
        drop(run, percent.toDouble());
        expect(run.phase, Phase.gameOver);
        expect(run.points, 0);
        expect(run.score, 300);
        run.retry();
        expect(run.goldenBox, isFalse);
        expect(run.streak, 0);
        expect(run.boxIndex, 0);
        expect(run.best, 300);
      },
    );
  }
}
