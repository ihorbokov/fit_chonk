import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'play_screen.dart';

const _bestKey = 'bestScore';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Fredoka',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final prefs = SharedPreferencesAsync();
  int best = 0;
  try {
    best = await prefs.getInt(_bestKey) ?? 0;
  } catch (error) {
    debugPrint('Could not read high score: $error');
  }

  Future<void> save(int value) async {
    try {
      await prefs.setInt(_bestKey, value);
    } catch (error) {
      debugPrint('Could not save high score: $error');
    }
  }

  runApp(
    MaterialApp(
      title: 'FitChonk',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Fredoka',
        splashFactory: NoSplash.splashFactory,
      ),
      home: PlayScreen(best: best, onRecord: (value) => unawaited(save(value))),
    ),
  );
}
