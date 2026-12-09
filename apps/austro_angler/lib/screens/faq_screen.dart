import 'package:flutter/material.dart';

import '../services/fern_konfig.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('FAQ – Fragen & Antworten')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final e in aktuelleFaq().entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
              child: Text(e.key, style: text.titleLarge),
            ),
            for (final f in e.value)
              Card(
                child: ExpansionTile(
                  title: Text(f.frage),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(f.antwort)],
                ),
              ),
          ],
        ],
        ),
      ),
    );
  }
}
