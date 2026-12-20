import 'dart:async';

import 'package:flutter/material.dart';

import '../design.dart';
import '../main.dart';
import '../models/fang.dart';
import '../services/fang_dienst.dart';
import '../services/live_angeln.dart';
import '../services/fern_konfig.dart';
import 'fangbuch_screen.dart';
import 'petri_screen.dart';
import 'widgets.dart';
import '../i18n/sprache.dart';

/// Live-Angeln: den Angeltag am Wasser mitschreiben – Uhr läuft, Bisse,
/// Fänge und Köderwechsel mit einem Tipp, am Ende eine Zusammenfassung.
class LiveAngelnScreen extends StatefulWidget {
  const LiveAngelnScreen({super.key});

  @override
  State<LiveAngelnScreen> createState() => _LiveAngelnScreenState();
}

class _LiveAngelnScreenState extends State<LiveAngelnScreen> {
  String _gewaesser = '';
  final _koeder = TextEditingController();
  final _limit = TextEditingController();
  Timer? _uhr;

  @override
  void initState() {
    super.initState();
    liveAngeln.laden();
    // Die Uhr läuft nur, solange der Bildschirm offen ist.
    _uhr = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && liveAngeln.sitzung != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _uhr?.cancel();
    _koeder.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<String?> _textAbfragen(String titel, String hinweis,
      {String anfang = ''}) {
    final c = TextEditingController(text: anfang);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: T(titel),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(hintText: tr(hinweis)),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const T('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, c.text),
              child: const T('OK')),
        ],
      ),
    );
  }

  Future<void> _fang(Sitzung s) async {
    final ergebnis = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => FangFormular(
            vorGewaesser: s.gewaesser, vorKoeder: s.koeder),
      ),
    );
    if (ergebnis is! Fang) return;
    final mit = !ergebnis.zurueckgesetzt;
    final schonVoll = s.limitErreicht;
    await liveAngeln.eintragen(Ereignis.fang, null, mit);
    if (!mounted || !mit || s.limit == null) return;
    if (schonVoll) {
      meldung(context,
          trx('Achtung: Dein Tageslimit von {} Fischen war schon erreicht!', [s.limit]));
    } else if (s.limitErreicht) {
      meldung(context,
          trx('Tageslimit erreicht ({} Fische) – ab jetzt nur noch zurücksetzen.', [s.limit]));
    }
  }

  Future<void> _beenden() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Angeltag beenden?'),
        content: const T('Du bekommst eine Zusammenfassung. Deine Fänge '
            'sind schon im Fangbuch gespeichert.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const T('Weiter angeln')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const T('Beenden')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final konto = KontoScope.of(context);
    final ende = DateTime.now();
    final s = await liveAngeln.beenden();
    if (s == null || !mounted) return;
    // Als Angeltag ins Konto (falls angemeldet).
    final uid = konto?.angemeldet == true ? konto?.uid : null;
    if (uid != null) {
      fangDienst
          .ausflugSpeichern(
              uid,
              Ausflug(
                gewaesser: s.gewaesser,
                start: s.start,
                ende: ende,
                notiz: _zusammenfassungText(s, ende),
              ))
          .catchError((Object e) => debugPrint('Angeltag: $e'));
    }
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => _Zusammenfassung(s, ende, gespeichert: uid != null)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: liveAngeln,
      builder: (context, _) {
        final s = liveAngeln.sitzung;
        return Scaffold(
          appBar: AppBar(
            title: const T('Live-Angeln'),
            actions: [
              if (s != null && s.eintraege.isNotEmpty)
                IconButton(
                  tooltip: tr('Letzten Eintrag zurücknehmen'),
                  icon: const Icon(Icons.undo),
                  onPressed: liveAngeln.rueckgaengig,
                ),
            ],
          ),
          body: s == null ? _start(context) : _laufend(context, s),
        );
      },
    );
  }

  Widget _start(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (DesignInfo.von(context).neu) ...[
          const RotWeissRot(),
          const SizedBox(height: 12),
        ],
        T('Angeltag starten', style: text.headlineSmall),
        const SizedBox(height: 6),
        const T('Die Uhr läuft, du tippst bei jedem Biss, Fang und '
            'Köderwechsel kurz drauf. Am Ende siehst du, was funktioniert '
            'hat – und der Tag landet in deinen Angeltagen.'),
        const SizedBox(height: 16),
        GewaesserFeld(
          anfang: _gewaesser,
          geaendert: (name, _) => _gewaesser = name,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _koeder,
          decoration: InputDecoration(
            labelText: tr('Köder zum Start'),
            hintText: tr('z. B. Gummifisch 10 cm'),
            prefixIcon: Icon(Icons.phishing),
          ),
        ),
        const SizedBox(height: 12),
        if (funktionAn('tageslimit'))
        TextField(
          controller: _limit,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: tr('Tageslimit laut Revier (optional)'),
            hintText: tr('z. B. 2 – so viele Fische dürfen mit'),
            prefixIcon: Icon(Icons.shopping_basket_outlined),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () {
            if (_gewaesser.trim().isEmpty) {
              meldung(context, 'Bitte zuerst ein Gewässer wählen.');
              return;
            }
            liveAngeln.starten(_gewaesser, _koeder.text,
                limit: int.tryParse(_limit.text.trim()));
          },
          icon: const Icon(Icons.play_arrow),
          label: const T('Los geht’s'),
        ),
      ],
    );
  }

  Widget _laufend(BuildContext context, Sitzung s) {
    final text = Theme.of(context).textTheme;
    final akzent = DesignInfo.von(context).akzent;
    final jetzt = DateTime.now();
    final d = s.dauer(jetzt);
    String zwei(int z) => z.toString().padLeft(2, '0');
    final uhr = '${d.inHours}:${zwei(d.inMinutes % 60)}:${zwei(d.inSeconds % 60)}';
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(tr(s.gewaesser.toUpperCase()),
                    textAlign: TextAlign.center, style: text.labelLarge),
                const SizedBox(height: 4),
                T(uhr,
                    style: text.displayMedium?.copyWith(
                        color: akzent,
                        fontFeatures: const [FontFeature.tabularFigures()])),
                Text(trx('seit {}:{} Uhr', [zwei(s.start.hour), zwei(s.start.minute)]),
                    style: text.bodySmall),
              ],
            ),
          ),
        ),
        Row(
          children: [
            _Zahl('BISSE', '${s.zaehle(Ereignis.biss)}'),
            _Zahl('FÄNGE', '${s.zaehle(Ereignis.fang)}'),
            _Zahl('BISSE/H', s.bisseProStunde(jetzt).toStringAsFixed(1)),
          ],
        ),
        if (s.limit != null) _Limit(s),
        Card(
          child: ListTile(
            leading: const Text('🪝', style: TextStyle(fontSize: 24)),
            title: Text(tr(s.koeder.isEmpty ? 'Kein Köder angegeben' : s.koeder)),
            subtitle: const T('Aktueller Köder'),
            trailing: TextButton(
              onPressed: () async {
                final k = await _textAbfragen(
                    'Köder wechseln', 'z. B. Spinner Gr. 3',
                    anfang: s.koeder);
                if (k != null && k.trim().isNotEmpty) {
                  await liveAngeln.eintragen(Ereignis.koeder, k);
                }
              },
              child: const T('Wechseln'),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _GrosserKnopf(
                symbol: '🎣',
                titel: 'Biss',
                onTap: () => liveAngeln.eintragen(Ereignis.biss),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _GrosserKnopf(
                symbol: '🐟',
                titel: 'Fang',
                hervor: true,
                onTap: () => _fang(s),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final n = await _textAbfragen('Notiz', 'z. B. Wind dreht auf West');
            if (n != null && n.trim().isNotEmpty) {
              await liveAngeln.eintragen(Ereignis.notiz, n);
            }
          },
          icon: const Icon(Icons.edit_note),
          label: const T('Notiz'),
        ),
        if (funktionAn('ki'))
          TextButton.icon(
            onPressed: () {
              final d = s.dauer(DateTime.now());
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PetriScreen(
                      frage: trx('Ich angle gerade am {}{}. Seit {} h {} min hatte ich {} Bisse und {} Fänge. Was soll ich jetzt probieren?', [s.gewaesser, s.koeder.isEmpty ? '' : trx(' mit {}', [s.koeder]), d.inHours, d.inMinutes % 60, s.zaehle(Ereignis.biss), s.zaehle(Ereignis.fang)]))));
            },
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const T('KI-Tipp von Austro AI'),
          ),
        const SizedBox(height: 12),
        if (s.eintraege.isNotEmpty) ...[
          T('VERLAUF', style: text.labelMedium),
          const SizedBox(height: 4),
          for (final e in s.eintraege.reversed.take(30))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: T(e.art.symbol, style: const TextStyle(fontSize: 20)),
              title: T(e.art.titel),
              subtitle: e.text.isEmpty ? null : T(e.text),
              trailing: Text(
                  '${zwei(e.zeit.hour)}:${zwei(e.zeit.minute)}',
                  style: text.bodySmall),
            ),
        ],
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: _beenden,
          icon: const Icon(Icons.flag),
          label: const T('Angeltag beenden'),
        ),
      ],
    );
  }
}

String _zusammenfassungText(Sitzung s, DateTime ende) {
  final d = ende.difference(s.start);
  final koeder = s.besterKoeder();
  return [
    trx('Live-Angeln: {} h {} min', [d.inHours, d.inMinutes % 60]),
    trx('{} Bisse, {} Fänge', [s.zaehle(Ereignis.biss), s.zaehle(Ereignis.fang)]),
    if (koeder != null) trx('Bester Köder: {}', [koeder]),
  ].join(' · ');
}

/// Tageslimit: mitgenommene Fische von erlaubten.
class _Limit extends StatelessWidget {
  const _Limit(this.s);

  final Sitzung s;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    final voll = s.limitErreicht;
    return Card(
      color: voll ? schema.errorContainer : null,
      child: ListTile(
        leading: Text(tr(voll ? '⛔' : '🧺'), style: const TextStyle(fontSize: 24)),
        title: Text(trx('Mitgenommen: {} von {}', [s.mitgenommen, s.limit]),
            style: TextStyle(color: voll ? schema.onErrorContainer : null)),
        subtitle: Text(
          tr(voll
              ? 'Tageslimit erreicht – ab jetzt nur noch zurücksetzen.'
              : s.limit! - s.mitgenommen == 1
                  ? 'Noch 1 Fisch darf mit.'
                  : trx('Noch {} Fische dürfen mit.', [s.limit! - s.mitgenommen])),
          style: TextStyle(color: voll ? schema.onErrorContainer : null),
        ),
      ),
    );
  }
}

class _Zahl extends StatelessWidget {
  const _Zahl(this.label, this.wert);

  final String label, wert;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        margin: const EdgeInsets.fromLTRB(0, 5, 6, 5),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Column(
            children: [
              T(label,
                  style: text.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 4),
              T(wert, style: text.headlineMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _GrosserKnopf extends StatelessWidget {
  const _GrosserKnopf({
    required this.symbol,
    required this.titel,
    required this.onTap,
    this.hervor = false,
  });

  final String symbol, titel;
  final VoidCallback onTap;
  final bool hervor;

  @override
  Widget build(BuildContext context) {
    final schema = Theme.of(context).colorScheme;
    return Material(
      color: hervor ? schema.primary : schema.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 22),
          child: Column(
            children: [
              T(symbol, style: const TextStyle(fontSize: 38)),
              const SizedBox(height: 4),
              T(titel,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: hervor ? schema.onPrimary : schema.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Zusammenfassung nach dem Angeltag.
class _Zusammenfassung extends StatelessWidget {
  const _Zusammenfassung(this.s, this.ende, {required this.gespeichert});

  final Sitzung s;
  final DateTime ende;
  final bool gespeichert;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final d = ende.difference(s.start);
    final koeder = s.besterKoeder();
    final bisse = s.zaehle(Ereignis.biss), faenge = s.zaehle(Ereignis.fang);
    return Scaffold(
      appBar: AppBar(title: const T('Dein Angeltag')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(faenge > 0 ? 'Petri Heil! 🎉' : 'Schneidertag – nächstes Mal! 💪'),
              style: text.headlineSmall),
          const SizedBox(height: 4),
          T(s.gewaesser, style: text.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              _Zahl('DAUER', '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}'),
              _Zahl('BISSE', '$bisse'),
              _Zahl('FÄNGE', '$faenge'),
            ],
          ),
          Card(
            child: ListTile(
              leading: const Text('🪝', style: TextStyle(fontSize: 24)),
              title: Text(tr(koeder ?? 'Noch kein Lieblingsköder')),
              subtitle: Text(tr(koeder == null
                  ? 'Trag Bisse ein, dann siehst du hier, welcher Köder lief.'
                  : 'Bester Köder heute')),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Text('⏱️', style: TextStyle(fontSize: 24)),
              title: Text(
                  trx('{} Bisse pro Stunde', [s.bisseProStunde(ende).toStringAsFixed(1)])),
              subtitle: Text(
                  trx('{} Köderwechsel · {} Notizen', [s.zaehle(Ereignis.koeder), s.zaehle(Ereignis.notiz)])),
            ),
          ),
          const SizedBox(height: 8),
          HinweisKarte(
            gespeichert
                ? 'Der Tag ist unter Mehr → Meine Angeltage gespeichert. '
                    'Deine Fänge stehen im Fangbuch.'
                : 'Deine Fänge stehen im Fangbuch. Mit Konto wird der ganze '
                    'Tag auch unter „Meine Angeltage“ gespeichert.',
            icon: Icons.check_circle_outline,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const T('Fertig'),
          ),
        ],
      ),
    );
  }
}
