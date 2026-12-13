import 'package:flutter/material.dart';

import '../models/gewaesser.dart';
import '../services/fern_konfig.dart';
import '../services/pegel.dart';
import '../i18n/sprache.dart';
import 'widgets.dart';

const _baldText = 'Pegel- und Temperatur-Alarm ist bald verfügbar – wir '
    'warten noch auf die Freigabe der amtlichen Messdaten.';

/// Knopf in der Gewässer-Ansicht: Alarm für dieses Gewässer abonnieren.
class PegelAlarmKnopf extends StatelessWidget {
  const PegelAlarmKnopf(this.g, {super.key});

  final Gewaesser g;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => PegelAboDialog(g),
        ),
        icon: const Icon(Icons.water_drop_outlined),
        label: const T('Pegel- & Temperatur-Alarm'),
      );
}

class PegelAboDialog extends StatefulWidget {
  const PegelAboDialog(this.g, {super.key});

  final Gewaesser g;

  @override
  State<PegelAboDialog> createState() => _PegelAboDialogState();
}

class _PegelAboDialogState extends State<PegelAboDialog> {
  var _messgroesse = Messgroesse.wasserstand;
  var _ueber = true;
  final _schwelle = TextEditingController();
  late final Future<PegelWert?>? _aktuell = pegelDienst.quelle
      ?.laden(widget.g.id, widget.g.position)
      .catchError((Object _) => null);

  @override
  void dispose() {
    _schwelle.dispose();
    super.dispose();
  }

  Future<void> _speichern() async {
    final s = double.tryParse(_schwelle.text.trim().replaceAll(',', '.'));
    if (s == null) {
      meldung(context, 'Bitte eine Zahl als Schwelle eingeben.');
      return;
    }
    await pegelDienst.abonnieren(PegelAbo(
      gewaesserId: widget.g.id,
      gewaesserName: widget.g.name,
      lat: widget.g.position.latitude,
      lon: widget.g.position.longitude,
      messgroesse: _messgroesse,
      ueber: _ueber,
      schwelle: s,
    ));
    if (!mounted) return;
    Navigator.pop(context);
    meldung(context, 'Alarm gespeichert – die App prüft beim Öffnen.');
  }

  @override
  Widget build(BuildContext context) {
    if (!pegelDienst.verfuegbar) {
      return AlertDialog(
        title: const T('Pegel- & Temperatur-Alarm'),
        content: const T(_baldText),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const T('OK')),
        ],
      );
    }
    return AlertDialog(
      title: Text(widget.g.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<PegelWert?>(
            future: _aktuell,
            builder: (context, s) {
              final w = s.data;
              if (s.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (w == null) {
                return const T('Für dieses Gewässer gibt es (noch) keine '
                    'Messstelle.');
              }
              return Text([
                if (w.wasserstand != null)
                  trx('Wasserstand: {} cm', [w.wasserstand!.round()]),
                if (w.temperatur != null)
                  trx('Wassertemperatur: {} °C',
                      [w.temperatur!.toStringAsFixed(1)]),
              ].join('\n'));
            },
          ),
          const SizedBox(height: 12),
          SegmentedButton<Messgroesse>(
            showSelectedIcon: false,
            segments: [
              for (final m in Messgroesse.values)
                ButtonSegment(value: m, label: T(m.titel)),
            ],
            selected: {_messgroesse},
            onSelectionChanged: (s) => setState(() => _messgroesse = s.first),
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, label: T('steigt über')),
              ButtonSegment(value: false, label: T('fällt unter')),
            ],
            selected: {_ueber},
            onSelectionChanged: (s) => setState(() => _ueber = s.first),
          ),
          TextField(
            controller: _schwelle,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr('Schwelle'),
              suffixText: _messgroesse.einheit,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const T('Abbrechen')),
        FilledButton(onPressed: _speichern, child: const T('Abonnieren')),
      ],
    );
  }
}

/// Meine Pegel-Alarme (Mehr → Pegel-Alarme).
class PegelScreen extends StatefulWidget {
  const PegelScreen({super.key});

  @override
  State<PegelScreen> createState() => _PegelScreenState();
}

class _PegelScreenState extends State<PegelScreen> {
  late Future<List<PegelAbo>> _abos = pegelDienst.abos();

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('pegel')) {
      return const FunktionAusSeite('Pegel- und Temperatur-Alarm');
    }
    return Scaffold(
      appBar: AppBar(title: const T('Pegel- & Temperatur-Alarm')),
      body: FutureBuilder<List<PegelAbo>>(
        future: _abos,
        builder: (context, snap) {
          final liste = snap.data ?? const <PegelAbo>[];
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              HinweisKarte(pegelDienst.verfuegbar
                  ? 'Abonniere ein Gewässer in seiner Ansicht (Gewässer → '
                      'Pegel- & Temperatur-Alarm). Die App prüft beim Öffnen '
                      'und meldet sich, wenn deine Schwelle erreicht ist.'
                  : _baldText),
              if (liste.isEmpty && snap.hasData)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: T('Noch keine Alarme.', textAlign: TextAlign.center),
                ),
              for (final a in liste)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.water_drop_outlined),
                    title: Text(a.gewaesserName),
                    subtitle: Text(a.beschreibung),
                    trailing: IconButton(
                      tooltip: tr('Löschen'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await pegelDienst.abbestellen(a);
                        if (!mounted) return;
                        setState(() => _abos = pegelDienst.abos());
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
