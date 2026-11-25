// Selector de mes con flechas. No permite avanzar más allá del mes actual.
import 'package:flutter/material.dart';

import '../tema.dart';
import '../utilidades/formato.dart';

class SelectorMes extends StatelessWidget {
  const SelectorMes({super.key, required this.mes, required this.alCambiar});

  final DateTime mes;
  final ValueChanged<DateTime> alCambiar;

  bool get _esMesActual {
    final DateTime hoy = DateTime.now();
    return mes.year == hoy.year && mes.month == hoy.month;
  }

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          tooltip: 'Mes anterior',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => alCambiar(DateTime(mes.year, mes.month - 1)),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 140),
          child: Text(
            Formato.mes(mes),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.textoPrincipal,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Mes siguiente',
          icon: const Icon(Icons.chevron_right_rounded),
          // Si ya es el mes actual, el botón queda desactivado (null).
          onPressed: _esMesActual
              ? null
              : () => alCambiar(DateTime(mes.year, mes.month + 1)),
        ),
      ],
    );
  }
}
