import '../services/zahlen.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../main.dart';
import '../models/bundesland.dart';
import '../services/pruefungstrainer.dart';

import '../data/fragen.dart';
import 'widgets.dart';
import '../services/fern_konfig.dart';
import '../i18n/sprache.dart';

int get _anzahl => zahl('pruefungAnzahl');
Duration get _zeit => Duration(minutes: zahl('pruefungMinuten'));

/// Wie eine echte Prüfung: 25 Fragen, 15 Minuten, Auswertung erst am Ende.
/// Mit [land] (Prüfungstrainer): Fragen, Zeit und Bestehensgrenze des Landes.
class PruefungsModusScreen extends StatefulWidget {
  const PruefungsModusScreen({super.key, this.land});

  final Bundesland? land;

  @override
  State<PruefungsModusScreen> createState() => _PruefungsModusScreenState();
}

class _PruefungsModusScreenState extends State<PruefungsModusScreen> {
  final _zufall = Random();
  late final PruefungsRegel _regel = widget.land == null
      ? (fragen: _anzahl, zeit: _zeit, grenze: 0.8)
      : pruefungsRegel(widget.land!);
  late final List<Frage> _fragen = (widget.land == null
          ? aktuelleFragen(null, SpeicherScope.of(context).bundesland)
          : trainerFragen(widget.land!))
    ..shuffle(_zufall);
  late final List<Frage> _auswahl = _fragen.take(_regel.fragen).toList();
  late final List<List<String>> _antworten = [
    for (final f in _auswahl) List.of(f.antworten)..shuffle(_zufall),
  ];
  late final List<String?> _gewaehlt = List.filled(_auswahl.length, null);
  int _nummer = 0;
  bool _fertig = false;
  late final DateTime _ende = DateTime.now().add(_regel.zeit);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (DateTime.now().isAfter(_ende)) _abgeben();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _abgeben() {
    _timer?.cancel();
    setState(() => _fertig = true);
    if (_richtig >= (_auswahl.length * _regel.grenze).ceil()) {
      SpeicherScope.of(context).pruefungBestandenSetzen();
    }
  }

  int get _richtig => [
        for (var i = 0; i < _auswahl.length; i++)
          if (_gewaehlt[i] == _auswahl[i].antworten.first) 1,
      ].length;

  @override
  Widget build(BuildContext context) {
    final rest = _ende.difference(DateTime.now());
    final minuten = rest.isNegative ? 0 : rest.inMinutes;
    final sekunden = rest.isNegative ? 0 : rest.inSeconds % 60;
    return Scaffold(
      appBar: AppBar(
        title: const T('Prüfungsmodus'),
        actions: [
          if (!_fertig)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  '⏱ $minuten:${sekunden.toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
        ],
      ),
      body: _fertig ? _ergebnis(context) : _frage(context),
    );
  }

  Widget _frage(BuildContext context) {
    final f = _auswahl[_nummer];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LinearProgressIndicator(value: (_nummer + 1) / _auswahl.length),
        const SizedBox(height: 8),
        Text(trx('Frage {} von {} · {}', [_nummer + 1, _auswahl.length, f.thema])),
        const SizedBox(height: 16),
        T(f.text, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        for (final a in _antworten[_nummer])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _gewaehlt[_nummer] == a
                ? FilledButton(
                    style: FilledButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.all(14)),
                    onPressed: () {},
                    child: T(a))
                : OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.all(14)),
                    onPressed: () => setState(() => _gewaehlt[_nummer] = a),
                    child: T(a)),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (_nummer > 0)
              OutlinedButton(
                onPressed: () => setState(() => _nummer--),
                child: const T('Zurück'),
              ),
            const Spacer(),
            if (_nummer < _auswahl.length - 1)
              FilledButton(
                onPressed: () => setState(() => _nummer++),
                child: const T('Weiter'),
              )
            else
              FilledButton(
                onPressed: _abgeben,
                child: const T('Abgeben'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(trx('Beantwortet: {} von {}', [_gewaehlt.where((g) => g != null).length, _auswahl.length])),
      ],
    );
  }

  Widget _ergebnis(BuildContext context) {
    final bestanden = _richtig >= (_auswahl.length * _regel.grenze).ceil();
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(tr(bestanden ? '🎉' : '📚'),
            style: const TextStyle(fontSize: 64), textAlign: TextAlign.center),
        Text(tr(bestanden ? 'Bestanden!' : 'Noch nicht bestanden'),
            style: text.headlineSmall, textAlign: TextAlign.center),
        Text(widget.land == null
            ? trx('{} von {} richtig (80 % nötig)', [_richtig, _auswahl.length])
            : trx('{} von {} richtig ({} % nötig)', [_richtig, _auswahl.length, (_regel.grenze * 100).round()]),
            textAlign: TextAlign.center),
        const SizedBox(height: 16),
        const HinweisKarte('Übungsprüfung mit eigenen Fragen – die echte '
            'Fischerprüfung kann anders aufgebaut sein.'),
        const SizedBox(height: 8),
        T('Deine Fehler', style: text.titleMedium),
        for (var i = 0; i < _auswahl.length; i++)
          if (_gewaehlt[i] != _auswahl[i].antworten.first)
            Card(
              child: ListTile(
                title: Text(tr(_auswahl[i].text)),
                subtitle: Text(
                  trx('Deine Antwort: {}\nRichtig: {}\n{}', [_gewaehlt[i] ?? '–', _auswahl[i].antworten.first, _auswahl[i].erklaerung]),
                ),
              ),
            ),
      ],
    );
  }
}
