import 'dart:io' show Platform;
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../data/fische.dart';
import '../models/gewaesser.dart';
import '../services/alle_gewaesser.dart';
import '../services/karten_filter.dart';
import '../services/karten_gruppen.dart';
import '../services/umrisse.dart';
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
  static final _kreise = <(String, Color, double), Future<BitmapDescriptor>>{};

  KartenFilter _filter = const KartenFilter();

  /// Per Suche gewähltes Gewässer – wird immer gezeigt.
  Gewaesser? _gewaehlt;

  static _Art _art(Gewaesser g) => g.geprueft
      ? _Art.geprueft
      : g.teilInfo
          ? _Art.teil
          : _Art.ort;

  /// Grauer Punkt (Google hat kein Grau).
  BitmapDescriptor? _grau;

  /// Umriss des angetippten Gewässers.
  Set<Polyline> _linien = const {};
  Set<Polygon> _flaechen = const {};
  Gewaesser? _karteGewaehlt;

  bool _zeigen(Gewaesser g, bool Function(String) favorit) =>
      !g.ortUnbekannt && _filter.passt(g, favorit: favorit(g.id));

  /// Antippen irgendwo auf dem See oder Bach.
  Future<void> _angetippt(LatLng p) async {
    FocusScope.of(context).unfocus();
    final umrisse = await Umrisse.laden();
    if (!mounted) return;
    final favorit = SpeicherScope.of(context).istFavorit;
    final nach = <String, Gewaesser>{
      for (final g in alleGewaesser.liste)
        if (_zeigen(g, favorit)) g.ausOsm ? '${g.id}|${g.bezirk}' : g.id: g,
    };
    // Etwa 20 Bildpunkte neben das Gewässer tippen reicht.
    final meter =
        20 * 156543 * cos(p.latitude * pi / 180) / pow(2, _zoom).toDouble();
    final k = umrisse?.treffer(p.latitude, p.longitude, meter,
        erlaubt: nach.containsKey);
    final form = k == null ? null : umrisse!.form(k);
    final farbe = Theme.of(context).colorScheme.primary;
    final teile = [
      for (final t in form?.teile ?? const <List<(double, double)>>[])
        [for (final (lat, lon) in t) LatLng(lat, lon)],
    ];
    setState(() {
      _karteGewaehlt = k == null ? null : nach[k];
      _linien = {
        if (form != null && !form.flaeche)
          for (var i = 0; i < teile.length; i++)
            Polyline(
                polylineId: PolylineId('$k$i'),
                points: teile[i],
                color: farbe,
                width: 6),
      };
      _flaechen = {
        if (form != null && form.flaeche)
          for (var i = 0; i < teile.length; i++)
            Polygon(
                polygonId: PolygonId('$k$i'),
                points: teile[i],
                strokeColor: farbe,
                strokeWidth: 3,
                fillColor: farbe.withValues(alpha: 0.3)),
      };
    });
  }

  @override
  void initState() {
    super.initState();
    alleGewaesser.laden();
    alleGewaesser.addListener(_neuZeichnen);
    Umrisse.laden();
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
    final speicher = SpeicherScope.of(context);
    _grau ??= await _grauBild(dichte);
    if (!mounted || lauf != _lauf) return;
    final gruppen = kartenGruppen(
      alleGewaesser.liste.where((g) =>
          !identical(g, gewaehlt) && _zeigen(g, speicher.istFavorit)),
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
    final vorher = {
      for (final m in _punkte) (m.markerId, m.position, m.infoWindow.title),
    };
    if (vorher.length == punkte.length &&
        punkte.every((m) => vorher
            .contains((m.markerId, m.position, m.infoWindow.title)))) {
      return;
    }
    setState(() => _punkte = punkte);
  }

  Marker _pin(Gewaesser g) => Marker(
        markerId: MarkerId('${g.id}|${g.bezirk}'),
        position: LatLng(g.position.latitude, g.position.longitude),
        icon: _art(g).farbton == null
            ? _grau!
            : BitmapDescriptor.defaultMarkerWithHue(_art(g).farbton!),
        infoWindow: InfoWindow(
          title: '${g.marke}${g.anzeigeName}',
          snippet: [
            g.typ.name,
            if (g.bezirk.isNotEmpty) trx('Bezirk {}', [g.bezirk]),
            'Antippen für Details',
          ].join(' · '),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => GewaesserDetail(g))),
        ),
      );

  /// Kreis mit Anzahl; Antippen zoomt hinein. Grün, wenn geprüfte dabei
  /// sind, sonst gelb bei Teil-Infos.
  Future<Marker> _kreis(KartenGruppe<Gewaesser> x, double dichte) async {
    final n = x.punkte.length;
    final text = n < 1000 ? '$n' : '${n ~/ 1000}k+';
    final farbe = x.punkte.any((g) => g.geprueft)
        ? const Color(0xFF2E7D32)
        : x.punkte.any((g) => g.teilInfo)
            ? const Color(0xFFF9A825)
            : const Color(0xFF757575);
    final ziel = LatLng(x.lat, x.lon);
    return Marker(
      markerId: MarkerId('${x.id}${farbe.toARGB32()}'),
      position: ziel,
      anchor: const Offset(0.5, 0.5),
      consumeTapEvents: true,
      icon: await _kreise.putIfAbsent(
          (text, farbe, dichte), () => _kreisBild(text, farbe, dichte)),
      onTap: () => _karte?.animateCamera(CameraUpdate.newLatLngZoom(
          ziel, (_zoom + 2).clamp(0, zoomOhneGruppen.toDouble()))),
    );
  }

  static Future<BitmapDescriptor> _grauBild(double dichte) async {
    final rekorder = ui.PictureRecorder();
    final spitze = Path()
      ..moveTo(5, 16)
      ..lineTo(14, 36)
      ..lineTo(23, 16)
      ..close();
    final farbe = Paint()..color = const Color(0xFF8A8A8A);
    Canvas(rekorder)
      ..scale(dichte)
      ..drawPath(spitze, farbe)
      ..drawCircle(const Offset(14, 13), 12, farbe)
      ..drawCircle(const Offset(14, 13), 4.5, Paint()..color = Colors.white);
    final bild = await rekorder
        .endRecording()
        .toImage((28 * dichte).ceil(), (37 * dichte).ceil());
    final png = await bild.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(png!.buffer.asUint8List(),
        imagePixelRatio: dichte);
  }

  static Future<BitmapDescriptor> _kreisBild(
      String text, Color farbe, double dichte) async {
    const groesse = 44.0;
    const mitte = Offset(groesse / 2, groesse / 2);
    final rekorder = ui.PictureRecorder();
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
    setState(() => _gewaehlt = g);
    final karte = _karte;
    if (karte == null) return;
    await karte.animateCamera(CameraUpdate.newLatLngZoom(
        LatLng(g.position.latitude, g.position.longitude), 13));
    await _punkteFuerAusschnitt();
    try {
      await karte.showMarkerInfoWindow(MarkerId('${g.id}|${g.bezirk}'));
    } catch (_) {}
  }

  /// Passende Gewässer für die Suche: Namensanfang zuerst, geprüfte und
  /// große vor kleinen.
  static Iterable<Gewaesser> _treffer(String text) {
    final t = text.trim().toLowerCase();
    if (t.length < 2) return const [];
    final liste = alleGewaesser.liste
        .where((g) =>
            !g.ortUnbekannt && g.anzeigeName.toLowerCase().contains(t))
        .toList()
      ..sort((a, b) {
        final aa = a.anzeigeName.toLowerCase().startsWith(t);
        final bb = b.anzeigeName.toLowerCase().startsWith(t);
        if (aa != bb) return aa ? -1 : 1;
        if (a.geprueft != b.geprueft) return a.geprueft ? -1 : 1;
        return (b.groesse ?? 0).compareTo(a.groesse ?? 0);
      });
    return liste.take(8);
  }

  static const _filterTypen = [
    GewaesserTyp.see,
    GewaesserTyp.teich,
    GewaesserTyp.fluss,
    GewaesserTyp.bach,
    GewaesserTyp.kanal,
  ];

  void _filterSetzen(KartenFilter f) {
    setState(() => _filter = f);
    _punkteFuerAusschnitt();
  }

  Future<void> _filterOeffnen() async {
    final neu = await showModalBottomSheet<KartenFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => KartenFilterBlatt(_filter),
    );
    if (neu != null && mounted) _filterSetzen(neu);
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
                  polylines: _linien,
                  polygons: _flaechen,
                  onTap: _angetippt,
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
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 6,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.tune, size: 18),
                              label: Text(_filter.anzahl == 0
                                  ? tr('Filter')
                                  : '${tr('Filter')} (${_filter.anzahl})'),
                              onPressed: _filterOeffnen,
                            ),
                            FilterChip(
                              avatar: const Text('✅'),
                              label: const T('Nur geprüfte'),
                              selected: _filter.nurGeprueft,
                              showCheckmark: false,
                              onSelected: (an) => _filterSetzen(
                                  _filter.mit(nurGeprueft: an)),
                            ),
                            for (final t in _filterTypen)
                              FilterChip(
                                label: T(t.name),
                                selected: _filter.typen.contains(t),
                                onSelected: (an) => _filterSetzen(_filter.mit(
                                    typen: an
                                        ? {..._filter.typen, t}
                                        : ({..._filter.typen}..remove(t)))),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_karteGewaehlt case final g?)
                  Positioned(
                    left: 8,
                    right: 64,
                    bottom: 8,
                    child: Card(
                      child: ListTile(
                        title: T('${g.marke}${g.anzeigeName}'),
                        subtitle: Text(tr('Antippen für Details')),
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => GewaesserDetail(g))),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            _karteGewaehlt = null;
                            _linien = const {};
                            _flaechen = const {};
                          }),
                        ),
                      ),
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

/// Farbe der Punkte auf der Karte.
enum _Art {
  geprueft(BitmapDescriptor.hueGreen),
  teil(BitmapDescriptor.hueYellow),

  /// Nur der Ort ist bekannt: grau.
  ort(null);

  const _Art(this.farbton);
  final double? farbton;
}

/// Alle Filter der Karte zum Auswählen. Gibt den neuen Filter zurück.
class KartenFilterBlatt extends StatefulWidget {
  const KartenFilterBlatt(this.start, {super.key});

  final KartenFilter start;

  @override
  State<KartenFilterBlatt> createState() => _KartenFilterBlattState();
}

class _KartenFilterBlattState extends State<KartenFilterBlatt> {
  late KartenFilter _f = widget.start;

  @override
  Widget build(BuildContext context) {
    final arten = [...fische]
      ..sort((a, b) => deutschSortieren(tr(a.name), tr(b.name)));
    void setzen(KartenFilter f) => setState(() => _f = f);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const T('Nur geprüfte'),
              subtitle: const T('Lizenz, Fische und genaue Lage sind geprüft.'),
              value: _f.nurGeprueft,
              onChanged: (an) => setzen(_f.mit(nurGeprueft: an)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const T('Nur meine Gewässer'),
              value: _f.nurFavoriten,
              onChanged: (an) => setzen(_f.mit(nurFavoriten: an)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const T('Nur mit Tageskarten-Preis'),
              value: _f.mitTageskarte,
              onChanged: (an) => setzen(_f.mit(mitTageskarte: an)),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              initialValue: _f.fisch,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Fischart')),
              items: [
                const DropdownMenuItem(child: T('Alle Fischarten')),
                for (final x in arten)
                  DropdownMenuItem(value: x.id, child: T(x.name)),
              ],
              onChanged: (v) => setzen(_f.mit(fisch: () => v)),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<double?>(
              initialValue: _f.maxPreis,
              decoration: InputDecoration(labelText: tr('Tageskarte höchstens')),
              items: [
                const DropdownMenuItem(child: T('Egal')),
                for (final p in const [15.0, 20.0, 30.0, 40.0, 60.0])
                  DropdownMenuItem(value: p, child: Text('€ ${p.toInt()}')),
              ],
              onChanged: (v) => setzen(_f.mit(maxPreis: () => v)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pop(context, const KartenFilter()),
                    child: const T('Zurücksetzen'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _f),
                    child: const T('Anzeigen'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
                    leading: Text(tr(
                        g.geprueft ? '✅' : g.teilInfo ? '🟡' : '📍')),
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
