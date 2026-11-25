// Monedas disponibles en Ajustes.
// Solo cambia el símbolo con que se muestran los montos; no convierte valores.

class Moneda {
  const Moneda({required this.codigo, required this.simbolo, required this.nombre});

  final String codigo; // código ISO, por ejemplo 'MXN'
  final String simbolo; // lo que se ve junto al monto, por ejemplo r'$'
  final String nombre;

  static const Moneda mxn = Moneda(codigo: 'MXN', simbolo: r'$', nombre: 'Peso mexicano');
  static const Moneda usd = Moneda(codigo: 'USD', simbolo: r'US$', nombre: 'Dólar estadounidense');
  static const Moneda eur = Moneda(codigo: 'EUR', simbolo: '€', nombre: 'Euro');
  static const Moneda cop = Moneda(codigo: 'COP', simbolo: r'COL$', nombre: 'Peso colombiano');
  static const Moneda ars = Moneda(codigo: 'ARS', simbolo: r'AR$', nombre: 'Peso argentino');
  static const Moneda clp = Moneda(codigo: 'CLP', simbolo: r'CL$', nombre: 'Peso chileno');
  static const Moneda pen = Moneda(codigo: 'PEN', simbolo: r'S/', nombre: 'Sol peruano');
  static const Moneda gtq = Moneda(codigo: 'GTQ', simbolo: 'Q', nombre: 'Quetzal guatemalteco');
  static const Moneda gbp = Moneda(codigo: 'GBP', simbolo: '£', nombre: 'Libra esterlina');

  static const List<Moneda> todas = <Moneda>[mxn, usd, eur, cop, ars, clp, pen, gtq, gbp];

  static const Moneda porDefecto = mxn;

  /// Busca por código. Si no existe (o es null), devuelve la moneda por defecto.
  static Moneda porCodigo(String? codigo) {
    return todas.firstWhere(
      (Moneda m) => m.codigo == codigo,
      orElse: () => porDefecto,
    );
  }

  /// true si el código corresponde a una moneda conocida.
  static bool existe(String? codigo) {
    return todas.any((Moneda m) => m.codigo == codigo);
  }
}
