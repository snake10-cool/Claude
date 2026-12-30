import 'dart:convert';

import 'package:flutter/material.dart';

import '../i18n/en.dart';
import '../i18n/sprache.dart';
import '../services/fern_konfig.dart';
import '../services/zahlen.dart';

void _meldung(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<void> _speichern(
    BuildContext context, Future<void> Function() aktion) async {
  try {
    await aktion();
    if (context.mounted) _meldung(context, 'Gespeichert');
  } catch (e) {
    if (context.mounted) _meldung(context, 'Fehler: $e');
  }
}

/// Fragt einen Text ab; `null` = abgebrochen, '' = zurück auf Standard.
Future<String?> _eingabe(BuildContext context, String titel, String wert) {
  final feld = TextEditingController(text: wert);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titel, maxLines: 4, overflow: TextOverflow.ellipsis),
      content: TextField(controller: feld, maxLines: null),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c), child: const Text('Abbrechen')),
        TextButton(
            onPressed: () => Navigator.pop(c, ''),
            child: const Text('Standard')),
        FilledButton(
            onPressed: () => Navigator.pop(c, feld.text),
            child: const Text('Speichern')),
      ],
    ),
  );
}

/// Jeden Bildschirmtext ändern, je Sprache.
class TexteAdminScreen extends StatefulWidget {
  const TexteAdminScreen({super.key});

  @override
  State<TexteAdminScreen> createState() => _TexteAdminScreenState();
}

class _TexteAdminScreenState extends State<TexteAdminScreen> {
  String _sprache = 'de';
  String _suche = '';

  Future<void> _aendern(String original) async {
    final key = '$_sprache|$original';
    final neu = await _eingabe(
        context, original, textAenderungen[key] ?? _anzeige(original));
    if (neu == null || !mounted) return;
    await _speichern(context,
        () => fernKonfig.eintragSetzen('bildtexte', key, neu.isEmpty ? null : neu));
  }

  String _anzeige(String original) {
    final alt = sprachCode;
    sprachCode = _sprache;
    final t = tr(original);
    sprachCode = alt;
    return t;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alle Texte')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final liste = [
            for (final original in {
              ...en.keys,
              for (final k in textAenderungen.keys)
                k.substring(k.indexOf('|') + 1),
            })
              if (original.toLowerCase().contains(_suche) ||
                  _anzeige(original).toLowerCase().contains(_suche))
                original
          ];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _sprache,
                      decoration: const InputDecoration(labelText: 'Sprache'),
                      items: [
                        for (final s in Sprache.values)
                          if (s.locale != null)
                            DropdownMenuItem(
                                value: s.locale!.languageCode,
                                child: Text(s.titel)),
                      ],
                      onChanged: (v) => setState(() => _sprache = v ?? 'de'),
                    ),
                    TextField(
                      decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search), hintText: 'Suchen'),
                      onChanged: (v) =>
                          setState(() => _suche = v.toLowerCase()),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: liste.length,
                  itemBuilder: (context, i) {
                    final original = liste[i];
                    final geaendert = textAenderungen
                        .containsKey('$_sprache|$original');
                    return ListTile(
                      title: Text(_anzeige(original),
                          maxLines: 3, overflow: TextOverflow.ellipsis),
                      trailing: Icon(geaendert ? Icons.edit : Icons.chevron_right),
                      onTap: () => _aendern(original),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Limits und andere Zahlen ändern.
class ZahlenAdminScreen extends StatelessWidget {
  const ZahlenAdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zahlen')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) => ListView(
          children: [
            for (final e in zahlenStandard.entries)
              ListTile(
                title: Text(e.value.$1),
                subtitle: Text('Standard: ${e.value.$2}'),
                trailing: Text('${zahl(e.key)}',
                    style: Theme.of(context).textTheme.titleLarge),
                onTap: () async {
                  final neu =
                      await _eingabe(context, e.value.$1, '${zahl(e.key)}');
                  if (neu == null || !context.mounted) return;
                  final z = int.tryParse(neu.trim());
                  if (neu.isNotEmpty && (z == null || z < 1)) {
                    _meldung(context, 'Bitte eine Zahl ab 1.');
                    return;
                  }
                  await _speichern(context,
                      () => fernKonfig.eintragSetzen('zahlen', e.key, z));
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Die ganze Fern-Konfiguration als Text (JSON).
class KonfigAdminScreen extends StatefulWidget {
  const KonfigAdminScreen({super.key});

  @override
  State<KonfigAdminScreen> createState() => _KonfigAdminScreenState();
}

class _KonfigAdminScreenState extends State<KonfigAdminScreen> {
  late final _feld = TextEditingController(
      text: const JsonEncoder.withIndent('  ', _alsText)
          .convert(fernKonfig.rohdaten));

  static Object? _alsText(Object? o) => o.toString();

  @override
  void dispose() {
    _feld.dispose();
    super.dispose();
  }

  Future<void> _sichern() async {
    Object? daten;
    try {
      daten = jsonDecode(_feld.text);
    } catch (e) {
      _meldung(context, 'Kein gültiges JSON: $e');
      return;
    }
    if (daten is! Map<String, dynamic>) {
      _meldung(context, 'Es muss mit { beginnen.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: const Text('Die ganze Konfiguration für alle Nutzer ersetzen?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Ersetzen')),
        ],
      ),
    );
    final neu = daten;
    if (ok == true && mounted) {
      await _speichern(context, () => fernKonfig.allesSetzen(neu));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konfiguration'),
        actions: [
          IconButton(
              tooltip: 'Speichern',
              onPressed: _sichern,
              icon: const Icon(Icons.save)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: _feld,
          maxLines: null,
          expands: true,
          autocorrect: false,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
      ),
    );
  }
}
