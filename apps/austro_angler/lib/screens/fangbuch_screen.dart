
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../data/fische.dart';
import '../data/gewicht.dart';
import '../services/alle_gewaesser.dart';
import '../main.dart';
import '../models/bundesland.dart';
import '../models/fang.dart';
import '../services/fang_dienst.dart';
import '../services/foto_limit.dart';
import '../services/wetter.dart';
import '../services/wochen_challenges.dart';
import '../services/konto.dart';
import 'challenge_screen.dart';
import 'gewaesser_screen.dart';
import 'messen_screen.dart';
import 'profil_screen.dart';
import 'video.dart';
import 'koeder_screen.dart';
import 'ort_waehlen.dart';
import 'petri_screen.dart';
import 'premium_screen.dart';
import 'statistik_screen.dart';
import 'story_screen.dart';
import 'widgets.dart';
import '../services/fern_konfig.dart';
import '../services/ki.dart';
import '../i18n/sprache.dart';

class FangbuchScreen extends StatefulWidget {
  const FangbuchScreen({super.key});

  @override
  State<FangbuchScreen> createState() => _FangbuchScreenState();
}

class _FangbuchScreenState extends State<FangbuchScreen> {
  String? _uid;
  Stream<List<Fang>>? _stream;

  /// Eigener Eintrag in Rangliste und Challenge (nur bei Änderungen).
  void _ranglistePflegen(Konto konto, List<Fang> faenge) {
    final name = konto.name;
    if (name == null || name.isEmpty || konto.uid == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fangDienst
          .ranglistePflegen(
            uid: konto.uid!,
            name: name,
            verein: konto.verein,
            alle: faenge,
            challengeFisch: challengeFisch,
          )
          .catchError((Object e) => debugPrint('Rangliste: $e'));
    });
  }

  /// Den Stream nur neu anlegen, wenn sich der Nutzer ändert.
  Stream<List<Fang>> _streamFuer(String uid) {
    if (uid != _uid || _stream == null) {
      _uid = uid;
      _stream = fangDienst.meineFaenge(uid);
    }
    return _stream!;
  }

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    final online = konto?.angemeldet ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const T('Mein Fangbuch'),
        actions: [
          IconButton(
            tooltip: tr('Statistik & Abzeichen'),
            icon: const Icon(Icons.bar_chart),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const StatistikScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FangFormular()),
        ),
        icon: const Icon(Icons.add),
        label: const T('Fang eintragen'),
      ),
      body: online
          ? StreamBuilder<List<Fang>>(
              stream: _streamFuer(konto!.uid!),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(child: T('Laden fehlgeschlagen.'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                _ranglistePflegen(konto, snap.data!);
                return _FangListe(snap.data!);
              },
            )
          : _FangListe(
              SpeicherScope.of(context).faenge,
              oben: konto == null
                  ? null
                  : const AnmeldenKarte(
                      'Melde dich an, damit deine Fänge auf allen Geräten '
                      'gespeichert sind und du sie mit der Community teilen '
                      'kannst.',
                    ),
            ),
    );
  }
}

class _FangListe extends StatelessWidget {
  const _FangListe(this.faenge, {this.oben});

  final List<Fang> faenge;
  final Widget? oben;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      children: [
        ?oben,
        if (faenge.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: T(
              'Noch keine Fänge.\nPetri Heil beim nächsten Mal! 🎣',
              textAlign: TextAlign.center,
            ),
          )
        else ...[
          _Statistik(faenge),
          WochenChallengeKarte(faenge),
          for (final f in faenge)
            FangKarte(
              f,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => FangFormular(fang: f)),
              ),
            ),
        ],
      ],
    );
  }
}

/// Zwei persönliche Aufgaben pro Woche.
class WochenChallengeKarte extends StatelessWidget {
  const WochenChallengeKarte(this.faenge, {super.key});

  final List<Fang> faenge;

  @override
  Widget build(BuildContext context) {
    final speicher = SpeicherScope.of(context);
    final jetzt = DateTime.now();
    final start = wochenbeginn(jetzt);
    final woche = faenge.where((f) => !f.datum.isBefore(start)).toList();
    final frueher = faenge.where((f) => f.datum.isBefore(start)).toList();
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: Titel('🎯 Wochen-Challenges')),
                Text('⭐ ${speicher.erledigteChallenges.length}',
                    style: text.titleMedium),
              ],
            ),
            for (final c in challengesDerWoche(jetzt)) ...[
              const SizedBox(height: 8),
              Builder(builder: (context) {
                final stand = c.zaehlen(woche, frueher).clamp(0, c.ziel);
                final fertig = stand >= c.ziel;
                final schluessel = challengeSchluessel(jetzt, c);
                if (fertig && !speicher.erledigteChallenges.contains(schluessel)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    speicher.challengeErledigt(schluessel);
                    if (context.mounted) {
                      meldung(context, trx('Challenge geschafft: {} ⭐', [c.titel]));
                    }
                  });
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${fertig ? '✅' : c.symbol} ${tr(c.titel)}'),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                        value: stand / c.ziel, minHeight: 6),
                    Text('$stand / ${c.ziel}', style: text.bodySmall),
                  ],
                );
              }),
            ],
            const SizedBox(height: 4),
            T('Neue Aufgaben jeden Montag. ⭐ = geschaffte Challenges.',
                style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Statistik extends StatelessWidget {
  const _Statistik(this.faenge);

  final List<Fang> faenge;

  @override
  Widget build(BuildContext context) {
    final mitLaenge = faenge.where((f) => f.laengeCm != null).toList()
      ..sort((a, b) => b.laengeCm!.compareTo(a.laengeCm!));
    final groesster = mitLaenge.isEmpty ? null : mitLaenge.first;

    String haeufigster(Iterable<String> werte) {
      final zaehler = <String, int>{};
      for (final w in werte.where((w) => w.isNotEmpty)) {
        zaehler[w] = (zaehler[w] ?? 0) + 1;
      }
      if (zaehler.isEmpty) return '–';
      return (zaehler.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value)))
          .first
          .key;
    }

    final topFisch = haeufigster(faenge.map((f) => f.fischId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Zahl('${faenge.length}', 'Fänge'),
                _Zahl(
                  groesster == null
                      ? '–'
                      : '${groesster.laengeCm!.toStringAsFixed(0)} cm',
                  groesster == null
                      ? 'Größter'
                      : fischById(groesster.fischId)?.name ?? 'Größter',
                ),
                _Zahl(
                  '${faenge.where((f) => f.zurueckgesetzt).length}',
                  'Zurückgesetzt',
                ),
              ],
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Zahl(fischById(topFisch)?.name ?? '–', 'Häufigster Fisch'),
                _Zahl(haeufigster(faenge.map((f) => f.koeder)), 'Top-Köder'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Zahl extends StatelessWidget {
  const _Zahl(this.wert, this.label);

  final String wert;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Flexible(
      child: Column(
        children: [
          T(wert, style: text.titleMedium, overflow: TextOverflow.ellipsis),
          T(label, style: text.bodySmall, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

/// Karte für einen Fang – im Fangbuch und im Community-Feed.
class FangKarte extends StatelessWidget {
  const FangKarte(this.fang, {super.key, this.onTap, this.unten});

  final Fang fang;
  final VoidCallback? onTap;
  final Widget? unten;

  @override
  Widget build(BuildContext context) {
    final fisch = fischById(fang.fischId);
    final text = Theme.of(context).textTheme;
    final details = [
      if (fang.laengeCm != null) '${fang.laengeCm!.toStringAsFixed(0)} cm',
      if (fang.gewichtG != null) _gewicht(fang.gewichtG!),
      if (fang.koeder.isNotEmpty) trx('Köder: {}', [fang.koeder]),
      if (fang.ausruestung.isNotEmpty) '🧰 ${fang.ausruestung}',
    ].join(' · ');
    final ort = [
      if (fang.gewaesser.isNotEmpty) fang.gewaesser,
      if (fang.bundesland.isNotEmpty)
        '${funktionAn('flagge') ? Bundesland.ausName(fang.bundesland)?.flagge ?? '' : ''} ${tr(fang.bundesland)}'.trim(),
    ].join(', ');

    final geschichte = fang.geschichte.isNotEmpty;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: geschichte
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                  color: Theme.of(context).colorScheme.tertiary, width: 2),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fang.hatFoto) FangFoto(fang.id),
            if (fang.hatVideo)
              Material(
                color: Colors.black87,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => VideoScreen(fang.id,
                          titel: fisch?.name ?? 'Video'))),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_circle_fill, color: Colors.white),
                        SizedBox(width: 8),
                        T('Video ansehen',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(tr(fisch?.name ?? fang.fischId),
                            style: text.titleMedium),
                      ),
                      if (fang.zurueckgesetzt)
                        const Tooltip(
                          message: 'Zurückgesetzt',
                          child: Icon(Icons.replay, size: 18),
                        ),
                      if (fang.uid.isNotEmpty && !fang.oeffentlich)
                        const Tooltip(
                          message: 'Privat',
                          child: Icon(Icons.lock_outline, size: 18),
                        ),
                    ],
                  ),
                  if (details.isNotEmpty) T(details),
                  if (fang.nutzerName.isNotEmpty)
                    NutzerLink(fang.uid, fang.nutzerName, vorsatz: 'von '),
                  Text(
                    tr([
                      '${datumText(fang.datum)} ${uhrText(fang.datum)}',
                      if (ort.isNotEmpty) ort,
                    ].join(' · ')),
                    style: text.bodySmall,
                  ),
                  if (fang.wetter case final w?)
                    Text(tr(wetterKurz(w)), style: text.bodySmall),
                  if (fang.notiz.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    T(fang.notiz),
                  ],
                  if (geschichte) ...[
                    const SizedBox(height: 6),
                    T('📖 Fang-Geschichte', style: text.labelLarge),
                    T(
                      fang.geschichte,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (fang.geschichte.length > 150)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text('📖 ${fisch?.name ?? ''}'),
                              content: SingleChildScrollView(
                                  child: T(fang.geschichte)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const T('Schließen'),
                                ),
                              ],
                            ),
                          ),
                          child: const T('Weiterlesen'),
                        ),
                      ),
                  ],
                  ?unten,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _gewicht(int g) => g >= 1000
      ? '${(g / 1000).toStringAsFixed(1).replaceAll('.', ',')} kg'
      : '$g g';
}

class FangFormular extends StatefulWidget {
  const FangFormular(
      {super.key,
      this.fang,
      this.vorGewaesser,
      this.vorKoeder,
      this.vorFischId,
      this.nurPrivat = false});

  /// Kinder-Modus: Fang bleibt privat, kein Schalter „Öffentlich teilen“.
  final bool nurPrivat;

  final Fang? fang;

  /// Vorbelegung für einen neuen Fang (z. B. aus Live-Angeln).
  final String? vorGewaesser;
  final String? vorKoeder;

  /// Vorbelegte Fischart (z. B. aus der Foto-Bestimmung).
  final String? vorFischId;

  @override
  State<FangFormular> createState() => _FangFormularState();
}

class _FangFormularState extends State<FangFormular> {
  late String _fischId = widget.fang?.fischId ??
      (widget.vorFischId != null && fischById(widget.vorFischId!) != null
          ? widget.vorFischId!
          : fische.first.id);
  late DateTime _datum = widget.fang?.datum ?? DateTime.now();
  late bool _zurueck = widget.fang?.zurueckgesetzt ?? false;
  late bool _oeffentlich =
      widget.nurPrivat ? false : widget.fang?.oeffentlich ?? true;
  late Bundesland _land = Bundesland.ausName(widget.fang?.bundesland) ??
      SpeicherScope.of(context).bundesland;
  late final _laenge = TextEditingController(
    text: _zahlText(widget.fang?.laengeCm),
  );
  late final _gewicht =
      TextEditingController(text: widget.fang?.gewichtG?.toString() ?? '');
  late final _gewaesser = TextEditingController(
      text: widget.fang?.gewaesser ?? widget.vorGewaesser ?? '');
  late final _koeder = TextEditingController(
      text: widget.fang?.koeder ?? widget.vorKoeder ?? '');
  late final _notiz = TextEditingController(text: widget.fang?.notiz ?? '');
  late final _ausruestung =
      TextEditingController(text: widget.fang?.ausruestung ?? '');
  late final _geschichte =
      TextEditingController(text: widget.fang?.geschichte ?? '');
  List<String> _meineAusruestung = const [];
  Uint8List? _neuesFoto;
  bool _fotoEntfernen = false;
  Uint8List? _neuesVideo;
  bool _videoEntfernen = false;
  bool _videoLaedt = false;

  Future<void> _videoAufnehmen(ImageSource quelle) async {
    setState(() => _videoLaedt = true);
    try {
      final bytes = await videoWaehlen(quelle);
      if (bytes != null && mounted) {
        setState(() {
          _neuesVideo = bytes;
          _videoEntfernen = false;
        });
      }
    } catch (e) {
      if (mounted) meldung(context, '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _videoLaedt = false);
    }
  }
  bool _speichert = false;

  /// Austro AI bestimmt gerade die Art auf dem Foto.
  bool _erkennt = false;

  Future<void> _artErkennen() async {
    final bild = _neuesFoto;
    if (bild == null || _erkennt) return;
    if (!await kiEinwilligung(context) || !mounted) return;
    if (!await kiFotoGratis(context) || !mounted) return;
    final konto = KontoScope.of(context);
    setState(() => _erkennt = true);
    try {
      final e = await petriKi.fotoBestimmen(bild, konto: konto);
      if (!mounted) return;
      final f = e.fischId == null ? null : fischById(e.fischId!);
      if (e.erkannt && f != null) {
        setState(() => _fischId = f.id);
        meldung(context,
            trx('Austro AI erkennt: {} ({})', [f.name.split(' (').first, e.sicherheitText]));
      } else {
        meldung(
            context,
            e.hinweis.isEmpty
                ? 'Austro AI erkennt auf dem Foto keinen Fisch.'
                : e.hinweis);
      }
    } on KiFehler catch (e) {
      if (mounted) meldung(context, e.text);
    } finally {
      if (mounted) setState(() => _erkennt = false);
    }
  }
  bool _loescht = false;
  String? _neueId;
  LatLng? _ort;
  bool _ortGeaendert = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = KontoScope.of(context)?.uid;
      if (uid == null) return;
      fangDienst.ausruestung(uid).first.then((l) {
        if (mounted) {
          setState(() => _meineAusruestung = [for (final a in l) a.name]);
        }
      }).catchError((_) {});
    });
    final f = widget.fang;
    if (f != null && f.uid.isNotEmpty) {
      fangDienst.fangorte(f.uid).first.then((orte) {
        if (mounted && orte[f.id] != null && !_ortGeaendert) {
          setState(() => _ort = orte[f.id]);
        }
      }).catchError((_) {});
    }
  }

  /// Ort für das Wetter: eigener Fangort, sonst das Gewässer, sonst Braunau.
  LatLng get _wetterOrt {
    if (_ort != null) return _ort!;
    return alleGewaesser.zuName(_gewaesser.text)?.position ?? braunau;
  }

  bool get _online => KontoScope.of(context)?.angemeldet ?? false;

  /// Am PC gibt es nur die Bildauswahl, keine Kamera.
  bool get _hatKamera =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void dispose() {
    for (final c in [_laenge, _gewicht, _gewaesser, _koeder, _notiz,
        _ausruestung, _geschichte]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Warnung, wenn der Fisch geschont oder untermaßig ist.
  String? _warnung() {
    if (_zurueck) return null;
    final regel = fischById(_fischId)!.regel(_land);
    if (regel.istGeschont(_datum) == true) {
      return trx('Achtung: Dieser Fisch hat am {} Schonzeit in {} – zurücksetzen!', [datumText(_datum), _land.name]);
    }
    final laenge = double.tryParse(_laenge.text.replaceAll(',', '.'));
    final mindest = regel.mindestmassCm;
    if (laenge != null && mindest != null && laenge < mindest) {
      return trx('Achtung: Unter dem Brittelmaß von {} cm in {} – zurücksetzen!', [mindest, _land.name]);
    }
    return null;
  }

  Future<void> _fotoWaehlen(ImageSource quelle) async {
    final datei = await ImagePicker().pickImage(
      source: quelle,
      maxWidth: 900,
      maxHeight: 900,
      imageQuality: 60,
    );
    if (datei == null) return;
    final bytes = await datei.readAsBytes();
    setState(() {
      _neuesFoto = bytes;
      _fotoEntfernen = false;
    });
  }

  Fang _ausFormular(String id) {
    final konto = KontoScope.of(context);
    return Fang(
      id: id,
      fischId: _fischId,
      datum: _datum,
      laengeCm: _laengeWert(_laenge.text),
      gewichtG: _gewichtWert(_gewicht.text),
      gewaesser: _gewaesser.text.trim(),
      bundesland: _land.name,
      koeder: _koeder.text.trim(),
      notiz: _notiz.text.trim(),
      zurueckgesetzt: _zurueck,
      ausruestung: _ausruestung.text.trim(),
      geschichte: _geschichte.text.trim(),
      verein: konto?.verein ?? '',
      uid: konto?.uid ?? '',
      nutzerName: konto?.name ?? '',
      oeffentlich: _oeffentlich,
      wetter: widget.fang?.datum == _datum ? widget.fang?.wetter : null,
    );
  }

  /// Prüft Länge und Gewicht. Gibt eine Fehlermeldung zurück oder null.
  String? _zahlenFehler() {
    final l = _laenge.text.trim();
    if (l.isNotEmpty) {
      final wert = _laengeWert(l);
      if (wert == null) return 'Die Länge ist keine Zahl (z. B. 45 oder 45,5).';
      if (wert < 1 || wert > 300) return 'Die Länge muss zwischen 1 und 300 cm liegen.';
    }
    final g = _gewicht.text.trim();
    if (g.isNotEmpty) {
      final wert = _gewichtWert(g);
      if (wert == null) return 'Das Gewicht bitte in Gramm als ganze Zahl (z. B. 2300).';
      if (wert < 1 || wert > 150000) return 'Das Gewicht muss zwischen 1 g und 150 kg liegen.';
    }
    return null;
  }

  /// Gratis-Grenze für Fotos (nur mit Schalter `premium` und ohne
  /// Premium). Gibt false zurück, wenn nicht gespeichert werden soll.
  Future<bool> _fotoLimitPruefen() async {
    if (!_online || _neuesFoto == null) return true;
    if (!funktionAn('premium') || hatPremium(context)) return true;
    final uid = KontoScope.of(context)?.uid;
    if (uid == null) return true;
    List<Fang> meine;
    try {
      meine = await fangDienst
          .meineFaenge(uid)
          .first
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      return true; // Im Zweifel nicht blockieren.
    }
    if (!mounted) return false;
    if (fotoErlaubt(
        faenge: meine,
        datum: _datum,
        fangId: widget.fang?.id,
        premiumSchalter: true,
        premium: false)) {
      return true;
    }
    final wahl = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('📸 Foto-Grenze erreicht'),
        content: Text(trx(
            'Gratis kannst du {} Fänge pro Monat mit Foto speichern. Mit '
            'Premium sind es unbegrenzt viele – dazu Darf-ich-Check und '
            'Statistik mit PDF.',
            [gratisFotosProMonat])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, 'ohne'),
              child: const T('Ohne Foto speichern')),
          FilledButton(
              onPressed: () => Navigator.pop(context, 'premium'),
              child: const T('⭐ Premium ansehen')),
        ],
      ),
    );
    if (!mounted) return false;
    if (wahl == 'ohne') {
      setState(() => _neuesFoto = null);
      return true;
    }
    if (wahl == 'premium') {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const PremiumScreen()));
    }
    return false;
  }

  Future<void> _speichern() async {
    final fehler = _zahlenFehler();
    if (fehler != null) {
      meldung(context, fehler);
      return;
    }
    if (!await _fotoLimitPruefen() || !mounted) return;
    setState(() => _speichert = true);
    try {
      final Fang gespeichert;
      if (_online) {
        if (widget.fang == null) _neueId ??= fangDienst.neueFangId();
        var fang = _ausFormular(widget.fang?.id ?? _neueId!);
        // Wetter zur Fangzeit automatisch dazuholen (wenn noch keins da ist).
        if (fang.wetter == null || _ortGeaendert) {
          final w = await wetterZurZeit(_wetterOrt, _datum);
          if (w != null) fang = fang.kopie(wetter: w);
        }
        final id = await fangDienst.speichern(
          fang,
          vorher: widget.fang,
          foto: _neuesFoto,
          fotoEntfernen: _fotoEntfernen,
          video: _neuesVideo,
          videoEntfernen: _videoEntfernen,
          neueId: _neueId,
        );
        if (_ortGeaendert) {
          await fangDienst.fangortSpeichern(fang.uid, id, _ort);
        }
        gespeichert = fang;
      } else {
        final speicher = SpeicherScope.of(context);
        gespeichert = _ausFormular(widget.fang?.id ?? speicher.neueId());
        await speicher.fangSpeichern(gespeichert);
      }
      // Der gespeicherte Fang als Ergebnis (z. B. für Live-Angeln).
      if (mounted) Navigator.pop(context, gespeichert);
    } catch (e) {
      if (mounted) {
        setState(() => _speichert = false);
        meldung(context, trx('Speichern fehlgeschlagen: {}', [e]));
      }
    }
  }

  Future<void> _loeschen() async {
    if (_loescht) return;
    final fang = widget.fang!;
    final ja = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Fang löschen?'),
        content: const T(
            'Der Fang wird samt Foto und Video endgültig gelöscht.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const T('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const T('Löschen'),
          ),
        ],
      ),
    );
    if (ja != true || !mounted) return;
    setState(() => _loescht = true);
    try {
      if (_online) {
        await fangDienst.loeschen(fang);
      } else {
        await SpeicherScope.of(context).fangLoeschen(fang.id);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _loescht = false);
        meldung(context, trx('Löschen hat nicht geklappt: {}', [e]));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final warnung = _warnung();
    final online = _online;
    final zeigeAltesFoto =
        widget.fang?.hatFoto == true && _neuesFoto == null && !_fotoEntfernen;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(widget.fang == null ? 'Neuer Fang' : 'Fang bearbeiten')),
        actions: [
          if (widget.fang != null)
            IconButton(
              tooltip: tr('Als Bild teilen'),
              icon: const Icon(Icons.share_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => StoryScreen(widget.fang!))),
            ),
          if (widget.fang?.oeffentlich == true && funktionAn('fang_link'))
            IconButton(
              tooltip: tr('Link teilen'),
              icon: const Icon(Icons.link),
              onPressed: () => fangLinkTeilen(widget.fang!.id,
                  (fischById(widget.fang!.fischId)?.name ?? 'Fang')
                      .split(' (')
                      .first),
            ),
          if (widget.fang != null)
            IconButton(
              tooltip: tr('Löschen'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _loescht || _speichert ? null : _loeschen,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (online) ...[
            if (_neuesFoto != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(_neuesFoto!, height: 220,
                    fit: BoxFit.cover),
              )
            else if (zeigeAltesFoto)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FangFoto(widget.fang!.id),
              ),
            Row(
              children: [
                if (_hatKamera)
                  TextButton.icon(
                    onPressed: () => _fotoWaehlen(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const T('Foto'),
                  ),
                TextButton.icon(
                  onPressed: () => _fotoWaehlen(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const T('Galerie'),
                ),
                if (_neuesFoto != null || zeigeAltesFoto)
                  IconButton(
                    tooltip: tr('Foto entfernen'),
                    onPressed: () => setState(() {
                      _neuesFoto = null;
                      _fotoEntfernen = true;
                    }),
                    icon: const Icon(Icons.hide_image_outlined),
                  ),
              ],
            ),
            if (_neuesFoto != null && funktionAn('ki') && funktionAn('ki_formular'))
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: _erkennt ? null : _artErkennen,
                  icon: _erkennt
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_awesome_outlined),
                  label: Text(tr(_erkennt
                      ? 'Austro AI schaut genau hin …'
                      : 'Fischart per KI erkennen')),
                ),
              ),
            if (videoMoeglich) ...[
              if (_neuesVideo != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: VideoAbspieler(
                      key: ValueKey(_neuesVideo!.length), bytes: _neuesVideo),
                )
              else if (widget.fang?.hatVideo == true && !_videoEntfernen)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: T('🎬 Dieser Fang hat ein Video.'),
                ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (_videoLaedt)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  else ...[
                    TextButton.icon(
                      onPressed: () => _videoAufnehmen(ImageSource.camera),
                      icon: const Icon(Icons.videocam),
                      label: const T('Video (max. 10 s)'),
                    ),
                    TextButton.icon(
                      onPressed: () => _videoAufnehmen(ImageSource.gallery),
                      icon: const Icon(Icons.video_library),
                      label: const T('Aus Galerie'),
                    ),
                  ],
                  if (_neuesVideo != null ||
                      (widget.fang?.hatVideo == true && !_videoEntfernen))
                    IconButton(
                      tooltip: tr('Video entfernen'),
                      onPressed: () => setState(() {
                        _neuesVideo = null;
                        _videoEntfernen = true;
                      }),
                      icon: const Icon(Icons.videocam_off_outlined),
                    ),
                ],
              ),
            ],
          ],
          DropdownButtonFormField<String>(
            // Neu aufbauen, wenn die Art von außen (KI) gesetzt wird.
            key: ValueKey(_fischId),
            initialValue: _fischId,
            // Lange Artnamen kürzen statt über den Rand zu ragen.
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Fischart')),
            items: [
              for (final f in fische)
                DropdownMenuItem(
                    value: f.id,
                    child: T(f.name, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _fischId = v!),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _laenge,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Länge (cm)'),
                    suffixIcon: !funktionAn('laenge_foto')
                        ? null
                        : IconButton(
                      tooltip: tr('Per Foto messen'),
                      icon: const Icon(Icons.straighten),
                      onPressed: () async {
                        final cm = await Navigator.of(context).push<double>(
                            MaterialPageRoute(
                                builder: (_) => const MessenScreen()));
                        if (cm != null && context.mounted) {
                          setState(() => _laenge.text = cm.toStringAsFixed(0));
                          meldung(context, tr('Länge per Foto geschätzt – '
                              'im Zweifel mit dem Maßband nachmessen.'));
                        }
                      },
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _gewicht,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: tr('Gewicht (g)')),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          _GewichtVorschlag(
            fischId: _fischId,
            laenge: _laengeWert(_laenge.text),
            sichtbar: _gewicht.text.trim().isEmpty,
            uebernehmen: (g) => setState(() => _gewicht.text = '$g'),
          ),
          const SizedBox(height: 12),
          GewaesserFeld(
            anfang: _gewaesser.text,
            geaendert: (name, g) {
              _gewaesser.text = name;
              if (g != null && g.land != _land) setState(() => _land = g.land);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Bundesland>(
            key: ValueKey(_land),
            initialValue: _land,
            decoration: InputDecoration(labelText: tr('Bundesland')),
            items: [
              for (final b in sichtbareLaender(_land))
                DropdownMenuItem(value: b, child: T(b.name)),
            ],
            onChanged: (v) => setState(() => _land = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _koeder,
            decoration: InputDecoration(
              labelText: tr('Köder'),
              suffixIcon: online
                  ? IconButton(
                      tooltip: tr('Aus der Köder-Box'),
                      icon: const Icon(Icons.phishing),
                      onPressed: () async {
                        final k = await Navigator.of(context).push<String>(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const KoederScreen(auswahl: true)),
                        );
                        if (k != null) setState(() => _koeder.text = k);
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today),
                  title: Text(tr(datumText(_datum))),
                  subtitle: const T('Datum'),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _datum,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) {
                      setState(() => _datum = DateTime(d.year, d.month, d.day,
                          _datum.hour, _datum.minute));
                    }
                  },
                ),
              ),
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(tr(uhrText(_datum))),
                  subtitle: const T('Uhrzeit'),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(_datum),
                    );
                    if (t != null) {
                      setState(() => _datum = DateTime(_datum.year,
                          _datum.month, _datum.day, t.hour, t.minute));
                    }
                  },
                ),
              ),
            ],
          ),
          if (online)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.place_outlined),
              title: Text(tr(_ort == null
                  ? 'Fangort auf der Karte wählen (optional)'
                  : 'Fangort gewählt ✓')),
              subtitle: const T('Bleibt privat – nur du siehst ihn. Auch der Betreiber kann darauf zugreifen.'),
              trailing: _ort == null
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      tooltip: tr('Ort entfernen'),
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _ort = null;
                        _ortGeaendert = true;
                      }),
                    ),
              onTap: () async {
                final p = await Navigator.of(context).push<LatLng>(
                  MaterialPageRoute(builder: (_) => OrtWaehlen(start: _ort)),
                );
                if (p != null) {
                  setState(() {
                    _ort = p;
                    _ortGeaendert = true;
                  });
                }
              },
            ),
          if (widget.fang?.wetter case final w?)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(trx('Wetter beim Fang: {}', [wetterKurz(w)])),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const T('Zurückgesetzt'),
            subtitle: const T('Catch & Release – Tipps unter Statistik'),
            value: _zurueck,
            onChanged: (v) => setState(() => _zurueck = v),
          ),
          if (online && !widget.nurPrivat)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const T('Öffentlich teilen'),
              subtitle: const T('In der Community sichtbar'),
              value: _oeffentlich,
              onChanged: (v) => setState(() => _oeffentlich = v),
            ),
          TextField(
            controller: _notiz,
            maxLines: 3,
            maxLength: 500,
            decoration: InputDecoration(labelText: tr('Notiz (Wetter …)')),
          ),
          Autocomplete<String>(
            initialValue: TextEditingValue(text: _ausruestung.text),
            optionsBuilder: (v) => _meineAusruestung.where((n) =>
                n.toLowerCase().contains(v.text.toLowerCase())),
            onSelected: (v) => _ausruestung.text = v,
            fieldViewBuilder: (context, controller, focus, _) => TextField(
              controller: controller,
              focusNode: focus,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: tr('Ausrüstung (optional)'),
                hintText: tr('z. B. Spinnrute 2,40 m'),
                counterText: '',
              ),
              onChanged: (v) => _ausruestung.text = v,
            ),
          ),
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            initiallyExpanded: _geschichte.text.isNotEmpty,
            leading: const Icon(Icons.auto_stories_outlined),
            title: const T('Fang-Geschichte erzählen (optional)'),
            children: [
              TextField(
                controller: _geschichte,
                maxLines: 8,
                minLines: 4,
                maxLength: 3000,
                decoration: InputDecoration(
                  hintText: tr('Wie war der Drill? Was ist passiert? '
                      'Geschichten werden im Feed hervorgehoben.'),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          if (warnung != null) ...[
            const SizedBox(height: 12),
            HinweisKarte(warnung, icon: Icons.warning_amber),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _speichert ? null : _speichern,
            child: _speichert
                ? const SizedBox.square(
                    dimension: 20, child: CircularProgressIndicator())
                : const T('Speichern'),
          ),
        ],
      ),
    );
  }
}

/// „≈ 1,6 kg geschätzt“ aus Länge und Fischart – mit einem Tipp übernehmen.
class _GewichtVorschlag extends StatelessWidget {
  const _GewichtVorschlag({
    required this.fischId,
    required this.laenge,
    required this.sichtbar,
    required this.uebernehmen,
  });

  final String fischId;
  final double? laenge;
  final bool sichtbar;
  final void Function(int) uebernehmen;

  @override
  Widget build(BuildContext context) {
    final g = laenge == null ? null : gewichtSchaetzen(fischId, laenge!);
    if (!sichtbar || g == null || !funktionAn('gewicht_schaetzen')) {
      return const SizedBox.shrink();
    }
    final text = g >= 1000
        ? '${(g / 1000).toStringAsFixed(1).replaceAll('.', ',')} kg'
        : '$g g';
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: () => uebernehmen(g),
        icon: const Icon(Icons.scale_outlined, size: 18),
        label: Text(trx('≈ {} geschätzt{} – übernehmen', [text, gewichtGenau(fischId) ? '' : ' (grob)'])),
      ),
    );
  }
}

/// 45 → "45", 45.5 → "45,5" (nichts runden, sonst ändert Bearbeiten die Länge).
String _zahlText(double? wert) {
  if (wert == null) return '';
  if (wert == wert.roundToDouble()) return wert.toStringAsFixed(0);
  return wert.toString().replaceAll('.', ',');
}

/// "45,5" oder "45.5" → 45.5; leer → null; Unsinn → null.
double? _laengeWert(String text) {
  final t = text.trim().replaceAll(' ', '').replaceAll(',', '.');
  return t.isEmpty ? null : double.tryParse(t);
}

/// Gramm: "2300", "2.300" oder "2 300" → 2300; leer/Unsinn → null.
int? _gewichtWert(String text) {
  final t = text.trim().replaceAll(' ', '').replaceAll('.', '');
  return t.isEmpty ? null : int.tryParse(t);
}
