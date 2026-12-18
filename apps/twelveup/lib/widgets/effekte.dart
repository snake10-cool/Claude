import 'dart:math';

import 'package:flutter/material.dart';

/// Banner-Verläufe für Profil- und App-Seiten.
const bannerVerlaeufe = <List<Color>>[
  [Color(0xFFF6B93B), Color(0xFFE58E26)], // Honig
  [Color(0xFF1E3C72), Color(0xFF2A5298)], // Nachtblau
  [Color(0xFF11998E), Color(0xFF38EF7D)], // Minze
  [Color(0xFFDA4453), Color(0xFF89216B)], // Beere
  [Color(0xFF232526), Color(0xFF414345)], // Graphit
  [Color(0xFFFF7E5F), Color(0xFFFEB47B)], // Pfirsich
  [Color(0xFF654EA3), Color(0xFFEAAFC8)], // Lavendel
  [Color(0xFF00B4DB), Color(0xFF0083B0)], // Ozean
];

/// Animierter Hintergrund: Waben, Sterne, Wellen, Glühwürmchen …
/// Bei „Bewegung reduzieren“ in Android bleibt er stehen.
class EffektHintergrund extends StatefulWidget {
  const EffektHintergrund({
    super.key,
    required this.art,
    required this.farbe,
    this.child,
  });

  final String art;
  final Color farbe;
  final Widget? child;

  @override
  State<EffektHintergrund> createState() => _EffektHintergrundState();
}

class _EffektHintergrundState extends State<EffektHintergrund>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ruhig = MediaQuery.of(context).disableAnimations;
    if (widget.art == 'keiner' || ruhig) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.art == 'keiner') return widget.child ?? const SizedBox.expand();
    return CustomPaint(
      painter: _EffektMaler(widget.art, widget.farbe, _c),
      child: widget.child ?? const SizedBox.expand(),
    );
  }
}

class _EffektMaler extends CustomPainter {
  _EffektMaler(this.art, this.farbe, this.t) : super(repaint: t);

  final String art;
  final Color farbe;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size s) {
    final z = Random(art.hashCode);
    final v = t.value;
    final p = Paint()..isAntiAlias = true;
    switch (art) {
      case 'waben':
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = farbe.withValues(alpha: .18);
        const r = 18.0;
        final w = sqrt(3) * r;
        final versatz = v * 2 * r * 1.5;
        for (var y = -2 * r; y < s.height + 2 * r; y += 1.5 * r) {
          final zeile = ((y + 2 * r) / (1.5 * r)).round();
          for (var x = -w; x < s.width + w; x += w) {
            final cx = x + (zeile.isOdd ? w / 2 : 0);
            canvas.drawPath(
              _sechseck(
                Offset(cx, (y + versatz) % (s.height + 4 * r) - 2 * r),
                r,
              ),
              p,
            );
          }
        }
      case 'sterne':
        for (var i = 0; i < 60; i++) {
          final o = Offset(z.nextDouble() * s.width, z.nextDouble() * s.height);
          final funkeln = (sin((v * 2 * pi * 3) + i) + 1) / 2;
          p.color = Colors.white.withValues(alpha: .25 + .6 * funkeln);
          canvas.drawCircle(o, .8 + 1.4 * funkeln, p);
        }
      case 'punkte':
        for (var i = 0; i < 24; i++) {
          final x = z.nextDouble() * s.width;
          final y =
              (z.nextDouble() * s.height -
                  v * s.height * (.3 + z.nextDouble() * .4)) %
              s.height;
          p.color = farbe.withValues(alpha: .25);
          canvas.drawCircle(Offset(x, y), 3 + z.nextDouble() * 6, p);
        }
      case 'wellen':
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        for (var k = 0; k < 4; k++) {
          final pfad = Path();
          final basis = s.height * (.35 + k * .17);
          for (var x = 0.0; x <= s.width; x += 6) {
            final y = basis + sin(x / 40 + v * 2 * pi + k) * 10;
            x == 0 ? pfad.moveTo(x, y) : pfad.lineTo(x, y);
          }
          p.color = farbe.withValues(alpha: .15 + k * .06);
          canvas.drawPath(pfad, p);
        }
      case 'gluehwuermchen':
        for (var i = 0; i < 22; i++) {
          final phase = z.nextDouble() * 2 * pi;
          final x =
              (z.nextDouble() * s.width + sin(v * 2 * pi + phase) * 30) %
              s.width;
          final y =
              (z.nextDouble() * s.height + cos(v * 2 * pi * 1.3 + phase) * 20) %
              s.height;
          final hell = (sin(v * 2 * pi * 4 + phase) + 1) / 2;
          p.color = const Color(0xFFFFE680).withValues(alpha: .15 + .7 * hell);
          p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
          canvas.drawCircle(Offset(x, y), 2.5, p);
        }
      case 'konfetti':
        const farben = [
          Color(0xFFF6B93B),
          Color(0xFF38EF7D),
          Color(0xFF2A5298),
          Color(0xFFDA4453),
          Color(0xFFEAAFC8),
        ];
        for (var i = 0; i < 40; i++) {
          final x = z.nextDouble() * s.width;
          final tempo = .5 + z.nextDouble();
          final y =
              (z.nextDouble() * s.height + v * s.height * tempo) % s.height;
          p.color = farben[i % farben.length].withValues(alpha: .8);
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(v * 2 * pi * tempo * 3 + i);
          canvas.drawRect(const Rect.fromLTWH(-3, -1.5, 6, 3), p);
          canvas.restore();
        }
      case 'polarlicht':
        for (var k = 0; k < 3; k++) {
          final pfad = Path()..moveTo(0, s.height);
          for (var x = 0.0; x <= s.width; x += 8) {
            pfad.lineTo(
              x,
              s.height * (.25 + .12 * k) +
                  sin(x / 70 + v * 2 * pi + k * 2) * 22,
            );
          }
          pfad
            ..lineTo(s.width, s.height)
            ..close();
          p.shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              [
                const Color(0xFF38EF7D),
                const Color(0xFF00B4DB),
                const Color(0xFF654EA3),
              ][k].withValues(alpha: .35),
              Colors.transparent,
            ],
          ).createShader(Offset.zero & s);
          canvas.drawPath(pfad, p);
        }
    }
  }

  Path _sechseck(Offset c, double r) {
    final p = Path();
    for (var i = 0; i < 6; i++) {
      final w = pi / 3 * i - pi / 6;
      final o = c + Offset(cos(w) * r, sin(w) * r);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  @override
  bool shouldRepaint(_EffektMaler alt) => alt.art != art || alt.farbe != farbe;
}

/// Sechseck-Form (Wabe) für App-Symbole.
class SechseckClipper extends CustomClipper<Path> {
  const SechseckClipper();

  @override
  Path getClip(Size s) {
    final r = min(s.width, s.height) / 2;
    final c = Offset(s.width / 2, s.height / 2);
    final p = Path();
    for (var i = 0; i < 6; i++) {
      final w = pi / 3 * i;
      final o = c + Offset(cos(w) * r, sin(w) * r * .95);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  @override
  bool shouldReclip(SechseckClipper alt) => false;
}

/// Rahmen um ein Profilbild.
class Rahmen extends StatelessWidget {
  const Rahmen({
    super.key,
    required this.art,
    required this.child,
    required this.groesse,
  });

  final String art;
  final Widget child;
  final double groesse;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final dicke = max(2.0, groesse * .06);
    final Decoration? deko = switch (art) {
      'ring' => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: s.primary, width: dicke),
      ),
      'doppelt' => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: s.primary, width: dicke / 2),
        boxShadow: [
          BoxShadow(color: s.surface, spreadRadius: dicke / 2),
          BoxShadow(color: s.primary, spreadRadius: dicke),
        ],
      ),
      'honig' => BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(
          colors: [
            Color(0xFFF6B93B),
            Color(0xFFE58E26),
            Color(0xFFFFE08A),
            Color(0xFFF6B93B),
          ],
        ),
      ),
      'regenbogen' => const BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            Colors.red,
            Colors.orange,
            Colors.yellow,
            Colors.green,
            Colors.blue,
            Colors.purple,
            Colors.red,
          ],
        ),
      ),
      'leuchten' => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: s.primary, width: dicke / 2),
        boxShadow: [
          BoxShadow(
            color: s.primary.withValues(alpha: .7),
            blurRadius: groesse * .25,
            spreadRadius: 1,
          ),
        ],
      ),
      _ => null,
    };
    if (deko == null) return child;
    return Container(
      padding: EdgeInsets.all(dicke),
      decoration: deko,
      child: child,
    );
  }
}
