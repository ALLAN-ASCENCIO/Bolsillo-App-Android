//Componente para cerrar sesión en la aplicación
// Inicio y cierre de sesión en un solo lugar.
//
//iniciar(): revisa el PIN y, si es correcto, abre la pantalla principal.
//cerrar():  bloquea la app y muestra la pantalla del PIN.
//
// "Cerrar sesión" solo tiene sentido si hay un PIN: sin PIN no habría cómo volver a
// entrar. Los datos NO se borran al cerrar sesión (para borrar está Ajustes).
import 'package:flutter/material.dart';

import '../pantallas/inicio_pantalla.dart';
import '../pantallas/login_pantalla.dart';
import 'app_estado.dart';

class Sesion {
  /// Llave del navegador de la app. Se pasa a MaterialApp(navigatorKey: ...) para poder
  /// cambiar de pantalla sin tener un BuildContext (por ejemplo, desde el ciclo de vida).
  static final GlobalKey<NavigatorState> navegador = GlobalKey<NavigatorState>();

  /// Inicia sesión con un PIN.
  /// Si es correcto, abre Inicio y cierra todas las pantallas anteriores.
  static ResultadoPin iniciar(AppEstado estado, String pin) {
    final ResultadoPin resultado = estado.intentarPin(pin);
    if (resultado == ResultadoPin.correcto) {
      estado.desbloquear();
      _reemplazarTodo(InicioPantalla(estado: estado));
    }
    return resultado;
  }

  /// Cierra la sesión: bloquea la app y muestra la pantalla del PIN.
  /// Devuelve false si no se pudo (no hay perfil, no hay PIN o ya estaba bloqueada).
  static bool cerrar(AppEstado estado) {
    if (!estado.bloquear()) return false;
    _reemplazarTodo(LoginPantalla(estado: estado));
    return true;
  }

  /// Cierra la sesión si la persona estuvo fuera de la app más tiempo que [tolerancia].
  static bool cerrarPorInactividad(
    AppEstado estado, {
    required DateTime desde,
    Duration tolerancia = const Duration(seconds: 30),
  }) {
    if (DateTime.now().difference(desde) <= tolerancia) return false;
    return cerrar(estado);
  }

  /// Quita todas las pantallas abiertas y deja solo [pantalla].
  /// Así, al cerrar sesión no se puede volver atrás a datos que estaban a la vista.
  static void _reemplazarTodo(Widget pantalla) {
    Sesion.navegador.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (BuildContext _) => pantalla),
      (Route<dynamic> _) => false,
    );
  }
}