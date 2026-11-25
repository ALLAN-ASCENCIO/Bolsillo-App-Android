// PIN de 4 dígitos: nunca se guarda el PIN, solo su "huella" (hash) con sal.
//
// IMPORTANTE: es un candado de comodidad para que otra persona no abra la app
// en tu teléfono. No cifra la base de datos. Para eso existe el bloqueo de
// pantalla del propio teléfono.
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class Seguridad {
  /// Texto aleatorio que se mezcla con el PIN, para que dos personas con el
  /// mismo PIN no tengan la misma huella.
  static String nuevaSal() {
    final Random azar = Random.secure();
    final List<int> bytes = List<int>.generate(16, (int _) => azar.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Huella SHA-256 del PIN mezclado con la sal.
  static String hashPin(String pin, String sal) {
    return sha256.convert(utf8.encode('$sal:$pin')).toString();
  }

  /// Un PIN válido son exactamente 4 números.
  static bool pinValido(String pin) => RegExp(r'^\d{4}$').hasMatch(pin);

  /// Compara dos textos tardando lo mismo aunque difieran pronto.
  static bool iguales(String a, String b) {
    if (a.length != b.length) return false;
    int diferencia = 0;
    for (int i = 0; i < a.length; i++) {
      diferencia |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diferencia == 0;
  }
}
