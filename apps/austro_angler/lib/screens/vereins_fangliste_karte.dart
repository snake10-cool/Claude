import 'package:flutter/material.dart';

import '../i18n/sprache.dart';
import '../models/fang.dart';
import '../services/vereins_fangliste.dart';
import 'widgets.dart';

/// Jahres-Fangmeldung für den Verein als PDF oder CSV (Statistik).
class VereinsFanglisteKarte extends StatefulWidget {
  const VereinsFanglisteKarte(this.faenge,
      {super.key, required this.name, this.verein = ''});

  final List<Fang> faenge;
  final String name;
  final String verein;

  @override
  State<VereinsFanglisteKarte> createState() => _VereinsFanglisteKarteState();
}

class _VereinsFanglisteKarteState extends State<VereinsFanglisteKarte> {
  late int _jahr = DateTime.now().year;
  late final _verein = TextEditingController(text: widget.verein);
  final _reviere = <String>{};

  @override
  void dispose() {
    _verein.dispose();
    super.dispose();
  }

  Future<void> _los(bool pdf) async {
    final faenge = fanglisteFaenge(widget.faenge, _jahr, _reviere);
    final verein = _verein.text.trim();
    try {
      if (pdf) {
        await vereinsFanglistePdf(faenge, _jahr, verein, widget.name, _reviere);
      } else {
        await vereinsFanglisteCsvTeilen(faenge, _jahr, verein, widget.name);
      }
    } catch (e) {
      if (mounted) meldung(context, trx('Export fehlgeschlagen: {}', [e]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final jahre = {
      DateTime.now().year,
      ...widget.faenge.map((f) => f.datum.year),
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    final reviere = {
      for (final f in widget.faenge)
        if (f.datum.year == _jahr)
          f.gewaesser.trim().isEmpty ? ohneRevier : f.gewaesser.trim(),
    }.toList()
      ..sort();
    _reviere.removeWhere((r) => !reviere.contains(r));
    final anzahl = fanglisteFaenge(widget.faenge, _jahr, _reviere).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Titel('🏛️ Fangliste für den Verein'),
            const SizedBox(height: 4),
            const T('Jahres-Fangmeldung pro Revier und Fischart – als PDF '
                'zum Abgeben oder als CSV für die Vereins-Tabelle.'),
            const SizedBox(height: 8),
            TextField(
              controller: _verein,
              maxLength: 60,
              decoration: InputDecoration(
                  labelText: tr('Vereinsname'), counterText: ''),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final j in jahre.take(5))
                  ChoiceChip(
                    label: Text('$j'),
                    selected: j == _jahr,
                    onSelected: (_) => setState(() => _jahr = j),
                  ),
              ],
            ),
            if (reviere.isNotEmpty) ...[
              const SizedBox(height: 8),
              T('Reviere (keins gewählt = alle):',
                  style: Theme.of(context).textTheme.labelLarge),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final r in reviere)
                    FilterChip(
                      label: Text(tr(r)),
                      selected: _reviere.contains(r),
                      onSelected: (an) => setState(
                          () => an ? _reviere.add(r) : _reviere.remove(r)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Text(trx('{} Fänge in {}', [anzahl, _jahr]),
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _los(true),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const T('PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _los(false),
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const T('CSV'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
