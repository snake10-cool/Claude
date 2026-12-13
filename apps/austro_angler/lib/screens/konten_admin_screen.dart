import 'package:flutter/material.dart';

import '../data/fische.dart';
import '../models/fang.dart';
import '../services/fang_dienst.dart';
import '../services/konto_admin.dart';

/// Admin: alle Konten suchen, sperren, Premium, Fänge, Name, löschen.
class KontenAdminScreen extends StatefulWidget {
  const KontenAdminScreen({super.key});

  @override
  State<KontenAdminScreen> createState() => _KontenAdminScreenState();
}

class _KontenAdminScreenState extends State<KontenAdminScreen> {
  late Future<List<KontoInfo>> _konten = kontoAdmin.liste();
  String _suche = '';
  bool _nurGesperrte = false;

  void _neuLaden() => setState(() => _konten = kontoAdmin.liste());

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konten verwalten'),
        actions: [
          IconButton(
              tooltip: 'Neu laden',
              onPressed: _neuLaden,
              icon: const Icon(Icons.refresh)),
        ],
      ),
      body: StreamBuilder<Map<String, String>>(
        stream: kontoAdmin.gesperrte(),
        builder: (context, gs) {
          final gesperrt = gs.data ?? const <String, String>{};
          return FutureBuilder<List<KontoInfo>>(
            future: _konten,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('Fehler: ${snap.error}'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final liste = snap.data!
                  .where((k) => k.passt(_suche))
                  .where((k) => !_nurGesperrte || gesperrt.containsKey(k.uid))
                  .toList();
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (!kontoAdmin.mitFunktion)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'E-Mail-Adressen, letzte Anmeldung und „Konto löschen“ '
                          'kommen, sobald die Cloud Function „kontoAdmin“ '
                          'hochgeladen ist (functions/README.md).',
                          style: text.bodySmall,
                        ),
                      ),
                    ),
                  TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Name, E-Mail, Verein oder UID',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => setState(() => _suche = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${liste.length} von ${snap.data!.length} Konten · '
                            '${gesperrt.length} gesperrt',
                            style: text.bodySmall),
                      ),
                      FilterChip(
                        label: const Text('Nur gesperrte'),
                        selected: _nurGesperrte,
                        onSelected: (v) => setState(() => _nurGesperrte = v),
                      ),
                    ],
                  ),
                  for (final k in liste)
                    Card(
                      child: ListTile(
                        leading: Icon(gesperrt.containsKey(k.uid)
                            ? Icons.block
                            : Icons.account_circle_outlined),
                        title: Text(k.name.isEmpty ? '(ohne Namen)' : '@${k.name}'),
                        subtitle: Text([
                          if (k.email != null) k.email!,
                          if (k.erstellt != null) 'seit ${_datum(k.erstellt!)}',
                          if (gesperrt.containsKey(k.uid)) 'GESPERRT',
                        ].join(' · ')),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          final geaendert = await Navigator.of(context).push<bool>(
                              MaterialPageRoute(
                                  builder: (_) => _KontoDetail(k)));
                          if (geaendert == true) _neuLaden();
                        },
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

String _datum(DateTime d) => '${d.day}.${d.month}.${d.year}';

class _KontoDetail extends StatefulWidget {
  const _KontoDetail(this.konto);
  final KontoInfo konto;

  @override
  State<_KontoDetail> createState() => _KontoDetailState();
}

class _KontoDetailState extends State<_KontoDetail> {
  late final _anzahl = kontoAdmin.anzahlFaenge(widget.konto.uid);
  late Future<List<Fang>> _faenge =
      fangDienst.faengeVon(widget.konto.uid, max: 100);
  late String _name = widget.konto.name;
  bool _arbeitet = false;
  bool _geaendert = false;

  KontoInfo get k => widget.konto;

  Future<void> _tun(Future<void> Function() f, String ok) async {
    setState(() => _arbeitet = true);
    try {
      await f();
      _geaendert = true;
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ok)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Fehler: $e')));
      }
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  Future<bool> _sicher(String frage, {String ja = 'Ja'}) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(frage),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Abbrechen')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true), child: Text(ja)),
          ],
        ),
      ) ??
      false;

  Future<void> _sperren(bool istGesperrt) async {
    if (istGesperrt) {
      return _tun(() => kontoAdmin.sperren(k.uid, an: false), 'Entsperrt');
    }
    final grund = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Konto sperren?'),
        content: TextField(
          controller: grund,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Grund (nur für dich)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Sperren')),
        ],
      ),
    );
    if (ok == true) {
      await _tun(() => kontoAdmin.sperren(k.uid, an: true, grund: grund.text),
          'Gesperrt – kann nichts mehr posten oder kommentieren');
    }
  }

  Future<void> _fangBearbeiten(Fang f) async {
    final laenge = TextEditingController(
        text: f.laengeCm == null ? '' : f.laengeCm!.toStringAsFixed(0));
    final gewicht =
        TextEditingController(text: f.gewichtG?.toString() ?? '');
    final gewaesser = TextEditingController(text: f.gewaesser);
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
                  initialValue:
                      fische.any((x) => x.id == fisch) ? fisch : null,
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
    if (ok != true) return;
    final l = double.tryParse(laenge.text.replaceAll(',', '.'));
    final g = int.tryParse(gewicht.text);
    await _tun(
        () => kontoAdmin.fangAendern(f.id, {
              'fischId': fisch,
              'laengeCm': l,
              'gewichtG': g,
              'gewaesser': gewaesser.text.trim(),
              'notiz': notiz.text.trim(),
            }),
        'Fang geändert');
    setState(() => _faenge = fangDienst.faengeVon(k.uid, max: 100));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) Navigator.of(context).pop(_geaendert);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_name.isEmpty ? 'Konto' : '@$_name')),
        body: StreamBuilder<Map<String, String>>(
          stream: kontoAdmin.gesperrte(),
          builder: (context, gs) {
            final grund = gs.data?[k.uid];
            final istGesperrt = grund != null;
            return AbsorbPointer(
              absorbing: _arbeitet,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('@$_name', style: text.titleLarge),
                          if (k.email != null) SelectableText(k.email!),
                          if (k.verein.isNotEmpty) Text('Verein: ${k.verein}'),
                          if (k.erstellt != null)
                            Text('Dabei seit ${_datum(k.erstellt!)}'),
                          if (k.letzteAnmeldung != null)
                            Text('Zuletzt angemeldet ${_datum(k.letzteAnmeldung!)}'),
                          FutureBuilder<int>(
                            future: _anzahl,
                            builder: (_, a) =>
                                Text('Öffentliche Fänge: ${a.data ?? '…'}'),
                          ),
                          SelectableText('UID: ${k.uid}', style: text.bodySmall),
                          if (istGesperrt)
                            Text(
                                'GESPERRT${grund.isEmpty ? '' : ' – $grund'}',
                                style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                    fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  if (_arbeitet) const LinearProgressIndicator(),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(istGesperrt ? Icons.lock_open : Icons.block),
                          title: Text(istGesperrt ? 'Entsperren' : 'Sperren'),
                          subtitle: const Text(
                              'Gesperrt: kein Posten, keine Kommentare'),
                          onTap: () => _sperren(istGesperrt),
                        ),
                        ListTile(
                          leading: const Icon(Icons.badge_outlined),
                          title: const Text('Name zurücksetzen'),
                          subtitle: const Text('Bei anstößigem Namen'),
                          onTap: () async {
                            if (!await _sicher(
                                '@$_name auf einen neutralen Namen zurücksetzen?')) {
                              return;
                            }
                            await _tun(() async {
                              final neu =
                                  await kontoAdmin.nameZuruecksetzen(k.uid, _name);
                              setState(() => _name = neu);
                            }, 'Name zurückgesetzt');
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.star_outline),
                          title: const Text('Premium'),
                          trailing: PopupMenuButton<int>(
                            onSelected: (t) => _tun(
                                () => t < 0
                                    ? fangDienst.premiumWiderrufen(k.uid)
                                    : fangDienst.premiumSchenken(k.uid,
                                        tage: t == 0 ? null : t,
                                        grund: 'Admin'),
                                t < 0 ? 'Premium widerrufen' : 'Premium vergeben'),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 31, child: Text('1 Monat')),
                              PopupMenuItem(value: 365, child: Text('1 Jahr')),
                              PopupMenuItem(value: 0, child: Text('Lebenslang')),
                              PopupMenuItem(value: -1, child: Text('Widerrufen')),
                            ],
                          ),
                        ),
                        ListTile(
                          leading: Icon(Icons.delete_forever,
                              color: Theme.of(context).colorScheme.error),
                          title: const Text('Konto löschen'),
                          subtitle: Text(kontoAdmin.mitFunktion
                              ? 'Konto, Profil, Fänge und Fotos – endgültig'
                              : 'Braucht die Cloud Function „kontoAdmin“'),
                          enabled: kontoAdmin.mitFunktion,
                          onTap: () async {
                            if (!await _sicher(
                                '@$_name mit ALLEN Daten endgültig löschen? '
                                'Das kann nicht rückgängig gemacht werden.',
                                ja: 'Endgültig löschen')) {
                              return;
                            }
                            await _tun(() => kontoAdmin.loeschen(k.uid),
                                'Konto gelöscht');
                            if (mounted) Navigator.of(this.context).pop(true);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Fänge', style: text.titleMedium),
                  FutureBuilder<List<Fang>>(
                    future: _faenge,
                    builder: (context, s) {
                      if (!s.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (s.data!.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Keine öffentlichen Fänge.'),
                        );
                      }
                      return Column(
                        children: [
                          for (final f in s.data!)
                            Card(
                              child: ListTile(
                                title: Text([
                                  fischById(f.fischId)?.name.split(' (').first ??
                                      f.fischId,
                                  if (f.laengeCm != null)
                                    '${f.laengeCm!.toStringAsFixed(0)} cm',
                                ].join(' · ')),
                                subtitle: Text(
                                    '${_datum(f.datum)} · ${f.gewaesser}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Bearbeiten',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _fangBearbeiten(f),
                                    ),
                                    IconButton(
                                      tooltip: 'Löschen',
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () async {
                                        if (!await _sicher('Diesen Fang löschen?')) {
                                          return;
                                        }
                                        await _tun(() => fangDienst.loeschen(f),
                                            'Fang gelöscht');
                                        setState(() => _faenge = fangDienst
                                            .faengeVon(k.uid, max: 100));
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
