// Pruebas del respaldo, la búsqueda, el PIN y las monedas.
// Ejecutar con: flutter test
import 'package:bolsillo/modelos/moneda.dart';
import 'package:bolsillo/modelos/movimiento.dart';
import 'package:bolsillo/utilidades/respaldo.dart';
import 'package:bolsillo/utilidades/seguridad.dart';
import 'package:bolsillo/utilidades/texto.dart';
import 'package:bolsillo/utilidades/formato.dart';
import 'package:flutter_test/flutter_test.dart';

String _respaldoCon(String movimiento) =>
    '{"app":"bolsillo","version":1,"movimientos":[$movimiento]}';

void main() {
  group('Texto (búsqueda)', () {
    test('normaliza acentos, mayúsculas y espacios', () {
      expect(Texto.normalizar('  CAFÉ   con  Leche '), 'cafe con leche');
      expect(Texto.normalizar('Año'), 'ano');
    });

    test('contiene todas las palabras sin importar el orden', () {
      expect(Texto.contiene('Tacos con amigos', 'AMIGOS tacos'), isTrue);
      expect(Texto.contiene('Tacos con amigos', 'pizza'), isFalse);
    });

    test('una búsqueda vacía coincide con todo', () {
      expect(Texto.contiene('lo que sea', '   '), isTrue);
      expect(Texto.contiene('', ''), isTrue);
    });
  });

  group('Seguridad (PIN)', () {
    test('solo acepta 4 números', () {
      expect(Seguridad.pinValido('1234'), isTrue);
      expect(Seguridad.pinValido('123'), isFalse);
      expect(Seguridad.pinValido('12345'), isFalse);
      expect(Seguridad.pinValido('12a4'), isFalse);
      expect(Seguridad.pinValido(''), isFalse);
    });

    test('la huella cambia con la sal y se puede comparar', () {
      final String sal1 = Seguridad.nuevaSal();
      final String sal2 = Seguridad.nuevaSal();
      expect(sal1, isNot(sal2));
      final String h1 = Seguridad.hashPin('1234', sal1);
      expect(Seguridad.iguales(h1, Seguridad.hashPin('1234', sal1)), isTrue);
      expect(Seguridad.iguales(h1, Seguridad.hashPin('1234', sal2)), isFalse);
      expect(Seguridad.iguales(h1, Seguridad.hashPin('4321', sal1)), isFalse);
      expect(h1.contains('1234'), isFalse);
    });
  });

  group('Moneda', () {
    test('busca por código y usa MXN si no existe', () {
      expect(Moneda.porCodigo('EUR').simbolo, '€');
      expect(Moneda.porCodigo('XXX').codigo, 'MXN');
      expect(Moneda.porCodigo(null).codigo, 'MXN');
      expect(Moneda.existe('USD'), isTrue);
      expect(Moneda.existe('XXX'), isFalse);
    });

    test('Formato usa la moneda elegida', () {
      Formato.usarMoneda(Moneda.eur);
      expect(Formato.dinero(15050).contains('€'), isTrue);
      Formato.usarMoneda(Moneda.porDefecto);
      expect(Formato.simbolo, r'$');
    });
  });

  group('Validadores', () {
    test('nombre', () {
      expect(Validadores.nombre(''), isNotNull);
      expect(Validadores.nombre('A'), isNotNull);
      expect(Validadores.nombre('Ana123'), isNotNull);
      expect(Validadores.nombre('A' * 21), isNotNull);
      expect(Validadores.nombre('José Ángel'), isNull);
      expect(Validadores.nombre("  O'Brien-Núñez "), isNull);
    });

    test('pin', () {
      expect(Validadores.pin('1234'), isNull);
      expect(Validadores.pin('12'), isNotNull);
      expect(Validadores.pin(null), isNotNull);
    });
  });

  group('Respaldo', () {
    test('se guarda y se lee sin perder datos', () {
      final List<Movimiento> original = <Movimiento>[
        Movimiento(
          tipo: TipoMovimiento.gasto,
          centavos: 4599,
          categoria: 'ocio',
          nota: 'Cine',
          fecha: DateTime(2026, 11, 9),
        ),
        Movimiento(
          tipo: TipoMovimiento.ingreso,
          centavos: 100000,
          categoria: 'mesada',
          fecha: DateTime(2026, 11, 1),
        ),
      ];
      final String json = Respaldo.generar(original, moneda: Moneda.usd);
      final DatosRespaldo datos = Respaldo.leer(json);

      expect(datos.moneda?.codigo, 'USD');
      expect(datos.movimientos.length, 2);
      expect(datos.movimientos[0].nota, 'Cine');
      expect(datos.movimientos[0].centavos, 4599);
      expect(datos.movimientos[1].tipo, TipoMovimiento.ingreso);
      expect(claveFecha(datos.movimientos[1].fecha), '2026-11-01');
    });

    test('rechaza archivos que no son un respaldo', () {
      expect(() => Respaldo.leer('esto no es json'), throwsA(isA<RespaldoInvalido>()));
      expect(() => Respaldo.leer('[]'), throwsA(isA<RespaldoInvalido>()));
      expect(() => Respaldo.leer('{"app":"otra"}'), throwsA(isA<RespaldoInvalido>()));
      expect(
        () => Respaldo.leer('{"app":"bolsillo","version":99,"movimientos":[]}'),
        throwsA(isA<RespaldoInvalido>()),
      );
    });

    test('rechaza movimientos inválidos', () {
      const String ok = '"tipo":"gasto","categoria":"comida","fecha":"2026-11-01"';
      expect(() => Respaldo.leer(_respaldoCon('{$ok,"centavos":-5}')), throwsA(isA<RespaldoInvalido>()));
      expect(() => Respaldo.leer(_respaldoCon('{$ok,"centavos":0}')), throwsA(isA<RespaldoInvalido>()));
      expect(() => Respaldo.leer(_respaldoCon('{$ok,"centavos":"50"}')), throwsA(isA<RespaldoInvalido>()));
      expect(() => Respaldo.leer(_respaldoCon('{$ok,"centavos":1.5}')), throwsA(isA<RespaldoInvalido>()));
      expect(
        () => Respaldo.leer(_respaldoCon('{"tipo":"otro","categoria":"x","fecha":"2026-11-01","centavos":5}')),
        throwsA(isA<RespaldoInvalido>()),
      );
      expect(
        () => Respaldo.leer(_respaldoCon('{"tipo":"gasto","categoria":"comida","fecha":"2026-02-31","centavos":5}')),
        throwsA(isA<RespaldoInvalido>()),
      );
      expect(() => Respaldo.leer(_respaldoCon('7')), throwsA(isA<RespaldoInvalido>()));
    });

    test('una categoría desconocida pasa a "Otros" y una nota larga se recorta', () {
      final String nota = 'a' * 100;
      final DatosRespaldo datos = Respaldo.leer(
        _respaldoCon('{"tipo":"gasto","categoria":"inventada","fecha":"2026-11-01","centavos":5,"nota":"$nota"}'),
      );
      expect(datos.movimientos.single.categoria, 'otros_gasto');
      expect(datos.movimientos.single.nota.length, 60);
    });

    test('una categoría de ingreso en un gasto también pasa a "Otros"', () {
      final DatosRespaldo datos = Respaldo.leer(
        _respaldoCon('{"tipo":"gasto","categoria":"mesada","fecha":"2026-11-01","centavos":5}'),
      );
      expect(datos.movimientos.single.categoria, 'otros_gasto');
    });

    test('acepta un respaldo vacío y quita la marca BOM', () {
      final DatosRespaldo datos = Respaldo.leer('﻿{"app":"bolsillo","version":1,"movimientos":[]}');
      expect(datos.movimientos, isEmpty);
      expect(datos.moneda, isNull);
    });
  });
}
