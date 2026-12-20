import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../i18n/sprache.dart';
import '../services/ki.dart';
import 'widgets.dart';

/// Beispielfragen für den Admin.
const austroAiAdminBeispiele = [
  'Wie viele neue Nutzer gab es diese Woche?',
  'Welche Meldungen sind offen?',
  'Wer hat die meisten Fänge?',
  'Gibt es auffällige oder unglaubwürdige Fänge?',
  'Wer hat Premium oder ein Abo?',
];

/// Austro AI (Admin): Chat, der alle Daten der App kennt. Nur Lesen – die
/// Cloud Function `austroAiAdmin` prüft den Admin und kann nichts ändern.
class AustroAiAdminScreen extends StatefulWidget {
  const AustroAiAdminScreen({super.key});

  static const adresse = 'https://europe-west3-austro-angler-202495bd'
      '.cloudfunctions.net/austroAiAdmin';

  /// Nur für Tests: Antwort des Servers (Status, JSON).
  @visibleForTesting
  static Future<(int, Map<String, dynamic>)> Function(Map<String, dynamic>)?
      testServer;

  @override
  State<AustroAiAdminScreen> createState() => _AustroAiAdminScreenState();
}

class _AustroAiAdminScreenState extends State<AustroAiAdminScreen> {
  final _eingabe = TextEditingController();
  final _liste = ScrollController();
  final List<KiNachricht> _verlauf = [];
  bool _denkt = false;

  @override
  void dispose() {
    _eingabe.dispose();
    _liste.dispose();
    super.dispose();
  }

  Future<(int, Map<String, dynamic>)> _senden(Map<String, dynamic> body) async {
    final test = AustroAiAdminScreen.testServer;
    if (test != null) return test(body);
    final nutzer = FirebaseAuth.instance.currentUser;
    if (nutzer == null) return (401, <String, dynamic>{});
    final token = await nutzer.getIdToken();
    final r = await http
        .post(
          Uri.parse(AustroAiAdminScreen.adresse),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 170));
    Map<String, dynamic> d = const {};
    try {
      d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {}
    return (r.statusCode, d);
  }

  Future<void> _fragen(String text) async {
    final f = text.trim();
    if (f.isEmpty || _denkt) return;
    _eingabe.clear();
    setState(() {
      _verlauf.add((vonMir: true, text: f));
      _denkt = true;
    });
    _nachUnten();
    String? fehler;
    try {
      // Der Server nimmt bis zu 20 Nachrichten; die erste muss eine Frage sein.
      var schicken = _verlauf.length > 19
          ? _verlauf.sublist(_verlauf.length - 19)
          : List.of(_verlauf);
      if (!schicken.first.vonMir) schicken = schicken.sublist(1);
      final (status, d) = await _senden({
        'verlauf': [
          for (final n in schicken)
            {'rolle': n.vonMir ? 'nutzer' : 'petri', 'text': n.text},
        ],
      });
      final antwort = d['antwort'];
      if (status == 200 && antwort is String && antwort.trim().isNotEmpty) {
        _verlauf.add((vonMir: false, text: antwort.trim()));
      } else {
        fehler = switch (status) {
          401 => 'Bitte melde dich neu an.',
          403 => 'Nur für den Admin.',
          404 => 'Die Cloud Function „austroAiAdmin“ ist noch nicht '
              'hochgeladen (siehe functions/README.md).',
          503 => d['fehler'] == 'nicht eingerichtet'
              ? 'Vertex AI ist noch nicht eingerichtet (siehe functions/README.md).'
              : 'Austro AI ist gerade ausgelastet. Probier es gleich nochmal.',
          _ => 'Das hat nicht geklappt. Probier es nochmal.',
        };
      }
    } catch (e) {
      debugPrint('Austro AI (Admin): $e');
      fehler = 'Keine Verbindung – Austro AI braucht Internet.';
    }
    if (!mounted) return;
    setState(() {
      if (fehler != null) {
        _verlauf.removeLast();
        _eingabe.text = f;
      }
      _denkt = false;
    });
    if (fehler != null) meldung(context, tr(fehler));
    _nachUnten();
  }

  void _nachUnten() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_liste.hasClients) {
        _liste.animateTo(_liste.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final schema = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const T('Austro AI (Admin)'),
        actions: [
          if (_verlauf.isNotEmpty)
            IconButton(
              tooltip: tr('Neuer Chat'),
              icon: const Icon(Icons.refresh),
              onPressed: _denkt ? null : () => setState(_verlauf.clear),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _liste,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              children: [
                if (_verlauf.isEmpty) ...[
                  const T(
                      'Austro AI kennt hier alle Daten der App: Konten, '
                      'öffentliche und private Fänge, Meldungen, Wünsche, '
                      'Premium und Sperren. Sie kann nur lesen, nichts ändern.'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final b in austroAiAdminBeispiele)
                        ActionChip(label: T(b), onPressed: () => _fragen(b)),
                    ],
                  ),
                ],
                for (final n in _verlauf)
                  Align(
                    alignment: n.vonMir
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.86),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: n.vonMir
                            ? schema.primary
                            : schema.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: SelectableText(
                        n.text.replaceAll('**', ''),
                        style: text.bodyLarge?.copyWith(
                            color: n.vonMir
                                ? schema.onPrimary
                                : schema.onSurface),
                      ),
                    ),
                  ),
                if (_denkt)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        ),
                        const SizedBox(width: 10),
                        T('Austro AI denkt nach …', style: text.bodyMedium),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Material(
            color: schema.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _eingabe,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _fragen,
                        decoration: InputDecoration(
                          hintText: tr('Frag Austro AI …'),
                          counterText: '',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      tooltip: tr('Senden'),
                      icon: const Icon(Icons.arrow_upward),
                      onPressed: _denkt ? null : () => _fragen(_eingabe.text),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
