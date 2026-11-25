// Bolsillo: control de gastos personales.
// Registra ingresos y gastos, guarda todo en el teléfono y muestra el saldo disponible.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'estado/app_estado.dart';
import 'estado/sesion.dart';
import 'pantallas/bienvenida_pantalla.dart';
import 'pantallas/inicio_pantalla.dart';
import 'pantallas/login_pantalla.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Carga los nombres de meses y días en español para las fechas.
  await initializeDateFormatting('es_MX');
  // Lee el perfil, la moneda, el tema y el PIN antes de mostrar la primera pantalla.
  final AppEstado estado = AppEstado();
  await estado.cargar();
  runApp(BolsilloApp(estado: estado));
}

class BolsilloApp extends StatefulWidget {
  const BolsilloApp({super.key, required this.estado});

  final AppEstado estado;

  @override
  State<BolsilloApp> createState() => _BolsilloAppState();
}

class _BolsilloAppState extends State<BolsilloApp> with WidgetsBindingObserver {
  /// Tiempo fuera de la app que se tolera antes de volver a pedir el PIN.
  static const Duration _gracia = Duration(seconds: 30);

  late final Widget _primeraPantalla;
  DateTime? _pausadoEn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Se decide una sola vez: bienvenida, PIN o pantalla principal.
    final AppEstado e = widget.estado;
    if (!e.perfilCreado) {
      _primeraPantalla = BienvenidaPantalla(estado: e);
    } else if (e.bloqueada) {
      _primeraPantalla = LoginPantalla(estado: e);
    } else {
      _primeraPantalla = InicioPantalla(estado: e);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.paused) {
      _pausadoEn = DateTime.now();
    } else if (estado == AppLifecycleState.resumed) {
      final DateTime? desde = _pausadoEn;
      _pausadoEn = null;
      if (desde != null) {
        // Si hay PIN y pasó demasiado tiempo fuera, se cierra la sesión.
        Sesion.cerrarPorInactividad(widget.estado, desde: desde, tolerancia: _gracia);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Se reconstruye cuando cambia el tema en Ajustes.
    return ListenableBuilder(
      listenable: widget.estado,
      builder: (BuildContext context, Widget? _) {
        return MaterialApp(
          navigatorKey: Sesion.navegador,
          debugShowCheckedModeBanner: false,
          title: 'Bolsillo',
          theme: Tema.crear(Brightness.light),
          darkTheme: Tema.crear(Brightness.dark),
          themeMode: widget.estado.tema,
          locale: const Locale('es', 'MX'),
          supportedLocales: const <Locale>[Locale('es', 'MX'), Locale('es')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Si el usuario agranda mucho la letra del sistema, se limita para que
          // la interfaz no se rompa, pero se respeta casi todo el aumento.
          builder: (BuildContext context, Widget? child) {
            final MediaQueryData datos = MediaQuery.of(context);
            return MediaQuery(
              data: datos.copyWith(
                textScaler: datos.textScaler.clamp(
                  minScaleFactor: 0.9,
                  maxScaleFactor: 1.3,
                ),
              ),
              child: child!,
            );
          },
          home: _primeraPantalla,
        );
      },
    );
  }
}
