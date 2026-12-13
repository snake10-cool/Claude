import 'fern_konfig.dart';

/// Tageskarte kaufen (ab 1.5, Schalter `tageskarte`) – Baustein für einen
/// Partner. Die Kauf-Links kommen aus der Fern-Konfig:
/// ```
/// tageskarten: {
///   'inn-braunau': 'https://partner.example/karte/123',
///   'mattig': {url: 'https://…', partner: 'hejfish'},
/// }
/// ```
/// Gekauft wird extern beim Partner – kein In-App-Kauf.
typedef TageskartenLink = ({Uri url, String? partner});

TageskartenLink? tageskartenLink(String gewaesserId,
    [Map<String, dynamic>? roh]) {
  final t = (roh ?? fernKonfig.daten.roh)['tageskarten'];
  if (t is! Map) return null;
  final e = t[gewaesserId];
  final url = e is String ? e : e is Map ? e['url'] : null;
  final partner = e is Map && e['partner'] is String
      ? (e['partner'] as String).trim()
      : null;
  if (url is! String) return null;
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  return (url: uri, partner: partner == null || partner.isEmpty ? null : partner);
}
