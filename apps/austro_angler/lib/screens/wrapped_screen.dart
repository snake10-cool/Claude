import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/bilder.dart';
import '../data/fische.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import '../models/bundesland.dart';
import '../models/fang.dart';
import '../services/angel_wrapped.dart';
import '../services/fang_dienst.dart';
import '../services/fern_konfig.dart';
import '../services/wettfischen.dart' show gewichtText;
import 'widgets.dart';

const _monate = ['Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli',
  'August', 'September', 'Oktober', 'November', 'Dezember'];

const _staaten = {
  'AT': 'Österreich',
  'DE': 'Deutschland',
  'IT': 'Italien',
  'SI': 'Slowenien',
  'CZ': 'Tschechien',
  'HR': 'Kroatien',
};

String _flagge(String staat) =>
    Bundesland.values.firstWhere((b) => b.staat == staat).flagge;

String _fischName(String id) =>
    (fischById(id)?.name ?? id).split(' (').first;

/// Kräftige Farben für die Story-Seiten (oben → unten).
const _farben = <List<Color>>[
  [Color(0xFF1B0F4D), Color(0xFF6A1B9A)],
  [Color(0xFFFF5722), Color(0xFFFFB300)],
  [Color(0xFF00695C), Color(0xFF26C6DA)],
  [Color(0xFF1A237E), Color(0xFFE91E63)],
  [Color(0xFF004D40), Color(0xFF00E676)],
  [Color(0xFFB71C1C), Color(0xFFFF9800)],
  [Color(0xFF311B92), Color(0xFF00B0FF)],
  [Color(0xFF263238), Color(0xFFFFD54F)],
  [Color(0xFF880E4F), Color(0xFF7C4DFF)],
  [Color(0xFF0D47A1), Color(0xFF1DE9B6)],
];

/// Karte auf „Heute“: nur vom 1. Dezember bis 31. Jänner.
class WrappedKarte extends StatelessWidget {
  const WrappedKarte({super.key, this.jetzt});

  /// Für Tests; sonst jetzt.
  final DateTime? jetzt;

  @override
  Widget build(BuildContext context) {
    final heute = jetzt ?? DateTime.now();
    if (!funktionAn('wrapped') || !wrappedSaison(heute)) {
      return const SizedBox.shrink();
    }
    final jahr = wrappedStandardJahr(heute);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => WrappedScreen(jahr: jahr))),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: _farben[0]),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text('🎁', style: TextStyle(fontSize: 36)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trx('Dein Angel-Wrapped {}', [jahr]),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                    const T('Dein Angeljahr in Zahlen – jetzt ansehen!',
                        style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

/// Angel-Wrapped: Jahresrückblick als Story zum Durchwischen.
class WrappedScreen extends StatefulWidget {
  const WrappedScreen({super.key, this.jahr, this.faenge});

  final int? jahr;

  /// Für Tests; sonst die eigenen Fänge.
  final List<Fang>? faenge;

  @override
  State<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends State<WrappedScreen> {
  Future<List<Fang>>? _faenge;
  late int _jahr = widget.jahr ?? wrappedStandardJahr(DateTime.now());
  final _seiten = PageController();
  int _seite = 0;

  @override
  void dispose() {
    _seiten.dispose();
    super.dispose();
  }

  void _jahrWaehlen(int j) {
    setState(() {
      _jahr = j;
      _seite = 0;
    });
    if (_seiten.hasClients) _seiten.jumpToPage(0);
  }

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('wrapped')) return const FunktionAusSeite('Angel-Wrapped');
    final konto = KontoScope.of(context);
    _faenge ??= widget.faenge != null
        ? Future.value(widget.faenge)
        : konto?.uid == null
            ? Future.value(SpeicherScope.of(context).faenge)
            : fangDienst.meineFaenge(konto!.uid!).first;
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<List<Fang>>(
        future: _faenge,
        builder: (context, snap) {
          if (snap.hasError) {
            return const _Leer('Laden fehlgeschlagen.');
          }
          final alle = snap.data;
          if (alle == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final w = angelWrapped(alle, _jahr);
          final jahre = wrappedJahre(alle, wrappedStandardJahr(DateTime.now()));
          final seiten = w.genug
              ? _seitenFuer(w)
              : [
                  _Leer(trx(
                      'Für dein Angel-Wrapped {} brauchst du mindestens {} '
                      'Fänge. Bisher: {}. Petri Heil – trag deine Fänge ein!',
                      [_jahr, wrappedMindestFaenge, w.faenge])),
                ];
          return Stack(
            children: [
              PageView(
                controller: _seiten,
                onPageChanged: (i) => setState(() => _seite = i),
                children: seiten,
              ),
              SafeArea(
                child: Column(
                  children: [
                    _Fortschritt(anzahl: seiten.length, aktiv: _seite),
                    Row(
                      children: [
                        const SizedBox(width: 12),
                        DropdownButton<int>(
                          value: _jahr,
                          dropdownColor: Colors.black87,
                          underline: const SizedBox.shrink(),
                          iconEnabledColor: Colors.white,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16),
                          items: [
                            for (final j in jahre)
                              DropdownMenuItem(value: j, child: Text('$j')),
                          ],
                          onChanged: (j) {
                            if (j != null) _jahrWaehlen(j);
                          },
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: tr('Schließen'),
                          color: Colors.white,
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _seitenFuer(AngelWrapped w) {
    var n = 0;
    List<Color> farbe() => _farben[n++ % _farben.length];
    final top = w.topArt;
    final g = w.groesster;
    return [
      _Seite(
        farben: farbe(),
        oben: '🎣',
        titel: trx('Dein Angeljahr {}', [w.jahr]),
        text: 'Wisch dich durch dein Jahr am Wasser!',
      ),
      _Seite(
        farben: farbe(),
        zahl: w.faenge,
        titel: 'Fänge',
        text: trx('So oft hieß es {} Petri Heil!', [w.jahr]),
      ),
      if (top != null)
        _Seite(
          farben: farbe(),
          bild: fischBilder[top.wert]?.pfad,
          titel: trx('Du bist ein {}-Typ', [_fischName(top.wert)]),
          text: trx('{}× gefangen – von {} Arten insgesamt.',
              [top.anzahl, w.arten]),
        ),
      if (g != null)
        _GroessterSeite(g, farbe()),
      if (w.gewaesser case final gw?)
        _Seite(
          farben: farbe(),
          oben: '🌊',
          titel: gw.wert,
          text: trx('Dein Lieblingsgewässer – {} Fänge.', [gw.anzahl]),
        ),
      if (w.besterMonat case final m?)
        _Seite(
          farben: farbe(),
          oben: '📅',
          titel: tr(_monate[m.monat - 1]),
          text: trx('Dein bester Monat mit {} Fängen.', [m.anzahl]),
        ),
      if (w.koeder case final k?)
        _Seite(
          farben: farbe(),
          oben: '🪝',
          titel: k.wert,
          text: trx('Dein Lieblingsköder – {}× erfolgreich.', [k.anzahl]),
        ),
      _Seite(
        farben: farbe(),
        zahl: w.angeltage,
        titel: 'Angeltage',
        text: w.zurueckgesetzt > 0
            ? trx('Tage mit Fang. Und {} Fische schonend zurückgesetzt 🤝',
                [w.zurueckgesetzt])
            : 'Tage mit mindestens einem Fang.',
      ),
      if (w.laender.isNotEmpty)
        _Seite(
          farben: farbe(),
          oben: w.laender.map(_flagge).join(' '),
          titel: w.laender.length == 1
              ? tr(_staaten[w.laender.first] ?? w.laender.first)
              : trx('{} Länder', [w.laender.length]),
          text: w.laender.length == 1
              ? 'Hier hast du dieses Jahr gefangen.'
              : w.laender.map((s) => tr(_staaten[s] ?? s)).join(' · '),
        ),
      _ZusammenfassungSeite(w),
    ];
  }
}

/// Balken oben wie bei Stories.
class _Fortschritt extends StatelessWidget {
  const _Fortschritt({required this.anzahl, required this.aktiv});

  final int anzahl;
  final int aktiv;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Row(
          children: [
            for (var i = 0; i < anzahl; i++)
              Expanded(
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: i <= aktiv ? Colors.white : Colors.white30,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _Hintergrund extends StatelessWidget {
  const _Hintergrund({required this.farben, required this.child});

  final List<Color> farben;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: farben,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 72, 28, 40),
            child: child,
          ),
        ),
      );
}

/// Kleine Einblend-Animation (Hochskalieren und Einblenden).
class _Auftritt extends StatelessWidget {
  const _Auftritt({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutBack,
        builder: (context, t, kind) => Opacity(
          opacity: t.clamp(0, 1),
          child: Transform.scale(scale: 0.6 + 0.4 * t, child: kind),
        ),
        child: child,
      );
}

class _Seite extends StatelessWidget {
  const _Seite({
    required this.farben,
    required this.titel,
    required this.text,
    this.oben,
    this.zahl,
    this.bild,
  });

  final List<Color> farben;
  final String titel;
  final String text;
  final String? oben;
  final int? zahl;
  final String? bild;

  @override
  Widget build(BuildContext context) {
    return _Hintergrund(
      farben: farben,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bild != null)
            _Auftritt(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  color: Colors.white,
                  height: 180,
                  width: double.infinity,
                  child: Image.asset(bild!, fit: BoxFit.contain),
                ),
              ),
            ),
          if (oben != null)
            _Auftritt(
              child: Text(oben!, style: const TextStyle(fontSize: 72)),
            ),
          if (zahl != null)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: zahl!.toDouble()),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => FittedBox(
                child: Text('${v.round()}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 140,
                        height: 1,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          const SizedBox(height: 16),
          T(titel,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  height: 1.1,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          T(text,
              style: const TextStyle(color: Colors.white70, fontSize: 20)),
        ],
      ),
    );
  }
}

class _GroessterSeite extends StatefulWidget {
  const _GroessterSeite(this.fang, this.farben);

  final Fang fang;
  final List<Color> farben;

  @override
  State<_GroessterSeite> createState() => _GroessterSeiteState();
}

class _GroessterSeiteState extends State<_GroessterSeite> {
  late final Future<Uint8List?> _foto = widget.fang.hatFoto
      ? fangDienst.foto(widget.fang.id).catchError((Object _) => null)
      : Future<Uint8List?>.value(null);

  @override
  Widget build(BuildContext context) {
    final f = widget.fang;
    final ersatz = fischBilder[f.fischId]?.pfad;
    final masse = [
      if (f.laengeCm != null) '${f.laengeCm!.toStringAsFixed(0)} cm',
      if (f.gewichtG != null) gewichtText(f.gewichtG!),
    ].join(' · ');
    return _Hintergrund(
      farben: widget.farben,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const T('Dein größter Fang',
              style: TextStyle(color: Colors.white70, fontSize: 22)),
          const SizedBox(height: 12),
          _Auftritt(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: Colors.white,
                height: 240,
                width: double.infinity,
                child: FutureBuilder<Uint8List?>(
                  future: _foto,
                  builder: (context, snap) => snap.data != null
                      ? Image.memory(snap.data!, fit: BoxFit.cover)
                      : ersatz != null
                          ? Image.asset(ersatz, fit: BoxFit.contain)
                          : const Icon(Icons.set_meal, size: 80),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(masse,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 56,
                  height: 1,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(
              [
                _fischName(f.fischId),
                if (f.gewaesser.isNotEmpty) f.gewaesser,
                '${f.datum.day}.${f.datum.month}.',
              ].join(' · '),
              style: const TextStyle(color: Colors.white70, fontSize: 20)),
        ],
      ),
    );
  }
}

class _ZusammenfassungSeite extends StatefulWidget {
  const _ZusammenfassungSeite(this.w);

  final AngelWrapped w;

  @override
  State<_ZusammenfassungSeite> createState() => _ZusammenfassungSeiteState();
}

class _ZusammenfassungSeiteState extends State<_ZusammenfassungSeite> {
  final _schluessel = GlobalKey();
  bool _teilt = false;

  Future<void> _teilen() async {
    setState(() => _teilt = true);
    try {
      await bildTeilen(_schluessel, 'angel_wrapped_${widget.w.jahr}',
          trx('Mein Angel-Wrapped {} 🎣 – mit Austro Angler', [widget.w.jahr]));
    } catch (e) {
      if (mounted) meldung(context, trx('Teilen fehlgeschlagen: {}', [e]));
    } finally {
      if (mounted) setState(() => _teilt = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final name = KontoScope.of(context)?.name;
    return ColoredBox(
      color: Colors.black,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 72, 20, 24),
            child: Column(
              children: [
                RepaintBoundary(
                  key: _schluessel,
                  child: _Zusammenfassung(w, name: name),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _teilt ? null : _teilen,
                  icon: const Icon(Icons.share),
                  label: const T('Als Bild teilen'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Die Karte zum Teilen.
class _Zusammenfassung extends StatelessWidget {
  const _Zusammenfassung(this.w, {this.name});

  final AngelWrapped w;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final g = w.groesster;
    final zeilen = <(String, String)>[
      (tr('Fänge'), '${w.faenge}'),
      (tr('Angeltage'), '${w.angeltage}'),
      if (w.topArt case final t?) (tr('Top-Fisch'), _fischName(t.wert)),
      if (g != null)
        (
          tr('Größter Fang'),
          g.laengeCm != null
              ? '${_fischName(g.fischId)} ${g.laengeCm!.toStringAsFixed(0)} cm'
              : '${_fischName(g.fischId)} ${gewichtText(g.gewichtG!)}'
        ),
      if (w.gewaesser case final gw?) (tr('Lieblingsgewässer'), gw.wert),
      if (w.besterMonat case final m?)
        (tr('Bester Monat'), tr(_monate[m.monat - 1])),
      if (w.koeder case final k?) (tr('Lieblingsköder'), k.wert),
      if (w.laender.isNotEmpty)
        (tr('Länder'), w.laender.map(_flagge).join(' ')),
    ];
    return Container(
      width: 340,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6A1B9A), Color(0xFFE91E63), Color(0xFFFF9800)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(trx('ANGEL-WRAPPED {}', [w.jahr]),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w900)),
          if (name != null && name!.isNotEmpty)
            Text(at(name!),
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
          if (w.topArt case final t?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(trx('Du bist ein {}-Typ', [_fischName(t.wert)]),
                  style: const TextStyle(
                      color: Color(0xFFFFEB3B),
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
            ),
          const SizedBox(height: 14),
          for (final (k, v) in zeilen)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(k,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14)),
                  ),
                  Expanded(
                    child: Text(v,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          const MarkenFuss(),
        ],
      ),
    );
  }
}

class _Leer extends StatelessWidget {
  const _Leer(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => _Hintergrund(
        farben: _farben[7],
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🎣', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 16),
            const T('Noch zu wenig Fänge',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Text(text,
                style: const TextStyle(color: Colors.white70, fontSize: 18)),
          ],
        ),
      );
}
