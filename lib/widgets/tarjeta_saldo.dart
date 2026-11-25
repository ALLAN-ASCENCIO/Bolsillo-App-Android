// Bloque principal: saldo disponible y cuánto del ingreso del mes se ha gastado.
import 'package:flutter/material.dart';

import '../modelos/movimiento.dart';
import '../tema.dart';
import '../utilidades/formato.dart';

class TarjetaSaldo extends StatelessWidget {
  const TarjetaSaldo({super.key, required this.saldo, required this.resumen});

  final int saldo; // en centavos
  final ResumenMes resumen;

  /// Texto que explica el estado del mes, según los datos.
  String get _mensaje {
    if (resumen.ingresos == 0 && resumen.gastos == 0) {
      return 'Aún no hay movimientos en este mes';
    }
    if (resumen.ingresos == 0) {
      return 'Este mes solo tienes gastos registrados';
    }
    final int porcentaje = (resumen.gastos * 100 / resumen.ingresos).round();
    if (resumen.gastos > resumen.ingresos) {
      return 'Gastaste más de lo que ingresó este mes ($porcentaje%)';
    }
    return 'Llevas gastado el $porcentaje% de tus ingresos del mes';
  }

  /// Qué parte de la barra se llena (de 0.0 a 1.0).
  double get _proporcion {
    if (resumen.ingresos <= 0) return resumen.gastos > 0 ? 1.0 : 0.0;
    return (resumen.gastos / resumen.ingresos).clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    final bool excedido = resumen.gastos > resumen.ingresos;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: c.tinta,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Saldo disponible',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: c.sobreTinta.withValues(alpha: 0.75),
                ),
              ),
              const Spacer(),
              // Solo aparece si el saldo es negativo.
              if (saldo < 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.acento,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.warning_amber_rounded, size: 14, color: c.sobreAcento),
                      const SizedBox(width: 4),
                      Text(
                        'En negativo',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.sobreAcento,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // El número "sube" desde cero la primera vez y se ajusta con cada cambio.
          Semantics(
            label: 'Saldo disponible ${Formato.dinero(saldo)}',
            excludeSemantics: true,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: saldo.toDouble()),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double valor, Widget? _) {
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Formato.dinero(valor.round()),
                    style: Estilos.monto(44, color: c.sobreTinta),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          // Barra: parte de los ingresos del mes que ya se gastó.
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Stack(
                children: <Widget>[
                  Container(color: c.sobreTinta.withValues(alpha: 0.18)),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: _proporcion),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (BuildContext context, double valor, Widget? _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: valor,
                        child: Container(
                          color: excedido ? c.gastoSobreTinta : c.acento,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _mensaje,
            style: TextStyle(
              fontSize: 13,
              color: c.sobreTinta.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: _Dato(
                  icono: Icons.north_east_rounded,
                  etiqueta: 'Ingresos del mes',
                  centavos: resumen.ingresos,
                  color: c.ingresoSobreTinta,
                ),
              ),
              Expanded(
                child: _Dato(
                  icono: Icons.south_west_rounded,
                  etiqueta: 'Gastos del mes',
                  centavos: resumen.gastos,
                  color: c.gastoSobreTinta,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.icono,
    required this.etiqueta,
    required this.centavos,
    required this.color,
  });

  final IconData icono;
  final String etiqueta;
  final int centavos;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;

    return Row(
      children: <Widget>[
        Icon(icono, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: c.sobreTinta.withValues(alpha: 0.7),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Formato.dinero(centavos),
                  style: Estilos.monto(16, color: color),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
