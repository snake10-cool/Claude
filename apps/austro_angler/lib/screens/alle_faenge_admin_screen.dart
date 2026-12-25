import 'package:flutter/material.dart';

import '../data/fische.dart';
import '../models/fang.dart';
import '../services/fang_dienst.dart';
import '../services/konto_admin.dart';

/// Admin: alle Fänge aller Konten suchen, ändern und löschen.
class AlleFaengeAdminScreen extends StatefulWidget {
  const AlleFaengeAdminScreen({super.key});

  @override
  State<AlleFaengeAdminScreen> createState() => _AlleFaengeAdminScreenState();
}

class _AlleFaengeAdminScreenState extends State<AlleFaengeAdminScreen> {
  bool _privat = false;
  String _suche = '';
  late Future<List<Fang>> _faenge = kontoAdmin.alleFaenge(privat: false);

  void _neuLaden() =>
      setState(() => _faenge = kontoAdmin.alleFaenge(privat: _privat));

  String _fisch(Fang f) => fischById(f.fischId)?.name.split(' (').first ?? f.fischId;

  Future<void> _tun(Future<void> Function() aktion) async {
    try {
      await aktion();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Fehler: $e')));
      }
    }
    if (mounted) _neuLaden();
  }

  Future<void> _bearbeiten(Fang f) async {
    final felder = await fangBearbeitenDialog(context, f);
    if (felder != null) await _tun(() => kontoAdmin.einenFangAendern(f, felder));
  }

  Future<void> _loeschen(Fang f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: const Text('Diesen Fang endgültig löschen?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Löschen')),
        ],
      ),
    );
    if (ok == true) await _tun(() => fangDienst.loeschen(f));
  }

  Future<void> _ort(Fang f) => _tun(() async {
        final ort = await kontoAdmin.fangort(f);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: SelectableText(ort ?? 'Kein Fangort gewählt.')));
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alle Fänge'),
        actions: [
          IconButton(
              tooltip: 'Neu laden',
              onPressed: _neuLaden,
              icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Öffentlich')),
                    ButtonSegment(value: true, label: Text('Privat')),
                  ],
                  selected: {_privat},
                  onSelectionChanged: (s) {
                    _privat = s.first;
                    _neuLaden();
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Name, Fisch, Gewässer oder UID',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _suche = v.toLowerCase()),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Fang>>(
              future: _faenge,
              builder: (context, s) {
                if (s.hasError) return Center(child: Text('Fehler: ${s.error}'));
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final liste = s.data!
                    .where((f) =>
                        '${f.nutzerName} ${_fisch(f)} ${f.gewaesser} ${f.uid}'
                            .toLowerCase()
                            .contains(_suche))
                    .toList();
                if (liste.isEmpty) return const Center(child: Text('Keine Fänge.'));
                return ListView.builder(
                  itemCount: liste.length,
                  itemBuilder: (context, i) {
                    final f = liste[i];
                    return ListTile(
                      title: Text([
                        _fisch(f),
                        if (f.laengeCm != null)
                          '${f.laengeCm!.toStringAsFixed(0)} cm',
                      ].join(' · ')),
                      subtitle: Text('@${f.nutzerName} · '
                          '${f.datum.day}.${f.datum.month}.${f.datum.year} · '
                          '${f.gewaesser}'),
                      onTap: () => _bearbeiten(f),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                              tooltip: 'Fangort',
                              icon: const Icon(Icons.place_outlined),
                              onPressed: () => _ort(f)),
                          IconButton(
                              tooltip: 'Löschen',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _loeschen(f)),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog zum Ändern eines Fangs; liefert die geänderten Felder oder null.
Future<Map<String, Object?>?> fangBearbeitenDialog(
    BuildContext context, Fang f) async {
  final laenge =
      TextEditingController(text: f.laengeCm?.toStringAsFixed(0) ?? '');
  final gewicht = TextEditingController(text: f.gewichtG?.toString() ?? '');
  final gewaesser = TextEditingController(text: f.gewaesser);
  final koeder = TextEditingController(text: f.koeder);
  final notiz = TextEditingController(text: f.notiz);
  var fisch = f.fischId;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setD) => AlertDialog(
        title: const Text('Fang bearbeiten'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: fische.any((x) => x.id == fisch) ? fisch : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Fischart'),
                items: [
                  for (final x in fische)
                    DropdownMenuItem(value: x.id, child: Text(x.name)),
                ],
                onChanged: (v) => setD(() => fisch = v ?? fisch),
              ),
              TextField(
                  controller: laenge,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Länge cm')),
              TextField(
                  controller: gewicht,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Gewicht g')),
              TextField(
                  controller: gewaesser,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Gewässer')),
              TextField(
                  controller: koeder,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Köder')),
              TextField(
                  controller: notiz,
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'Notiz')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Speichern')),
        ],
      ),
    ),
  );
  if (ok != true) return null;
  return {
    'fischId': fisch,
    'laengeCm': double.tryParse(laenge.text.replaceAll(',', '.')),
    'gewichtG': int.tryParse(gewicht.text),
    'gewaesser': gewaesser.text.trim(),
    'koeder': koeder.text.trim(),
    'notiz': notiz.text.trim(),
  };
}
