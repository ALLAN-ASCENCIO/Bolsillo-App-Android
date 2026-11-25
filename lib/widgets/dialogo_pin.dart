// Diálogos para crear un PIN nuevo y para confirmar el PIN actual.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../estado/app_estado.dart';
import '../utilidades/formato.dart';

/// Pide un PIN nuevo (dos veces). Devuelve el PIN, o null si se cancela.
Future<String?> pedirPinNuevo(BuildContext context, {String titulo = 'Crea tu PIN'}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext _) => _DialogoPinNuevo(titulo: titulo),
  );
}

/// Pide el PIN actual y lo comprueba. Devuelve true si es correcto.
Future<bool> confirmarPinActual(
  BuildContext context,
  AppEstado estado, {
  String titulo = 'Escribe tu PIN actual',
}) async {
  final String? pin = await showDialog<String>(
    context: context,
    builder: (BuildContext _) => _DialogoPinActual(titulo: titulo),
  );
  if (pin == null || !context.mounted) return false;

  final ResultadoPin resultado = estado.intentarPin(pin);
  if (resultado == ResultadoPin.correcto) return true;

  final String mensaje = resultado == ResultadoPin.esperar
      ? 'Demasiados intentos. Espera ${estado.esperaRestante.inSeconds + 1} segundos.'
      : 'PIN incorrecto. Te quedan ${estado.intentosRestantes} intentos.';
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(mensaje)));
  return false;
}

final List<TextInputFormatter> _soloCuatroNumeros = <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(4),
];

class _DialogoPinNuevo extends StatefulWidget {
  const _DialogoPinNuevo({required this.titulo});

  final String titulo;

  @override
  State<_DialogoPinNuevo> createState() => _DialogoPinNuevoState();
}

class _DialogoPinNuevoState extends State<_DialogoPinNuevo> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _repite = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    _repite.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, _pin.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _pin,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: _soloCuatroNumeros,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'PIN de 4 números'),
              validator: Validadores.pin,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _repite,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: _soloCuatroNumeros,
              onFieldSubmitted: (String _) => _guardar(),
              decoration: const InputDecoration(labelText: 'Repite el PIN'),
              validator: (String? v) => v == _pin.text ? null : 'Los PIN no coinciden',
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

class _DialogoPinActual extends StatefulWidget {
  const _DialogoPinActual({required this.titulo});

  final String titulo;

  @override
  State<_DialogoPinActual> createState() => _DialogoPinActualState();
}

class _DialogoPinActualState extends State<_DialogoPinActual> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _pin = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _aceptar() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, _pin.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: Form(
        key: _form,
        child: TextFormField(
          controller: _pin,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          inputFormatters: _soloCuatroNumeros,
          onFieldSubmitted: (String _) => _aceptar(),
          decoration: const InputDecoration(labelText: 'PIN'),
          validator: Validadores.pin,
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _aceptar, child: const Text('Aceptar')),
      ],
    );
  }
}
