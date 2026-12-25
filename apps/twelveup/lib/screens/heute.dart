import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../dienste/daten_extra.dart';
import '../konfig/werte.dart';
import '../i18n/sprache.dart';
import '../logik/punkte.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/gemeinsam.dart';
import 'app_detail.dart';
import 'gruppen.dart';
import 'meine_apps.dart';
import 'start.dart';

class HeuteScreen extends StatelessWidget {
  const HeuteScreen({super.key, required this.zuTab});

  final void Function(int) zuTab;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final tests = d.heutigeTests;
    final erledigt = tests.where((a) => d.heuteGetestetApp(a.id)).length;
    final aktiveGruppen = d.meineGruppen.where(
      (g) =>
          g.phase == GruppenPhase.aktiv &&
          !(g.mitglied(Daten.ichId)?.raus ?? true),
    );
    final gesperrt = (d.ich.gesperrtBisTag ?? -1) >= d.heute;
    return Scaffold(
      appBar: AppBar(
        title: const Text('TwelveUp'),
        actions: leistenAktionen(context),
      ),
      body: RefreshIndicator(
        onRefresh: d.nutzungAktualisieren,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (!d.online) const _DemoBanner(),
            const NutzungsHinweis(),
            if (gesperrt)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.block),
                  title: Text(
                    tr('Du bist für {n} Tage gesperrt', {
                      'n': d.ich.gesperrtBisTag! - d.heute + 1,
                    }),
                  ),
                  subtitle: Text(
                    tr(
                      '3 Rauswürfe in 30 Tagen. Danach geht es normal weiter.',
                    ),
                  ),
                ),
              ),
            Titel(
              tr('Heute testen'),
              rechts: Text(
                '$erledigt / ${tests.length}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (tests.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Heute steht nichts an.')),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: () => zuTab(1),
                            child: Text(tr('Schnelltest machen')),
                          ),
                          FilledButton.tonal(
                            onPressed: () => zuTab(2),
                            child: Text(tr('Schwarm suchen')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            for (final a in tests) _TestKarte(a),
            for (final g in aktiveGruppen) _GruppenFortschritt(g),
            const _Challenges(),
            Titel(
              tr('Meine Apps'),
              rechts: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MeineAppsScreen(),
                  ),
                ),
                child: Text(tr('Alle')),
              ),
            ),
            if (d.meineApps.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.add_circle_outline),
                  title: Text(tr('Eigene App eintragen')),
                  subtitle: Text(tr('Damit andere sie testen können.')),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AppEintragenScreen(),
                    ),
                  ),
                ),
              ),
            for (final a in d.meineApps)
              Card(
                child: ListTile(
                  leading: AppSymbol(a),
                  title: Text(a.name),
                  subtitle: Text(
                    a.produktionszugang
                        ? tr('Produktionszugang erhalten')
                        : tr('{n} feste Tester · {s} Schnelltests', {
                            'n': a.sechzehnTester.length + _gruppenTester(d, a),
                            's': a.schnellTests,
                          }),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MeineAppScreen(appId: a.id),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  int _gruppenTester(Daten d, AppEintrag a) {
    for (final g in d.gruppen.values) {
      if (g.phase == GruppenPhase.aktiv &&
          g.aktive.any((m) => m.appId == a.id)) {
        return g.aktive.length - 1;
      }
    }
    return 0;
  }
}

class _TestKarte extends StatelessWidget {
  const _TestKarte(this.a);

  final AppEintrag a;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final min = d.heuteGetestet[a.id] ?? 0;
    final ok = d.heuteGetestetApp(a.id);
    final schnell = d.schnellOffen.contains(a.id);
    return Card(
      child: ListTile(
        leading: AppSymbol(a),
        title: Text(a.name),
        subtitle: Text(
          schnell
              ? tr('Schnelltest · {m} von 2 Minuten', {'m': min})
              : tr('Heute {m} Min. getestet', {'m': min}),
        ),
        trailing: ok
            ? Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
              )
            : FilledButton(
                onPressed: () => playOeffnen(context, a),
                child: Text(tr('Öffnen')),
              ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => AppDetailScreen(appId: a.id)),
        ),
      ),
    );
  }
}

class _GruppenFortschritt extends StatelessWidget {
  const _GruppenFortschritt(this.g);

  final Gruppe g;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final andere = g.aktive.length - 1;
    final getestet = d.heuteGetestetInGruppe(g);
    final mindest = Regeln.mindestApps(andere);
    final m = g.mitglied(Daten.ichId)!;
    return Card(
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => GruppeScreen(gruppeId: g.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      g.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(tr('Tag {x} von 16', {'x': d.gruppenTag(g)})),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: andere == 0 ? 0 : getestet / andere,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              Text(
                tr('{g} von {a} Apps heute · mindestens {m}', {
                  'g': getestet,
                  'a': andere,
                  'm': mindest,
                }),
              ),
              if (m.strikes > 0)
                Text(
                  tr('Strikes: {s} von 3', {'s': m.strikes}),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Row(
          children: [
            const Icon(Icons.science_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tr('Demo-Modus: Andere Nutzer und Apps sind erfunden.'),
              ),
            ),
            TextButton(
              onPressed: d.demoNaechsterTag,
              child: Text(tr('Nächster Tag')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wochen-Challenges und Joker.
class _Challenges extends StatelessWidget {
  const _Challenges();

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final s = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Titel(
          tr('Wochen-Challenges'),
          rechts: Tooltip(
            message: tr(
              'Joker verhindern einen Strike. Du bekommst einen alle {n} Tage Serie.',
              {'n': Werte.jokerSerie},
            ),
            child: Chip(
              avatar: const Icon(Icons.shield_outlined, size: 18),
              label: Text(tr('{n} Joker', {'n': d.ich.joker})),
            ),
          ),
        ),
        Card(
          child: Column(
            children: [
              for (final c in d.challengesDieseWoche)
                Builder(
                  builder: (context) {
                    final stand = d.challengeStand(c).clamp(0, c.ziel);
                    final fertig = stand >= c.ziel;
                    final abgeholt = d.challengeAbgeholt(c);
                    return ListTile(
                      title: Text(tr(c.titel)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: LinearProgressIndicator(
                          value: stand / c.ziel,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      trailing: abgeholt
                          ? Icon(Icons.check_circle, color: s.primary)
                          : fertig
                          ? FilledButton(
                              onPressed: () => d.challengeAbholen(c),
                              child: Text('+${Werte.challengeBonus}'),
                            )
                          : Text('$stand / ${c.ziel}'),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
