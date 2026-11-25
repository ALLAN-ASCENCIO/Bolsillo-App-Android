//Ajustes: perfil, tema, moneda, PIN, datos y borrado.
import 'package:flutter/material.dart';

import '../datos/base_datos.dart';
import '../estado/app_estado.dart';
import '../estado/sesion.dart';
import '../modelos/moneda.dart';
import '../tema.dart';
import '../utilidades/formato.dart';
import '../widgets/dialogo_pin.dart';
import 'bienvenida_pantalla.dart';
import 'datos_pantalla.dart';

class AjustesPantalla extends StatefulWidget {
  const AjustesPantalla({super.key, required this.estado, required this.mes});

  final AppEstado estado;
  final DateTime mes; // mes que se estaba viendo (para exportar)

  @override
  State<AjustesPantalla> createState() => _AjustesPantallaState();
}

class _AjustesPantallaState extends State<AjustesPantalla> {
  AppEstado get _e => widget.estado;

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  // ---------- Nombre ----------

  Future<void> _editarNombre() async {
    final String? nuevo = await showDialog<String>(
      context: context,
      builder: (BuildContext _) => _DialogoNombre(inicial: _e.nombre),
    );
    if (nuevo == null || !mounted) return;
    try {
      await _e.cambiarNombre(nuevo);
    } catch (_) {
      _aviso('No se pudo guardar el nombre.');
    }
  }

  // ---------- Moneda ----------

  Future<void> _elegirMoneda() async {
    final Moneda? elegida = await showModalBottomSheet<Moneda>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(
                'Solo cambia el símbolo. No convierte tus montos.',
                style: TextStyle(fontSize: 13),
              ),
            ),
            for (final Moneda m in Moneda.todas)
              ListTile(
                title: Text('${m.nombre} (${m.codigo})'),
                leading: Text(m.simbolo, style: Estilos.monto(18)),
                trailing: m.codigo == _e.moneda.codigo ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(ctx, m),
              ),
          ],
        ),
      ),
    );
    if (elegida == null || !mounted) return;
    try {
      await _e.cambiarMoneda(elegida);
    } catch (_) {
      _aviso('No se pudo cambiar la moneda.');
    }
  }

  // ---------- PIN ----------

  Future<void> _alternarPin(bool activar) async {
    try {
      if (activar) {
        final String? pin = await pedirPinNuevo(context);
        if (pin == null) return;
        await _e.definirPin(pin);
        _aviso('PIN activado.');
      } else {
        final bool ok = await confirmarPinActual(context, _e, titulo: 'Escribe tu PIN para quitarlo');
        if (!ok || !mounted) return;
        await _e.quitarPin();
        _aviso('PIN desactivado.');
      }
    } catch (_) {
      _aviso('No se pudo cambiar el PIN.');
    }
  }

  Future<void> _cambiarPin() async {
    final bool ok = await confirmarPinActual(context, _e);
    if (!ok || !mounted) return;
    final String? nuevo = await pedirPinNuevo(context, titulo: 'Nuevo PIN');
    if (nuevo == null) return;
    try {
      await _e.definirPin(nuevo);
      _aviso('PIN cambiado.');
    } catch (_) {
      _aviso('No se pudo cambiar el PIN.');
    }
  }

  // ---------- Datos ----------

  Future<void> _abrirDatos() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => DatosPantalla(estado: _e, mesInicial: widget.mes),
      ),
    );
  }

  Future<void> _borrarMovimientos() async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Borrar movimientos'),
        content: const Text(
          'Se eliminarán todos tus ingresos y gastos. Tu perfil y tus ajustes se conservan. '
          'Esta acción no se puede deshacer.',
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Borrar movimientos')),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    try {
      await BaseDatos.instancia.borrarTodo();
      _aviso('Se borraron todos tus movimientos.');
    } catch (_) {
      _aviso('No se pudieron borrar. Inténtalo de nuevo.');
    }
  }

  Future<void> _borrarCuenta() async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext _) => const _DialogoBorrarCuenta(),
    );
    if (confirmar != true || !mounted) return;
    try {
      await _e.borrarTodo();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (BuildContext _) => BienvenidaPantalla(estado: _e)),
        (Route<dynamic> _) => false,
      );
    } catch (_) {
      _aviso('No se pudo borrar. Inténtalo de nuevo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListenableBuilder(
              listenable: _e,
              builder: (BuildContext context, Widget? _) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: <Widget>[
                    _Seccion(
                      titulo: 'Perfil',
                      hijos: <Widget>[
                        ListTile(
                          leading: const Icon(Icons.person_rounded),
                          title: const Text('Nombre'),
                          subtitle: Text(_e.nombre),
                          trailing: const Icon(Icons.edit_rounded, size: 20),
                          onTap: _editarNombre,
                        ),
                      ],
                    ),
                    _Seccion(
                      titulo: 'Apariencia',
                      hijos: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              segments: const <ButtonSegment<ThemeMode>>[
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.system,
                                  icon: Icon(Icons.brightness_auto_rounded),
                                  label: Text('Sistema'),
                                ),
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.light,
                                  icon: Icon(Icons.light_mode_rounded),
                                  label: Text('Claro'),
                                ),
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.dark,
                                  icon: Icon(Icons.dark_mode_rounded),
                                  label: Text('Oscuro'),
                                ),
                              ],
                              selected: <ThemeMode>{_e.tema},
                              showSelectedIcon: false,
                              onSelectionChanged: (Set<ThemeMode> s) async {
                                try {
                                  await _e.cambiarTema(s.first);
                                } catch (_) {
                                  _aviso('No se pudo cambiar el tema.');
                                }
                              },
                            ),
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.payments_rounded),
                          title: const Text('Moneda'),
                          subtitle: Text('${_e.moneda.nombre} (${_e.moneda.codigo})'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _elegirMoneda,
                        ),
                      ],
                    ),
                    _Seccion(
                      titulo: 'Seguridad',
                      hijos: <Widget>[
                        SwitchListTile(
                          secondary: const Icon(Icons.lock_rounded),
                          title: const Text('Bloquear con PIN'),
                          subtitle: const Text('Se pide al abrir la app y al volver tras un rato.'),
                          value: _e.tienePin,
                          onChanged: _alternarPin,
                        ),
                        if (_e.tienePin)
                          ListTile(
                            leading: const Icon(Icons.password_rounded),
                            title: const Text('Cambiar PIN'),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: _cambiarPin,
                          ),
                        if (_e.tienePin)
                          ListTile(
                            leading: const Icon(Icons.logout_rounded),
                            title: const Text('Cerrar sesión'),
                            subtitle: const Text('Bloquea la app. Tus datos no se borran.'),
                            onTap: () => Sesion.cerrar(_e),
                          ),
                      ],
                    ),
                    _Seccion(
                      titulo: 'Tus datos',
                      hijos: <Widget>[
                        ListTile(
                          leading: const Icon(Icons.ios_share_rounded),
                          title: const Text('Exportar PDF y respaldo'),
                          subtitle: const Text('Crea un reporte o guarda y restaura una copia.'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _abrirDatos,
                        ),
                        ListTile(
                          leading: Icon(Icons.delete_sweep_rounded, color: c.gasto),
                          title: Text('Borrar todos los movimientos', style: TextStyle(color: c.gasto)),
                          onTap: _borrarMovimientos,
                        ),
                        ListTile(
                          leading: Icon(Icons.delete_forever_rounded, color: c.gasto),
                          title: Text('Borrar cuenta y todos los datos', style: TextStyle(color: c.gasto)),
                          subtitle: const Text('También borra tu perfil, ajustes y PIN.'),
                          onTap: _borrarCuenta,
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Bolsillo 1.0.0\nTus datos se guardan solo en este teléfono.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, height: 1.5, color: c.textoSuave),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Un grupo de opciones dentro de una tarjeta con título.
class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.hijos});

  final String titulo;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(
              titulo,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textoSuave),
            ),
          ),
          Material(
            color: c.superficie,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: c.linea),
            ),
            child: Column(children: hijos),
          ),
        ],
      ),
    );
  }
}

class _DialogoNombre extends StatefulWidget {
  const _DialogoNombre({required this.inicial});

  final String inicial;

  @override
  State<_DialogoNombre> createState() => _DialogoNombreState();
}

class _DialogoNombreState extends State<_DialogoNombre> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _ctrl = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, _ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tu nombre'),
      content: Form(
        key: _form,
        child: TextFormField(
          controller: _ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onFieldSubmitted: (String _) => _guardar(),
          decoration: const InputDecoration(labelText: 'Nombre'),
          validator: Validadores.nombre,
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

/// Para borrar la cuenta hay que escribir BORRAR, así no se hace por accidente.
class _DialogoBorrarCuenta extends StatefulWidget {
  const _DialogoBorrarCuenta();

  @override
  State<_DialogoBorrarCuenta> createState() => _DialogoBorrarCuentaState();
}

class _DialogoBorrarCuentaState extends State<_DialogoBorrarCuenta> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool listo = _ctrl.text.trim().toUpperCase() == 'BORRAR';
    return AlertDialog(
      title: const Text('Borrar cuenta y datos'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Se borrarán todos tus movimientos, tu perfil, tus ajustes y tu PIN. '
            'No se puede deshacer. Si quieres conservar algo, crea antes un respaldo.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ctrl,
            autofocus: true,
            onChanged: (String _) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Escribe BORRAR para confirmar'),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: listo ? () => Navigator.pop(context, true) : null,
          child: const Text('Borrar todo'),
        ),
      ],
    );
  }
}