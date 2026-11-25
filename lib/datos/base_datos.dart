// Almacenamiento local con SQLite (paquete sqflite).
// Los datos se quedan en el teléfono y no se pierden al cerrar la app.
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../modelos/movimiento.dart';

class BaseDatos {
  BaseDatos._();

  /// Una sola instancia compartida por toda la app (patrón singleton).
  static final BaseDatos instancia = BaseDatos._();

  Future<Database>? _abriendo;

  /// Abre la base de datos la primera vez y reutiliza la conexión después.
  Future<Database> get _db => _abriendo ??= _abrir();

  Future<Database> _abrir() async {
    final String ruta = join(await getDatabasesPath(), 'bolsillo.db');
    return openDatabase(
      ruta,
      version: 2,
      onCreate: (Database db, int version) async {
        // Las restricciones CHECK impiden guardar datos inválidos aunque
        // falle una validación en la pantalla.
        await db.execute('''
          CREATE TABLE movimientos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tipo TEXT NOT NULL CHECK(tipo IN ('ingreso', 'gasto')),
            centavos INTEGER NOT NULL CHECK(centavos > 0),
            categoria TEXT NOT NULL,
            nota TEXT NOT NULL DEFAULT '',
            fecha TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_movimientos_fecha ON movimientos(fecha)');
        await _crearAjustes(db);
      },
      // Versión 2: se agrega la tabla de ajustes. Los movimientos de quien ya
      // tenía la versión 1 se conservan.
      onUpgrade: (Database db, int anterior, int nueva) async {
        if (anterior < 2) await _crearAjustes(db);
      },
    );
  }

  Future<void> _crearAjustes(Database db) {
    return db.execute('''
      CREATE TABLE IF NOT EXISTS ajustes(
        clave TEXT PRIMARY KEY,
        valor TEXT NOT NULL
      )
    ''');
  }

  // Primer día del mes y primer día del mes siguiente, como texto.
  String _inicio(DateTime mes) => claveFecha(DateTime(mes.year, mes.month, 1));
  String _fin(DateTime mes) => claveFecha(DateTime(mes.year, mes.month + 1, 1));

  // ---------- Registro ----------

  /// Guarda un movimiento nuevo y devuelve su id.
  Future<int> insertar(Movimiento m) async {
    final Database db = await _db;
    return db.insert('movimientos', m.toMap());
  }

  /// Cambia los datos de un movimiento existente.
  Future<int> actualizar(Movimiento m) async {
    final Database db = await _db;
    return db.update(
      'movimientos',
      m.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[m.id],
    );
  }

  /// Elimina un movimiento.
  Future<int> eliminar(int id) async {
    final Database db = await _db;
    return db.delete('movimientos', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Vuelve a guardar un movimiento eliminado (para "Deshacer").
  Future<void> restaurar(Movimiento m) async {
    final Database db = await _db;
    await db.insert(
      'movimientos',
      m.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Borra todos los movimientos.
  Future<void> borrarTodo() async {
    final Database db = await _db;
    await db.delete('movimientos');
  }

  /// Reemplaza TODOS los movimientos por la lista dada (restaurar respaldo).
  /// Es una transacción: si algo falla, se conservan los datos anteriores.
  Future<void> reemplazarMovimientos(List<Movimiento> lista) async {
    final Database db = await _db;
    await db.transaction((Transaction txn) async {
      await txn.delete('movimientos');
      final Batch lote = txn.batch();
      for (final Movimiento m in lista) {
        lote.insert('movimientos', m.toMap());
      }
      await lote.commit(noResult: true);
    });
  }

  /// Borra movimientos y ajustes (nombre, moneda, tema, PIN): deja la app como nueva.
  Future<void> borrarTodoYAjustes() async {
    final Database db = await _db;
    await db.transaction((Transaction txn) async {
      await txn.delete('movimientos');
      await txn.delete('ajustes');
    });
  }

  // ---------- Ajustes ----------

  Future<Map<String, String>> leerAjustes() async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query('ajustes');
    return <String, String>{
      for (final Map<String, Object?> f in filas) f['clave'] as String: f['valor'] as String,
    };
  }

  /// Guarda varios ajustes a la vez. Un valor null borra ese ajuste.
  Future<void> guardarAjustes(Map<String, String?> cambios) async {
    final Database db = await _db;
    await db.transaction((Transaction txn) async {
      for (final MapEntry<String, String?> e in cambios.entries) {
        final String? valor = e.value;
        if (valor == null) {
          await txn.delete('ajustes', where: 'clave = ?', whereArgs: <Object?>[e.key]);
        } else {
          await txn.insert(
            'ajustes',
            <String, Object?>{'clave': e.key, 'valor': valor},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  // ---------- Consulta ----------

  /// Saldo disponible: todos los ingresos menos todos los gastos.
  Future<int> saldoTotal() async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.rawQuery('''
      SELECT COALESCE(SUM(CASE tipo WHEN 'ingreso' THEN centavos ELSE -centavos END), 0) AS saldo
      FROM movimientos
    ''');
    return (filas.first['saldo'] as int?) ?? 0;
  }

  /// Ingresos y gastos de un mes.
  Future<ResumenMes> resumenMes(DateTime mes) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.rawQuery(
      '''
      SELECT tipo, COALESCE(SUM(centavos), 0) AS total
      FROM movimientos
      WHERE fecha >= ? AND fecha < ?
      GROUP BY tipo
      ''',
      <Object?>[_inicio(mes), _fin(mes)],
    );
    int ingresos = 0;
    int gastos = 0;
    for (final Map<String, Object?> fila in filas) {
      final int total = (fila['total'] as int?) ?? 0;
      if (fila['tipo'] == 'ingreso') {
        ingresos = total;
      } else {
        gastos = total;
      }
    }
    return ResumenMes(ingresos: ingresos, gastos: gastos);
  }

  /// Movimientos de un mes, del más reciente al más antiguo.
  Future<List<Movimiento>> listarMes(DateTime mes) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      'movimientos',
      where: 'fecha >= ? AND fecha < ?',
      whereArgs: <Object?>[_inicio(mes), _fin(mes)],
      orderBy: 'fecha DESC, id DESC',
    );
    return filas.map(Movimiento.desdeMapa).toList();
  }

  /// Todos los movimientos, del más reciente al más antiguo (para buscar y exportar).
  Future<List<Movimiento>> listarTodos() async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      'movimientos',
      orderBy: 'fecha DESC, id DESC',
    );
    return filas.map(Movimiento.desdeMapa).toList();
  }

  /// Gastos de un mes agrupados por categoría, de mayor a menor.
  Future<List<TotalCategoria>> gastosPorCategoria(DateTime mes) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.rawQuery(
      '''
      SELECT categoria, SUM(centavos) AS total
      FROM movimientos
      WHERE tipo = 'gasto' AND fecha >= ? AND fecha < ?
      GROUP BY categoria
      ORDER BY total DESC
      ''',
      <Object?>[_inicio(mes), _fin(mes)],
    );
    return filas
        .map(
          (Map<String, Object?> f) => TotalCategoria(
            categoria: f['categoria'] as String,
            centavos: (f['total'] as int?) ?? 0,
          ),
        )
        .toList();
  }
}
