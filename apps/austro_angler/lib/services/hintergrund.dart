import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:latlong2/latlong.dart';

import '../data/fische.dart';

import 'alle_gewaesser.dart';
import 'beisszeit.dart';
import 'fern_konfig.dart';
import 'sonne.dart';
import 'fang_dienst.dart';
import 'konto.dart';
import 'speicher.dart';
import 'wecker.dart';
import 'wetter.dart';
import '../i18n/sprache.dart';

/// Prüft beim Start, ob an geplanten Angeltagen Unwetter droht, und meldet
/// das einmal als Benachrichtigung.
Future<void> angeltageWarnen(Konto? konto) async {
  final uid = konto?.uid;
  if (uid == null) return;
  try {
    await alleGewaesser.laden();
    final treffen = await fangDienst.kommendeTreffen().first;
    final jetzt = DateTime.now();
    for (final t in treffen) {
      final meins = t.uid == uid || t.zusagen.containsKey(uid);
      if (!meins || t.zeit.difference(jetzt).inDays > 6) continue;
      final ort = alleGewaesser.zuName(t.gewaesser)?.position;
      if (ort == null) continue;
      final warnung = await unwetterWarnung(
          ort, t.zeit, t.zeit.add(const Duration(hours: 6)));
      if (warnung == null) continue;
      await Wecker.instanz.hinweisEinmal(
        'treffen-${t.id}-${t.zeit.millisecondsSinceEpoch}',
        '⚠️ Unwetter am Angeltag',
        trx('{}, {}.{}.: {} angesagt. Sicherheit geht vor!', [t.gewaesser, t.zeit.day, t.zeit.month, warnung]),
      );
    }
  } catch (e) {
    debugPrint('Warnungen: $e');
  }
}

/// Zeilen für das Widget „Beißzeit heute“ (ohne Plattform, für Tests).
List<String> widgetZeilen({
  required Wetter wetter,
  Beissindex? index,
  BeissTag? heute,
  List<String> schonzeiten = const [],
}) {
  final (icon, beschreibung) = wetter.beschreibung;
  return [
    if (index != null)
      trx('Beißindex {} – {}', [index.wert, tr(index.wort)]),
    if (index != null && index.fenster.isNotEmpty)
      trx('Beste Zeit: {}', [index.fensterText]),
    if (index == null && heute != null) trx('Beißzeit heute: {}', [heute.fische]),
    '$icon ${wetter.temperatur.round()} °C, $beschreibung',
    trx('Wind {} km/h', [wetter.wind.round()]),
    ...schonzeiten,
  ];
}

/// Ort, für den das Widget zuletzt beschrieben wurde (null = noch nicht).
LatLng? _widgetOrt;

/// Schreibt Beißindex und Wetter für das Startbildschirm-Widget „Beißzeit
/// heute“ (Android). Wird beim Start, beim Laden der Heute-Seite und beim
/// Einschalten des Schalters `widget` aufgerufen.
Future<void> startbildschirmAktualisieren(Speicher speicher,
    {bool erzwingen = true}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  final ort = speicher.heimatLat == null
      ? const LatLng(48.258, 13.040)
      : LatLng(speicher.heimatLat!, speicher.heimatLon!);
  if (!erzwingen && _widgetOrt == ort) return;
  try {
    if (!funktionAn('widget')) {
      _widgetOrt = null;
      await HomeWidget.saveWidgetData<String>('titel', '🎣 Austro Angler');
      await HomeWidget.saveWidgetData<String>(
          'text', tr('Das Widget kommt mit einem der nächsten Updates.'));
      await HomeWidget.saveWidgetData<String>('stand', '');
      await HomeWidget.updateWidget(androidName: 'AnglerWidget');
      return;
    }
    _widgetOrt = ort;
    final name = speicher.heimat.isEmpty ? 'Braunau' : speicher.heimatName;
    final wetter = await wetterLaden(ort);
    final stunden = await stundenWetter(ort);
    final tage = beisszeit(stunden);
    final jetzt = DateTime.now();
    final tag = DateTime(jetzt.year, jetzt.month, jetzt.day);
    final sonne = sonnenZeiten(tag, ort.latitude, ort.longitude);
    final index = beissindex(stunden, tag,
        aufgang: sonne.aufgang, untergang: sonne.untergang);
    final schonzeiten = <String>[];
    for (final id in speicher.lieblingsfische.take(2)) {
      final f = fischById(id);
      final tageBis = f?.regel(speicher.bundesland).tageBisOffen(jetzt);
      if (f != null && tageBis != null) {
        schonzeiten.add(trx('⏳ {}: noch {} Tage', [f.name, tageBis]));
      }
    }
    final zeilen = widgetZeilen(
      wetter: wetter,
      index: index,
      heute: tage.isEmpty ? null : tage.first,
      schonzeiten: schonzeiten,
    );
    await HomeWidget.saveWidgetData<String>('titel', '🎣 $name');
    await HomeWidget.saveWidgetData<String>('text', zeilen.join('\n'));
    await HomeWidget.saveWidgetData<String>(
        'stand', trx('Stand {}:{}', [jetzt.hour, jetzt.minute.toString().padLeft(2, '0')]));
    await HomeWidget.updateWidget(androidName: 'AnglerWidget');
  } catch (e) {
    // Kein erneuter Versuch bei jedem Aufbau – beim nächsten Start wieder.
    debugPrint('Widget: $e');
  }
}
