import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../dienste/daten_extra.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import '../widgets/gemeinsam.dart';

/// Ablehnungs-Wiki: Warum Google Anträge abgelehnt hat und was half.
class WikiScreen extends StatelessWidget {
  const WikiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final liste = [...d.wiki]
      ..sort((a, b) => b.hilfreich.length.compareTo(a.hilfreich.length));
    return Scaffold(
      appBar: AppBar(title: Text(tr('Ablehnungs-Wiki'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _neu(context, d),
        icon: const Icon(Icons.add),
        label: Text(tr('Erfahrung teilen')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          Text(
            tr(
              'Google hat einen Antrag abgelehnt? Hier steht, woran es bei anderen lag und was geholfen hat.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          if (liste.isEmpty) Leer(tr('Noch keine Einträge.')),
          for (final w in liste)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      w.grund,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (w.loesung.isNotEmpty) Text(w.loesung),
                    Row(
                      children: [
                        Text(
                          profilName(d, w.vonId),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.outline,
                            fontSize: 13,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () => d.wikiHilfreich(w),
                          icon: Icon(
                            w.hilfreich.contains(Daten.ichId)
                                ? Icons.thumb_up
                                : Icons.thumb_up_outlined,
                            size: 18,
                          ),
                          label: Text(
                            tr('Hilfreich · {n}', {'n': w.hilfreich.length}),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _neu(BuildContext context, Daten d) async {
    final g = TextEditingController();
    final l = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Erfahrung teilen')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: g,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: tr('Grund der Ablehnung'),
                ),
              ),
              TextField(
                controller: l,
                maxLength: 600,
                maxLines: 4,
                decoration: InputDecoration(labelText: tr('Was hat geholfen?')),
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
            child: Text(tr('Teilen')),
          ),
        ],
      ),
    );
    if (ok == true) d.wikiEintragen(g.text, l.text);
  }
}
