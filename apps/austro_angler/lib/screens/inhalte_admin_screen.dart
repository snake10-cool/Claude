import 'package:flutter/material.dart';

import '../data/faq.dart';
import '../data/fische.dart';
import '../data/fragen.dart';
import '../data/koeder.dart';
import '../data/texte.dart';
import '../models/fisch.dart';
import '../services/fern_konfig.dart';
import 'saison_events_screen.dart';
import '../models/gewaesser.dart';
import '../services/alle_gewaesser.dart';
import 'widgets.dart';
import '../i18n/sprache.dart';

/// Admin: Inhalte ohne App-Update ändern (Firestore `konfig/app`).
/// Gilt sofort für alle; ungültige Einträge ignoriert die App.
class InhalteAdminScreen extends StatelessWidget {
  const InhalteAdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void oeffnen(Widget seite) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => seite));
    return Scaffold(
      appBar: AppBar(title: const T('Inhalte bearbeiten')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final d = fernKonfig.daten;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              const HinweisKarte(
                'Änderungen gelten sofort für alle Nutzer – ohne App-Update. '
                'Ist ein Eintrag ungültig, nimmt die App den eingebauten Text.',
                icon: Icons.bolt,
              ),
              _Kachel('🌊', 'Gewässer', '${d.gewaesser.length} geändert',
                  () => oeffnen(const _GewaesserSeite())),
              _Kachel('📝', 'Bildschirmtexte',
                  '${d.texte.length} von ${fernTexteStandard.length} geändert',
                  () => oeffnen(const _TexteSeite())),
              _Kachel('🐟', 'Fischinfos', '${d.fische.length} Fische korrigiert',
                  () => oeffnen(const _FischeSeite(koeder: false))),
              _Kachel('🪝', 'Köder-Tipps nach Jahreszeit',
                  '${d.koeder.length} Fische geändert',
                  () => oeffnen(const _FischeSeite(koeder: true))),
              _Kachel('❓', 'FAQ', '${d.faq.length} Änderungen',
                  () => oeffnen(const _FaqSeite())),
              _Kachel(
                  '🎓',
                  'Prüfungsfragen',
                  '${d.quiz.length} Änderungen · '
                      '${aktuelleFragen().length} Fragen aktiv',
                  () => oeffnen(const _QuizSeite())),
              _Kachel('📅', 'Saison-Events', '${d.events.length} Events',
                  () => oeffnen(const SaisonEventsAdminScreen())),
            ],
          );
        },
      ),
    );
  }
}

class _Kachel extends StatelessWidget {
  const _Kachel(this.symbol, this.titel, this.info, this.onTap);

  final String symbol;
  final String titel;
  final String info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Text(symbol, style: const TextStyle(fontSize: 26)),
          title: Text(titel),
          subtitle: Text(info),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}

Future<void> _speichern(BuildContext context, Future<void> Function() aktion,
    String ok) async {
  try {
    await aktion();
    if (context.mounted) meldung(context, ok);
  } catch (e) {
    if (context.mounted) meldung(context, 'Fehlgeschlagen: $e');
  }
}

// ── Formular (für alle Editoren gleich) ──

enum _Aktion { speichern, zuruecksetzen, ausblenden, loeschen }

typedef _Ergebnis = ({_Aktion aktion, List<String> werte});
typedef _Feld = ({String label, String text, int zeilen});

const _aktionNamen = {
  _Aktion.zuruecksetzen: 'Original wiederherstellen',
  _Aktion.ausblenden: 'Ausblenden',
  _Aktion.loeschen: 'Löschen',
};

Future<_Ergebnis?> _formular(
  BuildContext context, {
  required String titel,
  required List<_Feld> felder,
  String? hinweis,
  Set<_Aktion> aktionen = const {},
  String? Function(List<String> werte)? pruefen,
}) =>
    Navigator.of(context).push<_Ergebnis>(MaterialPageRoute(
      builder: (_) => _Formular(
        titel: titel,
        felder: felder,
        hinweis: hinweis,
        aktionen: aktionen,
        pruefen: pruefen,
      ),
    ));

class _Formular extends StatefulWidget {
  const _Formular({
    required this.titel,
    required this.felder,
    required this.hinweis,
    required this.aktionen,
    required this.pruefen,
  });

  final String titel;
  final List<_Feld> felder;
  final String? hinweis;
  final Set<_Aktion> aktionen;
  final String? Function(List<String> werte)? pruefen;

  @override
  State<_Formular> createState() => _FormularState();
}

class _FormularState extends State<_Formular> {
  late final _felder = [
    for (final f in widget.felder) TextEditingController(text: f.text),
  ];
  String? _fehler;

  @override
  void dispose() {
    for (final c in _felder) {
      c.dispose();
    }
    super.dispose();
  }

  void _speichern() {
    final werte = [for (final c in _felder) c.text.trim()];
    final fehler = widget.pruefen?.call(werte);
    if (fehler != null) {
      setState(() => _fehler = fehler);
      return;
    }
    Navigator.of(context).pop((aktion: _Aktion.speichern, werte: werte));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titel)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (widget.hinweis case final h?) ...[
            Text(h, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < _felder.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _felder[i],
                minLines: 1,
                maxLines: widget.felder[i].zeilen,
                decoration: InputDecoration(
                  labelText: widget.felder[i].label,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          if (_fehler case final f?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(f,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                  onPressed: _speichern, child: const T('Speichern')),
              for (final a in widget.aktionen)
                OutlinedButton(
                  onPressed: () => Navigator.of(context)
                      .pop((aktion: a, werte: const <String>[])),
                  child: Text(_aktionNamen[a]!),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Bildschirmtexte ──

class _TexteSeite extends StatelessWidget {
  const _TexteSeite();

  Future<void> _bearbeiten(BuildContext context, String schluessel) async {
    final std = fernTexteStandard[schluessel]!;
    final r = await _formular(
      context,
      titel: std.wo,
      hinweis: std.text.isEmpty
          ? 'Standard: kein Text (leer lassen = nichts anzeigen)'
          : 'Standard: „${std.text}“',
      felder: [(label: 'Text', text: fernText(schluessel), zeilen: 6)],
      aktionen: {
        if (fernKonfig.daten.texte.containsKey(schluessel))
          _Aktion.zuruecksetzen,
      },
      pruefen: (w) => w.first.isEmpty && std.text.isNotEmpty
          ? 'Dieser Text darf nicht leer sein.'
          : null,
    );
    if (r == null || !context.mounted) return;
    final neu = r.aktion == _Aktion.speichern && r.werte.first != std.text
        ? r.werte.first
        : null;
    await _speichern(context,
        () => fernKonfig.eintragSetzen('texte', schluessel, neu), 'Gespeichert');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const T('Bildschirmtexte')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final e in fernTexteStandard.entries)
              Card(
                child: ListTile(
                  title: Text(e.value.wo),
                  subtitle: Text(
                    fernText(e.key).isEmpty ? '(leer)' : fernText(e.key),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: fernKonfig.daten.texte.containsKey(e.key)
                      ? const Icon(Icons.edit_note)
                      : null,
                  onTap: () => _bearbeiten(context, e.key),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Fischinfos und Köder-Tipps ──

class _FischeSeite extends StatefulWidget {
  const _FischeSeite({required this.koeder});

  /// true: Köder-Tipps je Jahreszeit, false: Texte des Fisches.
  final bool koeder;

  @override
  State<_FischeSeite> createState() => _FischeSeiteState();
}

class _FischeSeiteState extends State<_FischeSeite> {
  String _suche = '';

  bool _geaendert(Fisch f) => widget.koeder
      ? fernKonfig.daten.koeder.containsKey(f.id)
      : fernKonfig.daten.fische.containsKey(f.id);

  Future<void> _fischBearbeiten(Fisch f) async {
    final felder = fischTextFelder.keys.toList();
    final r = await _formular(
      context,
      titel: f.name,
      hinweis: 'Nur geänderte Felder werden gespeichert. Leer = Original.',
      felder: [
        for (final k in felder)
          (
            label: fischTextFelder[k]!,
            text: fischKorrekturen[f.id]?[k] ?? f.standardText(k),
            zeilen: k == 'name' || k == 'familie' ? 1 : 6,
          ),
      ],
      aktionen: {if (_geaendert(f)) _Aktion.zuruecksetzen},
    );
    if (r == null || !mounted) return;
    final neu = <String, String>{
      if (r.aktion == _Aktion.speichern)
        for (var i = 0; i < felder.length; i++)
          if (r.werte[i].isNotEmpty && r.werte[i] != f.standardText(felder[i]))
            felder[i]: r.werte[i],
    };
    await _speichern(
        context,
        () => fernKonfig.eintragSetzen('fische', f.id, neu.isEmpty ? null : neu),
        'Gespeichert');
  }

  Future<void> _koederBearbeiten(Fisch f) async {
    final jetzt = koederTippsFuer(f.id);
    final r = await _formular(
      context,
      titel: 'Köder: ${f.name}',
      hinweis: 'Alle vier Jahreszeiten ausfüllen.',
      felder: [
        for (var i = 0; i < 4; i++)
          (label: jahreszeitNamen[i], text: jetzt?[i] ?? '', zeilen: 4),
      ],
      aktionen: {if (_geaendert(f)) _Aktion.zuruecksetzen},
      pruefen: (w) =>
          w.any((t) => t.isEmpty) ? 'Bitte alle vier Felder ausfüllen.' : null,
    );
    if (r == null || !mounted) return;
    final standard = koederTipps[f.id];
    final gleich = standard != null &&
        r.werte.length == 4 &&
        [for (var i = 0; i < 4; i++) r.werte[i] == standard[i]].every((x) => x);
    final neu = r.aktion == _Aktion.speichern && !gleich ? r.werte : null;
    await _speichern(context,
        () => fernKonfig.eintragSetzen('koeder', f.id, neu), 'Gespeichert');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.koeder ? 'Köder-Tipps' : 'Fischinfos')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final liste = fische
              .where((f) =>
                  _suche.isEmpty || f.name.toLowerCase().contains(_suche))
              .toList();
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Fisch suchen',
                  border: OutlineInputBorder(),
                ),
                onChanged: (t) =>
                    setState(() => _suche = t.trim().toLowerCase()),
              ),
              const SizedBox(height: 8),
              for (final f in liste)
                Card(
                  child: ListTile(
                    title: Text(f.name),
                    subtitle: Text(widget.koeder
                        ? _geaendert(f)
                            ? 'eigene Tipps aus der Ferne'
                            : koederTipps.containsKey(f.id)
                                ? 'eingebaute Tipps'
                                : 'noch keine Tipps'
                        : _geaendert(f)
                            ? 'korrigiert: ${fernKonfig.daten.fische[f.id]!.keys.map((k) => fischTextFelder[k]).join(', ')}'
                            : f.familie),
                    trailing: _geaendert(f) ? const Icon(Icons.edit_note) : null,
                    onTap: () => widget.koeder
                        ? _koederBearbeiten(f)
                        : _fischBearbeiten(f),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── FAQ ──

Map<String, Object> _faqMap(FernFaq e) => {
      if (e.thema.isNotEmpty) 'thema': e.thema,
      if (e.frage.isNotEmpty) 'frage': e.frage,
      if (e.antwort.isNotEmpty) 'antwort': e.antwort,
      'ersetzt': ?e.ersetzt,
      if (e.aus) 'aus': true,
    };

Future<void> _faqSchreiben(BuildContext context, List<FernFaq> liste) =>
    _speichern(
        context,
        () => fernKonfig.wertSetzen(
            'faq', liste.isEmpty ? null : liste.map(_faqMap).toList()),
        'Gespeichert');

class _FaqSeite extends StatelessWidget {
  const _FaqSeite();

  /// Eingebauten Eintrag ändern, ausblenden oder wiederherstellen.
  Future<void> _eingebaut(
      BuildContext context, String thema, FaqEintrag f) async {
    final alt = fernKonfig.daten.faq.where((e) => e.ersetzt == f.frage);
    final jetzt = alt.isEmpty || alt.last.aus ? null : alt.last;
    final r = await _formular(
      context,
      titel: 'FAQ ändern',
      hinweis: 'Original: „${f.frage}“',
      felder: [
        (label: 'Thema', text: jetzt?.thema ?? thema, zeilen: 1),
        (label: 'Frage', text: jetzt?.frage ?? f.frage, zeilen: 2),
        (label: 'Antwort', text: jetzt?.antwort ?? f.antwort, zeilen: 8),
      ],
      aktionen: {
        _Aktion.ausblenden,
        if (alt.isNotEmpty) _Aktion.zuruecksetzen,
      },
      pruefen: (w) =>
          w[1].isEmpty || w[2].isEmpty ? 'Frage und Antwort ausfüllen.' : null,
    );
    if (r == null || !context.mounted) return;
    final liste = <FernFaq>[
      for (final e in fernKonfig.daten.faq)
        if (e.ersetzt != f.frage) e,
      if (r.aktion == _Aktion.speichern)
        (
          thema: r.werte[0],
          frage: r.werte[1],
          antwort: r.werte[2],
          ersetzt: f.frage,
          aus: false,
        ),
      if (r.aktion == _Aktion.ausblenden)
        (thema: '', frage: '', antwort: '', ersetzt: f.frage, aus: true),
    ];
    await _faqSchreiben(context, liste);
  }

  /// Neuen Eintrag anlegen ([alt] = null) oder bearbeiten/löschen.
  Future<void> _neu(BuildContext context, FernFaq? alt) async {
    final r = await _formular(
      context,
      titel: alt == null ? 'Neue FAQ' : 'FAQ bearbeiten',
      hinweis: 'Thema wie oben, z. B. „🎣 Allgemein“ – oder ein neues.',
      felder: [
        (label: 'Thema', text: alt?.thema ?? faqStandard.keys.first, zeilen: 1),
        (label: 'Frage', text: alt?.frage ?? '', zeilen: 2),
        (label: 'Antwort', text: alt?.antwort ?? '', zeilen: 8),
      ],
      aktionen: {if (alt != null) _Aktion.loeschen},
      pruefen: (w) =>
          w[1].isEmpty || w[2].isEmpty ? 'Frage und Antwort ausfüllen.' : null,
    );
    if (r == null || !context.mounted) return;
    final liste = <FernFaq>[
      for (final e in fernKonfig.daten.faq)
        if (!identical(e, alt)) e,
      if (r.aktion == _Aktion.speichern)
        (
          thema: r.werte[0],
          frage: r.werte[1],
          antwort: r.werte[2],
          ersetzt: null,
          aus: false,
        ),
    ];
    await _faqSchreiben(context, liste);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const T('FAQ bearbeiten')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _neu(context, null),
        icon: const Icon(Icons.add),
        label: const T('Neue Frage'),
      ),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final k = fernKonfig.daten.faq;
          final neue = k.where((e) => e.ersetzt == null && !e.aus).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              if (neue.isNotEmpty) ...[
                T('Neu hinzugefügt', style: text.titleMedium),
                for (final e in neue)
                  Card(
                    child: ListTile(
                      title: Text(e.frage),
                      subtitle: Text(e.thema),
                      trailing: const Icon(Icons.edit_note),
                      onTap: () => _neu(context, e),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              for (final t in faqStandard.entries) ...[
                Text(t.key, style: text.titleMedium),
                for (final f in t.value)
                  Builder(builder: (context) {
                    final a = k.where((e) => e.ersetzt == f.frage);
                    final status = a.isEmpty
                        ? null
                        : a.last.aus
                            ? 'ausgeblendet'
                            : 'geändert';
                    return Card(
                      child: ListTile(
                        title: Text(f.frage),
                        subtitle: status == null ? null : Text(status),
                        trailing: status == null
                            ? null
                            : Icon(a.last.aus
                                ? Icons.visibility_off
                                : Icons.edit_note),
                        onTap: () => _eingebaut(context, t.key, f),
                      ),
                    );
                  }),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ── Prüfungsfragen ──

Map<String, Object> _quizMap(FernFrage e) => e.aus
    ? {'ersetzt': e.ersetzt!, 'aus': true}
    : {
        'thema': e.frage!.thema,
        'text': e.frage!.text,
        'antworten': e.frage!.antworten,
        if (e.frage!.erklaerung.isNotEmpty) 'erklaerung': e.frage!.erklaerung,
        'ersetzt': ?e.ersetzt,
      };

List<_Feld> _quizFelder(Frage? f, {String thema = 'Fischkunde'}) => [
      (label: 'Thema', text: f?.thema ?? thema, zeilen: 1),
      (label: 'Frage', text: f?.text ?? '', zeilen: 3),
      (label: 'Richtige Antwort', text: f?.antworten[0] ?? '', zeilen: 2),
      for (var i = 1; i < 4; i++)
        (label: 'Falsche Antwort $i', text: f?.antworten[i] ?? '', zeilen: 2),
      (label: 'Erklärung', text: f?.erklaerung ?? '', zeilen: 4),
    ];

String? _quizPruefen(List<String> w) {
  final antworten = w.sublist(2, 6);
  if (w[1].isEmpty) return 'Bitte die Frage ausfüllen.';
  if (antworten.any((a) => a.isEmpty)) return 'Bitte alle 4 Antworten ausfüllen.';
  if (antworten.toSet().length != 4) return 'Die Antworten müssen verschieden sein.';
  return null;
}

Frage _quizAus(List<String> w) =>
    Frage(w[0].isEmpty ? 'Allgemein' : w[0], w[1], w.sublist(2, 6), w[6]);

Future<void> _quizSchreiben(BuildContext context, List<FernFrage> liste) =>
    _speichern(
        context,
        () => fernKonfig.wertSetzen(
            'quiz', liste.isEmpty ? null : liste.map(_quizMap).toList()),
        'Gespeichert');

class _QuizSeite extends StatelessWidget {
  const _QuizSeite();

  Future<void> _eingebaut(BuildContext context, Frage f) async {
    final alt = fernKonfig.daten.quiz.where((e) => e.ersetzt == f.text);
    final jetzt = alt.isEmpty || alt.last.aus ? null : alt.last.frage;
    final r = await _formular(
      context,
      titel: 'Frage ändern',
      hinweis: 'Original: „${f.text}“',
      felder: _quizFelder(jetzt ?? f),
      aktionen: {
        _Aktion.ausblenden,
        if (alt.isNotEmpty) _Aktion.zuruecksetzen,
      },
      pruefen: _quizPruefen,
    );
    if (r == null || !context.mounted) return;
    final liste = <FernFrage>[
      for (final e in fernKonfig.daten.quiz)
        if (e.ersetzt != f.text) e,
      if (r.aktion == _Aktion.speichern)
        (frage: _quizAus(r.werte), ersetzt: f.text, aus: false),
      if (r.aktion == _Aktion.ausblenden)
        (frage: null, ersetzt: f.text, aus: true),
    ];
    await _quizSchreiben(context, liste);
  }

  Future<void> _neu(BuildContext context, FernFrage? alt) async {
    final r = await _formular(
      context,
      titel: alt == null ? 'Neue Prüfungsfrage' : 'Frage bearbeiten',
      hinweis: 'Die App mischt die Antworten – die richtige steht nur hier '
          'oben.',
      felder: _quizFelder(alt?.frage),
      aktionen: {if (alt != null) _Aktion.loeschen},
      pruefen: _quizPruefen,
    );
    if (r == null || !context.mounted) return;
    final liste = <FernFrage>[
      for (final e in fernKonfig.daten.quiz)
        if (!identical(e, alt)) e,
      if (r.aktion == _Aktion.speichern)
        (frage: _quizAus(r.werte), ersetzt: null, aus: false),
    ];
    await _quizSchreiben(context, liste);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const T('Prüfungsfragen')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _neu(context, null),
        icon: const Icon(Icons.add),
        label: const T('Neue Frage'),
      ),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final k = fernKonfig.daten.quiz;
          final neue = k.where((e) => e.ersetzt == null && !e.aus).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              if (neue.isNotEmpty) ...[
                T('Neu hinzugefügt', style: text.titleMedium),
                for (final e in neue)
                  Card(
                    child: ListTile(
                      title: Text(e.frage!.text),
                      subtitle: Text(e.frage!.thema),
                      trailing: const Icon(Icons.edit_note),
                      onTap: () => _neu(context, e),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              Text('Eingebaut (${pruefungsfragen.length})',
                  style: text.titleMedium),
              for (final f in pruefungsfragen)
                Builder(builder: (context) {
                  final a = k.where((e) => e.ersetzt == f.text);
                  final status = a.isEmpty
                      ? f.thema
                      : a.last.aus
                          ? '${f.thema} · ausgeblendet'
                          : '${f.thema} · geändert';
                  return Card(
                    child: ListTile(
                      title: Text(f.text),
                      subtitle: Text(status),
                      trailing: a.isEmpty
                          ? null
                          : Icon(a.last.aus
                              ? Icons.visibility_off
                              : Icons.edit_note),
                      onTap: () => _eingebaut(context, f),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

// ── Gewässer ──

class _GewaesserSeite extends StatefulWidget {
  const _GewaesserSeite();

  @override
  State<_GewaesserSeite> createState() => _GewaesserSeiteState();
}

class _GewaesserSeiteState extends State<_GewaesserSeite> {
  String _suche = '';

  @override
  void initState() {
    super.initState();
    alleGewaesser.laden();
  }

  static String _schluessel(Gewaesser g) =>
      g.ausOsm ? '${g.id}|${g.bezirk}' : g.id;

  static String _lage(Gewaesser g) =>
      '${g.position.latitude}, ${g.position.longitude}';

  static String _preise(Gewaesser g) =>
      [for (final p in g.preise) '${p.art}: ${p.euro}'].join('\n');

  /// „Tageskarte: 15“ je Zeile; `null` = eine Zeile ist unlesbar.
  static Map<String, num>? _preiseLesen(String text) {
    final m = <String, num>{};
    for (final z in text.split('\n')) {
      if (z.trim().isEmpty) continue;
      final i = z.lastIndexOf(':');
      final euro = i < 1
          ? null
          : num.tryParse(z.substring(i + 1).trim().replaceAll(',', '.'));
      if (euro == null) return null;
      m[z.substring(0, i).trim()] = euro;
    }
    return m;
  }

  static List<double>? _lageLesen(String text) {
    final t = text.split(',').map((e) => double.tryParse(e.trim())).toList();
    if (t.length != 2 || t[0] == null || t[1] == null) return null;
    return t[0]!.abs() <= 90 && t[1]!.abs() <= 180 ? [t[0]!, t[1]!] : null;
  }

  Future<void> _bearbeiten(Gewaesser g) async {
    final key = _schluessel(g);
    final alt = [
      _lage(g),
      g.geprueft ? 'ja' : 'nein',
      g.fischarten.join(', '),
      _preise(g),
      g.kartenverkauf,
      g.lizenzUrl ?? '',
      g.stand,
      g.beschreibung,
      g.hinweis ?? '',
    ];
    final r = await _formular(
      context,
      titel: g.anzeigeName,
      hinweis: 'Nur geänderte Felder werden gespeichert. '
          'Fische als Kürzel mit Komma (z. B. hecht, zander).',
      felder: [
        (label: 'Lage (Breite, Länge)', text: alt[0], zeilen: 1),
        (label: 'Grünes Häkchen (ja/nein)', text: alt[1], zeilen: 1),
        (label: 'Fischarten', text: alt[2], zeilen: 3),
        (label: 'Preise („Tageskarte: 15“ je Zeile)', text: alt[3], zeilen: 4),
        (label: 'Kartenverkauf', text: alt[4], zeilen: 3),
        (label: 'Website', text: alt[5], zeilen: 1),
        (label: 'Stand (Jahr)', text: alt[6], zeilen: 1),
        (label: 'Beschreibung', text: alt[7], zeilen: 4),
        (label: 'Hinweis', text: alt[8], zeilen: 3),
      ],
      aktionen: {
        if (fernKonfig.daten.gewaesser.containsKey(key)) _Aktion.zuruecksetzen,
      },
      pruefen: (w) {
        if (_lageLesen(w[0]) == null) return 'Lage so: 48.26, 13.04';
        if (w[1] != 'ja' && w[1] != 'nein') return 'Häkchen: ja oder nein';
        if (_preiseLesen(w[3]) == null) return 'Preise so: Tageskarte: 15';
        final falsch = w[2]
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty && fischById(e) == null);
        return falsch.isEmpty ? null : 'Unbekannt: ${falsch.join(', ')}';
      },
    );
    if (r == null || !mounted) return;
    Map<String, dynamic>? neu;
    if (r.aktion == _Aktion.speichern) {
      final w = r.werte;
      // Schon Geändertes behalten, nur neu Geändertes überschreiben.
      final bisher = (fernKonfig.daten.roh['gewaesser'] as Map?)?[key];
      neu = {if (bisher is Map) ...bisher.cast<String, dynamic>()};
      if (w[0] != alt[0]) {
        final l = _lageLesen(w[0])!;
        neu['lat'] = l[0];
        neu['lon'] = l[1];
      }
      if (w[1] != alt[1]) neu['gruen'] = w[1] == 'ja';
      if (w[2] != alt[2]) {
        neu['fische'] = [
          for (final e in w[2].split(','))
            if (e.trim().isNotEmpty) e.trim(),
        ];
      }
      if (w[3] != alt[3]) neu['preise'] = _preiseLesen(w[3]);
      const namen = ['kauf', 'url', 'stand', 'text', 'hinweis'];
      for (var i = 0; i < namen.length; i++) {
        if (w[i + 4] != alt[i + 4]) neu[namen[i]] = w[i + 4];
      }
      if (neu.isEmpty) return;
    }
    await _speichern(context,
        () => fernKonfig.eintragSetzen('gewaesser', key, neu), 'Gespeichert');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Gewässer')),
        body: ListenableBuilder(
          listenable: Listenable.merge([fernKonfig, alleGewaesser]),
          builder: (context, _) {
            final geaendert = fernKonfig.daten.gewaesser;
            final liste = alleGewaesser.liste
                .where((g) => _suche.isEmpty
                    ? geaendert.containsKey(_schluessel(g))
                    : g.anzeigeName.toLowerCase().contains(_suche))
                .take(60)
                .toList();
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Gewässer suchen',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) =>
                      setState(() => _suche = v.trim().toLowerCase()),
                ),
                for (final g in liste)
                  Card(
                    child: ListTile(
                      title: Text(g.anzeigeName),
                      subtitle: Text([
                        if (g.bezirk.isNotEmpty) g.bezirk,
                        if (g.geprueft) '✅',
                      ].join(' · ')),
                      trailing: geaendert.containsKey(_schluessel(g))
                          ? const Icon(Icons.edit_note)
                          : null,
                      onTap: () => _bearbeiten(g),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
