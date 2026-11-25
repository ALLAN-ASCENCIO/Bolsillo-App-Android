// Respaldo en un archivo JSON: crearlo y leerlo con validación estricta.
// No usa Flutter ni archivos: solo texto, así que es fácil de probar.
import 'dart:convert';

import '../modelos/categorias.dart';
import '../modelos/moneda.dart';
import '../modelos/movimiento.dart';
import 'formato.dart';

/// El archivo elegido no sirve como respaldo. [mensaje] se muestra al usuario.
class RespaldoInvalido implements Exception {
  const RespaldoInvalido(this.mensaje);
  final String mensaje;

  @override
  String toString() => 'RespaldoInvalido: $mensaje';
}

/// Lo que contiene un respaldo ya validado.
class DatosRespaldo {
  const DatosRespaldo({required this.movimientos, this.moneda});

  final List<Movimiento> movimientos;
  final Moneda? moneda;
}

class Respaldo {
  static const String app = 'bolsillo';
  static const int version = 1;
  static const int maxMovimientos = 100000;

  /// Nombre del archivo, por ejemplo "bolsillo_respaldo_2026-11-20.json".
  static String nombreArchivo(DateTime fecha) => 'bolsillo_respaldo_${claveFecha(fecha)}.json';

  /// Convierte los movimientos en el texto JSON del respaldo.
  /// No incluye el PIN ni el nombre: solo movimientos y moneda.
  static String generar(
    List<Movimiento> movimientos, {
    required Moneda moneda,
    DateTime? ahora,
  }) {
    final Map<String, Object?> datos = <String, Object?>{
      'app': app,
      'version': version,
      'creado': (ahora ?? DateTime.now()).toIso8601String(),
      'moneda': moneda.codigo,
      'movimientos': <Map<String, Object?>>[
        for (final Movimiento m in movimientos)
          <String, Object?>{
            'tipo': m.tipo.name,
            'centavos': m.centavos,
            'categoria': m.categoria,
            'nota': m.nota,
            'fecha': claveFecha(m.fecha),
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(datos);
  }

  /// Lee y valida un respaldo. Si algo está mal lanza [RespaldoInvalido] y no
  /// se restaura nada (todo o nada).
  static DatosRespaldo leer(String texto) {
    final Object? raiz = _decodificar(texto);
    if (raiz is! Map<String, dynamic> || raiz['app'] != app) {
      throw const RespaldoInvalido('El archivo no es un respaldo de Bolsillo.');
    }

    final Object? ver = raiz['version'];
    if (ver is! int || ver < 1) {
      throw const RespaldoInvalido('El respaldo no tiene una versión válida.');
    }
    if (ver > version) {
      throw const RespaldoInvalido(
        'Este respaldo viene de una versión más nueva de Bolsillo. Actualiza la app.',
      );
    }

    final Object? lista = raiz['movimientos'];
    if (lista is! List<dynamic>) {
      throw const RespaldoInvalido('El respaldo no tiene movimientos.');
    }
    if (lista.length > maxMovimientos) {
      throw const RespaldoInvalido('El respaldo tiene demasiados movimientos.');
    }

    final List<Movimiento> movimientos = <Movimiento>[];
    for (int i = 0; i < lista.length; i++) {
      movimientos.add(_movimiento(lista[i], i + 1));
    }

    final Object? codigo = raiz['moneda'];
    final Moneda? moneda = codigo is String && Moneda.existe(codigo)
        ? Moneda.porCodigo(codigo)
        : null;

    return DatosRespaldo(movimientos: movimientos, moneda: moneda);
  }

  static Object? _decodificar(String texto) {
    try {
      // Algunos programas agregan una marca invisible (BOM) al inicio.
      return jsonDecode(texto.replaceFirst('﻿', ''));
    } on FormatException {
      throw const RespaldoInvalido('El archivo no es un respaldo de Bolsillo.');
    }
  }

  static Movimiento _movimiento(Object? fila, int numero) {
    if (fila is! Map<String, dynamic>) {
      throw RespaldoInvalido('El movimiento $numero no tiene el formato correcto.');
    }

    final Object? t = fila['tipo'];
    final TipoMovimiento? tipo = t == 'ingreso'
        ? TipoMovimiento.ingreso
        : (t == 'gasto' ? TipoMovimiento.gasto : null);
    if (tipo == null) {
      throw RespaldoInvalido('El movimiento $numero tiene un tipo desconocido.');
    }

    final Object? c = fila['centavos'];
    if (c is! int || c <= 0 || c > Dinero.maxCentavos) {
      throw RespaldoInvalido('El movimiento $numero tiene un monto inválido.');
    }

    final Object? f = fila['fecha'];
    final DateTime? fecha = f is String ? _fecha(f) : null;
    if (fecha == null) {
      throw RespaldoInvalido('El movimiento $numero tiene una fecha inválida.');
    }

    final Object? n = fila['nota'];
    if (n != null && n is! String) {
      throw RespaldoInvalido('El movimiento $numero tiene una nota inválida.');
    }
    // Una nota demasiado larga se recorta en lugar de rechazar todo el archivo.
    final String nota = String.fromCharCodes(((n as String?) ?? '').trim().runes.take(60)).trim();

    // Si la categoría no existe (o no corresponde al tipo), pasa a "Otros".
    final Object? cat = fila['categoria'];
    final String categoria = cat is String && Categorias.de(tipo).any((Categoria x) => x.id == cat)
        ? cat
        : (tipo == TipoMovimiento.gasto ? 'otros_gasto' : 'otros_ingreso');

    return Movimiento(tipo: tipo, centavos: c, categoria: categoria, nota: nota, fecha: fecha);
  }

  /// "2026-02-31" devuelve null: Dart lo convertiría en marzo sin avisar,
  /// por eso se comparan los componentes.
  static DateTime? _fecha(String texto) {
    final RegExpMatch? m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(texto);
    if (m == null) return null;
    final int a = int.parse(m.group(1)!);
    final int mes = int.parse(m.group(2)!);
    final int dia = int.parse(m.group(3)!);
    if (a < 2000 || a > 2100) return null;
    final DateTime fecha = DateTime(a, mes, dia);
    if (fecha.year != a || fecha.month != mes || fecha.day != dia) return null;
    return fecha;
  }
}
