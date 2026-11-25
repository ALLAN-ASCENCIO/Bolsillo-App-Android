import 'package:flutter/material.dart';

/// Colores propios de la app. Viven dentro del tema (ThemeExtension), así que
/// cambian solos entre modo claro y modo oscuro.
@immutable
class AppColores extends ThemeExtension<AppColores> {
  const AppColores({
    required this.fondo,
    required this.superficie,
    required this.linea,
    required this.tinta,
    required this.sobreTinta,
    required this.acento,
    required this.sobreAcento,
    required this.ingreso,
    required this.gasto,
    required this.ingresoSobreTinta,
    required this.gastoSobreTinta,
    required this.textoSuave,
    required this.textoPrincipal,
  });

  final Color fondo; // fondo de las pantallas
  final Color superficie; // listas y campos
  final Color linea; // bordes y divisores
  final Color tinta; // verde petróleo del bloque de saldo
  final Color sobreTinta; // texto sobre el bloque de saldo
  final Color acento; // cempasúchil: botón principal
  final Color sobreAcento; // texto sobre el acento
  final Color ingreso; // verde para ingresos (sobre superficie)
  final Color gasto; // rojo para gastos (sobre superficie)
  final Color ingresoSobreTinta; // verde claro (sobre el bloque de saldo)
  final Color gastoSobreTinta; // rojo claro (sobre el bloque de saldo)
  final Color textoSuave; // textos secundarios
  final Color textoPrincipal;

  static const AppColores claro = AppColores(
    fondo: Color(0xFFF1F4F2),
    superficie: Color(0xFFFFFFFF),
    linea: Color(0xFFDDE4E0),
    tinta: Color(0xFF0F3D3E),
    sobreTinta: Color(0xFFF1F4F2),
    acento: Color(0xFFF2B632),
    sobreAcento: Color(0xFF1B1400),
    ingreso: Color(0xFF1B8A5A),
    gasto: Color(0xFFC8433F),
    ingresoSobreTinta: Color(0xFF7FE0B0),
    gastoSobreTinta: Color(0xFFFF9C96),
    textoSuave: Color(0xFF5B6B66),
    textoPrincipal: Color(0xFF14211F),
  );

  static const AppColores oscuro = AppColores(
    fondo: Color(0xFF0C1413),
    superficie: Color(0xFF141F1E),
    linea: Color(0xFF27393A),
    tinta: Color(0xFF17494A),
    sobreTinta: Color(0xFFEAF1EE),
    acento: Color(0xFFF2B632),
    sobreAcento: Color(0xFF1B1400),
    ingreso: Color(0xFF4CC38A),
    gasto: Color(0xFFF0746F),
    ingresoSobreTinta: Color(0xFF7FE0B0),
    gastoSobreTinta: Color(0xFFFF9C96),
    textoSuave: Color(0xFF9DB0AA),
    textoPrincipal: Color(0xFFE6EEEB),
  );

  @override
  AppColores copyWith({
    Color? fondo,
    Color? superficie,
    Color? linea,
    Color? tinta,
    Color? sobreTinta,
    Color? acento,
    Color? sobreAcento,
    Color? ingreso,
    Color? gasto,
    Color? ingresoSobreTinta,
    Color? gastoSobreTinta,
    Color? textoSuave,
    Color? textoPrincipal,
  }) {
    return AppColores(
      fondo: fondo ?? this.fondo,
      superficie: superficie ?? this.superficie,
      linea: linea ?? this.linea,
      tinta: tinta ?? this.tinta,
      sobreTinta: sobreTinta ?? this.sobreTinta,
      acento: acento ?? this.acento,
      sobreAcento: sobreAcento ?? this.sobreAcento,
      ingreso: ingreso ?? this.ingreso,
      gasto: gasto ?? this.gasto,
      ingresoSobreTinta: ingresoSobreTinta ?? this.ingresoSobreTinta,
      gastoSobreTinta: gastoSobreTinta ?? this.gastoSobreTinta,
      textoSuave: textoSuave ?? this.textoSuave,
      textoPrincipal: textoPrincipal ?? this.textoPrincipal,
    );
  }

  @override
  AppColores lerp(ThemeExtension<AppColores>? other, double t) {
    if (other is! AppColores) return this;
    return AppColores(
      fondo: Color.lerp(fondo, other.fondo, t)!,
      superficie: Color.lerp(superficie, other.superficie, t)!,
      linea: Color.lerp(linea, other.linea, t)!,
      tinta: Color.lerp(tinta, other.tinta, t)!,
      sobreTinta: Color.lerp(sobreTinta, other.sobreTinta, t)!,
      acento: Color.lerp(acento, other.acento, t)!,
      sobreAcento: Color.lerp(sobreAcento, other.sobreAcento, t)!,
      ingreso: Color.lerp(ingreso, other.ingreso, t)!,
      gasto: Color.lerp(gasto, other.gasto, t)!,
      ingresoSobreTinta: Color.lerp(ingresoSobreTinta, other.ingresoSobreTinta, t)!,
      gastoSobreTinta: Color.lerp(gastoSobreTinta, other.gastoSobreTinta, t)!,
      textoSuave: Color.lerp(textoSuave, other.textoSuave, t)!,
      textoPrincipal: Color.lerp(textoPrincipal, other.textoPrincipal, t)!,
    );
  }
}

/// Atajo: context.colores devuelve la paleta del tema actual.
extension ContextoColores on BuildContext {
  AppColores get colores => Theme.of(this).extension<AppColores>()!;
}

/// Estilos de texto reutilizables.
class Estilos {
  /// Cifras de ancho fijo: los montos quedan alineados unos bajo otros.
  static const List<FontFeature> cifrasTabulares = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle monto(
    double tamano, {
    FontWeight peso = FontWeight.w700,
    Color? color,
  }) {
    return TextStyle(
      fontSize: tamano,
      fontWeight: peso,
      color: color,
      letterSpacing: -0.4,
      fontFeatures: cifrasTabulares,
    );
  }
}

/// Construye el tema completo (claro u oscuro).
class Tema {
  static ThemeData crear(Brightness brillo) {
    final bool esClaro = brillo == Brightness.light;
    final AppColores c = esClaro ? AppColores.claro : AppColores.oscuro;

    final ColorScheme esquema = ColorScheme.fromSeed(
      seedColor: AppColores.claro.tinta,
      brightness: brillo,
    ).copyWith(
      primary: esClaro ? c.tinta : c.acento,
      onPrimary: esClaro ? Colors.white : c.sobreAcento,
      surface: c.superficie,
      onSurface: c.textoPrincipal,
      error: c.gasto,
      outline: c.linea,
      outlineVariant: c.linea,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brillo,
      colorScheme: esquema,
      scaffoldBackgroundColor: c.fondo,
      extensions: <ThemeExtension<dynamic>>[c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.fondo,
        foregroundColor: c.textoPrincipal,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: c.textoPrincipal,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      dividerTheme: DividerThemeData(color: c.linea, thickness: 1, space: 1),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.acento,
        foregroundColor: c.sobreAcento,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.superficie,
        border: _borde(c.linea),
        enabledBorder: _borde(c.linea),
        focusedBorder: _borde(esquema.primary, 2),
        errorBorder: _borde(c.gasto),
        focusedErrorBorder: _borde(c.gasto, 2),
        errorStyle: TextStyle(color: c.gasto),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: c.superficie,
          foregroundColor: c.textoPrincipal,
          selectedBackgroundColor: esClaro ? c.tinta : c.acento,
          selectedForegroundColor: esClaro ? Colors.white : c.sobreAcento,
          side: BorderSide(color: c.linea),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.superficie,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: c.linea),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static OutlineInputBorder _borde(Color color, [double ancho = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: ancho),
    );
  }
}
