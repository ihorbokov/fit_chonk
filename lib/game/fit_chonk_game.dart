import 'dart:math';
import 'dart:ui' show Canvas;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import 'round.dart';
import 'scene.dart';

class FitChonkGame extends FlameGame {
  FitChonkGame({required this.run, required this.onRecord});

  final Run run;
  final ValueChanged<int> onRecord;
  final phase = ValueNotifier(Phase.ready);
  double bottomInset = 0;
  late final Scene _scene;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final sprites = await Future.wait([
      images.load('room.png'),
      images.load('box.png'),
      images.load('cats.png'),
    ]);
    _scene = Scene(room: sprites[0], box: sprites[1], cats: sprites[2]);
  }

  void hold(int pointer) {
    if (!isLoaded || paused) return;
    run.hold(pointer);
    phase.value = run.phase;
  }

  void release(int pointer) {
    run.release(pointer);
    phase.value = run.phase;
  }

  void cancel([int? pointer]) {
    run.cancel(pointer);
    phase.value = run.phase;
  }

  void retry() {
    run.retry();
    phase.value = run.phase;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (paused || dt <= 0) return;
    final oldBest = run.best;
    final step = min(dt, 0.1);
    if (isLoaded) _scene.update(step);
    run.advance(step);
    if (oldBest != run.best) onRecord(run.best);
    phase.value = run.phase;
  }

  @override
  void onDispose() {
    if (isLoaded) _scene.dispose();
    super.onDispose();
  }

  @override
  void render(Canvas canvas) {
    if (isLoaded) _scene.paint(canvas, size.x, size.y, run, bottomInset);
    super.render(canvas);
  }
}
