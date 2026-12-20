import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../dienste/daten_extra.dart';
import '../i18n/sprache.dart';
import '../konfig/werte.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/chat.dart';
import '../widgets/gemeinsam.dart';
import 'anpassen.dart';
import 'ausgeflogen.dart';
import 'listen.dart';
import 'wiki.dart';

/// Werkzeuge für die eigene App: Ausgeflogen, Prüfen, Umfrage,
/// Übersetzungen, Mentor, Geräte, Gestaltung.
class AppWerkzeuge extends StatelessWidget {
  const AppWerkzeuge({super.key, required this.a});

  final AppEintrag a;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final offenFb = a.betaFeedback
        .where((f) => f.status == PruefStatus.offen)
        .length;
    final offenBugs = a.bugs
        .where((b) => b.status == PruefStatus.offen || !b.behoben)
        .length;
    final offenUe = a.uebersetzungen
        .where((u) => u.status == PruefStatus.offen)
        .length;
    void oeffne(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final geraete = d.geraeteUebersicht(a);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (a.produktionszugang) ...[
          Titel(tr('Ausgeflogen: nach dem Start')),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.science_outlined),
                  title: Text(tr('Beta-Tester suchen')),
                  subtitle: Text(
                    a.betaAktiv
                        ? tr('{g} Punkte Guthaben · {k} pro Tag', {
                            'g': a.betaGuthaben,
                            'k': Werte.betaKostenProTag,
                          })
                        : tr('Offener Test, {k} Punkte pro Tag', {
                            'k': Werte.betaKostenProTag,
                          }),
                  ),
                  value: a.betaAktiv,
                  onChanged: (v) async {
                    if (!v) {
                      d.betaStoppen(a);
                      return;
                    }
                    final n = await zahlDialog(
                      context,
                      tr('Guthaben für Beta-Tester'),
                      vorschlag: Werte.betaKostenProTag * 14,
                      hilfe: tr('Du hast {p} Punkte.', {'p': d.ich.punkte}),
                    );
                    if (n != null && context.mounted) {
                      fehler(context, d.betaStarten(a, n));
                    }
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.system_update_outlined),
                  title: Text(tr('Update-Tester suchen')),
                  subtitle: Text(
                    a.updateTestAktiv
                        ? (a.updateHinweis.isEmpty
                              ? tr('Aktiv')
                              : a.updateHinweis)
                        : tr('Interner Test für eine neue Version'),
                  ),
                  value: a.updateTestAktiv,
                  onChanged: (v) async {
                    if (!v) {
                      d.updateTestSetzen(a, an: false);
                      return;
                    }
                    final c = TextEditingController();
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(tr('Was ist neu?')),
                        content: TextField(
                          controller: c,
                          maxLength: 200,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: tr('Was sollen Tester ausprobieren?'),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(tr('Abbrechen')),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(tr('Starten')),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      d.updateTestSetzen(a, an: true, hinweis: c.text);
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: Text(tr('Schaufenster')),
                  subtitle: Text(
                    (a.schaufensterBisTag ?? -1) >= d.heute
                        ? tr('Noch {n} Tage sichtbar', {
                            'n': a.schaufensterBisTag! - d.heute + 1,
                          })
                        : tr('Eine Woche als App der Woche: {k} Punkte', {
                            'k': d.kosten(Werte.schaufensterProWoche),
                          }),
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () async {
                      if (await bestaetigen(
                            context,
                            tr('Ins Schaufenster?'),
                            tr('Das kostet {p} Punkte.', {
                              'p': d.kosten(Werte.schaufensterProWoche),
                            }),
                          ) &&
                          context.mounted) {
                        fehler(context, d.schaufensterBuchen(a));
                      }
                    },
                    child: Text(tr('Buchen')),
                  ),
                ),
              ],
            ),
          ),
        ],
        Titel(tr('Rückmeldungen prüfen')),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Badge(
                  isLabelVisible: offenFb > 0,
                  label: Text('$offenFb'),
                  child: const Icon(Icons.fact_check_outlined),
                ),
                title: Text(tr('Beta- und Update-Feedback')),
                subtitle: Text(tr('Bestätigen gibt dem Tester Punkte.')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => oeffne(_FeedbackPruefen(appId: a.id)),
              ),
              ListTile(
                leading: Badge(
                  isLabelVisible: offenBugs > 0,
                  label: Text('$offenBugs'),
                  child: const Icon(Icons.bug_report_outlined),
                ),
                title: Text(tr('Bug-Board')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => oeffne(BugBoard(appId: a.id)),
              ),
              ListTile(
                leading: Badge(
                  isLabelVisible: offenUe > 0,
                  label: Text('$offenUe'),
                  child: const Icon(Icons.translate),
                ),
                title: Text(tr('Übersetzungen')),
                subtitle: Text(
                  a.uebersetzungGesucht.isEmpty
                      ? tr('Keine gesucht')
                      : tr('Gesucht: {s}', {
                          's': a.uebersetzungGesucht
                              .map((s) => tr(sprachTitel(s)))
                              .join(', '),
                        }),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => oeffne(_Uebersetzungen(appId: a.id)),
              ),
              ListTile(
                leading: const Icon(Icons.how_to_vote_outlined),
                title: Text(tr('Store-Eintrag abstimmen lassen')),
                subtitle: Text(
                  a.umfrage == null
                      ? tr('Zwei Varianten zur Wahl stellen, z. B. Icons')
                      : tr('{a} : {b} Stimmen', {
                          'a': a.umfrage!.stimmenA.length,
                          'b': a.umfrage!.stimmenB.length,
                        }),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _umfrage(context, d),
              ),
            ],
          ),
        ),
        Titel(tr('Geräte der Tester')),
        if (geraete.isEmpty)
          Text(tr('Noch keine festen Tester.'))
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e
                  in (geraete.entries.toList()
                    ..sort((x, y) => y.key.compareTo(x.key))))
                Chip(label: Text('Android ${e.key}: ${e.value}')),
            ],
          ),
        Titel(tr('Hilfe')),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.school_outlined),
                title: Text(tr('Mentor')),
                subtitle: Text(
                  a.mentorId == null
                      ? tr('Erfahrene Entwickler helfen beim Antrag.')
                      : profilName(d, a.mentorId!),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _mentor(context, d),
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(tr('Ablehnungs-Wiki')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => oeffne(const WikiScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.brush_outlined),
                title: Text(tr('App-Seite gestalten')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => oeffne(AppAnpassen(appId: a.id)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _mentor(BuildContext context, Daten d) async {
    if (a.mentorId != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            titel: profilName(d, a.mentorId!),
            nachrichten: d.direktChat(a.mentorId!),
          ),
        ),
      );
      return;
    }
    final m = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(tr('Mentor wählen')),
              subtitle: Text(
                tr(
                  'Bekommt die App Produktionszugang, bekommt dein Mentor {p} Punkte.',
                  {'p': Werte.mentorBonus},
                ),
              ),
            ),
            for (final p in d.mentoren)
              ListTile(
                leading: Avatar(p, groesse: 34),
                title: Text(p.name),
                subtitle: Text(p.bio, maxLines: 1),
                onTap: () => Navigator.pop(context, p.id),
              ),
          ],
        ),
      ),
    );
    if (m != null) d.mentorWaehlen(a, m);
  }

  Future<void> _umfrage(BuildContext context, Daten d) async {
    final f = TextEditingController(
      text: a.umfrage?.frage ?? tr('Welches Icon gefällt dir besser?'),
    );
    final x = TextEditingController(text: a.umfrage?.a ?? 'A');
    final y = TextEditingController(text: a.umfrage?.b ?? 'B');
    String? bildA = a.umfrage?.bildA;
    String? bildB = a.umfrage?.bildB;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(tr('Store-Umfrage')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: f,
                  decoration: InputDecoration(labelText: tr('Frage')),
                ),
                const SizedBox(height: 8),
                for (final (c, bild, setzen) in [
                  (x, bildA, (String? b) => setState(() => bildA = b)),
                  (y, bildB, (String? b) => setState(() => bildB = b)),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: c,
                            decoration: InputDecoration(
                              labelText: tr('Variante'),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: tr('Bild wählen'),
                          onPressed: () async => setzen(await bildWaehlen()),
                          icon: Icon(
                            bild == null
                                ? Icons.add_photo_alternate_outlined
                                : Icons.image,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  tr('Jede Stimme bringt dem Tester {p} Punkte.', {
                    'p': Werte.abstimmungPunkte,
                  }),
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Abbrechen')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Starten')),
            ),
          ],
        ),
      ),
    );
    if (ok == true) d.umfrageErstellen(a, f.text, x.text, y.text, bildA, bildB);
  }
}

class _FeedbackPruefen extends StatelessWidget {
  const _FeedbackPruefen({required this.appId});

  final String appId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = d.apps[appId]!;
    final liste = a.betaFeedback.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Feedback prüfen'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr(
              'Offensichtlicher Müll wird schon automatisch aussortiert. Bestätige brauchbares Feedback, dann bekommt der Tester Punkte.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          if (liste.isEmpty) Leer(tr('Noch kein Feedback.')),
          for (final f in liste)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Avatar(d.profile[f.vonId], groesse: 26),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            profilName(d, f.vonId),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(f.update ? tr('Update') : tr('Beta')),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(f.text),
                    const SizedBox(height: 6),
                    if (f.status == PruefStatus.offen)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => d.feedbackPruefen(f, ok: false),
                            child: Text(tr('Passt so nicht')),
                          ),
                          FilledButton(
                            onPressed: () => d.feedbackPruefen(f, ok: true),
                            child: Text(tr('Bestätigen')),
                          ),
                        ],
                      )
                    else
                      Text(
                        f.status == PruefStatus.bestaetigt
                            ? tr('Bestätigt')
                            : tr('Abgelehnt'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bug-Board einer App. Tester melden, der Entwickler bestätigt und hakt ab.
class BugBoard extends StatelessWidget {
  const BugBoard({super.key, required this.appId});

  final String appId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = d.apps[appId]!;
    final eigene = a.besitzerId == Daten.ichId;
    final offen = a.bugs
        .where((b) => !b.behoben && b.status != PruefStatus.abgelehnt)
        .toList()
        .reversed;
    final erledigt = a.bugs
        .where((b) => b.behoben || b.status == PruefStatus.abgelehnt)
        .toList()
        .reversed;
    Widget karte(Bug b) => Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (b.bild != null) BildVorschau(b.bild!, hoehe: 160),
            Text(
              b.text,
              style: TextStyle(
                decoration: b.behoben ? TextDecoration.lineThrough : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${profilName(d, b.vonId)} · ${switch (b.status) {
                PruefStatus.offen => tr('ungeprüft'),
                PruefStatus.bestaetigt => tr('bestätigt'),
                PruefStatus.abgelehnt => tr('kein Bug'),
              }}${b.behoben ? ' · ${tr('behoben')}' : ''}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.outline,
                fontSize: 13,
              ),
            ),
            if (eigene &&
                (b.status == PruefStatus.offen ||
                    (b.status == PruefStatus.bestaetigt && !b.behoben)))
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 6,
                children: [
                  if (b.status == PruefStatus.offen) ...[
                    TextButton(
                      onPressed: () => d.bugPruefen(b, echt: false),
                      child: Text(tr('Kein Bug')),
                    ),
                    FilledButton.tonal(
                      onPressed: () => d.bugPruefen(b, echt: true),
                      child: Text(tr('Echter Bug')),
                    ),
                  ],
                  if (b.status == PruefStatus.bestaetigt && !b.behoben)
                    FilledButton(
                      onPressed: () => d.bugBehoben(b),
                      child: Text(tr('Behoben')),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(tr('Bug-Board: {n}', {'n': a.name}))),
      floatingActionButton: eigene
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => bugMeldenDialog(context, a),
              icon: const Icon(Icons.bug_report_outlined),
              label: Text(tr('Bug melden')),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          Text(
            tr('Für jeden bestätigten Bug gibt es {p} Punkte.', {
              'p': Werte.bugPunkte,
            }),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          Titel(tr('Offen')),
          if (offen.isEmpty) Leer(tr('Keine offenen Bugs.')),
          for (final b in offen) karte(b),
          if (erledigt.isNotEmpty) ...[
            Titel(tr('Erledigt')),
            for (final b in erledigt) karte(b),
          ],
        ],
      ),
    );
  }
}

Future<void> bugMeldenDialog(BuildContext context, AppEintrag a) async {
  final d = DatenScope.of(context);
  final c = TextEditingController();
  String? bild;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(tr('Bug melden')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: c,
                maxLines: 4,
                maxLength: 600,
                decoration: InputDecoration(
                  hintText: tr('Was ist passiert, und wie kommt man dahin?'),
                ),
              ),
              if (bild != null) BildVorschau(bild!),
              TextButton.icon(
                onPressed: () async {
                  final b = await bildWaehlen();
                  setState(() => bild = b);
                },
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(tr('Screenshot anhängen')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Melden')),
          ),
        ],
      ),
    ),
  );
  if (ok == true) {
    d.bugMelden(a, c.text, bild);
    if (context.mounted) {
      hinweis(
        context,
        tr('Danke! Punkte gibt es, sobald der Entwickler den Bug bestätigt.'),
      );
    }
  }
}

class _Uebersetzungen extends StatelessWidget {
  const _Uebersetzungen({required this.appId});

  final String appId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = d.apps[appId]!;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Übersetzungen'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr(
              'In welche Sprachen soll die Store-Beschreibung übersetzt werden? Pro bestätigter Übersetzung bekommt der Übersetzer {p} Punkte.',
              {'p': Werte.uebersetzungPunkte},
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in sprachNamen.keys.where((s) => s != a.sprache))
                FilterChip(
                  label: Text(tr(sprachNamen[s]!)),
                  selected: a.uebersetzungGesucht.contains(s),
                  onSelected: (v) {
                    final neu = {...a.uebersetzungGesucht};
                    v ? neu.add(s) : neu.remove(s);
                    d.uebersetzungSuchen(a, neu);
                  },
                ),
            ],
          ),
          Titel(tr('Eingereicht')),
          if (a.uebersetzungen.isEmpty) Leer(tr('Noch keine Übersetzungen.')),
          for (final u in a.uebersetzungen.reversed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tr(sprachTitel(u.sprache))} · ${profilName(d, u.vonId)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(u.text),
                    if (u.status == PruefStatus.offen)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () =>
                                d.uebersetzungPruefen(u, a, ok: false),
                            child: Text(tr('Ablehnen')),
                          ),
                          FilledButton(
                            onPressed: () =>
                                d.uebersetzungPruefen(u, a, ok: true),
                            child: Text(tr('Übernehmen')),
                          ),
                        ],
                      )
                    else
                      Text(
                        u.status == PruefStatus.bestaetigt
                            ? tr('Übernommen')
                            : tr('Abgelehnt'),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
