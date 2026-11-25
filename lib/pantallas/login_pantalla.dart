//Pantalla de acceso con PIN de 4 números.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../estado/app_estado.dart';
import '../estado/sesion.dart';
import '../tema.dart';
import 'bienvenida_pantalla.dart';

class LoginPantalla extends StatefulWidget {
  const LoginPantalla({super.key, required this.estado});

  final AppEstado estado;

  @override
  State<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends State<LoginPantalla> {
  String _pin = '';
  String? _mensaje;
  Timer? _reloj;

  bool get _enEspera => widget.estado.esperaRestante > Duration.zero;

  @override
  void initState() {
    super.initState();
    if (_enEspera) _iniciarReloj();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  /// Refresca la cuenta regresiva cada segundo mientras dura la espera.
  void _iniciarReloj() {
    _reloj?.cancel();
    _reloj = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (!_enEspera) t.cancel();
      setState(() {});
    });
  }

  void _tecla(String digito) {
    if (_enEspera || _pin.length >= 4) return;
    setState(() {
      _pin += digito;
      _mensaje = null;
    });
    if (_pin.length == 4) _verificar();
  }

  void _borrar() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _verificar() {
    final AppEstado estado = widget.estado;
    switch (Sesion.iniciar(estado, _pin)) {
      case ResultadoPin.correcto:
        break; // Sesion.iniciar ya abrió la pantalla principal
      case ResultadoPin.incorrecto:
        HapticFeedback.heavyImpact();
        setState(() {
          _pin = '';
          _mensaje = 'PIN incorrecto. Te quedan ${estado.intentosRestantes} intentos.';
        });
      case ResultadoPin.esperar:
        HapticFeedback.heavyImpact();
        setState(() {
          _pin = '';
          _mensaje = null;
        });
        _iniciarReloj();
    }
  }

  Future<void> _olvide() async {
    final bool? borrar = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('¿Olvidaste tu PIN?'),
        content: const Text(
          'Tus datos viven solo en este teléfono, así que la única forma de recuperar '
          'el acceso es borrar todo: movimientos, ajustes y PIN. No se puede deshacer.',
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Borrar todo')),
        ],
      ),
    );
    if (borrar != true || !mounted) return;
    final AppEstado estado = widget.estado;
    await estado.borrarTodo();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (BuildContext _) => BienvenidaPantalla(estado: estado)),
      (Route<dynamic> _) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    final int espera = widget.estado.esperaRestante.inSeconds + 1;
    final String? aviso = _enEspera
        ? 'Demasiados intentos. Espera $espera s.'
        : _mensaje;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: c.tinta, shape: BoxShape.circle),
                    child: Icon(Icons.lock_rounded, color: c.acento, size: 30),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Hola, ${widget.estado.nombre}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text('Escribe tu PIN para entrar', style: TextStyle(color: c.textoSuave)),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (int i = 0; i < 4; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length ? c.tinta : Colors.transparent,
                            border: Border.all(color: c.tinta, width: 1.6),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(
                    height: 44,
                    child: Center(
                      child: aviso == null
                          ? null
                          : Text(
                              aviso,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: c.gasto),
                            ),
                    ),
                  ),
                  for (final List<String> fila in const <List<String>>[
                    <String>['1', '2', '3'],
                    <String>['4', '5', '6'],
                    <String>['7', '8', '9'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          for (final String d in fila) _Tecla(texto: d, alTocar: () => _tecla(d)),
                        ],
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      const SizedBox(width: 72, height: 72),
                      _Tecla(texto: '0', alTocar: () => _tecla('0')),
                      SizedBox(
                        width: 72,
                        height: 72,
                        child: IconButton(
                          tooltip: 'Borrar',
                          icon: const Icon(Icons.backspace_outlined),
                          onPressed: _borrar,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextButton(onPressed: _olvide, child: const Text('¿Olvidaste tu PIN?')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tecla extends StatelessWidget {
  const _Tecla({required this.texto, required this.alTocar});

  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: c.superficie,
        shape: CircleBorder(side: BorderSide(color: c.linea)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Center(child: Text(texto, style: Estilos.monto(26))),
        ),
      ),
    );
  }
}
