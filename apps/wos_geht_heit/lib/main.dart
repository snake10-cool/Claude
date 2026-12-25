import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'speicher.dart';
import 'start.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final speicher = Speicher()..starten();
  runApp(WosGehtHeitApp(speicher: speicher));
}

const see = Color(0xFF0D5C63);
const rot = Color(0xFFC8193A);
const sonne = Color(0xFFFFD35C);

class WosGehtHeitApp extends StatelessWidget {
  const WosGehtHeitApp({super.key, required this.speicher});
  final Speicher speicher;

  ThemeData _thema(Brightness b) {
    final farben = ColorScheme.fromSeed(seedColor: see, brightness: b).copyWith(
      secondaryContainer: sonne,
      onSecondaryContainer: const Color(0xFF12292C),
      surface: b == Brightness.light ? Colors.white : const Color(0xFF0B2629),
    );
    return ThemeData(
      colorScheme: farben,
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Wos geht heit',
        debugShowCheckedModeBanner: false,
        theme: _thema(Brightness.light),
        darkTheme: _thema(Brightness.dark),
        locale: const Locale('de', 'AT'),
        supportedLocales: const [Locale('de', 'AT')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Start(speicher: speicher),
      );
}
