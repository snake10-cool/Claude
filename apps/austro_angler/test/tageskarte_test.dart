import 'package:austro_angler/services/tageskarte.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tageskarten-Link aus der Fern-Konfig', () {
    final roh = <String, dynamic>{
      'tageskarten': {
        'inn-braunau': 'https://partner.example/karte/1',
        'mattig': {'url': 'https://p.example/m', 'partner': 'Partner'},
        'unsicher': 'http://p.example/x',
        'kaputt': 42,
      },
    };
    expect(tageskartenLink('inn-braunau', roh)!.url.host, 'partner.example');
    expect(tageskartenLink('inn-braunau', roh)!.partner, isNull);
    expect(tageskartenLink('mattig', roh)!.partner, 'Partner');
    expect(tageskartenLink('unsicher', roh), isNull);
    expect(tageskartenLink('kaputt', roh), isNull);
    expect(tageskartenLink('fehlt', roh), isNull);
    expect(tageskartenLink('x', {}), isNull);
  });
}
