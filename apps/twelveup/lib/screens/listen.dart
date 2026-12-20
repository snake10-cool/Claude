import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../i18n/sprache.dart';
import '../konfig/werte.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/gemeinsam.dart';
import 'app_detail.dart';

const sprachNamen = {
  'de': 'Deutsch',
  'en': 'Englisch',
  'it': 'Italienisch',
  'fr': 'Französisch',
  'es': 'Spanisch',
  'pl': 'Polnisch',
  'nl': 'Niederländisch',
  'tr': 'Türkisch',
};

/// Schnelltest-Liste oder 16-Tage-Liste, mit Filtern und Random-Knopf.
class ListenScreen extends StatefulWidget {
  const ListenScreen({
    super.key,
    required this.schnell,
    this.eingebettet = false,
  });

  final bool schnell;

  /// Im Testen-Tab: ohne eigene App-Leiste.
  final bool eingebettet;

  @override
  State<ListenScreen> createState() => _ListenScreenState();
}

class _ListenScreenState extends State<ListenScreen> {
  Kategorie? _kategorie;
  String? _sprache;
  bool _bleibt = false;
  String _suche = '';

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final alle = widget.schnell ? d.schnellListe : d.sechzehnListe;
    final liste = alle.where((a) {
      if (_kategorie != null && a.kategorie != _kategorie) return false;
      if (_sprache != null && a.sprache != _sprache) return false;
      if (_bleibt && !a.bleibtInstalliert) return false;
      if (_suche.isNotEmpty &&
          !a.name.toLowerCase().contains(_suche.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    final sprachen = {for (final a in alle) a.sprache}.toList()..sort();
    return Scaffold(
      appBar: widget.eingebettet
          ? null
          : AppBar(
              title: Text(
                widget.schnell ? tr('Schnelltest') : tr('16-Tage-Liste'),
              ),
              actions: leistenAktionen(context),
            ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _zufall(context, d),
        icon: const Icon(Icons.casino_outlined),
        label: Text(tr('Zufall')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        children: [
          Text(
            widget.schnell
                ? tr(
                    'App installieren, {m} Minuten testen, wieder löschen: {p} Punkte.',
                    {
                      'm': Werte.schnelltestMinuten,
                      'p': Werte.schnelltestPunkte,
                    },
                  )
                : tr(
                    'Fest eintragen und 16 Tage jeden Tag testen: {p} Punkte pro Tag plus Bonus.',
                    {'p': Werte.sechzehnPunkteProTag},
                  ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(height: 10),
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: tr('App suchen'),
              isDense: true,
            ),
            onChanged: (s) => setState(() => _suche = s),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: Text(tr('Bleibt installiert')),
                  selected: _bleibt,
                  onSelected: (v) => setState(() => _bleibt = v),
                ),
                const SizedBox(width: 6),
                _Auswahl<String>(
                  label: _sprache == null
                      ? tr('Sprache')
                      : tr(sprachNamen[_sprache] ?? _sprache!),
                  aktiv: _sprache != null,
                  optionen: {
                    for (final s in sprachen) s: tr(sprachNamen[s] ?? s),
                  },
                  onWahl: (s) => setState(() => _sprache = s),
                ),
                const SizedBox(width: 6),
                _Auswahl<Kategorie>(
                  label: _kategorie == null
                      ? tr('Kategorie')
                      : tr(_kategorie!.titel),
                  aktiv: _kategorie != null,
                  optionen: {for (final k in Kategorie.values) k: tr(k.titel)},
                  onWahl: (k) => setState(() => _kategorie = k),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          if (liste.isEmpty) Leer(tr('Gerade keine passenden Apps.')),
          for (final a in liste) _AppZeile(a, schnell: widget.schnell),
        ],
      ),
    );
  }

  void _zufall(BuildContext context, Daten d) {
    final a = d.zufallsApp(schnell: widget.schnell);
    if (a == null) {
      hinweis(context, tr('Gerade keine App frei.'));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AppDetailScreen(appId: a.id)),
    );
  }
}

class _Auswahl<T> extends StatelessWidget {
  const _Auswahl({
    required this.label,
    required this.aktiv,
    required this.optionen,
    required this.onWahl,
  });

  final String label;
  final bool aktiv;
  final Map<T, String> optionen;
  final void Function(T?) onWahl;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: aktiv,
    onSelected: (_) async {
      final r = await showModalBottomSheet<(T?,)>(
        context: context,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(tr('Alle')),
                onTap: () => Navigator.pop(context, (null,)),
              ),
              for (final e in optionen.entries)
                ListTile(
                  title: Text(e.value),
                  onTap: () => Navigator.pop(context, (e.key,)),
                ),
            ],
          ),
        ),
      );
      if (r != null) onWahl(r.$1);
    },
  );
}

class _AppZeile extends StatelessWidget {
  const _AppZeile(this.a, {required this.schnell});

  final AppEintrag a;
  final bool schnell;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final pro = d.profile[a.besitzerId]?.pro ?? false;
    final info = schnell
        ? tr('{n} Schnelltests', {'n': a.schnellTests})
        : tr('{n} von 16 Testern', {'n': a.sechzehnTester.length});
    final erledigt = schnell
        ? d.schnellErledigt.contains(a.id)
        : a.sechzehnTester.contains(Daten.ichId);
    return Card(
      child: ListTile(
        leading: AppSymbol(a),
        title: Row(
          children: [
            Flexible(child: Text(a.name, overflow: TextOverflow.ellipsis)),
            if (pro) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.workspace_premium,
                size: 16,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${tr(a.kategorie.titel)} · ${tr(sprachNamen[a.sprache] ?? a.sprache)} · $info',
        ),
        trailing: erledigt
            ? Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
              )
            : const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => AppDetailScreen(appId: a.id)),
        ),
      ),
    );
  }
}
