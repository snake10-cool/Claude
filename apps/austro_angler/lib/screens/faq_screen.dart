import 'package:flutter/material.dart';

import '../services/fern_konfig.dart';
import '../i18n/sprache.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const T('FAQ – Fragen & Antworten')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final e in aktuelleFaq().entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
              child: T(e.key, style: text.titleLarge),
            ),
            for (final f in e.value)
              Card(
                child: ExpansionTile(
                  title: T(f.frage),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [T(f.antwort)],
                ),
              ),
          ],
        ],
        ),
      ),
    );
  }
}
