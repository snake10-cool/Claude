import 'package:austro_angler/services/live_pegel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

const _csv = 'Stationsname;Stationsnummer;Gewässer;Messort;'
    'Zeitstempel in ISO8601;Parameter;Wert;Einheit;Rechtswert;Hochwert;EPSG-Code\n'
    'Fuschl;1;Fuschlsee;x;2026.12.25T00:00:00+0100 MEZ;W;140.0;cm;RW 447500.00;HW 295487.00;EPSG:31258\n'
    'Fuschl;1;Fuschlsee;x;2026.12.25T00:15:00+0100 MEZ;W;139.0;cm;RW 447500.00;HW 295487.00;EPSG:31258\n'
    'Fuschl;1;Fuschlsee;x;2026.12.25T00:30:00+0100 MEZ;W;--;cm;RW 447500.00;HW 295487.00;EPSG:31258\n';

void main() {
  test('Neuester Wert, Koordinaten und Zuordnung zum Gewässer', () {
    final m = messungenCsv(_csv, 'q').single;
    expect(m.wert, 139);
    expect(m.ort.latitude, closeTo(47.8, 0.05));
    expect(m.ort.longitude, closeTo(13.3, 0.05));
    final jetzt = DateTime.parse('2026-12-25T02:00:00Z');
    const see = LatLng(47.8, 13.27);
    expect(passendeMessungen([m], 'Fuschlsee', see, jetzt: jetzt), [m]);
    expect(passendeMessungen([m], 'Mondsee', see, jetzt: jetzt), isEmpty);
    expect(passendeMessungen([m], 'Fuschlsee', const LatLng(48.5, 16),
        jetzt: jetzt), isEmpty);
  });

  test('Gesamtösterreich: Abfluss mit Koordinaten', () {
    final m = messungenBund('{"features":[{"geometry":{"coordinates":[9.5,47.2]},'
            '"properties":{"messstelle":"Bangs","gewaesser":"Rhein","wert":70.2,'
            '"einheit":"m³/s","parameter":"Q",'
            '"zeitpunkt":"2026-12-25T01:40:00+01:00"}}]}')
        .single;
    expect(m.art, PegelArt.abfluss);
    expect(m.ort.latitude, 47.2);
  });
}
