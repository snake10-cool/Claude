import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'filter.dart';
import 'modelle.dart';
import 'quellen.dart';
import 'speicher.dart';

const _nurAusflug = {'natur', 'berg', 'burg'};
const _nurTermin = {'musik', 'kultur', 'sport', 'messe', 'essen', 'sonst'};

Set<String> katsFuer({required bool ausflug, required bool alles}) => {
      for (final k in kategorien.keys)
        if (alles || !(ausflug ? _nurTermin : _nurAusflug).contains(k)) k,
    };

Future<void> _oeffnen(BuildContext context, Uri uri) async {
  final leiste = ScaffoldMessenger.of(context);
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) leiste.showSnackBar(const SnackBar(content: Text('Der Link lässt sich nicht öffnen.')));
}

class _Rahmen extends StatelessWidget {
  const _Rahmen({required this.titel, required this.kinder, this.unten});
  final String titel;
  final List<Widget> kinder;

  /// Bleibt beim Scrollen sichtbar.
  final Widget? unten;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(titel,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 12),
                ...kinder,
              ]),
            ),
          ),
          if (unten != null) Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: unten),
        ]),
      );
}

class DetailBlatt extends StatelessWidget {
  const DetailBlatt({super.key, required this.eintrag, required this.speicher});
  final Eintrag eintrag;
  final Speicher speicher;

  @override
  Widget build(BuildContext context) {
    final e = eintrag;
    final termine = e.termine.where((t) => !nurTag(t.bis).isBefore(speicher.heute)).toList();
    final karte = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': e.istAusflug ? '${e.name}, ${e.ort}' : '${e.ort}, Österreich',
    });
    final info = e.link == null
        ? Uri.https('www.google.com', '/search', {'q': '${e.name} ${e.ort}'})
        : Uri.parse(e.link!);
    return _Rahmen(titel: e.name, kinder: [
      Text(e.ortText, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (e.istAusflug) Text(e.saison),
      for (final t in termine.take(6)) Text(t.text),
      if (termine.length > 6) Text('und ${termine.length - 6} weitere Termine'),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in [
          kategorien[e.kat]!,
          if (e.dauer != null) dauerNamen[e.dauer]!,
          for (final m in merkmalNamen.entries)
            if (e.merkmale.contains(m.key)) m.value,
          if (e.vorlaeufig) 'Datum vorläufig',
        ])
          Chip(label: Text(s)),
      ]),
      if (e.text.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(e.text, style: const TextStyle(fontSize: 16, height: 1.5)),
      ],
      const SizedBox(height: 18),
      FilledButton.icon(
        onPressed: () => _oeffnen(context, info),
        icon: const Icon(Icons.open_in_new),
        label: Text(e.link == null
            ? 'Infos im Web suchen'
            : e.quelle == quelleTicketmaster
                ? 'Tickets und Infos'
                : 'Mehr Infos'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => _oeffnen(context, karte),
        icon: const Icon(Icons.map_outlined),
        label: const Text('Auf der Karte zeigen'),
      ),
      const SizedBox(height: 14),
      Text(
        e.quelle == quelleGrund
            ? 'Von Hand recherchiert. Prüf Datum, Zeiten und Preise vor der Abfahrt.'
            : 'Quelle: ${e.quelle}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ]);
  }
}

class FilterBlatt extends StatefulWidget {
  const FilterBlatt({super.key, required this.filter, required this.ausflug, required this.alles});
  final Filter filter;
  final bool ausflug, alles;

  @override
  State<FilterBlatt> createState() => _FilterBlattState();
}

class _FilterBlattState extends State<FilterBlatt> {
  late Filter f = widget.filter;

  Widget _gruppe(String titel, List<Widget> chips) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titel, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: chips),
        ]),
      );

  Widget _chip(String text, bool an, Filter Function() neu) => FilterChip(
        label: Text(text),
        selected: an,
        onSelected: (_) => setState(() => f = neu()),
      );

  Set<String> _um(Set<String> s, String k) => s.contains(k) ? ({...s}..remove(k)) : {...s, k};

  @override
  Widget build(BuildContext context) => _Rahmen(titel: 'Filter', kinder: [
        _gruppe('Bundesland', [
          for (final l in laender.entries)
            _chip(l.value, f.land == l.key, () => f.mit(land: () => f.land == l.key ? null : l.key)),
        ]),
        _gruppe('Kategorie', [
          for (final k in katsFuer(ausflug: widget.ausflug, alles: widget.alles))
            _chip(kategorien[k]!, f.kats.contains(k), () => f.mit(kats: _um(f.kats, k))),
        ]),
        _gruppe('Dauer', [
          for (final d in dauerNamen.entries)
            _chip(d.value, f.dauer == d.key, () => f.mit(dauer: () => f.dauer == d.key ? null : d.key)),
        ]),
        _gruppe('Passt für', [
          for (final m in merkmalNamen.entries)
            _chip(m.value, f.merkmale.contains(m.key), () => f.mit(merkmale: _um(f.merkmale, m.key))),
        ]),
        Text(
          'Dauer, „Mit Kindern“ und „Bei Regen“ zeigen nur Einträge, bei denen das bekannt ist.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ], unten: Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => f = Filter(suche: f.suche, von: f.von, bis: f.bis)),
              child: const Text('Zurücksetzen'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(onPressed: () => Navigator.pop(context, f), child: const Text('Anzeigen')),
          ),
        ]));
}

class QuellenBlatt extends StatefulWidget {
  const QuellenBlatt({super.key, required this.speicher});
  final Speicher speicher;

  @override
  State<QuellenBlatt> createState() => _QuellenBlattState();
}

class _QuellenBlattState extends State<QuellenBlatt> {
  late final _feld = TextEditingController(text: widget.speicher.eigenerSchluessel);

  @override
  void dispose() {
    _feld.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sp = widget.speicher;
    return _Rahmen(titel: 'Woher die Termine kommen', kinder: [
      const Text('Linztermine: alle Termine in Linz für die nächsten 90 Tage. '
          'Datenquelle: Stadt Linz, data.linz.gv.at, Lizenz CC BY 4.0. Die App kürzt und sortiert die Daten.'),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => _oeffnen(context, Uri.parse('https://creativecommons.org/licenses/by/4.0/deed.de')),
          child: const Text('Lizenz ansehen'),
        ),
      ),
      Text('Ticketmaster: Konzerte, Shows und Sport in ganz Österreich. '
          '${sp.ticketmasterAktiv ? 'Eingeschaltet.' : 'Ausgeschaltet, dafür fehlt noch ein kostenloser Schlüssel.'}'),
      const SizedBox(height: 8),
      const Text('Grundliste: große Veranstaltungen und Ausflugsziele, von Hand zusammengestellt.'),
      const SizedBox(height: 20),
      TextField(
        controller: _feld,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(
          labelText: 'Ticketmaster-Schlüssel',
          helperText: 'Heißt dort „Consumer Key“ und bleibt auf diesem Handy.',
          helperMaxLines: 2,
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () {
          Navigator.pop(context);
          sp.schluesselSetzen(_feld.text);
        },
        child: const Text('Speichern und neu laden'),
      ),
      TextButton(
        onPressed: () => _oeffnen(context, Uri.parse('https://developer.ticketmaster.com/')),
        child: const Text('Schlüssel holen'),
      ),
    ]);
  }
}
