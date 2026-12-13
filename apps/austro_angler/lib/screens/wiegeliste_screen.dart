import 'package:flutter/material.dart';

import '../main.dart';
import '../services/fern_konfig.dart';
import '../services/wettfischen.dart';
import '../i18n/sprache.dart';
import 'widgets.dart';

/// Live-Wiegeliste eines Wettfischens: Der Veranstalter wiegt und trägt
/// ein, die Rangliste aktualisiert sich bei allen sofort.
class WiegelisteScreen extends StatefulWidget {
  const WiegelisteScreen(this.w, {super.key});

  final Wettfischen w;

  @override
  State<WiegelisteScreen> createState() => _WiegelisteScreenState();
}

class _WiegelisteScreenState extends State<WiegelisteScreen> {
  late final _liste = wettfischenDienst.wiegeliste(widget.w.id);
  late final _teilnehmer = wettfischenDienst.teilnehmer(widget.w.id);
  List<Teilnehmer> _tn = const [];

  /// Einen Fisch wiegen: zu einem bestehenden Eintrag oder neu.
  Future<void> _wiegen(List<WiegeEintrag> liste, {WiegeEintrag? fuer}) async {
    final ergebnis = await showDialog<(String, String, int, double?)>(
      context: context,
      builder: (_) => _WiegeDialog(
        fuer: fuer,
        vorschlaege: [
          for (final t in _tn)
            if (!liste.any((e) => e.uid == t.uid)) (t.uid, t.name),
        ],
      ),
    );
    if (ergebnis == null) return;
    final (uid, name, gramm, cm) = ergebnis;
    final basis = fuer ??
        liste.where((e) => uid.isNotEmpty && e.uid == uid).firstOrNull ??
        WiegeEintrag(id: '', name: name, uid: uid);
    try {
      await wettfischenDienst.wiegungSetzen(
          widget.w.id, basis.mitFisch(gramm: gramm, cm: cm));
    } catch (e) {
      if (mounted) meldung(context, trx('Hat nicht geklappt: {}', ['$e']));
    }
  }

  /// Summen direkt korrigieren.
  Future<void> _korrigieren(WiegeEintrag e) async {
    final gewicht = TextEditingController(text: '${e.gewichtG}');
    final stueck = TextEditingController(text: '${e.stueck}');
    final laenge = TextEditingController(
        text: e.laengsterCm == 0 ? '' : e.laengsterCm.toStringAsFixed(0));
    final aktion = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(trx('{} korrigieren', [e.name])),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: gewicht,
                keyboardType: TextInputType.number,
                decoration:
                    InputDecoration(labelText: tr('Gesamtgewicht (g)'))),
            TextField(
                controller: stueck,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: tr('Stück'))),
            TextField(
                controller: laenge,
                keyboardType: TextInputType.number,
                decoration:
                    InputDecoration(labelText: tr('Längster Fisch (cm)'))),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, 'loeschen'),
              child: const T('Löschen')),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const T('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, 'speichern'),
              child: const T('Speichern')),
        ],
      ),
    );
    try {
      if (aktion == 'loeschen') {
        await wettfischenDienst.wiegungLoeschen(widget.w.id, e.id);
      } else if (aktion == 'speichern') {
        // Grenzen wie in den Firestore-Regeln, sonst wird abgelehnt.
        final g = int.tryParse(gewicht.text.trim()) ?? e.gewichtG;
        final s = int.tryParse(stueck.text.trim()) ?? e.stueck;
        final l =
            double.tryParse(laenge.text.trim().replaceAll(',', '.')) ?? 0;
        if (g < 0 || g > 1000000 || s < 0 || s > 1000 || l < 0 || l > 300) {
          if (mounted) meldung(context, 'Bitte gültige Werte eingeben.');
          return;
        }
        await wettfischenDienst.wiegungSetzen(
          widget.w.id,
          WiegeEintrag(
            id: e.id,
            name: e.name,
            uid: e.uid,
            gewichtG: g,
            stueck: s,
            laengsterCm: l,
          ),
        );
      }
    } catch (err) {
      if (mounted) meldung(context, trx('Hat nicht geklappt: {}', ['$err']));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('wiegeliste')) {
      return const FunktionAusSeite('Wettfischen: Live-Wiegeliste');
    }
    final konto = KontoScope.of(context);
    final veranstalter = widget.w.ersteller == konto?.uid;
    final text = Theme.of(context).textTheme;
    return StreamBuilder<List<WiegeEintrag>>(
      stream: _liste,
      builder: (context, snap) {
        final liste = snap.data ?? const <WiegeEintrag>[];
        return Scaffold(
          appBar: AppBar(title: Text(trx('⚖️ {}', [widget.w.titel]))),
          floatingActionButton: veranstalter
              ? FloatingActionButton.extended(
                  onPressed: () => _wiegen(liste),
                  icon: const Icon(Icons.scale),
                  label: const T('Fisch wiegen'),
                )
              : null,
          body: StreamBuilder<List<Teilnehmer>>(
            stream: _teilnehmer,
            builder: (context, t) {
              _tn = t.data ?? const [];
              return ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                children: [
                  HinweisKarte(veranstalter
                      ? 'Du bist Veranstalter: Tippe „Fisch wiegen“ – Gewicht '
                          'und Länge kommen sofort bei allen an. Eintrag lange '
                          'drücken zum Korrigieren.'
                      : 'Live vom Wiegetisch: Die Liste aktualisiert sich '
                          'von selbst. Gewertet wird das Gesamtgewicht.'),
                  const SizedBox(height: 8),
                  if (liste.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: T('Noch nichts gewogen.',
                          textAlign: TextAlign.center),
                    ),
                  for (final (i, e) in liste.indexed)
                    Card(
                      color: e.uid.isNotEmpty && e.uid == konto?.uid
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: ListTile(
                        leading: SizedBox(
                          width: 36,
                          child: Center(
                            child: Text(
                              switch (i) {
                                0 => '🥇',
                                1 => '🥈',
                                2 => '🥉',
                                _ => '${i + 1}.',
                              },
                              style: TextStyle(fontSize: i < 3 ? 26 : 16),
                            ),
                          ),
                        ),
                        title: Text(e.uid.isEmpty ? e.name : at(e.name)),
                        subtitle: Text([
                          trx('{} Stück', [e.stueck]),
                          if (e.laengsterCm > 0)
                            trx('längster {} cm',
                                [e.laengsterCm.toStringAsFixed(0)]),
                        ].join(' · ')),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(gewichtText(e.gewichtG),
                                style: text.titleMedium),
                            if (veranstalter)
                              IconButton(
                                tooltip: tr('Weiteren Fisch wiegen'),
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => _wiegen(liste, fuer: e),
                              ),
                          ],
                        ),
                        onLongPress:
                            veranstalter ? () => _korrigieren(e) : null,
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Fragt Teilnehmer (oder Gast), Gewicht und Länge ab.
class _WiegeDialog extends StatefulWidget {
  const _WiegeDialog({this.fuer, required this.vorschlaege});

  final WiegeEintrag? fuer;

  /// (uid, Name) der Teilnehmer, die noch nicht gewogen wurden.
  final List<(String, String)> vorschlaege;

  @override
  State<_WiegeDialog> createState() => _WiegeDialogState();
}

class _WiegeDialogState extends State<_WiegeDialog> {
  final _name = TextEditingController();
  final _gewicht = TextEditingController();
  final _laenge = TextEditingController();
  String _uid = '';

  @override
  void dispose() {
    _name.dispose();
    _gewicht.dispose();
    _laenge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fuer = widget.fuer;
    return AlertDialog(
      title: Text(fuer == null
          ? tr('Fisch wiegen')
          : trx('Fisch für {}', [fuer.name])),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fuer == null) ...[
              if (widget.vorschlaege.isNotEmpty)
                Wrap(
                  spacing: 6,
                  children: [
                    for (final (uid, name) in widget.vorschlaege)
                      ChoiceChip(
                        label: Text(at(name)),
                        selected: _uid == uid,
                        onSelected: (_) => setState(() {
                          _uid = uid;
                          _name.text = name;
                        }),
                      ),
                  ],
                ),
              TextField(
                controller: _name,
                maxLength: 30,
                decoration: InputDecoration(
                    labelText: tr('Name (auch Gäste ohne App)')),
                onChanged: (_) => setState(() => _uid = ''),
              ),
            ],
            TextField(
              controller: _gewicht,
              autofocus: fuer != null,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr('Gewicht (g)')),
            ),
            TextField(
              controller: _laenge,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: tr('Länge (cm, optional)')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const T('Abbrechen')),
        FilledButton(
          onPressed: () {
            final gramm = int.tryParse(
                _gewicht.text.trim().replaceAll('.', '').replaceAll(' ', ''));
            final name = fuer?.name ?? _name.text.trim();
            if (gramm == null || gramm <= 0 || name.isEmpty) {
              meldung(context, 'Name und Gewicht in Gramm eingeben.');
              return;
            }
            Navigator.pop(context, (
              fuer?.uid ?? _uid,
              name,
              gramm,
              double.tryParse(_laenge.text.trim().replaceAll(',', '.')),
            ));
          },
          child: const T('Eintragen'),
        ),
      ],
    );
  }
}
