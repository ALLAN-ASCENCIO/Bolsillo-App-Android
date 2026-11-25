// Modelos de datos: un movimiento (ingreso o gasto) y sus resúmenes.

/// Un movimiento es un ingreso (entra dinero) o un gasto (sale dinero).
enum TipoMovimiento { ingreso, gasto }

/// Un registro de dinero. El monto se guarda en CENTAVOS (entero) para evitar
/// errores de redondeo que sí ocurren con decimales (0.1 + 0.2 != 0.3).
class Movimiento {
  const Movimiento({
    this.id,
    required this.tipo,
    required this.centavos,
    required this.categoria,
    this.nota = '',
    required this.fecha,
  });

  final int? id;
  final TipoMovimiento tipo;
  final int centavos;
  final String categoria; // id de la categoría, por ejemplo 'comida'
  final String nota;
  final DateTime fecha; // solo importa el día

  /// Cuánto cambia el saldo: positivo si es ingreso, negativo si es gasto.
  int get efecto => tipo == TipoMovimiento.ingreso ? centavos : -centavos;

  /// Convierte el movimiento a un mapa para guardarlo en SQLite.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'tipo': tipo.name,
      'centavos': centavos,
      'categoria': categoria,
      'nota': nota,
      'fecha': claveFecha(fecha),
    };
  }

  /// Reconstruye un movimiento a partir de una fila de SQLite.
  factory Movimiento.desdeMapa(Map<String, Object?> mapa) {
    return Movimiento(
      id: mapa['id'] as int,
      tipo: TipoMovimiento.values.byName(mapa['tipo'] as String),
      centavos: mapa['centavos'] as int,
      categoria: mapa['categoria'] as String,
      nota: (mapa['nota'] as String?) ?? '',
      fecha: DateTime.parse(mapa['fecha'] as String),
    );
  }
}

/// Convierte una fecha a texto "2026-11-11". Este formato se ordena y se
/// compara bien como texto, y no depende de zonas horarias.
String claveFecha(DateTime fecha) {
  final String a = fecha.year.toString().padLeft(4, '0');
  final String m = fecha.month.toString().padLeft(2, '0');
  final String d = fecha.day.toString().padLeft(2, '0');
  return '$a-$m-$d';
}

/// Totales de un mes.
class ResumenMes {
  const ResumenMes({this.ingresos = 0, this.gastos = 0});

  final int ingresos; // en centavos
  final int gastos; // en centavos

  int get balance => ingresos - gastos;
}

/// Cuánto se gastó en una categoría durante un mes.
class TotalCategoria {
  const TotalCategoria({required this.categoria, required this.centavos});

  final String categoria;
  final int centavos;
}
