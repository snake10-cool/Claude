import 'services/premium_abzeichen.dart';
import 'services/profilrahmen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'i18n/sprache.dart';

import 'firebase_options.dart';
import 'screens/einfuehrung_screen.dart';
import 'services/fern_konfig.dart';
import 'services/update.dart';
import 'screens/community_screen.dart';
import 'screens/fangbuch_screen.dart';
import 'screens/gewaesser_screen.dart';
import 'screens/aktivitaeten_screen.dart';
import 'screens/heute_screen.dart';
import 'screens/karte_screen.dart';
import 'screens/neu_screen.dart';
import 'screens/wuensche_screen.dart';
import 'screens/kinder_screen.dart';
import 'screens/offline_screen.dart';
import 'screens/konto_screen.dart';
import 'screens/mehr_screen.dart';
import 'design.dart';
import 'services/abo.dart';
import 'services/alle_gewaesser.dart';
import 'services/hintergrund.dart';
import 'services/kinder.dart';
import 'services/pegel.dart';
import 'services/konto.dart';
import 'services/live_angeln.dart';
import 'services/speicher.dart';
import 'services/wecker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  schriftLizenzenEintragen();
  liveAngeln.laden();
  final speicher = await Speicher.oeffnen();
  await kinderModus.laden();
  // Schonzeit-Wecker für das nächste Jahr neu planen (im Hintergrund).
  Wecker.instanz.alleEinplanen(speicher.bundesland).catchError((_) {});
  // Alle Gewässer Österreichs im Hintergrund laden.
  alleGewaesser.laden();
  alleGewaesser.nachladen();
  Konto? konto;
  if (firebaseKonfiguriert) {
    try {
      await Firebase.initializeApp(options: firebaseOptionen);
      // Offline-Modus: Daten bleiben am Gerät und werden später synchronisiert.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      konto = Konto();
      // Schalter, Hinweis-Banner und Daten-Korrekturen aus der Ferne.
      fernKonfig.starten();
      premiumAbzeichen.starten();
      profilRahmen.starten();
    } catch (e) {
      debugPrint('Firebase nicht verfügbar: $e');
    }
  }
  runApp(AustroAnglerApp(speicher: speicher, konto: konto));
}

/// Macht den lokalen [Speicher] überall verfügbar.
class SpeicherScope extends InheritedNotifier<Speicher> {
  const SpeicherScope({
    super.key,
    required Speicher speicher,
    required super.child,
  }) : super(notifier: speicher);

  static Speicher of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpeicherScope>()!.notifier!;
}

/// Macht das [Konto] verfügbar – `null`, wenn Firebase nicht eingerichtet ist.
class KontoScope extends InheritedNotifier<Konto> {
  const KontoScope({super.key, required Konto? konto, required super.child})
    : super(notifier: konto);

  static Konto? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KontoScope>()?.notifier;
}

class AustroAnglerApp extends StatelessWidget {
  const AustroAnglerApp({super.key, required this.speicher, this.konto});

  final Speicher speicher;
  final Konto? konto;

  @override
  Widget build(BuildContext context) {
    return SpeicherScope(
      speicher: speicher,
      child: KontoScope(
        konto: konto,
        child: ListenableBuilder(
          listenable: speicher,
          builder: (context, _) => MaterialApp(
            title: 'Austro Angler',
            debugShowCheckedModeBanner: false,
            theme: designThema(speicher.design, Brightness.light),
            darkTheme: designThema(speicher.design, Brightness.dark),
            themeMode: speicher.darstellung.modus,
            locale: speicher.sprache.locale,
            supportedLocales: sprachLocales,
            localeResolutionCallback: spracheAufloesen,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const _Weiche(),
            // Jungangler-Modus: etwas größere Schrift.
            builder: (context, kind) => ListenableBuilder(
              listenable: Listenable.merge([speicher, fernKonfig]),
              builder: (context, _) {
                sprachCode = Localizations.localeOf(context).languageCode;
                return speicher.jungangler
                  ? MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(minScaleFactor: 1.15),
                      ),
                      child: kind!,
                    )
                  : kind!;
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Mit Online-Funktionen muss man angemeldet sein und die E-Mail bestätigt
/// haben, um die App zu nutzen.
class _Weiche extends StatelessWidget {
  const _Weiche();

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    if (konto == null) return const Startseite();
    if (!konto.bereit) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!konto.angemeldet) return const AnmeldeSeite();
    // Erst mit bestätigter E-Mail in die App (gegen Fake-Konten).
    if (!konto.emailBestaetigt) return const BestaetigenSeite();
    return const Startseite();
  }
}

class Startseite extends StatefulWidget {
  const Startseite({super.key});

  @override
  State<Startseite> createState() => _StartseiteState();
}

class _StartseiteState extends State<Startseite> {
  /// Gewählter Tab (Schlüssel), damit ein ausgeblendeter Tab nichts verschiebt.
  String _tab = 'heute';

  void _fernGeaendert() {
    if (!mounted) return;
    setState(() {});
    // Widget sofort füllen, wenn es aus der Ferne freigegeben wurde.
    if (funktionAn('widget')) {
      startbildschirmAktualisieren(SpeicherScope.of(context), erzwingen: false);
    }
  }

  @override
  void dispose() {
    fernKonfig.removeListener(_fernGeaendert);
    kinderModus.removeListener(_fernGeaendert);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    fernKonfig.addListener(_fernGeaendert);
    kinderModus.addListener(_fernGeaendert);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final konto = KontoScope.of(context);
      angeltageWarnen(konto);
      pegelDienst.pruefen();
      aboDienst.starten();
      final speicher = SpeicherScope.of(context);
      startbildschirmAktualisieren(speicher);
      beissindexMorgenMelden(speicher);
      if (!speicher.einfuehrungGesehen) {
        // Neu installiert: Einführung statt „Was ist neu?“.
        speicher.wasIstNeuErledigt(neuigkeitenStand);
        Navigator.of(context).push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const EinfuehrungScreen(),
          ),
        );
      } else if (speicher.wasIstNeuGesehen < neuigkeitenStand &&
          funktionAn('was_ist_neu')) {
        speicher.wasIstNeuErledigt(neuigkeitenStand);
        Navigator.of(context).push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const NeuScreen(),
          ),
        );
      }
      updatePruefen(ScaffoldMessenger.of(context));
    });
  }

  /// Tabs: Schlüssel (Fern-Schalter), Seite, Symbol.
  static final _alleTabs = <(String, Widget, NavigationDestination Function())>[
    ('heute', const HeuteScreen(), () => NavigationDestination(
        icon: const Icon(Icons.wb_sunny_outlined),
        selectedIcon: const Icon(Icons.wb_sunny),
        label: tr('Heute'))),
    ('gewaesser', const GewaesserScreen(), () => NavigationDestination(
        icon: const Icon(Icons.water), label: tr('Gewässer'))),
    ('karte', const KarteScreen(), () => NavigationDestination(
        icon: const Icon(Icons.place_outlined),
        selectedIcon: const Icon(Icons.place),
        label: tr('Karte'))),
    ('fangbuch', const FangbuchScreen(), () => NavigationDestination(
        icon: const Icon(Icons.book_outlined),
        selectedIcon: const Icon(Icons.book),
        label: tr('Fangbuch'))),
    ('feed', const CommunityScreen(), () => NavigationDestination(
          icon: NeuigkeitenZaehler(
            builder: (context, n) => Badge(
              isLabelVisible: n > 0,
              label: Text('$n'),
              child: const Icon(Icons.groups_outlined),
            ),
          ),
          label: tr('Feed'),
        )),
    ('mehr', const MehrScreen(), () => NavigationDestination(
        icon: const Icon(Icons.menu), label: tr('Mehr'))),
  ];

  @override
  Widget build(BuildContext context) {
    // Kinder-Modus: eigene einfache Startseite, kein Feed (ab 1.6).
    if (kinderModus.an && funktionAn('kinder')) {
      return const KinderStartseite();
    }
    // Gewässer, Fangbuch und Mehr sind immer da.
    final tabs = [
      for (final t in _alleTabs)
        if (const {'gewaesser', 'fangbuch', 'mehr'}.contains(t.$1) ||
            funktionAn('tab_${t.$1}'))
          t,
      if (KontoScope.of(context)?.istAdmin ?? false)
        (
          'panel',
          const WuenscheScreen(),
          () => const NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              selectedIcon: Icon(Icons.admin_panel_settings),
              label: 'Panel'),
        ),
    ];
    var index = tabs.indexWhere((t) => t.$1 == _tab);
    if (index < 0) index = 0;
    return Scaffold(
      body: Column(
        children: [
          const _OfflineHinweis(),
          Expanded(
            child: IndexedStack(
                index: index, children: [for (final t in tabs) t.$2]),
          ),
          const _FernBanner(),
        ],
      ),
      // Große Systemschrift nur begrenzt übernehmen, sonst bricht die
      // Beschriftung bei vielen Tabs um.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: NavigationBar(
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => _tab = tabs[i].$1),
          destinations: [for (final t in tabs) t.$3()],
        ),
      ),
    );
  }
}

/// Hinweis aus der Ferne (z. B. „Wetter gerade gestört“), wegklickbar.
class _FernBanner extends StatelessWidget {
  const _FernBanner();

  @override
  Widget build(BuildContext context) {
    final speicher = SpeicherScope.of(context);
    final b = fernKonfig.daten.banner;
    if (b == null || speicher.bannerWeg == b.id) return const SizedBox.shrink();
    final farben = Theme.of(context).colorScheme;
    final grund = b.warnung ? farben.errorContainer : farben.secondaryContainer;
    final schrift = b.warnung
        ? farben.onErrorContainer
        : farben.onSecondaryContainer;
    return Material(
      color: grund,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Row(
          children: [
            Icon(
              b.warnung ? Icons.warning_amber : Icons.info_outline,
              color: schrift,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: T(b.text, style: TextStyle(color: schrift)),
            ),
            IconButton(
              tooltip: tr('Ausblenden'),
              icon: Icon(Icons.close, color: schrift, size: 20),
              onPressed: () => speicher.bannerAusblenden(b.id),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zeigt oben einen Streifen, wenn kein Internet da ist.
class _OfflineHinweis extends StatelessWidget {
  const _OfflineHinweis();

  static final _stream = Connectivity().onConnectivityChanged;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ConnectivityResult>>(
      stream: _stream,
      builder: (context, snap) {
        final offline =
            snap.data != null &&
            snap.data!.every((r) => r == ConnectivityResult.none);
        if (!offline) return const SizedBox.shrink();
        return Material(
          color: Colors.orange.shade700,
          // Antippen zeigt, was offline alles geht (ab 1.5).
          child: InkWell(
            onTap: funktionAn('offline')
                ? () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const OfflineScreen()))
                : null,
            child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: const [
                  Icon(Icons.cloud_off, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: T(
                      'Offline – Fänge werden gespeichert und später '
                      'hochgeladen.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ),
        );
      },
    );
  }
}
