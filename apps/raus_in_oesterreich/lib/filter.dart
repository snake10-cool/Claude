import 'modelle.dart';

class Filter {
  const Filter({
    this.suche = '',
    this.land,
    this.dauer,
    this.von,
    this.bis,
    this.kats = const {},
    this.merkmale = const {},
  });

  final String suche;
  final String? land;
  final int? dauer;
  final DateTime? von, bis;
  final Set<String> kats, merkmale;

  /// Anzahl der Filter im Filterfenster (ohne Suche und Datum).
  int get anzahl =>
      (land == null ? 0 : 1) + (dauer == null ? 0 : 1) + kats.length + merkmale.length;

  Filter mit({
    String? suche,
    String? Function()? land,
    int? Function()? dauer,
    (DateTime?, DateTime?)? zeitraum,
    Set<String>? kats,
    Set<String>? merkmale,
  }) =>
      Filter(
        suche: suche ?? this.suche,
        land: land == null ? this.land : land(),
        dauer: dauer == null ? this.dauer : dauer(),
        von: zeitraum == null ? von : zeitraum.$1,
        bis: zeitraum == null ? bis : zeitraum.$2,
        kats: kats ?? this.kats,
        merkmale: merkmale ?? this.merkmale,
      );

  bool passt(Eintrag e, DateTime heute) {
    if (land != null && e.land != land) return false;
    if (dauer != null && e.dauer != dauer) return false;
    if (kats.isNotEmpty && !kats.contains(e.kat)) return false;
    if (merkmale.any((m) => !e.merkmale.contains(m))) return false;
    final worte = suche.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (worte.isNotEmpty) {
      final text = '${e.name} ${e.ort} ${e.landName} ${kategorien[e.kat]} ${e.text}'.toLowerCase();
      if (!worte.every(text.contains)) return false;
    }
    if (e.istAusflug) return von == null || e.offenZwischen(von!, bis);
    return e.terminAb(ab(heute), bis) != null;
  }

  DateTime ab(DateTime heute) => von == null || von!.isBefore(heute) ? heute : von!;

  List<Eintrag> anwenden(Iterable<Eintrag> alle, DateTime heute) {
    final liste = alle.where((e) => passt(e, heute)).toList();
    final a = ab(heute);
    // Laufende Veranstaltungen zählen ab heute. Bei gleichem Tag kommen
    // einmalige Termine vor Dauerausstellungen.
    (DateTime, int, DateTime) rang(Eintrag e) {
      final t = e.terminAb(a, bis)!;
      return (nurTag(t.von).isBefore(a) ? a : nurTag(t.von), e.termine.length, t.von);
    }

    final raenge = {for (final e in liste) if (!e.istAusflug) e: rang(e)};
    liste.sort((x, y) {
      final p = raenge[x], q = raenge[y];
      if (p == null || q == null) {
        return p == null && q == null ? x.name.compareTo(y.name) : (p == null ? 1 : -1);
      }
      var c = p.$1.compareTo(q.$1);
      if (c == 0) c = p.$2.compareTo(q.$2);
      if (c == 0) c = p.$3.compareTo(q.$3);
      return c == 0 ? x.name.compareTo(y.name) : c;
    });
    return liste;
  }
}
