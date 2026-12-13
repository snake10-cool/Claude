import 'package:flutter/material.dart';

import '../services/fern_konfig.dart';

/// Admin: alle Schalter nach Version, Termine, Freigabe, eigene Schalter.
class FunktionenAdminScreen extends StatefulWidget {
  const FunktionenAdminScreen({super.key});

  @override
  State<FunktionenAdminScreen> createState() => _FunktionenAdminScreenState();
}

class _FunktionenAdminScreenState extends State<FunktionenAdminScreen> {
  bool _sendet = false;
  final _eigen = TextEditingController();

  @override
  void dispose() {
    _eigen.dispose();
    super.dispose();
  }

  Future<void> _tun(Future<void> Function() f, String ok) async {
    setState(() => _sendet = true);
    try {
      await f();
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
      if (mounted) setState(() => _sendet = false);
    }
  }

  List<String> _versionen(FernDaten d) => {
        '1.0', ...versionTermine.keys, ?d.freigabe,
        ...fernFunktionVersion.values, ...d.versionen.values,
        ...d.termine.keys,
      }.toList()
        ..sort(versionVergleich);

  String _datum(DateTime t) => '${t.day}.${t.month}.${t.year}';

  Widget _schalter(FernDaten d, String key, String name) {
    final versionen = _versionen(d);
    final zustand = d.aus.contains(key)
        ? 'von dir AUS'
        : d.ein.contains(key)
            ? 'von dir AN'
            : fernOptIn.contains(key)
                ? 'erst einschalten (Server)'
                : 'nach Version';
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(name),
      subtitle: Text('$key · $zustand'),
      leading: PopupMenuButton<String>(
        tooltip: 'Version ändern',
        enabled: !_sendet,
        icon: const Icon(Icons.more_vert),
        onSelected: (w) => _tun(
            () => w == '_auto'
                ? fernKonfig.funktionNachVersion(key)
                : fernKonfig.versionSetzen(key, w),
            w == '_auto' ? '$name: nach Version' : '$name → $w'),
        itemBuilder: (_) => [
          const PopupMenuItem(
              value: '_auto', child: Text('Schalter zurück: nach Version')),
          for (final v in versionen)
            PopupMenuItem(value: v, child: Text('In Version $v')),
        ],
      ),
      trailing: Switch(
        value: fernKonfig.an(key),
        onChanged: _sendet
            ? null
            : (an) => _tun(() => fernKonfig.funktionSetzen(key, an: an),
                '$name ${an ? 'an' : 'aus'}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Funktionen und Versionen')),
      body: ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) {
          final d = fernKonfig.daten;
          final versionen = _versionen(d);
          final eigene = {...d.aus, ...d.ein}
              .where((k) => !fernFunktionen.containsKey(k))
              .toList()
            ..sort();
          return AbsorbPointer(
            absorbing: _sendet,
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Text(
                  'Funktionen späterer Versionen sind aus, bis die Version '
                  'freigegeben ist – automatisch am Termin oder von Hand. '
                  'Der Schalter rechts überstimmt das einzeln. Gilt sofort '
                  'für alle, ohne App-Update.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Expanded(child: Text('Freigegeben bis Version')),
                    DropdownButton<String>(
                      value: d.freigabe ?? '1.0',
                      items: [
                        for (final v in versionen)
                          DropdownMenuItem(value: v, child: Text(v)),
                      ],
                      onChanged: (v) => v == null
                          ? null
                          : _tun(() => fernKonfig.freigabeSetzen(v),
                              'Freigegeben bis $v'),
                    ),
                  ],
                ),
                for (final v in versionen) ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            'Version $v',
                            ?versionNamen[v],
                          ].join(' – '),
                          style: text.titleMedium,
                        ),
                      ),
                      if (v != '1.0')
                        TextButton.icon(
                          icon: const Icon(Icons.event, size: 18),
                          label: Text(d.terminVon(v) == null
                              ? 'Termin'
                              : _datum(d.terminVon(v)!)),
                          onPressed: () async {
                            final t = await showDatePicker(
                              context: context,
                              initialDate: d.terminVon(v) ?? DateTime.now(),
                              firstDate: DateTime(2026),
                              lastDate: DateTime(2030),
                              helpText: 'Automatische Freigabe von $v',
                            );
                            if (t == null) return;
                            final s =
                                '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
                            await _tun(() => fernKonfig.terminSetzen(v, s),
                                '$v am ${_datum(t)}');
                          },
                        ),
                    ],
                  ),
                  Text(
                    versionVergleich(v, d.freigabe ?? '1.0') <= 0
                        ? 'freigegeben'
                        : (d.terminVon(v) != null &&
                                !DateTime.now().isBefore(d.terminVon(v)!))
                            ? 'freigegeben (Termin erreicht)'
                            : 'noch nicht freigegeben',
                    style: text.bodySmall,
                  ),
                  for (final f in fernFunktionen.entries)
                    if ((d.versionVon(f.key) ?? '1.0') == v)
                      _schalter(d, f.key, f.value),
                ],
                const Divider(height: 24),
                Text('Eigene Schalter', style: text.titleMedium),
                Text(
                  'Für Knöpfe, die im Code mit einer ID vorbereitet sind. '
                  'ID eingeben und an- oder ausschalten.',
                  style: text.bodySmall,
                ),
                for (final k in eigene) _schalter(d, k, k),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _eigen,
                        decoration: const InputDecoration(
                            hintText: 'ID, z. B. btn_teilen'),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final id = _eigen.text.trim();
                        if (!RegExp(r'^[a-z0-9_]{2,40}$').hasMatch(id)) return;
                        _eigen.clear();
                        _tun(() => fernKonfig.funktionSetzen(id, an: false),
                            '$id aus');
                      },
                      child: const Text('Aus'),
                    ),
                    TextButton(
                      onPressed: () {
                        final id = _eigen.text.trim();
                        if (!RegExp(r'^[a-z0-9_]{2,40}$').hasMatch(id)) return;
                        _eigen.clear();
                        _tun(() => fernKonfig.funktionSetzen(id, an: true),
                            '$id an');
                      },
                      child: const Text('An'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
