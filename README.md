# FitChonk

A portrait game for Android and iOS built with Flutter and Flame.
Both targets use `space.dowhile.fitchonk`.

<p>
<img src="docs/grow.png" width="23%" alt="Grow the cat"/>
<img src="docs/win.png" width="23%" alt="Perfect fit"/>
<img src="docs/too-small.png" width="23%" alt="Too small, peeking over the rim"/>
<img src="docs/lost.png" width="23%" alt="Stuck on the box"/>
</p>

## Play

Hold anywhere to grow the cat. Release to drop it. Estimate the width
of the belly against the inside of the front rim. Only the first finger
controls the cat. Pausing during a hold cancels growth without losing points.

| Width relative to the opening | Rating |
| --- | --- |
| Below 80% | Too small |
| 80–94% | Nice |
| 95–98% | Amazing |
| 99–100% | Perfect! |
| Over 100% | Oops! |

A fit scores 100 times the cube of the fill fraction, rounded to whole
points. Perfect fits get 100. The next box appears after 1.35 seconds.
Below 80% or above 100%, the run ends and the drop scores zero, even
in a golden box. The limits apply before rounding. A small cat sinks
inside and peeks over the rim. An oversized cat gets stuck on top.
Retry clears the score and keeps the local best.

## Golden boxes and changing light

Earn a star for each fit of 90% or more. Three in a row unlock a golden
box for the next drop. It doubles the points for that drop, including
200 for a perfect fit. An 80–89% fit breaks the streak. The next streak
starts after the golden box.

The room fades from morning to sunset to twilight and back every two
successful drops. The paw, fish, heart and moon boxes all use the same
rim geometry. The sticker and color are cosmetic.

<p>
<img src="docs/morning.png" width="30%" alt="Blue fish box in morning light"/>
<img src="docs/golden.png" width="30%" alt="Golden double-points box at sunset"/>
<img src="docs/twilight.png" width="30%" alt="Twinkling stars at twilight"/>
</p>

## Development

Use Flutter 3.47.0 with Dart 3.13.0 or a compatible SDK. Connect an
Android device or start an iOS simulator, then run these commands from
the project directory.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

- `lib/game/round.dart` contains timing, box sizes and scoring.
- `lib/game/fit_chonk_game.dart` handles the Flame lifecycle and input.
- `lib/game/scene.dart` positions the cat and box and draws the landing effects.
- `lib/game/room.dart` and `lib/game/box.dart` render the lighting and box designs.
- `lib/play_screen.dart` contains the Flutter controls and feedback.

Fredoka is bundled under the SIL Open Font License in
`assets/fonts/OFL.txt`. Release signing is not configured.
# fit_chonk
