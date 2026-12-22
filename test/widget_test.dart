import 'package:fit_chonk/game/fit_chonk_game.dart';
import 'package:fit_chonk/game/round.dart';
import 'package:fit_chonk/play_screen.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('hold, pause, land, change box, get stuck, retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final records = <int>[];
    await tester.runAsync(
      () => Flame.images.loadAll(['room.png', 'box.png', 'cats.png']),
    );
    await tester.pumpWidget(
      MaterialApp(home: PlayScreen(best: 0, onRecord: records.add)),
    );
    final game = tester
        .widget<GameWidget<FitChonkGame>>(find.byType(GameWidget<FitChonkGame>))
        .game!;
    await tester.pump();
    await tester.pump();
    expect(game.isLoaded, isTrue);
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Hold to grow'), findsOneWidget);

    Future<void> frames(int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    const center = Offset(195, 405);
    final touch = await tester.startGesture(center);
    await frames(60);
    expect(find.text('Release to drop'), findsOneWidget);
    await touch.up();
    await frames(30);
    expect(game.run.phase, Phase.landed);
    expect(records.single, game.run.score);
    await frames(70);
    expect(game.run.phase, Phase.ready);
    final again = await tester.startGesture(center);
    await frames(120);
    await again.up();
    await frames(40);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(game.run.score, 0);
    expect(game.run.best, records.single);
    expect(game.run.phase, Phase.ready);

    await tester.tapAt(center);
    await frames(100);
    expect(game.run.phase, Phase.gameOver);
    expect(find.text('Too small'), findsWidgets);
    expect(find.text('Retry'), findsOneWidget);
    expect(game.run.score, 0);
    expect(records, hasLength(1));
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('Hold to grow'), findsOneWidget);
    expect(game.run.best, records.single);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('golden box preview and payout on a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => Flame.images.loadAll(['room.png', 'box.png', 'cats.png']),
    );
    final records = <int>[];
    await tester.pumpWidget(
      MaterialApp(home: PlayScreen(best: 0, onRecord: records.add)),
    );
    await tester.pump();
    await tester.pump();
    final game = tester
        .widget<GameWidget<FitChonkGame>>(find.byType(GameWidget<FitChonkGame>))
        .game!;

    for (var i = 0; i < 4; i++) {
      game.hold(1);
      game.run.advance(
        (game.run.boxWidth - Run.initialWidth) / Run.growthPerSecond,
      );
      game.release(1);
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Next ×2'), i == 2 ? findsWidgets : findsNothing);
      if (i == 3) expect(find.text('+200'), findsWidgets);
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    expect(records, [100, 200, 300, 500]);
    await tester.pumpWidget(const SizedBox());
  });
}
