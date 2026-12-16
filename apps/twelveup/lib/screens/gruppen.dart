import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../i18n/sprache.dart';
import '../konfig/werte.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/chat.dart';
import '../widgets/gemeinsam.dart';
import 'meine_apps.dart';

class GruppenScreen extends StatelessWidget {
  const GruppenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final meine = d.meineGruppen
        .where(
          (g) =>
              g.phase != GruppenPhase.fertig ||
              d.heute - (g.startTag ?? 0) < 20,
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Gruppen')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: PunkteChip(d.ich.punkte),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _erstellen(context, d),
        icon: const Icon(Icons.add),
        label: Text(tr('Eigene Gruppe')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        children: [
          Text(
            tr(
              '16 Leute testen 16 Tage lang die Apps der anderen. Pro Tag mindestens 12 von 15 Apps. Beitritt: {k} Punkte.',
              {'k': d.kosten(Werte.gruppeBeitreten)},
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          if (meine.isNotEmpty) Titel(tr('Meine Gruppen')),
          for (final g in meine) _GruppenKarte(g),
          Titel(tr('Offene Gruppen')),
          if (d.offeneGruppen
              .where((g) => g.mitglied(Daten.ichId) == null)
              .isEmpty)
            Leer(tr('Gerade keine offene Gruppe. Erstelle eine eigene!')),
          for (final g in d.offeneGruppen.where(
            (g) => g.mitglied(Daten.ichId) == null,
          ))
            _GruppenKarte(g),
        ],
      ),
    );
  }

  Future<void> _erstellen(BuildContext context, Daten d) async {
    final app = await appWaehlen(context, d);
    if (app == null || !context.mounted) return;
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Eigene Gruppe erstellen')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: c,
              maxLength: 30,
              decoration: InputDecoration(labelText: tr('Name der Gruppe')),
            ),
            Text(
              tr(
                'Kostet {k} Punkte. Lade Freunde ein, der Rest füllt sich über die Liste.',
                {'k': d.kosten(Werte.gruppeErstellen)},
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Erstellen')),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      fehler(context, d.gruppeErstellen(c.text, app));
    }
  }
}

/// Fragt, mit welcher eigenen App man mitmacht.
Future<AppEintrag?> appWaehlen(BuildContext context, Daten d) async {
  final apps = d.meineApps.where((a) => !a.produktionszugang).toList();
  if (apps.isEmpty) {
    final weiter = await bestaetigen(
      context,
      tr('Erst eine App eintragen'),
      tr('In einer Gruppe testen die anderen deine App. Trag sie zuerst ein.'),
    );
    if (weiter && context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AppEintragenScreen()),
      );
    }
    return null;
  }
  if (apps.length == 1) return apps.first;
  return showModalBottomSheet<AppEintrag>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text(tr('Mit welcher App?'))),
          for (final a in apps)
            ListTile(
              leading: AppSymbol(a, groesse: 36),
              title: Text(a.name),
              onTap: () => Navigator.pop(context, a),
            ),
        ],
      ),
    ),
  );
}

class _GruppenKarte extends StatelessWidget {
  const _GruppenKarte(this.g);

  final Gruppe g;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final drin = g.mitglied(Daten.ichId) != null;
    final status = switch (g.phase) {
      GruppenPhase.sammeln => tr('{n} von 16 · sammelt', {
        'n': g.mitglieder.length,
      }),
      GruppenPhase.aktiv =>
        g.startTag! > d.heute
            ? tr('Startet morgen')
            : tr('Tag {x} von 16 · {n} aktiv', {
                'x': d.gruppenTag(g),
                'n': g.aktive.length,
              }),
      GruppenPhase.fertig => tr('Fertig'),
      GruppenPhase.abgebrochen => tr('Abgebrochen'),
    };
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
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (g.eigene)
                    Chip(
                      label: Text(tr('Eigene')),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(status),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: g.phase == GruppenPhase.sammeln
                    ? g.mitglieder.length / Werte.gruppenGroesse
                    : d.gruppenTag(g) / Werte.gruppenTage,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
              if (!drin && g.phase == GruppenPhase.sammeln) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () async {
                      final app = await appWaehlen(context, d);
                      if (app == null || !context.mounted) return;
                      if (await bestaetigen(
                            context,
                            tr('Beitreten?'),
                            tr('Das kostet {k} Punkte.', {
                              'k': d.kosten(Werte.gruppeBeitreten),
                            }),
                          ) &&
                          context.mounted) {
                        fehler(context, d.gruppeBeitreten(g, app));
                      }
                    },
                    child: Text(
                      tr('Beitreten · {k}', {
                        'k': d.kosten(Werte.gruppeBeitreten),
                      }),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Eine Gruppe im Detail: wer wann welche App getestet hat.
class GruppeScreen extends StatelessWidget {
  const GruppeScreen({super.key, required this.gruppeId});

  final String gruppeId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final g = d.gruppen[gruppeId];
    if (g == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Leer(tr('Gruppe nicht gefunden.')),
      );
    }
    final ich = g.mitglied(Daten.ichId);
    final tage = g.startTag == null
        ? <int>[]
        : [
            for (var t = g.startTag!; t < d.heute && t < g.startTag! + 16; t++)
              t,
          ];
    return Scaffold(
      appBar: AppBar(
        title: Text(g.name),
        actions: [
          IconButton(
            tooltip: tr('Gruppenchat'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChatScreen(titel: g.name, nachrichten: g.chat),
              ),
            ),
            icon: const Icon(Icons.forum_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (g.phase == GruppenPhase.sammeln)
            Text(
              tr(
                'Noch {n} Plätze frei. Sobald 16 drin sind, geht es am nächsten Tag los.',
                {'n': 16 - g.mitglieder.length},
              ),
            ),
          if (g.phase == GruppenPhase.aktiv && g.startTag! <= d.heute)
            Text(
              tr(
                'Tag {x} von 16. Mindestens 12 von 15 Apps pro Tag, sonst gibt es einen Strike.',
                {'x': d.gruppenTag(g)},
              ),
            ),
          Titel(tr('Mitglieder ({n})', {'n': g.mitglieder.length})),
          for (final m in g.mitglieder)
            Card(
              child: ListTile(
                leading: Avatar(d.profile[m.profilId]),
                title: Text(profilName(d, m.profilId)),
                subtitle: Text(
                  [
                    if (m.appId != null) d.apps[m.appId]?.name ?? '',
                    if (m.raus)
                      tr('raus')
                    else if (m.strikes > 0)
                      tr('{s} Strikes', {'s': m.strikes}),
                    if (tage.isNotEmpty)
                      tr('gestern {n} Apps', {
                        'n': m.getestetProTag[d.heute - 1] ?? 0,
                      }),
                  ].where((s) => s.isNotEmpty).join(' · '),
                ),
                trailing: m.profilId == Daten.ichId
                    ? null
                    : PopupMenuButton<String>(
                        onSelected: (w) {
                          if (w == 'dm') {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChatScreen(
                                  titel: profilName(d, m.profilId),
                                  nachrichten: d.direktChat(m.profilId),
                                ),
                              ),
                            );
                          } else if (w == 'block') {
                            d.blockieren(m.profilId);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'dm',
                            child: Text(tr('Nachricht schreiben')),
                          ),
                          PopupMenuItem(
                            value: 'block',
                            child: Text(tr('Blockieren')),
                          ),
                        ],
                      ),
              ),
            ),
          if (tage.isNotEmpty) ...[
            Titel(tr('Verlauf: getestete Apps pro Tag')),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 14,
                headingRowHeight: 36,
                dataRowMinHeight: 32,
                dataRowMaxHeight: 36,
                columns: [
                  DataColumn(label: Text(tr('Wer'))),
                  for (final t in tage)
                    DataColumn(
                      label: Text('${t - g.startTag! + 1}'),
                      numeric: true,
                    ),
                ],
                rows: [
                  for (final m in g.mitglieder)
                    DataRow(
                      cells: [
                        DataCell(Text(profilName(d, m.profilId))),
                        for (final t in tage)
                          DataCell(
                            Text(
                              m.getestetProTag[t]?.toString() ?? '–',
                              style: TextStyle(
                                color: (m.getestetProTag[t] ?? 99) < 12
                                    ? Theme.of(context).colorScheme.error
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (ich != null && !ich.raus && !ich.fertig)
            OutlinedButton(
              onPressed: () async {
                final aktiv = g.phase == GruppenPhase.aktiv;
                final text = aktiv
                    ? tr('Mitten im Test aussteigen kostet {p} Punkte.', {
                        'p': d.kosten(Werte.freiwilligAussteigen),
                      })
                    : tr('Du bekommst den Beitritt zurück.');
                if (await bestaetigen(context, tr('Gruppe verlassen?'), text)) {
                  d.gruppeVerlassen(g);
                }
              },
              child: Text(tr('Gruppe verlassen')),
            ),
        ],
      ),
    );
  }
}
