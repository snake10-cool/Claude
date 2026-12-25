import 'package:flutter/material.dart';

/// Gezeichneter Bergsee für den Kopfbereich.
class Bergsee extends StatelessWidget {
  const Bergsee({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _Maler(), size: Size.infinite);
}

class _Maler extends CustomPainter {
  const _Maler();

  @override
  void paint(Canvas canvas, Size s) {
    // Gezeichnet auf 400 × 200, unten ausgerichtet und formatfüllend.
    final f = s.width / 400 > s.height / 200 ? s.width / 400 : s.height / 200;
    canvas
      ..clipRect(Offset.zero & s)
      ..translate((s.width - 400 * f) / 2, s.height - 200 * f)
      ..scale(f);
    void form(int farbe, List<double> p) {
      final weg = Path()..moveTo(p[0], p[1]);
      for (var i = 2; i < p.length; i += 2) {
        weg.lineTo(p[i], p[i + 1]);
      }
      canvas.drawPath(weg..close(), Paint()..color = Color(farbe));
    }

    void verlauf(Rect r, int a, int b) => canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(a), Color(b)],
          ).createShader(r));

    verlauf(const Rect.fromLTWH(0, 0, 400, 200), 0xFF0D5C63, 0xFFB9E0DC);
    form(0xFF5E9DA6, [0, 130, 60, 100, 110, 118, 170, 88, 400, 120, 400, 170, 0, 170]);
    form(0xFF3E7C89, [40, 165, 130, 95, 165, 110, 225, 62, 255, 88, 280, 74, 390, 165]);
    form(0xFFFFFFFF, [225, 62, 255, 88, 280, 74, 302, 92, 284, 90, 272, 100, 257, 94, 243, 104, 228, 90, 204, 98, 200, 82]);
    form(0xFF2D7560, [0, 140, 60, 135, 120, 152, 170, 164, 0, 164]);
    verlauf(const Rect.fromLTWH(0, 162, 400, 38), 0xFF5CBCC0, 0xFF0D5C63);
    form(0xFF1F5A4A, [250, 164, 290, 154, 400, 146, 400, 168, 250, 168]);
    form(0xFFFFFFFF, [300, 130, 312, 130, 312, 160, 300, 160]);
    form(0xFFFFFFFF, [312, 143, 340, 143, 340, 160, 312, 160]);
    form(0xFFC8193A, [298, 131, 306, 104, 314, 131]);
    form(0xFFC8193A, [310, 144, 318, 135, 336, 135, 343, 144]);
    form(0xFFFFF6DF, [356, 144, 378, 144, 378, 159, 356, 159]);
    form(0xFF8A4A2F, [353, 145, 367, 134, 381, 145]);
    form(0xFFC8193A, [150, 181, 186, 181, 180, 188, 156, 188]);
    form(0xFFFFFFFF, [167, 179, 167, 155, 183, 177]);
  }

  @override
  bool shouldRepaint(_Maler alt) => false;
}
