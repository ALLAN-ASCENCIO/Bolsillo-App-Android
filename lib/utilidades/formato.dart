// Formato de dinero y fechas, conversión de montos y validación de datos.
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../modelos/moneda.dart';
import '../modelos/movimiento.dart';

class Formato {
  static const String _idioma = 'es_MX';

  static Moneda _actual = Moneda.porDefecto;
  static NumberFormat _moneda = _crear(Moneda.porDefecto);

  static NumberFormat _crear(Moneda m) {
    return NumberFormat.currency(locale: _idioma, symbol: m.simbolo, decimalDigits: 2);
  }

  /// Cambia la moneda con que se muestran todos los montos de la app.
  static void usarMoneda(Moneda moneda) {
    _actual = moneda;
    _moneda = _crear(moneda);
  }

  /// Símbolo de la moneda actual, por ejemplo "$" o "€".
  static String get simbolo => _actual.simbolo;

  /// 15050 -> "$150.50"
  static String dinero(int centavos) => _moneda.format(centavos / 100);

  /// Agrega el signo según el tipo: "+ $150.50" o "− $150.50".
  static String dineroConSigno(int centavos, TipoMovimiento tipo) {
    final String texto = _moneda.format(centavos / 100);
    return tipo == TipoMovimiento.ingreso ? '+ $texto' : '− $texto';
  }

  /// "Noviembre 2026"
  static String mes(DateTime fecha) {
    return _mayuscula(DateFormat('MMMM yyyy', _idioma).format(fecha));
  }

  /// "mar 10 de nov"
  static String diaCorto(DateTime fecha) {
    return DateFormat("EEE d 'de' MMM", _idioma).format(fecha);
  }

  /// "martes 10 de noviembre de 2026"
  static String fechaCompleta(DateTime fecha) {
    return DateFormat("EEEE d 'de' MMMM 'de' yyyy", _idioma).format(fecha);
  }

  /// "Hoy", "Ayer" o el día corto (con el año si no es el año actual).
  static String etiquetaDia(DateTime fecha, DateTime hoy) {
    // Se compara en UTC para que un cambio de horario no altere el resultado.
    final int dias = DateTime.utc(hoy.year, hoy.month, hoy.day)
        .difference(DateTime.utc(fecha.year, fecha.month, fecha.day))
        .inDays;
    if (dias == 0) return 'Hoy';
    if (dias == 1) return 'Ayer';
    if (fecha.year != hoy.year) {
      return _mayuscula(DateFormat("EEE d 'de' MMM yyyy", _idioma).format(fecha));
    }
    return _mayuscula(diaCorto(fecha));
  }

  static String _mayuscula(String texto) {
    if (texto.isEmpty) return texto;
    return texto[0].toUpperCase() + texto.substring(1);
  }
}

/// Conversión entre texto y centavos.
class Dinero {
  /// Máximo permitido: 999,999,999.99
  static const int maxCentavos = 99999999999;

  /// Convierte "150.50" o "150,5" en 15050. Devuelve null si no es un monto
  /// válido (letras, más de 2 decimales, vacío, demasiado grande).
  static int? aCentavos(String texto) {
    final String limpio = texto.trim().replaceAll(',', '.');
    final RegExpMatch? m = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(limpio);
    if (m == null) return null;
    final int enteros = int.parse(m.group(1)!);
    final int decimales = int.parse((m.group(2) ?? '').padRight(2, '0'));
    return enteros * 100 + decimales;
  }

  /// 15050 -> "150.50" (para mostrar un monto dentro de un campo de texto).
  static String aTexto(int centavos) {
    final String decimales = (centavos % 100).toString().padLeft(2, '0');
    return '${centavos ~/ 100}.$decimales';
  }
}

/// Reglas de validación de los campos del formulario.
/// Devuelven un mensaje de error, o null si el dato es correcto.
class Validadores {
  static String? monto(String? valor) {
    final String texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe un monto';
    final int? centavos = Dinero.aCentavos(texto);
    if (centavos == null) return 'Escribe un número válido, por ejemplo 150.50';
    if (centavos <= 0) return 'El monto debe ser mayor que cero';
    if (centavos > Dinero.maxCentavos) return 'El monto es demasiado grande';
    return null;
  }

  static String? nota(String? valor) {
    if ((valor ?? '').trim().length > 60) return 'Usa máximo 60 caracteres';
    return null;
  }

  /// Nombre de la persona: de 2 a 20 caracteres, solo letras (con acentos),
  /// espacios, punto, apóstrofo o guion.
  static String? nombre(String? valor) {
    final String texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu nombre';
    if (texto.length < 2) return 'Usa al menos 2 letras';
    if (texto.length > 20) return 'Usa máximo 20 caracteres';
    if (!RegExp(r"^[\p{L}][\p{L}\s.'-]*$", unicode: true).hasMatch(texto)) {
      return 'Usa solo letras';
    }
    return null;
  }

  /// PIN: exactamente 4 números.
  static String? pin(String? valor) {
    if (!RegExp(r'^\d{4}$').hasMatch(valor ?? '')) return 'Escribe 4 números';
    return null;
  }
}

/// Mientras se escribe, solo deja pasar números con hasta 2 decimales
/// (se acepta punto o coma). Si el texto nuevo no es válido, conserva el anterior.
class FormatoMonto extends TextInputFormatter {
  static final RegExp _valido = RegExp(r'^\d{0,9}([.,]\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue anterior,
    TextEditingValue nuevo,
  ) {
    return _valido.hasMatch(nuevo.text) ? nuevo : anterior;
  }
}
