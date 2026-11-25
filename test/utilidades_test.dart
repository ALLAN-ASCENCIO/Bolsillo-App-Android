// Pruebas de la lógica de montos y validación.
// Ejecutar con: flutter test
import 'package:bolsillo/modelos/movimiento.dart';
import 'package:bolsillo/utilidades/formato.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Dinero.aCentavos', () {
    test('convierte enteros y decimales', () {
      expect(Dinero.aCentavos('150'), 15000);
      expect(Dinero.aCentavos('150.5'), 15050);
      expect(Dinero.aCentavos('150.50'), 15050);
      expect(Dinero.aCentavos('0.99'), 99);
    });

    test('acepta coma como separador decimal', () {
      expect(Dinero.aCentavos('150,5'), 15050);
    });

    test('rechaza texto inválido', () {
      expect(Dinero.aCentavos('abc'), isNull);
      expect(Dinero.aCentavos(''), isNull);
      expect(Dinero.aCentavos('12.345'), isNull);
      expect(Dinero.aCentavos('-5'), isNull);
      expect(Dinero.aCentavos('1000000000'), isNull);
    });
  });

  group('Dinero.aTexto', () {
    test('devuelve siempre dos decimales', () {
      expect(Dinero.aTexto(15050), '150.50');
      expect(Dinero.aTexto(15005), '150.05');
      expect(Dinero.aTexto(99), '0.99');
    });
  });

  group('Validadores.monto', () {
    test('acepta montos válidos', () {
      expect(Validadores.monto('150.50'), isNull);
    });

    test('pide un monto cuando está vacío', () {
      expect(Validadores.monto(''), 'Escribe un monto');
      expect(Validadores.monto('   '), 'Escribe un monto');
      expect(Validadores.monto(null), 'Escribe un monto');
    });

    test('rechaza cero y letras', () {
      expect(Validadores.monto('0'), isNotNull);
      expect(Validadores.monto('0.00'), isNotNull);
      expect(Validadores.monto('abc'), isNotNull);
    });
  });

  group('Movimiento', () {
    test('el efecto en el saldo depende del tipo', () {
      final Movimiento ingreso = Movimiento(
        tipo: TipoMovimiento.ingreso,
        centavos: 10000,
        categoria: 'mesada',
        fecha: DateTime(2026, 11, 11),
      );
      final Movimiento gasto = Movimiento(
        tipo: TipoMovimiento.gasto,
        centavos: 2550,
        categoria: 'comida',
        fecha: DateTime(2026, 11, 11),
      );
      expect(ingreso.efecto, 10000);
      expect(gasto.efecto, -2550);
    });

    test('la clave de fecha tiene formato AAAA-MM-DD', () {
      expect(claveFecha(DateTime(2026, 3, 5)), '2026-03-05');
    });

    test('se guarda y se reconstruye sin perder datos', () {
      final Movimiento original = Movimiento(
        id: 7,
        tipo: TipoMovimiento.gasto,
        centavos: 4599,
        categoria: 'ocio',
        nota: 'Cine',
        fecha: DateTime(2026, 11, 9),
      );
      final Movimiento copia = Movimiento.desdeMapa(original.toMap());
      expect(copia.id, 7);
      expect(copia.tipo, TipoMovimiento.gasto);
      expect(copia.centavos, 4599);
      expect(copia.categoria, 'ocio');
      expect(copia.nota, 'Cine');
      expect(claveFecha(copia.fecha), '2026-11-09');
    });
  });
}
