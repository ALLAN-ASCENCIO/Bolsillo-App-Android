// Utilidades de texto para la búsqueda.

class Texto {
  static const String _con = 'áàäâéèëêíìïîóòöôúùüûñ';
  static const String _sin = 'aaaaeeeeiiiioooouuuun';

  /// Pasa a minúsculas, quita acentos y junta los espacios repetidos.
  /// Así "Café", "CAFE" y "cafe" se consideran iguales al buscar.
  static String normalizar(String texto) {
    final StringBuffer salida = StringBuffer();
    for (final int r in texto.toLowerCase().runes) {
      final String letra = String.fromCharCode(r);
      final int i = _con.indexOf(letra);
      salida.write(i >= 0 ? _sin[i] : letra);
    }
    return salida.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// true si [texto] contiene TODAS las palabras de [consulta]
  /// (sin importar mayúsculas, acentos ni el orden).
  static bool contiene(String texto, String consulta) {
    final String q = normalizar(consulta);
    if (q.isEmpty) return true;
    final String base = normalizar(texto);
    return q.split(' ').every(base.contains);
  }
}
