import 'package:austro_angler/models/bundesland.dart';
import 'package:austro_angler/services/umwelt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('E-Mail an die Behörde ist vorbefüllt', () {
    final (betreff, text) = umweltMail(
      art: UmweltArt.fischsterben,
      text: 'Viele tote Fische am Ufer',
      land: Bundesland.ooe,
      gewaesser: 'Mattig',
      ort: const LatLng(48.1, 13.1),
      zeit: DateTime(2027, 5, 19, 7, 5),
    );
    expect(betreff, 'Umwelt-Meldung: Fischsterben – Mattig');
    expect(text, contains('Viele tote Fische am Ufer'));
    expect(text, contains('Oberösterreich'));
    expect(text, contains('48.10000, 13.10000'));
    expect(text, contains('19.5.2027 7:05'));
    final link = mailtoLink(null, betreff, text);
    expect(link.scheme, 'mailto');
    expect(link.toString(), contains('subject=Umwelt-Meldung'));
  });

  test('Kontakte nur aus der Fern-Konfig, ungültige E-Mail fällt weg', () {
    final roh = <String, dynamic>{
      'umweltKontakte': {
        'Oberösterreich': {'name': 'Stelle', 'email': 'a@b.at'},
        'Salzburg': {'email': 'kaputt'},
        'Tirol': {'telefon': '+43 1'},
      },
    };
    expect(umweltKontakt(Bundesland.ooe, roh)!.email, 'a@b.at');
    expect(umweltKontakt(Bundesland.sbg, roh)!.email, isNull);
    expect(umweltKontakt(Bundesland.tirol, roh)!.telefon, '+43 1');
    expect(umweltKontakt(Bundesland.wien, roh), isNull);
    expect(umweltKontakt(Bundesland.wien, {}), isNull);
  });

  test('Notruf je Staat', () {
    expect(notruf(Bundesland.wien), contains('122'));
    expect(notruf(Bundesland.bayern), 'Notruf 112');
  });
}
