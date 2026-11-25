// Estado general de la app: perfil, moneda, tema y PIN.
// Se guarda en la tabla "ajustes" de SQLite y avisa a la pantalla cuando cambia.
import 'package:flutter/material.dart';

import '../datos/base_datos.dart';
import '../modelos/moneda.dart';
import '../utilidades/formato.dart';
import '../utilidades/seguridad.dart';

/// Resultado de escribir un PIN.
enum ResultadoPin { correcto, incorrecto, esperar }

class AppEstado extends ChangeNotifier {
  AppEstado({BaseDatos? baseDatos}) : _bd = baseDatos ?? BaseDatos.instancia;

  static const int maxIntentos = 5;
  static const Duration castigo = Duration(seconds: 30);

  final BaseDatos _bd;

  String nombre = '';
  bool perfilCreado = false;
  Moneda moneda = Moneda.porDefecto;
  ThemeMode tema = ThemeMode.system;

  /// true mientras la app está bloqueada y hay que escribir el PIN.
  bool bloqueada = false;

  String? _pinHash;
  String? _pinSal;
  int _fallos = 0;
  DateTime? _esperaHasta;

  bool get tienePin => _pinHash != null && _pinSal != null;

  /// Intentos que quedan antes de la espera de 30 segundos.
  int get intentosRestantes => maxIntentos - _fallos;

  /// Tiempo que falta para poder intentar de nuevo (cero si no hay espera).
  Duration get esperaRestante {
    final DateTime? hasta = _esperaHasta;
    if (hasta == null) return Duration.zero;
    final Duration falta = hasta.difference(DateTime.now());
    return falta.isNegative ? Duration.zero : falta;
  }

  /// Lee los ajustes guardados. Si algo falla, la app arranca como nueva.
  Future<void> cargar() async {
    try {
      final Map<String, String> a = await _bd.leerAjustes();
      nombre = a['nombre'] ?? '';
      perfilCreado = a['perfil'] == '1' && nombre.isNotEmpty;
      moneda = Moneda.porCodigo(a['moneda']);
      tema = _temaDesde(a['tema']);
      _pinHash = a['pin_hash'];
      _pinSal = a['pin_sal'];
      if (!tienePin) {
        _pinHash = null;
        _pinSal = null;
      }
    } catch (_) {
      perfilCreado = false;
    }
    bloqueada = perfilCreado && tienePin;
    Formato.usarMoneda(moneda);
  }

  // ---------- Perfil ----------

  /// Guarda el perfil inicial. Si [pin] es null, la app no se bloquea.
  Future<void> crearPerfil({
    required String nombre,
    required Moneda moneda,
    String? pin,
  }) async {
    final String limpio = nombre.trim();
    String? sal;
    String? hash;
    if (pin != null) {
      if (!Seguridad.pinValido(pin)) throw ArgumentError('PIN inválido');
      sal = Seguridad.nuevaSal();
      hash = Seguridad.hashPin(pin, sal);
    }
    await _bd.guardarAjustes(<String, String?>{
      'nombre': limpio,
      'moneda': moneda.codigo,
      'tema': _textoDeTema(tema),
      'perfil': '1',
      'pin_hash': hash,
      'pin_sal': sal,
    });
    this.nombre = limpio;
    this.moneda = moneda;
    _pinHash = hash;
    _pinSal = sal;
    perfilCreado = true;
    bloqueada = false;
    _fallos = 0;
    _esperaHasta = null;
    Formato.usarMoneda(moneda);
    notifyListeners();
  }

  Future<void> cambiarNombre(String nuevo) async {
    final String limpio = nuevo.trim();
    await _bd.guardarAjustes(<String, String?>{'nombre': limpio});
    nombre = limpio;
    notifyListeners();
  }

  Future<void> cambiarMoneda(Moneda nueva) async {
    await _bd.guardarAjustes(<String, String?>{'moneda': nueva.codigo});
    moneda = nueva;
    Formato.usarMoneda(nueva);
    notifyListeners();
  }

  Future<void> cambiarTema(ThemeMode nuevo) async {
    await _bd.guardarAjustes(<String, String?>{'tema': _textoDeTema(nuevo)});
    tema = nuevo;
    notifyListeners();
  }

  // ---------- PIN ----------

  Future<void> definirPin(String pin) async {
    if (!Seguridad.pinValido(pin)) throw ArgumentError('PIN inválido');
    final String sal = Seguridad.nuevaSal();
    final String hash = Seguridad.hashPin(pin, sal);
    await _bd.guardarAjustes(<String, String?>{'pin_hash': hash, 'pin_sal': sal});
    _pinHash = hash;
    _pinSal = sal;
    _fallos = 0;
    _esperaHasta = null;
    notifyListeners();
  }

  Future<void> quitarPin() async {
    await _bd.guardarAjustes(<String, String?>{'pin_hash': null, 'pin_sal': null});
    _pinHash = null;
    _pinSal = null;
    bloqueada = false;
    notifyListeners();
  }

  /// Revisa un PIN. Después de 5 errores seguidos hay que esperar 30 segundos.
  /// (El conteo vive en memoria: al cerrar la app se reinicia.)
  ResultadoPin intentarPin(String pin) {
    if (esperaRestante > Duration.zero) return ResultadoPin.esperar;
    final String? hash = _pinHash;
    final String? sal = _pinSal;
    if (hash == null || sal == null) return ResultadoPin.correcto;

    if (Seguridad.iguales(Seguridad.hashPin(pin, sal), hash)) {
      _fallos = 0;
      _esperaHasta = null;
      return ResultadoPin.correcto;
    }
    _fallos++;
    if (_fallos >= maxIntentos) {
      _fallos = 0;
      _esperaHasta = DateTime.now().add(castigo);
      return ResultadoPin.esperar;
    }
    return ResultadoPin.incorrecto;
  }

  /// Bloquea la app. Devuelve true solo si realmente se bloqueó ahora.
  bool bloquear() {
    if (!perfilCreado || !tienePin || bloqueada) return false;
    bloqueada = true;
    return true;
  }

  void desbloquear() {
    bloqueada = false;
    notifyListeners();
  }

  // ---------- Borrar ----------

  /// Borra movimientos, nombre, moneda, tema y PIN. La app vuelve a la bienvenida.
  Future<void> borrarTodo() async {
    await _bd.borrarTodoYAjustes();
    nombre = '';
    perfilCreado = false;
    moneda = Moneda.porDefecto;
    tema = ThemeMode.system;
    _pinHash = null;
    _pinSal = null;
    _fallos = 0;
    _esperaHasta = null;
    bloqueada = false;
    Formato.usarMoneda(moneda);
    notifyListeners();
  }

  // ---------- Conversión del tema ----------

  static ThemeMode _temaDesde(String? texto) {
    switch (texto) {
      case 'claro':
        return ThemeMode.light;
      case 'oscuro':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _textoDeTema(ThemeMode modo) {
    switch (modo) {
      case ThemeMode.light:
        return 'claro';
      case ThemeMode.dark:
        return 'oscuro';
      case ThemeMode.system:
        return 'sistema';
    }
  }
}
