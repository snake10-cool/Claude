import 'package:austro_angler/services/beisszeit.dart';
import 'package:austro_angler/services/hintergrund.dart';
import 'package:austro_angler/services/wetter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const wetter = Wetter(
    temperatur: 14.4,
    wind: 9.6,
    luftdruck: 1015,
    code: 0,
    sonnenaufgang: null,
    sonnenuntergang: null,
  );

  test('Widget zeigt Beißindex, beste Zeit und Wetter', () {
    const index = Beissindex(
        wert: 72, gruende: [], stunden: {}, fenster: [(6, 8)]);
    final zeilen = widgetZeilen(wetter: wetter, index: index);
    expect(zeilen.first, contains('72'));
    expect(zeilen[1], contains('06:00 – 08:00'));
    expect(zeilen, contains('☀️ 14 °C, Klar'));
    expect(zeilen.last, contains('10'));
  });

  test('Ohne Beißindex nur Wetter und Schonzeiten', () {
    final zeilen = widgetZeilen(wetter: wetter, schonzeiten: ['⏳ Hecht']);
    expect(zeilen.first, startsWith('☀️'));
    expect(zeilen.last, '⏳ Hecht');
  });
}
