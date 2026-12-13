import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n/sprache.dart';
import '../main.dart';
import '../services/fern_konfig.dart';
import '../services/sachpreis.dart';
import 'widgets.dart';

/// Gewinner eines Sachpreises geben Name und Adresse für den Versand ein.
class AdresseScreen extends StatefulWidget {
  const AdresseScreen({super.key, this.monat = '', this.preis = ''});

  /// Monat des Gewinns (yyyy-mm) und Preis – werden mitgespeichert.
  final String monat;
  final String preis;

  @override
  State<AdresseScreen> createState() => _AdresseScreenState();
}

class _AdresseScreenState extends State<AdresseScreen> {
  final _name = TextEditingController();
  final _strasse = TextEditingController();
  final _plz = TextEditingController();
  final _ort = TextEditingController();
  final _land = TextEditingController(text: 'Österreich');
  bool _laedt = true;
  bool _sendet = false;
  bool _zugestimmt = false;
  bool _gespeichert = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _laden());
  }

  Future<void> _laden() async {
    final uid = KontoScope.of(context)?.uid;
    if (uid != null) {
      try {
        final a = await sachpreisDienst.laden(uid);
        if (a != null) {
          _name.text = a.name;
          _strasse.text = a.strasse;
          _plz.text = a.plz;
          _ort.text = a.ort;
          _land.text = a.land;
          _gespeichert = true;
          _zugestimmt = true;
        }
      } catch (_) {}
    }
    if (mounted) setState(() => _laedt = false);
  }

  @override
  void dispose() {
    for (final c in [_name, _strasse, _plz, _ort, _land]) {
      c.dispose();
    }
    super.dispose();
  }

  Adresse get _adresse => Adresse(
        name: _name.text,
        strasse: _strasse.text,
        plz: _plz.text,
        ort: _ort.text,
        land: _land.text,
        monat: widget.monat,
        preis: widget.preis,
      );

  Future<void> _speichern() async {
    final uid = KontoScope.of(context)?.uid;
    if (uid == null) return;
    final fehler = adresseFehler(_adresse);
    if (fehler != null) return meldung(context, fehler);
    if (!_zugestimmt) {
      return meldung(context, 'Bitte den Teilnahmebedingungen zustimmen.');
    }
    setState(() => _sendet = true);
    try {
      await sachpreisDienst.speichern(uid, _adresse);
      if (!mounted) return;
      meldung(context, 'Adresse gespeichert – danke! 🎁');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) meldung(context, trx('Fehler: {}', [e]));
    } finally {
      if (mounted) setState(() => _sendet = false);
    }
  }

  Future<void> _loeschen() async {
    final uid = KontoScope.of(context)?.uid;
    if (uid == null || !await loeschenBestaetigen(context, 'Adresse')) return;
    try {
      await sachpreisDienst.loeschen(uid);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) meldung(context, trx('Fehler: {}', [e]));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('sachpreis_adresse')) {
      return const FunktionAusSeite('Adresse für Sachpreise');
    }
    final text = Theme.of(context).textTheme;
    Widget feld(TextEditingController c, String label,
            {TextInputType? typ, List<String>? autofill}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextField(
            controller: c,
            keyboardType: typ,
            autofillHints: autofill,
            maxLength: 100,
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
            decoration: InputDecoration(labelText: tr(label), counterText: ''),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const T('Adresse für den Sachpreis')),
      body: _laedt
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.preis.isNotEmpty)
                  Card(
                    child: ListTile(
                      leading: const Text('🎁', style: TextStyle(fontSize: 28)),
                      title: Text(widget.preis),
                      subtitle: const T('Dein Sachpreis'),
                    ),
                  ),
                const HinweisKarte(
                  'Wir verwenden Name und Adresse nur für den Versand des '
                  'Gewinns und löschen sie danach. Nur du und der Betreiber '
                  'können sie sehen.',
                  icon: Icons.lock_outline,
                ),
                const SizedBox(height: 12),
                feld(_name, 'Vor- und Nachname',
                    autofill: const [AutofillHints.name]),
                feld(_strasse, 'Straße und Hausnummer',
                    autofill: const [AutofillHints.fullStreetAddress]),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: feld(_plz, 'PLZ',
                          typ: TextInputType.number,
                          autofill: const [AutofillHints.postalCode]),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: feld(_ort, 'Ort',
                          autofill: const [AutofillHints.addressCity]),
                    ),
                  ],
                ),
                feld(_land, 'Land',
                    autofill: const [AutofillHints.countryName]),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _zugestimmt,
                  onChanged: (v) => setState(() => _zugestimmt = v ?? false),
                  title: const T('Ich habe die Teilnahmebedingungen gelesen '
                      'und stimme zu. Unter 14: Meine Eltern sind '
                      'einverstanden.'),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.article_outlined),
                  label: const T('Teilnahmebedingungen lesen'),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TeilnahmeScreen())),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.save),
                  label: const T('Speichern'),
                  onPressed: _sendet ? null : _speichern,
                ),
                if (_gespeichert) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.delete_outline),
                    label: const T('Adresse löschen'),
                    onPressed: _sendet ? null : _loeschen,
                  ),
                ],
                const SizedBox(height: 8),
                T('Kein Sachpreis gewünscht? Dann einfach nichts eintragen.',
                    style: text.bodySmall),
              ],
            ),
    );
  }
}

/// Teilnahmebedingungen der Monatswertung (Text in der App).
class TeilnahmeScreen extends StatelessWidget {
  const TeilnahmeScreen({super.key});

  static const abschnitte = <(String, String)>[
    (
      'Veranstalter',
      'Die Monatswertung wird vom Betreiber der App Austro Angler '
          'veranstaltet (Kontakt siehe Impressum). Google und andere '
          'Plattformen sind keine Sponsoren und stehen in keiner Verbindung '
          'mit dem Gewinnspiel.',
    ),
    (
      'Teilnahme',
      'Teilnehmen kann jeder mit Konto, kostenlos und ohne Kauf. Es zählen '
          'öffentlich geteilte Fänge des jeweiligen Monats. Mindestalter 14 '
          'Jahre – wer jünger ist, braucht die Einwilligung der Eltern bzw. '
          'Erziehungsberechtigten.',
    ),
    (
      'Wertung und Gewinne',
      'Die Plätze ergeben sich aus den Punkten der Monatsrangliste. Die Top '
          '10 werden vor der Vergabe von Hand geprüft. Unglaubwürdige, '
          'verbotene oder manipulierte Fänge werden nicht gewertet. Premium-'
          'Tage werden automatisch gutgeschrieben. Sachpreise werden von '
          'Sponsoren bereitgestellt und an die angegebene Adresse versendet. '
          'Eine Barablöse ist nicht möglich.',
    ),
    (
      'Adresse und Datenschutz',
      'Für den Versand eines Sachpreises fragen wir Name und Postadresse ab. '
          'Diese Daten verwenden wir nur für den Versand, geben sie höchstens '
          'an den Sponsor zum Versand weiter und löschen sie nach dem '
          'Versand. Wer innerhalb von 4 Wochen keine Adresse angibt, '
          'verzichtet auf den Sachpreis. Mehr in der Datenschutzerklärung.',
    ),
    (
      'Haftung',
      'Alle Angaben ohne Gewähr. Für Verlust oder Beschädigung beim Versand '
          'übernehmen wir keine Haftung. Der Veranstalter kann die Wertung '
          'aus wichtigem Grund ändern oder beenden.',
    ),
    (
      'Rechtsweg',
      'Der Rechtsweg ist ausgeschlossen. Es gilt österreichisches Recht.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const T('Teilnahmebedingungen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (titel, inhalt) in abschnitte) ...[
            T(titel, style: text.titleMedium),
            const SizedBox(height: 4),
            T(inhalt),
            const SizedBox(height: 16),
          ],
          TextButton(
            onPressed: () => webseiteOeffnen('datenschutz'),
            child: const T('Datenschutzerklärung öffnen'),
          ),
        ],
      ),
    );
  }
}

/// Nur Admin: eingegangene Adressen für den Versand.
class AdressenAdminScreen extends StatefulWidget {
  const AdressenAdminScreen({super.key});

  @override
  State<AdressenAdminScreen> createState() => _AdressenAdminScreenState();
}

class _AdressenAdminScreenState extends State<AdressenAdminScreen> {
  late Future<Map<String, Adresse>> _adressen = sachpreisDienst.alle();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adressen für Sachpreise')),
      body: FutureBuilder<Map<String, Adresse>>(
        future: _adressen,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Fehler: ${snap.error}'));
          }
          final liste = snap.data?.entries.toList();
          if (liste == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (liste.isEmpty) {
            return const Center(child: Text('Keine Adressen.'));
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              const Text('Nach dem Versand bitte löschen (Datenschutz).'),
              for (final e in liste)
                Card(
                  child: ListTile(
                    title: Text(e.value.etikett),
                    subtitle: Text([
                      if (e.value.monat.isNotEmpty) e.value.monat,
                      if (e.value.preis.isNotEmpty) e.value.preis,
                    ].join(' · ')),
                    isThreeLine: true,
                    trailing: Wrap(
                      children: [
                        IconButton(
                          tooltip: 'Kopieren',
                          icon: const Icon(Icons.copy),
                          onPressed: () => Clipboard.setData(
                              ClipboardData(text: e.value.etikett)),
                        ),
                        IconButton(
                          tooltip: 'Versendet – löschen',
                          icon: const Icon(Icons.local_shipping_outlined),
                          onPressed: () async {
                            if (!await loeschenBestaetigen(
                                context, 'Adresse')) {
                              return;
                            }
                            await sachpreisDienst.loeschen(e.key);
                            setState(
                                () => _adressen = sachpreisDienst.alle());
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
