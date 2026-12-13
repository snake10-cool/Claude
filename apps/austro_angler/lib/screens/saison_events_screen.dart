import 'package:flutter/material.dart';

import '../data/fische.dart';
import '../i18n/sprache.dart';
import '../services/fern_konfig.dart';
import '../services/saison_events.dart';
import 'widgets.dart';

/// Karte für laufende Saison-Events (Feed und Heute).
class SaisonEventKarte extends StatelessWidget {
  const SaisonEventKarte({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          if (!funktionAn('saison_events')) return const SizedBox.shrink();
          final laufend =
              laufendeEvents(fernKonfig.daten.events, DateTime.now());
          if (laufend.isEmpty) return const SizedBox.shrink();
          final farben = Theme.of(context).colorScheme;
          return Column(
            children: [
              for (final e in laufend)
                Card(
                  color: farben.tertiaryContainer,
                  child: ListTile(
                    leading: Text(e.abzeichen,
                        style: const TextStyle(fontSize: 30)),
                    title: Text(tr(e.titel)),
                    subtitle: Text([
                      if (e.text.isNotEmpty) tr(e.text),
                      trx('Bis {}: Teile einen Fang{} und hol dir das '
                          'Abzeichen {}', [
                        datumText(e.bis),
                        e.fischId == null
                            ? ''
                            : ' (${fischById(e.fischId!)?.name ?? e.fischId})',
                        e.abzeichen,
                      ]),
                    ].join('\n')),
                  ),
                ),
            ],
          );
        },
      );
}

/// Admin: Saison-Events anlegen, ändern, löschen (`konfig/app` → `events`).
class SaisonEventsAdminScreen extends StatelessWidget {
  const SaisonEventsAdminScreen({super.key});

  Future<void> _speichern(BuildContext context, List<SaisonEvent> liste) async {
    try {
      // Leere Liste speichern (nicht löschen) – sonst kämen die
      // eingebauten Standard-Events zurück.
      await fernKonfig.wertSetzen('events', [for (final e in liste) e.json]);
      if (context.mounted) meldung(context, 'Gespeichert');
    } catch (e) {
      if (context.mounted) meldung(context, 'Fehlgeschlagen: $e');
    }
  }

  Future<void> _bearbeiten(BuildContext context, SaisonEvent? alt) async {
    final neu = await Navigator.of(context).push<SaisonEvent>(
        MaterialPageRoute(builder: (_) => _EventFormular(alt)));
    if (neu == null || !context.mounted) return;
    final liste = [
      for (final e in fernKonfig.daten.events)
        if (e.id != (alt?.id ?? neu.id)) e,
      neu,
    ]..sort((a, b) => a.von.compareTo(b.von));
    await _speichern(context, liste);
  }

  @override
  Widget build(BuildContext context) {
    final jetzt = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Saison-Events')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bearbeiten(context, null),
        icon: const Icon(Icons.add),
        label: const Text('Neues Event'),
      ),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final events = fernKonfig.daten.events;
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              const HinweisKarte(
                'Während des Zeitraums erscheint eine Karte im Feed und auf '
                'Heute. Wer im Zeitraum einen passenden Fang teilt, bekommt '
                'das Abzeichen im Profil. Abgelaufene Events bitte stehen '
                'lassen – sonst verschwinden die Abzeichen.',
                icon: Icons.event,
              ),
              if (fernKonfig.daten.eventsStandard)
                const HinweisKarte(
                  'Eingebaute Standard-Events (Neujahrs-Fang, Huchen-Saison, '
                  'Hecht-Start, Karpfen-Sommer) für das aktuelle Jahr. Wer '
                  'eines ändert oder löscht, speichert die Liste in der '
                  'Fern-Konfig – dann gilt nur noch diese.',
                  icon: Icons.info_outline,
                ),
              if (events.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Noch keine Events.'),
                ),
              for (final e in events)
                Card(
                  child: ListTile(
                    leading:
                        Text(e.abzeichen, style: const TextStyle(fontSize: 26)),
                    title: Text(e.titel),
                    subtitle: Text('${datumText(e.von)} – ${datumText(e.bis)}'
                        '${e.fischId == null ? '' : ' · ${fischById(e.fischId!)?.name ?? e.fischId}'}'
                        '${e.laeuft(jetzt) ? ' · läuft' : ''}'),
                    onTap: () => _bearbeiten(context, e),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!await loeschenBestaetigen(context, e.titel) ||
                            !context.mounted) {
                          return;
                        }
                        await _speichern(context, [
                          for (final x in fernKonfig.daten.events)
                            if (x.id != e.id) x,
                        ]);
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

class _EventFormular extends StatefulWidget {
  const _EventFormular(this.alt);
  final SaisonEvent? alt;

  @override
  State<_EventFormular> createState() => _EventFormularState();
}

class _EventFormularState extends State<_EventFormular> {
  late final _titel = TextEditingController(text: widget.alt?.titel ?? '');
  late final _text = TextEditingController(text: widget.alt?.text ?? '');
  late final _abzeichen =
      TextEditingController(text: widget.alt?.abzeichen ?? '🏅');
  late String _fisch = widget.alt?.fischId ?? '';
  late DateTime _von = widget.alt?.von ?? DateTime.now();
  late DateTime _bis =
      widget.alt?.bis ?? DateTime.now().add(const Duration(days: 30));
  String? _fehler;

  @override
  void dispose() {
    _titel.dispose();
    _text.dispose();
    _abzeichen.dispose();
    super.dispose();
  }

  Future<void> _datum(bool von) async {
    final d = await showDatePicker(
      context: context,
      initialDate: von ? _von : _bis,
      firstDate: DateTime(2025),
      lastDate: DateTime(2035),
    );
    if (d != null) setState(() => von ? _von = d : _bis = d);
  }

  void _fertig() {
    final titel = _titel.text.trim();
    if (titel.isEmpty) return setState(() => _fehler = 'Titel fehlt.');
    if (_bis.isBefore(_von)) {
      return setState(() => _fehler = 'Ende liegt vor dem Start.');
    }
    final id = widget.alt?.id ??
        '${titel.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}'
            '-${DateTime.now().millisecondsSinceEpoch}';
    Navigator.pop(
      context,
      SaisonEvent(
        id: id,
        titel: titel,
        text: _text.text.trim(),
        fischId: _fisch.isEmpty ? null : _fisch,
        von: DateTime(_von.year, _von.month, _von.day),
        bis: DateTime(_bis.year, _bis.month, _bis.day),
        abzeichen:
            _abzeichen.text.trim().isEmpty ? '🏅' : _abzeichen.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.alt == null ? 'Neues Event' : 'Event ändern')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          TextField(
            controller: _titel,
            decoration: const InputDecoration(
                labelText: 'Titel, z. B. Huchen-Saison',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Text (optional)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _abzeichen,
            decoration: const InputDecoration(
                labelText: 'Abzeichen (Emoji)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _fisch,
            isExpanded: true,
            decoration: const InputDecoration(
                labelText: 'Fischart', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem(value: '', child: Text('Jeder Fang')),
              for (final f in fische)
                DropdownMenuItem(value: f.id, child: Text(f.name)),
            ],
            onChanged: (v) => setState(() => _fisch = v ?? ''),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _datum(true),
                  child: Text('Von ${datumText(_von)}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _datum(false),
                  child: Text('Bis ${datumText(_bis)}'),
                ),
              ),
            ],
          ),
          if (_fehler case final f?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(f,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _fertig, child: const T('Speichern')),
        ],
      ),
    );
  }
}
