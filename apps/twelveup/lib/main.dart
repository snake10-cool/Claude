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
    farbmodus =
        Farbmodus.values.asNameMap()[_prefs.getString('farbmodus')] ??
        Farbmodus.honig;
    eigeneFarbe = Color(_prefs.getInt('eigeneFarbe') ?? 0xFFE0A100);
  }

  final SharedPreferences _prefs;
  late AppSprache sprache;
  late ThemeMode modus;
  late Farbmodus farbmodus;
  late Color eigeneFarbe;

  Color get grundfarbe =>
      farbmodus == Farbmodus.eigene ? eigeneFarbe : farbmodus.farbe;

  void setzeFarbmodus(Farbmodus f) {
    farbmodus = f;
    _prefs.setString('farbmodus', f.name);
    notifyListeners();
  }

  void setzeEigeneFarbe(Color c) {
    eigeneFarbe = c;
    farbmodus = Farbmodus.eigene;
    _prefs.setInt('eigeneFarbe', c.toARGB32());
    _prefs.setString('farbmodus', Farbmodus.eigene.name);
    notifyListeners();
  }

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

/// Farb-Modi zum Aussuchen. Honig ist Standard (dezentes Bienen-Thema).
enum Farbmodus {
  honig('Honig', Color(0xFFE0A100)),
  wald('Wald', Color(0xFF2E7D4F)),
  ozean('Ozean', Color(0xFF1565C0)),
  beere('Beere', Color(0xFFAD1457)),
  mitternacht('Mitternacht', Color(0xFF5C6BC0)),
  eigene('Eigene Farbe', Color(0xFFE0A100));

  const Farbmodus(this.titel, this.farbe);
  final String titel;
  final Color farbe;
}

ThemeData thema(Brightness b, Color farbe, {bool mitternacht = false}) {
  var schema = ColorScheme.fromSeed(seedColor: farbe, brightness: b);
  if (mitternacht && b == Brightness.dark) {
    schema = schema.copyWith(
      surface: const Color(0xFF05060A),
      surfaceContainerLowest: const Color(0xFF000000),
      surfaceContainerLow: const Color(0xFF0A0B10),
      surfaceContainer: const Color(0xFF0E1016),
      surfaceContainerHigh: const Color(0xFF14161E),
      surfaceContainerHighest: const Color(0xFF1A1D27),
    );
  }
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
              theme: thema(Brightness.light, aussehen.grundfarbe),
              darkTheme: thema(
                Brightness.dark,
                aussehen.grundfarbe,
                mitternacht: aussehen.farbmodus == Farbmodus.mitternacht,
              ),
              // Mitternacht ist immer dunkel.
              themeMode: aussehen.farbmodus == Farbmodus.mitternacht
                  ? ThemeMode.dark
                  : aussehen.modus,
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
