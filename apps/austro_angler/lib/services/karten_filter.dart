import '../models/gewaesser.dart';

/// Filter der Karte. Leere Auswahl heißt: alles zeigen.
class KartenFilter {
  const KartenFilter({
    this.nurGeprueft = false,
    this.nurFavoriten = false,
    this.mitTageskarte = false,
    this.typen = const {},
    this.fisch,
    this.maxPreis,
  });

  final bool nurGeprueft;
  final bool nurFavoriten;

  /// Nur Gewässer, für die ein Preis für eine Tageskarte bekannt ist.
  final bool mitTageskarte;
  final Set<GewaesserTyp> typen;

  /// Fisch-ID aus `fische.dart`.
  final String? fisch;

  /// Höchstpreis der Tageskarte in Euro.
  final double? maxPreis;

  /// Wie viele Filter an sind (für den Zähler am Knopf).
  int get anzahl => [
        nurGeprueft,
        nurFavoriten,
        mitTageskarte,
        typen.isNotEmpty,
        fisch != null,
        maxPreis != null,
      ].where((an) => an).length;

  bool passt(Gewaesser g, {bool favorit = false}) {
    if (nurGeprueft && !g.geprueft) return false;
    if (nurFavoriten && !favorit) return false;
    if (typen.isNotEmpty &&
        !typen.contains(g.typ == GewaesserTyp.moor ? GewaesserTyp.teich : g.typ)) {
      return false;
    }
    // „Typische“ Fische sind nur geraten und zählen hier nicht.
    if (fisch != null &&
        !(g.fischQuelle.sicher && g.fischarten.contains(fisch))) {
      return false;
    }
    if (mitTageskarte || maxPreis != null) {
      final karten = g.preise.where((p) => p.art.startsWith('Tageskarte'));
      if (karten.isEmpty) return false;
      if (maxPreis != null && !karten.any((p) => p.euro <= maxPreis!)) {
        return false;
      }
    }
    return true;
  }

  KartenFilter mit({
    bool? nurGeprueft,
    bool? nurFavoriten,
    bool? mitTageskarte,
    Set<GewaesserTyp>? typen,
    String? Function()? fisch,
    double? Function()? maxPreis,
  }) =>
      KartenFilter(
        nurGeprueft: nurGeprueft ?? this.nurGeprueft,
        nurFavoriten: nurFavoriten ?? this.nurFavoriten,
        mitTageskarte: mitTageskarte ?? this.mitTageskarte,
        typen: typen ?? this.typen,
        fisch: fisch == null ? this.fisch : fisch(),
        maxPreis: maxPreis == null ? this.maxPreis : maxPreis(),
      );
}
