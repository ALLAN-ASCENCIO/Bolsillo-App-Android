// Una fila de la lista: ícono de categoría, descripción y monto.
import 'package:flutter/material.dart';

import '../modelos/categorias.dart';
import '../modelos/movimiento.dart';
import '../tema.dart';
import '../utilidades/formato.dart';

class FilaMovimiento extends StatelessWidget {
  const FilaMovimiento({
    super.key,
    required this.movimiento,
    required this.alTocar,
  });

  final Movimiento movimiento;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    final Categoria categoria = Categorias.buscar(movimiento.categoria);
    final bool esIngreso = movimiento.tipo == TipoMovimiento.ingreso;
    final bool tieneNota = movimiento.nota.isNotEmpty;

    // Si hay nota, se muestra como título; si no, el nombre de la categoría.
    final String titulo = tieneNota ? movimiento.nota : categoria.nombre;
    final String subtitulo = tieneNota
        ? categoria.nombre
        : (esIngreso ? 'Ingreso' : 'Gasto');

    return InkWell(
      onTap: alTocar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: categoria.color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(categoria.icono, size: 22, color: categoria.color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.textoSuave),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              Formato.dineroConSigno(movimiento.centavos, movimiento.tipo),
              style: Estilos.monto(
                16,
                color: esIngreso ? c.ingreso : c.gasto,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
