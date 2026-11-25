// Pantalla para registrar o editar un ingreso o un gasto.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../datos/base_datos.dart';
import '../modelos/categorias.dart';
import '../modelos/movimiento.dart';
import '../tema.dart';
import '../utilidades/formato.dart';

/// Lo que esta pantalla le devuelve a la pantalla de inicio al cerrarse.
class ResultadoFormulario {
  const ResultadoFormulario.guardado(this.fechaGuardada) : eliminado = null;
  const ResultadoFormulario.eliminado(this.eliminado) : fechaGuardada = null;

  final DateTime? fechaGuardada; // si se guardó, la fecha del movimiento
  final Movimiento? eliminado; // si se eliminó, el movimiento (para deshacer)
}

class FormularioPantalla extends StatefulWidget {
  const FormularioPantalla({
    super.key,
    this.editar,
    required this.saldoActual,
  });

  /// Si es null se crea un movimiento nuevo; si no, se edita este.
  final Movimiento? editar;

  /// Saldo actual en centavos (sirve para avisar si un gasto lo deja negativo).
  final int saldoActual;

  @override
  State<FormularioPantalla> createState() => _FormularioPantallaState();
}

class _FormularioPantallaState extends State<FormularioPantalla> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _montoCtrl = TextEditingController();
  final TextEditingController _notaCtrl = TextEditingController();

  late TipoMovimiento _tipo;
  String? _categoriaId;
  late DateTime _fecha;
  bool _guardando = false;

  bool get _editando => widget.editar != null;

  @override
  void initState() {
    super.initState();
    final Movimiento? m = widget.editar;
    if (m != null) {
      // Modo edición: se cargan los datos actuales en el formulario.
      _tipo = m.tipo;
      _categoriaId = m.categoria;
      _fecha = m.fecha;
      _montoCtrl.text = Dinero.aTexto(m.centavos);
      _notaCtrl.text = m.nota;
    } else {
      final DateTime hoy = DateTime.now();
      _tipo = TipoMovimiento.gasto;
      _fecha = DateTime(hoy.year, hoy.month, hoy.day);
    }
  }

  @override
  void dispose() {
    _montoCtrl.dispose();
    _notaCtrl.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final DateTime hoy = DateTime.now();
    final DateTime ultimo = DateTime(hoy.year, hoy.month, hoy.day);
    final DateTime? elegida = await showDatePicker(
      context: context,
      initialDate: _fecha.isAfter(ultimo) ? ultimo : _fecha,
      firstDate: DateTime(2000),
      lastDate: ultimo, // no se pueden registrar movimientos futuros
      helpText: 'Fecha del movimiento',
    );
    if (elegida == null || !mounted) return;
    setState(() => _fecha = DateTime(elegida.year, elegida.month, elegida.day));
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();

    // 1) Validación: si algún campo es inválido, se muestran los errores.
    if (!_formKey.currentState!.validate()) return;

    final int centavos = Dinero.aCentavos(_montoCtrl.text)!;
    final Movimiento nuevo = Movimiento(
      id: widget.editar?.id,
      tipo: _tipo,
      centavos: centavos,
      categoria: _categoriaId!,
      nota: _notaCtrl.text.trim(),
      fecha: _fecha,
    );

    // 2) Regla de negocio: avisar si un gasto deja el saldo en negativo.
    final int saldoSinEste = widget.saldoActual - (widget.editar?.efecto ?? 0);
    final int saldoFinal = saldoSinEste + nuevo.efecto;
    if (nuevo.tipo == TipoMovimiento.gasto && saldoFinal < 0) {
      final bool? seguir = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Saldo insuficiente'),
          content: Text(
            'Este gasto deja tu saldo en ${Formato.dinero(saldoFinal)}. '
            '¿Quieres registrarlo de todos modos?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Revisar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Registrar'),
            ),
          ],
        ),
      );
      if (seguir != true || !mounted) return;
    }

    // 3) Guardado en la base de datos.
    setState(() => _guardando = true);
    try {
      if (_editando) {
        await BaseDatos.instancia.actualizar(nuevo);
      } else {
        await BaseDatos.instancia.insertar(nuevo);
      }
      if (!mounted) return;
      Navigator.pop(context, ResultadoFormulario.guardado(_fecha));
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar. Inténtalo de nuevo.')),
      );
    }
  }

  Future<void> _eliminar() async {
    final Movimiento original = widget.editar!;
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Eliminar movimiento'),
        content: const Text('Este movimiento se quitará de tu historial.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    try {
      await BaseDatos.instancia.eliminar(original.id!);
      if (!mounted) return;
      Navigator.pop(context, ResultadoFormulario.eliminado(original));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo eliminar. Inténtalo de nuevo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    final bool esGasto = _tipo == TipoMovimiento.gasto;
    final String textoBoton = _editando
        ? 'Guardar cambios'
        : (esGasto ? 'Guardar gasto' : 'Guardar ingreso');

    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar movimiento' : 'Nuevo movimiento'),
        actions: <Widget>[
          if (_editando)
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _eliminar,
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  // Tipo: gasto o ingreso.
                  SegmentedButton<TipoMovimiento>(
                    segments: const <ButtonSegment<TipoMovimiento>>[
                      ButtonSegment<TipoMovimiento>(
                        value: TipoMovimiento.gasto,
                        icon: Icon(Icons.south_west_rounded),
                        label: Text('Gasto'),
                      ),
                      ButtonSegment<TipoMovimiento>(
                        value: TipoMovimiento.ingreso,
                        icon: Icon(Icons.north_east_rounded),
                        label: Text('Ingreso'),
                      ),
                    ],
                    selected: <TipoMovimiento>{_tipo},
                    showSelectedIcon: false,
                    onSelectionChanged: (Set<TipoMovimiento> seleccion) {
                      setState(() {
                        _tipo = seleccion.first;
                        // Si la categoría elegida no existe en el nuevo tipo, se limpia.
                        final bool sigueValida = Categorias.de(_tipo)
                            .any((Categoria cat) => cat.id == _categoriaId);
                        if (!sigueValida) _categoriaId = null;
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Monto.
                  TextFormField(
                    controller: _montoCtrl,
                    autofocus: !_editando,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: <TextInputFormatter>[FormatoMonto()],
                    textInputAction: TextInputAction.next,
                    style: Estilos.monto(32),
                    decoration: InputDecoration(
                      labelText: 'Monto',
                      hintText: '0.00',
                      prefixText: '${Formato.simbolo} ',
                      prefixStyle: Estilos.monto(32, color: c.textoSuave),
                    ),
                    validator: Validadores.monto,
                  ),
                  const SizedBox(height: 24),

                  // Categoría (cambia según el tipo).
                  const Text(
                    'Categoría',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  FormField<String>(
                    // Al cambiar el tipo se crea un campo nuevo, sin selección.
                    key: ValueKey<TipoMovimiento>(_tipo),
                    initialValue: _categoriaId,
                    validator: (String? valor) =>
                        valor == null ? 'Elige una categoría' : null,
                    builder: (FormFieldState<String> estado) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final Categoria cat in Categorias.de(_tipo))
                                ChoiceChip(
                                  avatar: Icon(cat.icono, size: 18, color: cat.color),
                                  label: Text(cat.nombre),
                                  showCheckmark: false,
                                  selected: estado.value == cat.id,
                                  selectedColor: cat.color.withValues(alpha: 0.18),
                                  side: BorderSide(
                                    color: estado.value == cat.id ? cat.color : c.linea,
                                    width: estado.value == cat.id ? 1.5 : 1,
                                  ),
                                  onSelected: (_) {
                                    estado.didChange(cat.id);
                                    setState(() => _categoriaId = cat.id);
                                  },
                                ),
                            ],
                          ),
                          if (estado.hasError)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                estado.errorText!,
                                style: TextStyle(fontSize: 12, color: c.gasto),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Nota opcional.
                  TextFormField(
                    controller: _notaCtrl,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nota (opcional)',
                      hintText: 'Por ejemplo: tacos con amigos',
                    ),
                    validator: Validadores.nota,
                  ),
                  const SizedBox(height: 8),

                  // Fecha.
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _elegirFecha,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Fecha',
                        prefixIcon: Icon(Icons.event_rounded),
                        suffixIcon: Icon(Icons.expand_more_rounded),
                      ),
                      child: Text(
                        Formato.fechaCompleta(_fecha),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      onPressed: _guardando ? null : _guardar,
                      child: _guardando
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : Text(textoBoton),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
