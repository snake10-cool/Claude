import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/neuigkeiten.dart';
import '../design.dart';
import '../main.dart';
import '../services/darf_ich.dart';
import '../services/fern_konfig.dart';
import 'album_screen.dart';
import 'angelplaner_screen.dart';
import 'karriere_screen.dart';
import 'petri_screen.dart';
import 'darf_ich_screen.dart';
import 'monats_screen.dart';
import 'einstellungen_screen.dart';
import 'fischerkarte_screen.dart';
import 'live_angeln_screen.dart';
import 'regeln_screen.dart';
import 'premium_screen.dart';
import 'wettfischen_screen.dart';
import 'zielfisch_screen.dart';
import 'wrapped_screen.dart';
import '../i18n/sprache.dart';

/// Stand der Neuigkeiten für eine Version: 13 (so weit war die Seite schon
/// vor dem Versionsplan) plus die Zahl der Versionen in `neuigkeiten.dart`
/// nach 1.0 bis einschließlich [version] – 1.0 → 13, 1.1 → 14, 1.2 → 15 …
int neuigkeitenStandFuer(String version) =>
    12 +
    neuigkeiten.keys.where((v) => versionVergleich(v, version) <= 0).length;

/// Stand der Neuigkeiten: folgt der freigegebenen Version (App-Update oder
/// Fern-Freigabe). Steigt er, zeigt die App „Was ist neu?“ einmal.
int get neuigkeitenStand =>
    neuigkeitenStandFuer(fernKonfig.daten.freigegebenBis);

/// Abschnitte für die Seite: Versionen bis [bis], neueste zuerst, nur Punkte
/// mit eingeschalteter Funktion; leere Abschnitte fallen weg.
List<(String, List<Neuigkeit>)> neuigkeitenAbschnitte(
    String bis, bool Function(String funktion) an) {
  final versionen = neuigkeiten.keys
      .where((v) => versionVergleich(v, bis) <= 0)
      .toList()
    ..sort((a, b) => versionVergleich(b, a));
  return [
    for (final v in versionen)
      if ([
        for (final n in neuigkeiten[v]!)
          if (n.funktion == null || an(n.funktion!)) n,
      ] case final punkte when punkte.isNotEmpty)
        (v, punkte),
  ];
}

/// Überschrift eines Abschnitts, z. B. „Update 1.2 – Grenzenlos“.
String abschnittTitel(String version) => [
      version == '1.0' ? tr('Version 1.0') : trx('Update {}', [version]),
      if (versionNamen[version] case final n?) tr(n),
    ].join(' – ');

/// „Was ist neu?“ – nach einem Update einmal gezeigt, sonst unter Mehr.
/// Inhalte aus `data/neuigkeiten.dart`, pro Version ein Abschnitt.
class NeuScreen extends StatelessWidget {
  const NeuScreen({super.key});

  static final _version = PackageInfo.fromPlatform()
      .then((i) => i.version, onError: (_) => '');

  /// Bildschirme, die ein Punkt öffnen kann (siehe [Neuigkeit.ziel]).
  static Widget? _ziel(BuildContext context, String ziel) => switch (ziel) {
        'wettfischen' => const WettfischenScreen(),
        'einstellungen' => const EinstellungenScreen(),
        'darf_ich' =>
          hatPremium(context) ? const DarfIchScreen() : const PremiumScreen(),
        'monatsgewinne' => const MonatsScreen(),
        'premium' => const PremiumScreen(),
        'zielfisch' => const ZielfischScreen(),
        'karriere' => const KarriereScreen(),
        'live_angeln' => const LiveAngelnScreen(),
        'regeln' => const RegelnScreen(),
        'fischerkarte' => const FischerkarteScreen(),
        'album' => const AlbumScreen(),
        'petri' => const PetriScreen(),
        'petri_foto' => const PetriFotoScreen(),
        'planer' => const AngelplanerScreen(),
        'wrapped' => const WrappedScreen(),
        _ => null,
      };

  /// Großer Aufmacher eines Abschnitts (falls vorhanden).
  static Widget? _held(String version) => switch (version) {
        '1.0' => const _DesignHeld(),
        '1.1' when funktionAn('darf_ich') => const _DarfIchHeld(),
        '1.2' when funktionAn('karriere') => const _Held(ki: false),
        '1.4' when funktionAn('ki') => const _Held(ki: true),
        _ => null,
      };

  List<Widget> _abschnitt(
      BuildContext context, String version, List<Neuigkeit> punkte) {
    return [
      if (_held(version) case final h?) ...[h, const SizedBox(height: 8)],
      for (final n in punkte)
        _Punkt(
          n.symbol,
          n.titel,
          n.text,
          n.ziel == null
              ? null
              : () {
                  final seite = _ziel(context, n.ziel!);
                  if (seite != null) {
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => seite));
                  }
                },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const T('Was ist neu?')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final abschnitte = neuigkeitenAbschnitte(
              fernKonfig.daten.freigegebenBis, funktionAn);
          final label = fernText('neu.label');
          final titel = fernText('neu.titel');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FutureBuilder<String>(
                future: _version,
                builder: (context, snap) => Text(
                  [
                    if (label.isNotEmpty)
                      tr(label)
                    else if (abschnitte.isNotEmpty)
                      abschnittTitel(abschnitte.first.$1),
                    if ((snap.data ?? '').isNotEmpty)
                      trx('Version {}', [snap.data!]),
                  ].join(' · '),
                  style: text.labelLarge,
                ),
              ),
              if (titel.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(tr(titel), style: text.titleLarge),
              ],
              for (final (i, (version, punkte)) in abschnitte.indexed)
                if (i == 0) ...[
                  const SizedBox(height: 8),
                  Text(abschnittTitel(version), style: text.titleLarge),
                  const SizedBox(height: 8),
                  ..._abschnitt(context, version, punkte),
                ] else
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: Text(abschnittTitel(version),
                        style: text.titleLarge),
                    children: _abschnitt(context, version, punkte),
                  ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const T('Los geht’s – Petri Heil!'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Großer Aufmacher: Austro AI (1.4) oder Angel-Karriere (1.2).
class _Held extends StatelessWidget {
  const _Held({required this.ki});

  final bool ki;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final akzent = DesignInfo.von(context).akzent;
    void oeffnen(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RotWeissRot(),
            const SizedBox(height: 12),
            Text(tr(ki ? 'DAS KI-UPDATE' : 'DAS GROSSE UPDATE'),
                style: text.labelLarge
                    ?.copyWith(color: akzent, letterSpacing: 1.4)),
            Text(tr(ki ? 'Austro AI – dein KI-Angelguide.' : 'Deine Angel-Karriere.'),
                style: text.headlineMedium),
            const SizedBox(height: 6),
            Text(tr(ki
                ? 'Frag Austro AI alles rund ums Angeln – Köder, Taktik, Regeln. Oder '
                    'fotografier deinen Fang: Austro AI erkennt die Art und sagt dir '
                    'gleich, ob sie heute geschont ist.'
                : 'Ab sofort sammelst du Punkte für alles, was du am Wasser '
                    'erlebst und in der App lernst – vom Grünschnabel bis zum '
                    'Huchen-König. Schau, welches Level du schon hast!')),
            const SizedBox(height: 12),
            if (ki)
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => oeffnen(const PetriScreen()),
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const T('Frag Austro AI'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => oeffnen(const PetriFotoScreen()),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const T('Foto'),
                    ),
                  ),
                ],
              )
            else
              const KarriereChip(),
          ],
        ),
      ),
    );
  }
}

/// Das neue Design groß vorgestellt – direkt umschaltbar.
class _DesignHeld extends StatelessWidget {
  const _DesignHeld();

  @override
  Widget build(BuildContext context) {
    final speicher = SpeicherScope.of(context);
    final text = Theme.of(context).textTheme;
    final akzent = DesignInfo.von(context).akzent;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RotWeissRot(),
            const SizedBox(height: 12),
            T('DAS GROSSE UPDATE',
                style: text.labelLarge
                    ?.copyWith(color: akzent, letterSpacing: 1.4)),
            T('Neues Design. Mehr am Wasser.', style: text.headlineMedium),
            const SizedBox(height: 6),
            const T('Klarer, dunkler, österreichischer. Gefällt dir das '
                'alte besser? Einfach umschalten – jederzeit auch in den '
                'Einstellungen.'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<AppDesign>(
                segments: [
                  for (final d in AppDesign.values)
                    ButtonSegment(value: d, label: T(d.titel)),
                ],
                selected: {speicher.design},
                onSelectionChanged: (w) => speicher.designSetzen(w.first),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Der Darf-ich-Check groß vorgestellt – mit Beispiel-Frage und -Antwort.
class _DarfIchHeld extends StatelessWidget {
  const _DarfIchHeld();

  @override
  Widget build(BuildContext context) {
    final farben = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final premium = hatPremium(context);
    const frage = 'Darf ich morgen am Inn einen 45 cm Zander mitnehmen?';
    final a = darfIch.fragen(
        frage, DateTime.now(), SpeicherScope.of(context).bundesland);
    final (symbol, farbe) = switch (a.ampel) {
      Ampel.ja => ('✅', Colors.green),
      Ampel.achtung => ('⚠️', Colors.orange),
      Ampel.nein => ('⛔', Colors.red),
      Ampel.info => ('💡', Colors.blue),
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [farben.primary, farben.tertiary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🤔', style: TextStyle(fontSize: 40)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: T('Neu: „Darf ich …?“',
                          style: text.headlineSmall
                              ?.copyWith(color: farben.onPrimary)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                T(
                  'Frag einfach, wie du redest. Die App versteht Fisch, '
                  'Gewässer, Tag und Länge – auch Mundart wie Waller, Rutte '
                  'oder Renke und Tippfehler – und antwortet sofort aus den '
                  'Schonzeiten und Brittelmaßen der Landesgesetze. '
                  'Funktioniert auch offline.',
                  style: TextStyle(color: farben.onPrimary),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: farben.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const T(frage),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: farbe.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: farbe.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      T(symbol, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            T(a.titel, style: text.titleMedium),
                            if (a.punkte.isNotEmpty) T(a.punkte.first),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => premium
                              ? const DarfIchScreen()
                              : const PremiumScreen())),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Text(tr(premium
                      ? 'Jetzt fragen'
                      : '⭐ Mit Premium – 7 Tage gratis testen')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Punkt extends StatelessWidget {
  const _Punkt(this.symbol, this.titel, this.text, [this.onTap]);

  final String symbol;
  final String titel;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: T(symbol, style: const TextStyle(fontSize: 26)),
          title: T(titel),
          subtitle: T(text),
          trailing: onTap == null ? null : const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
