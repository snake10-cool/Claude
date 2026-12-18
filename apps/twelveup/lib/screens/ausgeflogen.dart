import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../dienste/daten_extra.dart';
import '../i18n/sprache.dart';
import '../konfig/werte.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/effekte.dart';
import '../widgets/gemeinsam.dart';
import 'app_detail.dart';

/// Apps, die schon im Store sind: Schaufenster, Beta-Tests, Update-Tests,
/// Store-Umfragen und Übersetzungen.
class AusgeflogenScreen extends StatelessWidget {
  const AusgeflogenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final fenster = d.schaufenster;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Ausgeflogen')),
        actions: leistenAktionen(context),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(
            tr(
              'Diese Apps haben es in den Play Store geschafft. Hilf ihnen weiter und verdien Punkte.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          if (fenster.isNotEmpty) ...[
            Titel(tr('Schaufenster')),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: fenster.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => _FensterKarte(fenster[i]),
              ),
            ),
          ],
          Titel(tr('Beta-Tester gesucht')),
          Text(
            tr(
              'Offenem Test beitreten, ausprobieren, ehrliches Feedback geben: {p} Punkte, wenn der Entwickler es bestätigt.',
              {'p': Werte.betaFeedbackPunkte},
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.outline,
              fontSize: 13,
            ),
          ),
          if (d.betaApps.isEmpty) Leer(tr('Gerade sucht niemand Beta-Tester.')),
          for (final a in d.betaApps)
            _Zeile(
              a,
              info: tr('Beta-Test · {n} Feedbacks', {
                'n': a.betaFeedback.length,
              }),
            ),
          Titel(tr('Update-Tests')),
          Text(
            tr(
              'Neue Versionen vor dem Start testen: {p} Punkte pro bestätigtem Feedback.',
              {'p': Werte.updateTestPunkte},
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.outline,
              fontSize: 13,
            ),
          ),
          if (d.updateApps.isEmpty) Leer(tr('Gerade keine Update-Tests.')),
          for (final a in d.updateApps)
            _Zeile(
              a,
              info: a.updateHinweis.isEmpty
                  ? tr('Update-Test')
                  : a.updateHinweis,
            ),
          if (d.offeneUmfragen.isNotEmpty) ...[
            Titel(tr('Abstimmen')),
            for (final a in d.offeneUmfragen.take(5))
              _Zeile(
                a,
                info: tr('{f} · {p} Punkte', {
                  'f': a.umfrage!.frage,
                  'p': Werte.abstimmungPunkte,
                }),
              ),
          ],
          if (d.uebersetzungGesuchtApps.isNotEmpty) ...[
            Titel(tr('Übersetzer gesucht')),
            for (final a in d.uebersetzungGesuchtApps.take(5))
              _Zeile(
                a,
                info: tr('{s} · {p} Punkte', {
                  's': a.uebersetzungGesucht
                      .map((s) => tr(sprachTitel(s)))
                      .join(', '),
                  'p': Werte.uebersetzungPunkte,
                }),
              ),
          ],
        ],
      ),
    );
  }
}

String sprachTitel(String code) =>
    const {
      'de': 'Deutsch',
      'en': 'Englisch',
      'it': 'Italienisch',
      'fr': 'Französisch',
      'es': 'Spanisch',
      'pl': 'Polnisch',
      'nl': 'Niederländisch',
      'tr': 'Türkisch',
    }[code] ??
    code;

class _Zeile extends StatelessWidget {
  const _Zeile(this.a, {required this.info});

  final AppEintrag a;
  final String info;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: AppSymbol(a),
      title: Text(a.name),
      subtitle: Text(info, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AppDetailScreen(appId: a.id)),
      ),
    ),
  );
}

class _FensterKarte extends StatelessWidget {
  const _FensterKarte(this.a);

  final AppEintrag a;

  @override
  Widget build(BuildContext context) {
    final v = bannerVerlaeufe[a.gestaltung.banner % bannerVerlaeufe.length];
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AppDetailScreen(appId: a.id)),
      ),
      child: Container(
        width: 230,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: v,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: EffektHintergrund(
          art: a.gestaltung.hintergrund,
          farbe: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSymbol(a, groesse: 46),
                const Spacer(),
                Text(
                  a.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                Text(
                  tr(a.kategorie.titel),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Teil der App-Seite: Beta- und Update-Feedback senden.
class BetaBereich extends StatefulWidget {
  const BetaBereich({super.key, required this.a});

  final AppEintrag a;

  @override
  State<BetaBereich> createState() => _BetaBereichState();
}

class _BetaBereichState extends State<BetaBereich> {
  final _text = TextEditingController();
  String? _fehler;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = widget.a;
    if (!a.betaAktiv && !a.updateTestAktiv) return const SizedBox.shrink();
    final meine = d.meinBetaFeedback(a);
    final update = a.updateTestAktiv && !a.betaAktiv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Titel(update ? tr('Update-Test') : tr('Beta-Test')),
        if (a.updateTestAktiv && a.updateHinweis.isNotEmpty)
          Text(a.updateHinweis),
        const SizedBox(height: 6),
        FilledButton.tonalIcon(
          onPressed: () => playOeffnen(context, a),
          icon: const Icon(Icons.open_in_new),
          label: Text(tr('Test beitreten')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _text,
          maxLines: 4,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: tr('Dein Feedback'),
            helperText: tr(
              'Was ist dir aufgefallen? Was war gut, was nicht? Ganze Sätze, bitte.',
            ),
            errorText: _fehler == null
                ? null
                : tr(_fehler!, {'n': Werte.betaKostenProTag}),
          ),
          onChanged: (_) {
            if (_fehler != null) setState(() => _fehler = null);
          },
        ),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: () {
              final f = d.betaFeedbackSenden(a, _text.text, update: update);
              setState(() => _fehler = f);
              if (f == null) {
                _text.clear();
                hinweis(
                  context,
                  tr(
                    'Gesendet! Punkte gibt es, sobald der Entwickler bestätigt.',
                  ),
                );
              }
            },
            child: Text(tr('Senden')),
          ),
        ),
        for (final f in meine.reversed.take(5))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(switch (f.status) {
              PruefStatus.offen => Icons.hourglass_empty,
              PruefStatus.bestaetigt => Icons.check_circle,
              PruefStatus.abgelehnt => Icons.cancel_outlined,
            }),
            title: Text(f.text, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(switch (f.status) {
              PruefStatus.offen => tr('Wartet auf Bestätigung'),
              PruefStatus.bestaetigt => tr('Bestätigt'),
              PruefStatus.abgelehnt => tr('Abgelehnt'),
            }),
          ),
      ],
    );
  }
}

/// Teil der App-Seite: Store-Umfrage und Übersetzungen.
class MithelfenBereich extends StatelessWidget {
  const MithelfenBereich({super.key, required this.a});

  final AppEintrag a;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final u = a.umfrage;
    final eigene = a.besitzerId == Daten.ichId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (u != null) ...[
          Titel(tr('Abstimmung')),
          Text(u.frage, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (fuerA, text, bild, stimmen) in [
                (true, u.a, u.bildA, u.stimmenA.length),
                (false, u.b, u.bildB, u.stimmenB.length),
              ])
                Expanded(
                  child: Card(
                    child: InkWell(
                      onTap: eigene || u.hatAbgestimmt(Daten.ichId)
                          ? null
                          : () => d.abstimmen(a, fuerA: fuerA),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            if (bild != null) BildVorschau(bild),
                            Text(text, textAlign: TextAlign.center),
                            if (eigene || u.hatAbgestimmt(Daten.ichId))
                              Text(
                                tr('{n} Stimmen', {'n': stimmen}),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (!eigene && a.uebersetzungGesucht.isNotEmpty) ...[
          Titel(tr('Übersetzen')),
          Text(
            tr('Gesucht: {s}', {
              's': a.uebersetzungGesucht
                  .map((s) => tr(sprachTitel(s)))
                  .join(', '),
            }),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => _uebersetzen(context, d),
            icon: const Icon(Icons.translate),
            label: Text(tr('Beschreibung übersetzen')),
          ),
        ],
      ],
    );
  }

  Future<void> _uebersetzen(BuildContext context, Daten d) async {
    var sprache = a.uebersetzungGesucht.first;
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(tr('Beschreibung übersetzen')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.beschreibung,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                DropdownButton<String>(
                  value: sprache,
                  items: [
                    for (final s in a.uebersetzungGesucht)
                      DropdownMenuItem(
                        value: s,
                        child: Text(tr(sprachTitel(s))),
                      ),
                  ],
                  onChanged: (s) => setState(() => sprache = s!),
                ),
                TextField(controller: c, maxLines: 5, maxLength: 800),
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
              child: Text(tr('Senden')),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      d.uebersetzungSenden(a, sprache, c.text);
      if (context.mounted) {
        hinweis(
          context,
          tr('Danke! Punkte gibt es, sobald der Entwickler bestätigt.'),
        );
      }
    }
  }
}
