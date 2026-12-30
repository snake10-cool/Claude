import 'zahlen.dart';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

/// Offline-Karte: Jede angesehene Kartenkachel wird auf dem Gerät gespeichert
/// und ohne Netz wieder angezeigt. (Massen-Download verbietet die
/// OpenStreetMap-Nutzungsrichtlinie – darum nur, was man sich angesehen hat.)
class KachelCache {
  KachelCache._();

  static Directory? _ordner;

  static Future<Directory> ordner() async {
    if (_ordner != null) return _ordner!;
    final basis = await getApplicationSupportDirectory();
    _ordner = Directory('${basis.path}/kacheln');
    await _ordner!.create(recursive: true);
    return _ordner!;
  }

  static Future<File> datei(TileCoordinates c) async =>
      File('${(await ordner()).path}/${c.z}_${c.x}_${c.y}.png');

  /// Belegter Speicher in Byte und Anzahl Kacheln.
  static Future<(int, int)> groesse() async {
    var bytes = 0, anzahl = 0;
    await for (final e in (await ordner()).list()) {
      if (e is File) {
        bytes += await e.length();
        anzahl++;
      }
    }
    return (bytes, anzahl);
  }

  /// Lädt [kacheln] vorab von [vorlage] (z. B. `https://…/{z}/{x}/{y}.png`)
  /// – nur von einem Anbieter, der das erlaubt (Fern-Konfig
  /// `offlineKacheln`), nie von tile.openstreetmap.org. Frische Kacheln
  /// werden übersprungen. Gibt die Anzahl der neu geladenen Kacheln zurück.
  static Future<int> vorladen(
    String vorlage,
    List<TileCoordinates> kacheln, {
    void Function(int fertig, int gesamt)? fortschritt,
    bool Function()? abbrechen,
  }) async {
    var neu = 0;
    for (var i = 0; i < kacheln.length; i++) {
      if (abbrechen?.call() == true) break;
      final c = kacheln[i];
      final datei = await KachelCache.datei(c);
      final frisch = await datei.exists() &&
          DateTime.now().difference(await datei.lastModified()) <
              _KachelBild._alter;
      if (!frisch) {
        final url = kachelUrl(vorlage, c);
        try {
          final antwort = await http.get(Uri.parse(url), headers: {
            'User-Agent': 'AustroAngler/1.0 (com.snake10.austroangler)',
          }).timeout(const Duration(seconds: 15));
          if (antwort.statusCode == 200 && antwort.bodyBytes.isNotEmpty) {
            await datei.writeAsBytes(antwort.bodyBytes, flush: false);
            neu++;
          }
        } catch (_) {
          // Einzelne Kachel fehlt – weiter mit der nächsten.
        }
      }
      fortschritt?.call(i + 1, kacheln.length);
    }
    return neu;
  }

  static Future<void> leeren() async {
    final o = await ordner();
    if (await o.exists()) await o.delete(recursive: true);
    _ordner = null;
  }
}

/// Setzt z, x, y (und {s} → a) in eine Kachel-Vorlage ein.
String kachelUrl(String vorlage, TileCoordinates c) => vorlage
    .replaceAll('{z}', '${c.z}')
    .replaceAll('{x}', '${c.x}')
    .replaceAll('{y}', '${c.y}')
    .replaceAll('{s}', 'a');

/// Darf aus dieser Vorlage vorab geladen werden? Die OSM-Server verbieten
/// Massen-Downloads, darum nie von openstreetmap.org.
bool vorladenErlaubt(String? vorlage) =>
    vorlage != null &&
    vorlage.startsWith('https://') &&
    vorlage.contains('{z}') &&
    vorlage.contains('{x}') &&
    vorlage.contains('{y}') &&
    !vorlage.contains('openstreetmap.org');

/// Kachel-Nummer (x, y) eines Punkts bei Zoom [z] (Web-Mercator).
(int, int) kachelVon(LatLng p, int z) {
  final n = 1 << z;
  final x = ((p.longitude + 180) / 360 * n).floor().clamp(0, n - 1);
  final lat = p.latitude * pi / 180;
  final y = ((1 - log(tan(lat) + 1 / cos(lat)) / pi) / 2 * n)
      .floor()
      .clamp(0, n - 1);
  return (x, y);
}

/// Alle Kacheln im Umkreis von [radiusKm] um die [orte], Zoom [zVon] bis
/// [zBis], ohne doppelte. Höchstens [max] Kacheln (kleine Zoomstufen zuerst).
List<TileCoordinates> kachelnUm(List<LatLng> orte,
    {double radiusKm = 5, int zVon = 9, int zBis = 15, int max = 4000}) {
  final ergebnis = <TileCoordinates>[];
  final gesehen = <String>{};
  for (var z = zVon; z <= zBis; z++) {
    for (final o in orte) {
      final dLat = radiusKm / 111.0;
      final dLon = radiusKm / (111.0 * cos(o.latitude * pi / 180)).abs();
      final (x1, y1) = kachelVon(
          LatLng((o.latitude + dLat).clamp(-85, 85), o.longitude - dLon), z);
      final (x2, y2) = kachelVon(
          LatLng((o.latitude - dLat).clamp(-85, 85), o.longitude + dLon), z);
      for (var x = x1; x <= x2; x++) {
        for (var y = y1; y <= y2; y++) {
          if (!gesehen.add('$z/$x/$y')) continue;
          if (ergebnis.length >= max) return ergebnis;
          ergebnis.add(TileCoordinates(x, y, z));
        }
      }
    }
  }
  return ergebnis;
}

class CacheTileProvider extends TileProvider {
  CacheTileProvider()
      : super(headers: {
          'User-Agent': 'AustroAngler/1.0 (com.snake10.austroangler)',
        });

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _KachelBild(getTileUrl(coordinates, options), coordinates, headers);
}

class _KachelBild extends ImageProvider<_KachelBild> {
  const _KachelBild(this.url, this.koordinaten, this.headers);

  final String url;
  final TileCoordinates koordinaten;
  final Map<String, String> headers;

  /// Nach 30 Tagen wird eine Kachel neu geladen, wenn Netz da ist.
  static Duration get _alter => Duration(days: zahl('kartenTage'));

  @override
  Future<_KachelBild> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_KachelBild key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _laden(decode), scale: 1);

  Future<ui.Codec> _laden(ImageDecoderCallback decode) async {
    final datei = await KachelCache.datei(koordinaten);
    Uint8List? bytes;
    final vorhanden = await datei.exists();
    if (vorhanden) {
      bytes = await datei.readAsBytes();
      final frisch =
          DateTime.now().difference(await datei.lastModified()) < _alter;
      if (frisch) return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    }
    try {
      final antwort = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(const Duration(seconds: 15));
      if (antwort.statusCode == 200 && antwort.bodyBytes.isNotEmpty) {
        bytes = antwort.bodyBytes;
        await datei.writeAsBytes(bytes, flush: false);
      }
    } catch (_) {
      // Offline: alte Kachel nehmen, falls es eine gibt.
    }
    if (bytes == null) throw StateError('Kachel nicht verfügbar: $url');
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is _KachelBild && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

/// Gemeinsamer Provider für alle Karten der App.
final kachelProvider = CacheTileProvider();
