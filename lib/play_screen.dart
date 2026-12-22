import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/fit_chonk_game.dart';
import 'game/round.dart';

const _ink = Color(0xff442117);
const _gold = Color(0xffffce32);
const _cream = Color(0xfffff3db);

class PlayScreen extends StatefulWidget {
  const PlayScreen({super.key, required this.best, required this.onRecord});
  final int best;
  final ValueChanged<int> onRecord;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> with WidgetsBindingObserver {
  late final FitChonkGame _game;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _game = FitChonkGame(
      run: Run(best: widget.best),
      onRecord: widget.onRecord,
    );
    _game.phase.addListener(_feedback);
    WidgetsBinding.instance.addObserver(this);
  }

  void _feedback() {
    switch (_game.phase.value) {
      case Phase.landed:
        if (_game.run.streak == Run.streakTarget) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.lightImpact();
        }
      case Phase.gameOver:
        HapticFeedback.heavyImpact();
      default:
        break;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _game.isLoaded) _pause();
  }

  void _pause() {
    if (_paused || _game.run.phase == Phase.gameOver) return;
    _game.cancel();
    _game.pauseEngine();
    setState(() => _paused = true);
  }

  void _resume() {
    _game.resumeEngine();
    setState(() => _paused = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _game.phase.removeListener(_feedback);
    _game.phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _game.bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: const Color(0xffc7e7c9),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) => _game.hold(event.pointer),
            onPointerUp: (event) => _game.release(event.pointer),
            onPointerCancel: (event) => _game.cancel(event.pointer),
            child: GameWidget(
              game: _game,
              loadingBuilder: (_) =>
                  const Center(child: CircularProgressIndicator(color: _ink)),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final unit = min(
                  constraints.maxWidth / 390,
                  constraints.maxHeight / 740,
                ).clamp(0.65, 1.45);
                return ValueListenableBuilder(
                  valueListenable: _game.phase,
                  builder: (context, phase, _) {
                    final run = _game.run;
                    final over = phase == Phase.gameOver;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        IgnorePointer(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: _Lettering(
                                '${run.score}',
                                53 * unit,
                                Colors.white,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          top: 12,
                          child: IgnorePointer(
                            child: Column(
                              children: [
                                _Lettering('BEST', 13 * unit, _cream),
                                _Lettering('${run.best}', 23 * unit, _cream),
                              ],
                            ),
                          ),
                        ),
                        if (!over)
                          Positioned(
                            right: 12,
                            top: 7,
                            child: _Button(
                              label: 'Pause',
                              action: _pause,
                              icon: Icons.pause_rounded,
                            ),
                          ),
                        if (phase == Phase.ready || phase == Phase.growing)
                          IgnorePointer(
                            child: Align(
                              alignment: const Alignment(0, .965),
                              child: Text(
                                phase == Phase.ready
                                    ? 'Hold to grow'
                                    : 'Release to drop',
                                style: _type(26 * unit).copyWith(
                                  shadows: const [
                                    Shadow(
                                      color: _cream,
                                      offset: Offset(0, 1.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (phase == Phase.landed || over)
                          Positioned(
                            top: constraints.maxHeight * .105,
                            left: 12,
                            right: 12,
                            child: IgnorePointer(child: _Result(run, unit)),
                          ),
                        if (over)
                          Align(
                            alignment: const Alignment(0, .98),
                            child: _Button(label: 'Retry', action: _game.retry),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          if (_paused)
            ColoredBox(
              color: const Color(0x900f1620),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _Lettering('Paused', 56, _cream),
                    const SizedBox(height: 16),
                    Text(
                      'Fit ${Run.streakPercent}% or more ${Run.streakTarget} times in a row\n'
                      'to earn a golden box worth double!',
                      textAlign: TextAlign.center,
                      style: _type(18).copyWith(color: _cream, height: 1.3),
                    ),
                    const SizedBox(height: 24),
                    _Button(label: 'Resume', action: _resume),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

TextStyle _type(double size) => TextStyle(
  fontFamily: 'Fredoka',
  fontWeight: FontWeight.w700,
  fontSize: size,
  color: _ink,
  height: 1.08,
  fontVariations: const [FontVariation('wght', 700)],
);

class _Result extends StatelessWidget {
  const _Result(this.run, this.unit);
  final Run run;
  final double unit;

  @override
  Widget build(BuildContext context) {
    final color = switch (run.rating) {
      Rating.tooSmall => const Color(0xffaceaff),
      Rating.nice => const Color(0xffa0f88c),
      Rating.amazing => const Color(0xffffae33),
      Rating.perfect => _gold,
      Rating.oops => const Color(0xffff7557),
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .45, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: _Lettering(run.rating.label, 61 * unit, color),
          ),
          _Lettering('${run.percent}%', 40 * unit, Colors.white),
          if (run.points > 0)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Lettering('+${run.points}', 24 * unit, _cream),
                if (run.streak > 0) ...[
                  SizedBox(width: 10 * unit),
                  for (var i = 0; i < Run.streakTarget; i++)
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(Icons.star_rounded, size: 30 * unit, color: _ink),
                        Icon(
                          Icons.star_rounded,
                          size: 21 * unit,
                          color: i < run.streak ? _gold : _cream,
                        ),
                      ],
                    ),
                  if (run.streak == Run.streakTarget)
                    _Lettering('Next ×2', 19 * unit, _gold),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _Lettering extends StatelessWidget {
  const _Lettering(this.label, this.size, this.fill);
  final String label;
  final double size;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final style = _type(size);
    return Stack(
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeJoin = StrokeJoin.round
                ..strokeWidth = size * .15
                ..color = _ink,
              shadows: [Shadow(color: _ink, offset: Offset(0, size * .05))],
            ),
          ),
        ),
        Text(label, style: style.copyWith(color: fill)),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.label, required this.action, this.icon});
  final String label;
  final VoidCallback action;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: action,
      child: GestureDetector(
        onTap: action,
        child: Container(
          height: icon == null ? 54 : 48,
          width: icon == null ? 174 : 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: _ink, width: 3),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: icon == null
                  ? const [Color(0xffffe460), _gold]
                  : const [Colors.white, _cream],
            ),
            boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 3))],
          ),
          child: icon == null
              ? Text(label, style: _type(27))
              : Icon(icon, color: _ink, size: 32),
        ),
      ),
    );
  }
}
