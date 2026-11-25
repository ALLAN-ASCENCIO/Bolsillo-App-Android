// Gráfica de dona dibujada a mano con CustomPainter (sin paquetes externos).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tema.dart';

class DonaGrafica extends StatelessWidget {
  const DonaGrafica({
    super.key,
    required this.valores,
    required this.colores,
    required this.centro,
    this.tamano = 220,
    this.grosor = 26,
  });

  final List<double> valores;
  final List<Color> colores;
  final Widget centro; // contenido que va en el hueco de la dona
  final double tamano;
  final double grosor;

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;

    return SizedBox(
      width: tamano,
      height: tamano,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // La clave cambia cuando cambian los datos, y la animación reinicia.
          TweenAnimationBuilder<double>(
            key: ValueKey<String>(valores.join(',')),
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double progreso, Widget? _) {
              return CustomPaint(
                size: Size(tamano, tamano),
                painter: _DonaPainter(
                  valores: valores,
                  colores: colores,
                  progreso: progreso,
                  pista: c.linea,
                  grosor: grosor,
                ),
              );
            },
          ),
          Padding(
            padding: EdgeInsets.all(grosor + 12),
            child: centro,
          ),
        ],
      ),
    );
  }
}

class _DonaPainter extends CustomPainter {
  _DonaPainter({
    required this.valores,
    required this.colores,
    required this.progreso,
    required this.pista,
    required this.grosor,
  });

  final List<double> valores;
  final List<Color> colores;
  final double progreso;
  final Color pista;
  final double grosor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centro = size.center(Offset.zero);
    final double radio = (math.min(size.width, size.height) - grosor) / 2;
    final Rect rect = Rect.fromCircle(center: centro, radius: radio);

    final Paint lapiz = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.butt;

    // Anillo de fondo.
    lapiz.color = pista;
    canvas.drawCircle(centro, radio, lapiz);

    final double total = valores.fold<double>(0, (double a, double b) => a + b);
    if (total <= 0) return;

    // Espacio pequeño entre segmentos (solo si hay más de uno).
    final double hueco = valores.length > 1 ? 0.04 : 0.0;
    double inicio = -math.pi / 2;

    for (int i = 0; i < valores.length; i++) {
      final double barrido = (valores[i] / total) * 2 * math.pi * progreso;
      final double dibujo = barrido - hueco;
      if (dibujo > 0) {
        lapiz.color = colores[i];
        canvas.drawArc(rect, inicio + hueco / 2, dibujo, false, lapiz);
      }
      inicio += barrido;
    }
  }

  @override
  bool shouldRepaint(covariant _DonaPainter anterior) {
    return anterior.progreso != progreso ||
        anterior.valores != valores ||
        anterior.pista != pista;
  }
}
