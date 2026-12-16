import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dienste/daten.dart';
import 'i18n/sprache.dart';
import 'logik/punkte.dart';
import 'screens/start.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final daten = await Daten.laden();
  final prefs = await SharedPreferences.getInstance();
  runApp(TwelveUpApp(daten: daten, prefs: prefs));
}

/// Macht die [Daten] überall verfügbar und baut bei Änderungen neu.
class DatenScope extends InheritedNotifier<Daten> {
  const DatenScope({super.key, required Daten daten, required super.child})
    : super(notifier: daten);

  static Daten of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DatenScope>()!.notifier!;
}

/// Einstellungen der Oberfläche: Sprache und Hell/Dunkel.
class Aussehen extends ChangeNotifier {
  Aussehen(this._prefs) {
    sprache =
        AppSprache.values.asNameMap()[_prefs.getString('sprache')] ??
        AppSprache.system;
    modus =
        ThemeMode.values.asNameMap()[_prefs.getString('modus')] ??
        ThemeMode.system;
  }

  final SharedPreferences _prefs;
  late AppSprache sprache;
  late ThemeMode modus;

  void setzeSprache(AppSprache s) {
    sprache = s;
    _prefs.setString('sprache', s.name);
    notifyListeners();
  }

  void setzeModus(ThemeMode m) {
    modus = m;
    _prefs.setString('modus', m.name);
    notifyListeners();
  }
}

class AussehenScope extends InheritedNotifier<Aussehen> {
  const AussehenScope({
    super.key,
    required Aussehen aussehen,
    required super.child,
  }) : super(notifier: aussehen);

  static Aussehen of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AussehenScope>()!.notifier!;
}

const markenFarbe = Color(0xFF1F7A5C);
const akzentFarbe = Color(0xFFFF8A3D);

ThemeData _thema(Brightness b) {
  final schema = ColorScheme.fromSeed(
    seedColor: markenFarbe,
    brightness: b,
    secondary: akzentFarbe,
  );
  return ThemeData(
    colorScheme: schema,
    useMaterial3: true,
    cardTheme: const CardThemeData(margin: EdgeInsets.symmetric(vertical: 6)),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}

class TwelveUpApp extends StatefulWidget {
  const TwelveUpApp({super.key, required this.daten, required this.prefs});

  final Daten daten;
  final SharedPreferences prefs;

  @override
  State<TwelveUpApp> createState() => _TwelveUpAppState();
}

class _TwelveUpAppState extends State<TwelveUpApp> with WidgetsBindingObserver {
  late final aussehen = Aussehen(widget.prefs);
  final _abstaende = <int>[];
  int? _letzterKlick;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.daten.nutzungAktualisieren();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Zurück in der App: Tageswechsel nachholen und Testzeiten lesen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.daten.tageNachholen();
      widget.daten.nutzungAktualisieren();
    }
  }

  /// Bot-Erkennung: misst die Abstände zwischen Klicks in TwelveUp.
  void _klick(PointerDownEvent _) {
    final jetzt = DateTime.now().millisecondsSinceEpoch;
    if (_letzterKlick != null) {
      _abstaende.add(jetzt - _letzterKlick!);
      if (_abstaende.length > 50) _abstaende.removeAt(0);
      if (!widget.daten.botVerdacht && Regeln.wirktWieBot(_abstaende)) {
        widget.daten.botVerdacht = true;
        widget.daten.speichern();
      }
    }
    _letzterKlick = jetzt;
  }

  @override
  Widget build(BuildContext context) {
    return AussehenScope(
      aussehen: aussehen,
      child: ListenableBuilder(
        listenable: aussehen,
        builder: (context, _) {
          final handy = WidgetsBinding.instance.platformDispatcher.locale;
          spracheSetzen(aussehen.sprache, handy);
          return DatenScope(
            daten: widget.daten,
            child: MaterialApp(
              title: 'TwelveUp',
              debugShowCheckedModeBanner: false,
              theme: _thema(Brightness.light),
              darkTheme: _thema(Brightness.dark),
              themeMode: aussehen.modus,
              locale: aktuelleLocale,
              supportedLocales: const [
                Locale('en'),
                Locale('de'),
                Locale('de', 'AT'),
              ],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) =>
                  Listener(onPointerDown: _klick, child: child),
              home: const StartScreen(),
            ),
          );
        },
      ),
    );
  }
}
