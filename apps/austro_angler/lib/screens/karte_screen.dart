import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../models/gewaesser.dart';
import '../services/alle_gewaesser.dart';
import '../services/karten_gruppen.dart';
import 'gewaesser_screen.dart';
import '../services/fern_konfig.dart';
import 'widgets.dart';
import '../i18n/sprache.dart';

/// Öffnet einen Punkt in der Google-Maps-App (dort auch mit Route).
Future<void> inGoogleMapsOeffnen(double lat, double lon) => launchUrl(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '$lat,$lon',
      }),
      mode: LaunchMode.externalApplication,
    );

/// Google-Karte mit den Gewässern im sichtbaren Ausschnitt.
class KarteScreen extends StatefulWidget {
  const KarteScreen({super.key});

  @override
  State<KarteScreen> createState() => _KarteScreenState();
}

class _KarteScreenState extends State<KarteScreen> {
  static const _braunau = LatLng(48.258, 13.040);

  GoogleMapController? _karte;
  Set<Marker> _punkte = const {};
  double _zoom = 11;

  /// Zählt die Durchläufe: Nur der neueste darf die Karte ändern.
  int _lauf = 0;

  /// Fertige Kreis-Bilder je Zahl und Farbe.
  static final _kreise = <(String, bool, double), Future<BitmapDescriptor>>{};

  /// Sichtbare Gruppen (Filter-Knöpfe).
  final _zeigen = <_Art>{..._Art.values};

  /// Per Suche gewähltes Gewässer – wird immer gezeigt.
  Gewaesser? _gewaehlt;

  static _Art _art(Gewaesser g) => !g.ausOsm
      ? _Art.geprueft
      : g.typ.fliesst
          ? _Art.fluss
          : _Art.see;

  @override
  void initState() {
    super.initState();
    alleGewaesser.laden();
    alleGewaesser.addListener(_neuZeichnen);
  }

  @override
  void dispose() {
    alleGewaesser.removeListener(_neuZeichnen);
    _karte?.dispose();
    super.dispose();
  }

  void _neuZeichnen() => _punkteFuerAusschnitt();

  Future<void> _punkteFuerAusschnitt() async {
    final karte = _karte;
    if (karte == null || !mounted) return;
    final lauf = ++_lauf;
    final dichte = MediaQuery.devicePixelRatioOf(context);
    final b = await karte.getVisibleRegion();
    if (!mounted || lauf != _lauf) return;
    final gewaehlt = _gewaehlt;
    final gruppen = kartenGruppen(
      alleGewaesser.liste
          .where((g) => _zeigen.contains(_art(g)) && g.id != gewaehlt?.id),
      ort: (g) => (g.position.latitude, g.position.longitude),
      zoom: _zoom,
      sued: b.southwest.latitude,
      west: b.southwest.longitude,
      nord: b.northeast.latitude,
      ost: b.northeast.longitude,
    );
    final punkte = {
      for (final x in gruppen)
        x.einzeln ? _pin(x.punkte.first) : await _kreis(x, dichte),
      if (gewaehlt != null) _pin(gewaehlt),
    };
    if (!mounted || lauf != _lauf) return;
    // Gleiche Punkte wie vorher: nichts neu zeichnen.
    final vorher = {for (final m in _punkte) (m.markerId, m.position)};
    if (vorher.length == punkte.length &&
        punkte.every((m) => vorher.contains((m.markerId, m.position)))) {
      return;
    }
    setState(() => _punkte = punkte);
  }

  Marker _pin(Gewaesser g) => Marker(
        markerId: MarkerId(g.id),
        position: LatLng(g.position.latitude, g.position.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(_art(g).farbton),
        infoWindow: InfoWindow(
          title: g.ausOsm ? g.anzeigeName : '✅ ${g.anzeigeName}',
          snippet: [
            g.typ.name,
            if (g.bezirk.isNotEmpty) trx('Bezirk {}', [g.bezirk]),
            'Antippen für Details',
          ].join(' · '),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => GewaesserDetail(g))),
        ),
      );

  /// Kreis mit Anzahl; Antippen zoomt hinein. Grün, wenn geprüfte dabei sind.
  Future<Marker> _kreis(KartenGruppe<Gewaesser> x, double dichte) async {
    final n = x.punkte.length;
    final text = n < 1000 ? '$n' : '${n ~/ 1000}k+';
    final geprueft = x.punkte.any((g) => !g.ausOsm);
    final ziel = LatLng(x.lat, x.lon);
    return Marker(
      markerId: MarkerId('${x.id}${geprueft ? 'p' : ''}'),
      position: ziel,
      anchor: const Offset(0.5, 0.5),
      consumeTapEvents: true,
      icon: await _kreise.putIfAbsent((text, geprueft, dichte),
          () => _kreisBild(text, geprueft, dichte)),
      onTap: () => _karte?.animateCamera(CameraUpdate.newLatLngZoom(
          ziel, (_zoom + 2).clamp(0, zoomOhneGruppen.toDouble()))),
    );
  }

  static Future<BitmapDescriptor> _kreisBild(
      String text, bool geprueft, double dichte) async {
    const groesse = 44.0;
    const mitte = Offset(groesse / 2, groesse / 2);
    final rekorder = ui.PictureRecorder();
    final farbe =
        geprueft ? const Color(0xFF2E7D32) : const Color(0xFF1565C0);
    final maler = Canvas(rekorder)
      ..scale(dichte)
      ..drawCircle(mitte, 21, Paint()..color = farbe.withValues(alpha: 0.35))
      ..drawCircle(mitte, 17, Paint()..color = Colors.white)
      ..drawCircle(mitte, 15.5, Paint()..color = farbe);
    final schrift = TextPainter(
      text: TextSpan(
          text: text,
          style: const TextStyle(
              color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    schrift.paint(
        maler, mitte - Offset(schrift.width / 2, schrift.height / 2));
    final px = (groesse * dichte).ceil();
    final bild = await rekorder.endRecording().toImage(px, px);
    final png = await bild.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(png!.buffer.asUint8List(),
        imagePixelRatio: dichte);
  }

  /// Gewässer aus der Suche anfliegen und seine Sprechblase zeigen.
  Future<void> _hinfliegen(Gewaesser g) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _gewaehlt = g;
      _zeigen.add(_art(g));
    });
    final karte = _karte;
    if (karte == null) return;
    await karte.animateCamera(CameraUpdate.newLatLngZoom(
        LatLng(g.position.latitude, g.position.longitude), 13));
    await _punkteFuerAusschnitt();
    try {
      await karte.showMarkerInfoWindow(MarkerId(g.id));
    } catch (_) {}
  }

  /// Passende Gewässer für die Suche: Namensanfang zuerst, geprüfte und
  /// große vor kleinen.
  static Iterable<Gewaesser> _treffer(String text) {
    final t = text.trim().toLowerCase();
    if (t.length < 2) return const [];
    final liste = alleGewaesser.liste
        .where((g) => g.anzeigeName.toLowerCase().contains(t))
        .toList()
      ..sort((a, b) {
        final aa = a.anzeigeName.toLowerCase().startsWith(t);
        final bb = b.anzeigeName.toLowerCase().startsWith(t);
        if (aa != bb) return aa ? -1 : 1;
        if (a.ausOsm != b.ausOsm) return a.ausOsm ? 1 : -1;
        return (b.groesse ?? 0).compareTo(a.groesse ?? 0);
      });
    return liste.take(8);
  }

  LatLng _start(BuildContext context) {
    final s = SpeicherScope.of(context);
    return s.heimatLat == null || s.heimatLon == null
        ? _braunau
        : LatLng(s.heimatLat!, s.heimatLon!);
  }

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('karte')) {
      return Scaffold(
          appBar: AppBar(title: const T('Karte')),
          body: const FunktionAus('Die Karte'));
    }
    // Die Google-Karte gibt es nur in der Handy-App.
    // (In Tests gibt es keine echte Karte.)
    final handy = !kIsWeb &&
        !Platform.environment.containsKey('FLUTTER_TEST') &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return Scaffold(
      appBar: AppBar(title: const T('Karte')),
      body: !handy
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: T('Die Karte gibt es in der Handy-App.',
                    textAlign: TextAlign.center),
              ),
            )
          : Stack(
              children: [
                GoogleMap(
                  initialCameraPosition:
                      CameraPosition(target: _start(context), zoom: 11),
                  markers: _punkte,
                  mapToolbarEnabled: false,
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  onMapCreated: (c) {
                    _karte = c;
                    _punkteFuerAusschnitt();
                  },
                  onCameraMove: (c) => _zoom = c.zoom,
                  onCameraIdle: _punkteFuerAusschnitt,
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Suche(treffer: _treffer, gewaehlt: _hinfliegen),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final a in _Art.values)
                            FilterChip(
                              avatar: CircleAvatar(
                                  radius: 6, backgroundColor: a.farbe),
                              label: T(a.name),
                              selected: _zeigen.contains(a),
                              showCheckmark: false,
                              onSelected: (an) {
                                setState(() =>
                                    an ? _zeigen.add(a) : _zeigen.remove(a));
                                _punkteFuerAusschnitt();
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: handy
          ? FloatingActionButton.small(
              tooltip: tr('Zum Heimatort'),
              onPressed: () => _karte?.animateCamera(
                  CameraUpdate.newLatLngZoom(_start(context), 11)),
              child: const Icon(Icons.home_outlined),
            )
          : null,
    );
  }
}

/// Gruppen auf der Karte mit Farbe (wie die Punkte).
enum _Art {
  geprueft('geprüft', Colors.green, BitmapDescriptor.hueGreen),
  fluss('Fluss / Bach', Colors.blue, BitmapDescriptor.hueAzure),
  see('See / Teich', Colors.cyan, BitmapDescriptor.hueCyan);

  const _Art(this.name, this.farbe, this.farbton);
  final String name;
  final Color farbe;
  final double farbton;
}

/// Suchfeld „Gewässer suchen“ mit Vorschlägen.
class _Suche extends StatelessWidget {
  const _Suche({required this.treffer, required this.gewaehlt});

  final Iterable<Gewaesser> Function(String) treffer;
  final void Function(Gewaesser) gewaehlt;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<Gewaesser>(
      optionsBuilder: (v) => treffer(v.text),
      displayStringForOption: (g) => g.anzeigeName,
      onSelected: gewaehlt,
      fieldViewBuilder: (context, controller, fokus, abschicken) => Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(28),
        child: TextField(
          controller: controller,
          focusNode: fokus,
          textInputAction: TextInputAction.search,
          onSubmitted: (v) {
            final t = treffer(v);
            if (t.isNotEmpty) gewaehlt(t.first);
          },
          decoration: InputDecoration(
            hintText: tr('Gewässer suchen'),
            prefixIcon: const Icon(Icons.search),
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
      optionsViewBuilder: (context, waehlen, optionen) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: 320,
                maxWidth: MediaQuery.sizeOf(context).width - 16),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final g in optionen)
                  ListTile(
                    dense: true,
                    leading: Text(tr(g.ausOsm ? '📍' : '✅')),
                    title: T(g.anzeigeName),
                    subtitle: Text(tr([
                      g.typ.name,
                      if (g.bezirk.isNotEmpty) trx('Bezirk {}', [g.bezirk]),
                    ].join(' · '))),
                    onTap: () => waehlen(g),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
