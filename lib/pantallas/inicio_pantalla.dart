// Pantalla principal: saldo, resumen del mes y lista de movimientos.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../datos/base_datos.dart';
import '../estado/app_estado.dart';
import '../modelos/categorias.dart';
import '../modelos/movimiento.dart';
import '../tema.dart';
import '../utilidades/formato.dart';
import '../utilidades/texto.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/fila_movimiento.dart';
import '../widgets/selector_mes.dart';
import '../widgets/tarjeta_saldo.dart';
import 'ajustes_pantalla.dart';
import 'datos_pantalla.dart';
import 'estadisticas_pantalla.dart';
import 'formulario_pantalla.dart';

/// Filtro de la lista.
enum FiltroMovimientos { todos, ingresos, gastos }

class InicioPantalla extends StatefulWidget {
  const InicioPantalla({super.key, required this.estado});

  final AppEstado estado;

  @override
  State<InicioPantalla> createState() => _InicioPantallaState();
}

class _InicioPantallaState extends State<InicioPantalla> {
  late DateTime _mes;
  FiltroMovimientos _filtro = FiltroMovimientos.todos;

  // Búsqueda por nota y filtro por categoría. Si alguno está activo, la lista
  // muestra los resultados de TODOS los meses.
  final TextEditingController _busquedaCtrl = TextEditingController();
  String _consulta = '';
  String? _categoriaFiltro; // id de la categoría elegida, o null para todas

  int _saldo = 0;
  ResumenMes _resumen = const ResumenMes();
  List<Movimiento> _movimientos = const <Movimiento>[]; // los del mes elegido
  List<Movimiento> _todos = const <Movimiento>[]; // todos (solo al buscar)

  bool _cargando = true;
  String? _error;
  int _peticion = 0; // evita que una respuesta lenta pise a una más nueva

  @override
  void initState() {
    super.initState();
    final DateTime hoy = DateTime.now();
    _mes = DateTime(hoy.year, hoy.month);
    _cargar();
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  bool get _buscando => _consulta.trim().isNotEmpty || _categoriaFiltro != null;

  /// Lee de la base de datos el saldo, el resumen y la lista del mes elegido.
  Future<void> _cargar() async {
    final int peticion = ++_peticion;
    try {
      final BaseDatos db = BaseDatos.instancia;
      final int saldo = await db.saldoTotal();
      final ResumenMes resumen = await db.resumenMes(_mes);
      final List<Movimiento> lista = await db.listarMes(_mes);
      final List<Movimiento> todos = _buscando ? await db.listarTodos() : const <Movimiento>[];
      if (!mounted || peticion != _peticion) return;
      setState(() {
        _saldo = saldo;
        _resumen = resumen;
        _movimientos = lista;
        _todos = todos;
        _cargando = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted || peticion != _peticion) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudieron cargar tus movimientos.';
      });
    }
  }

  void _cambiarMes(DateTime nuevo) {
    setState(() => _mes = nuevo);
    _cargar();
  }

  /// Movimientos que cumplen el tipo, la categoría y el texto buscado.
  List<Movimiento> get _filtrados {
    final Iterable<Movimiento> base = _buscando ? _todos : _movimientos;
    return base.where((Movimiento m) {
      if (_filtro == FiltroMovimientos.ingresos && m.tipo != TipoMovimiento.ingreso) return false;
      if (_filtro == FiltroMovimientos.gastos && m.tipo != TipoMovimiento.gasto) return false;
      if (_categoriaFiltro != null && m.categoria != _categoriaFiltro) return false;
      return Texto.contiene(m.nota, _consulta);
    }).toList();
  }

  /// Categorías que se pueden elegir según el filtro de tipo.
  List<Categoria> get _categoriasDisponibles {
    switch (_filtro) {
      case FiltroMovimientos.ingresos:
        return Categorias.ingresos;
      case FiltroMovimientos.gastos:
        return Categorias.gastos;
      case FiltroMovimientos.todos:
        return Categorias.todas;
    }
  }

  /// Aplica un cambio de búsqueda o de categoría. Al empezar a buscar se leen
  /// todos los meses; después el filtrado se hace en memoria.
  void _cambiarBusqueda({String? consulta, String? categoria, bool quitarCategoria = false}) {
    final bool eraBusqueda = _buscando;
    setState(() {
      if (consulta != null) _consulta = consulta;
      if (quitarCategoria) {
        _categoriaFiltro = null;
      } else if (categoria != null) {
        _categoriaFiltro = categoria;
      }
    });
    if (!eraBusqueda && _buscando) _cargar();
  }

  void _limpiarBusqueda() {
    _busquedaCtrl.clear();
    setState(() {
      _consulta = '';
      _categoriaFiltro = null;
    });
  }

  Future<void> _abrirAjustes() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => AjustesPantalla(estado: widget.estado, mes: _mes),
      ),
    );
    if (mounted) await _cargar(); // por si cambió la moneda o se borraron datos
  }

  Future<void> _abrirExportar() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => DatosPantalla(estado: widget.estado, mesInicial: _mes),
      ),
    );
    if (mounted) await _cargar(); // por si se restauró un respaldo
  }

  Future<void> _abrirFormulario({Movimiento? editar}) async {
    final ResultadoFormulario? resultado =
        await Navigator.of(context).push<ResultadoFormulario>(
      MaterialPageRoute<ResultadoFormulario>(
        builder: (BuildContext _) =>
            FormularioPantalla(editar: editar, saldoActual: _saldo),
      ),
    );
    if (resultado == null || !mounted) return;

    // Si se guardó, se muestra el mes de ese movimiento.
    final DateTime? fecha = resultado.fechaGuardada;
    if (fecha != null) {
      setState(() => _mes = DateTime(fecha.year, fecha.month));
    }
    await _cargar();

    final Movimiento? eliminado = resultado.eliminado;
    if (eliminado != null && mounted) _mostrarDeshacer(eliminado);
  }

  /// Elimina al deslizar la fila. Se quita de la lista de inmediato.
  Future<void> _eliminar(Movimiento m) async {
    setState(() {
      _movimientos = _movimientos.where((Movimiento x) => x.id != m.id).toList();
    });
    try {
      await BaseDatos.instancia.eliminar(m.id!);
    } catch (_) {
      // Si falla, se vuelve a leer la lista para que refleje la realidad.
    }
    await _cargar();
    if (mounted) _mostrarDeshacer(m);
  }

  void _mostrarDeshacer(Movimiento m) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Movimiento eliminado'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () async {
              await BaseDatos.instancia.restaurar(m);
              await _cargar();
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Agregar', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            // En tablets el contenido no se estira de lado a lado.
            constraints: const BoxConstraints(maxWidth: 640),
            child: _contenido(context),
          ),
        ),
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());

    if (_error != null) {
      return EstadoVacio(
        icono: Icons.error_outline_rounded,
        titulo: 'Algo salió mal',
        mensaje: _error!,
        accion: FilledButton(
          onPressed: () {
            setState(() => _cargando = true);
            _cargar();
          },
          child: const Text('Reintentar'),
        ),
      );
    }

    final AppColores c = context.colores;
    final List<Movimiento> lista = _filtrados;

    return RefreshIndicator(
      onRefresh: _cargar,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          // Encabezado.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Bolsillo',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Hola, ${widget.estado.nombre}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: c.textoSuave),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Estadísticas',
                    icon: const Icon(Icons.donut_large_rounded),
                    onPressed: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (BuildContext _) =>
                              EstadisticasPantalla(mesInicial: _mes),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Exportar y respaldo',
                    icon: const Icon(Icons.ios_share_rounded),
                    onPressed: _abrirExportar,
                  ),
                  IconButton(
                    tooltip: 'Ajustes',
                    icon: const Icon(Icons.settings_rounded),
                    onPressed: _abrirAjustes,
                  ),
                ],
              ),
            ),
          ),

          // Saldo y resumen del mes.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: TarjetaSaldo(saldo: _saldo, resumen: _resumen),
            ),
          ),

          // Mes y filtro.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                children: <Widget>[
                  _campoBusqueda(c),
                  const SizedBox(height: 8),
                  // Al buscar se ven todos los meses, así que no hace falta elegir uno.
                  if (!_buscando) SelectorMes(mes: _mes, alCambiar: _cambiarMes),
                  if (!_buscando) const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<FiltroMovimientos>(
                      segments: const <ButtonSegment<FiltroMovimientos>>[
                        ButtonSegment<FiltroMovimientos>(
                          value: FiltroMovimientos.todos,
                          label: Text('Todos'),
                        ),
                        ButtonSegment<FiltroMovimientos>(
                          value: FiltroMovimientos.ingresos,
                          label: Text('Ingresos'),
                        ),
                        ButtonSegment<FiltroMovimientos>(
                          value: FiltroMovimientos.gastos,
                          label: Text('Gastos'),
                        ),
                      ],
                      selected: <FiltroMovimientos>{_filtro},
                      showSelectedIcon: false,
                      onSelectionChanged: (Set<FiltroMovimientos> s) {
                        setState(() {
                          _filtro = s.first;
                          // Si la categoría elegida no existe en este tipo, se quita.
                          final bool sigue = _categoriasDisponibles
                              .any((Categoria x) => x.id == _categoriaFiltro);
                          if (!sigue) _categoriaFiltro = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  _chipsCategoria(c),
                  if (_buscando) _resumenBusqueda(c, lista),
                ],
              ),
            ),
          ),

          // Lista agrupada por día (o mensaje si no hay nada).
          if (lista.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 80),
                child: _vacio(),
              ),
            )
          else
            SliverList(
              delegate: SliverChildListDelegate(_grupos(c, lista)),
            ),

          // Espacio para que el botón flotante no tape la última fila.
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  /// Campo para buscar por nota. No distingue mayúsculas ni acentos.
  Widget _campoBusqueda(AppColores c) {
    return TextField(
      controller: _busquedaCtrl,
      textInputAction: TextInputAction.search,
      inputFormatters: <TextInputFormatter>[LengthLimitingTextInputFormatter(40)],
      onChanged: (String t) => _cambiarBusqueda(consulta: t),
      decoration: InputDecoration(
        hintText: 'Buscar en las notas',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _consulta.isEmpty
            ? null
            : IconButton(
                tooltip: 'Borrar búsqueda',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _busquedaCtrl.clear();
                  _cambiarBusqueda(consulta: '');
                },
              ),
      ),
    );
  }

  /// Fila de categorías para filtrar (se desliza hacia los lados).
  Widget _chipsCategoria(AppColores c) {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Todas'),
              showCheckmark: false,
              selected: _categoriaFiltro == null,
              onSelected: (_) => _cambiarBusqueda(quitarCategoria: true),
            ),
          ),
          for (final Categoria cat in _categoriasDisponibles)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(cat.icono, size: 18, color: cat.color),
                label: Text(cat.nombre),
                showCheckmark: false,
                selected: _categoriaFiltro == cat.id,
                selectedColor: cat.color.withValues(alpha: 0.18),
                side: BorderSide(
                  color: _categoriaFiltro == cat.id ? cat.color : c.linea,
                  width: _categoriaFiltro == cat.id ? 1.5 : 1,
                ),
                onSelected: (_) => _cambiarBusqueda(categoria: cat.id),
              ),
            ),
        ],
      ),
    );
  }

  /// "3 resultados en todos los meses" y cuánto suman.
  Widget _resumenBusqueda(AppColores c, List<Movimiento> lista) {
    final int neto = lista.fold<int>(0, (int s, Movimiento m) => s + m.efecto);
    final String cuantos = lista.length == 1 ? '1 resultado' : '${lista.length} resultados';
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              '$cuantos en todos los meses',
              style: TextStyle(fontSize: 13, color: c.textoSuave),
            ),
          ),
          if (lista.isNotEmpty)
            Text(
              Formato.dinero(neto),
              style: Estilos.monto(13, peso: FontWeight.w600, color: c.textoSuave),
            ),
        ],
      ),
    );
  }

  Widget _vacio() {
    if (_buscando) {
      return EstadoVacio(
        icono: Icons.search_off_rounded,
        titulo: 'Sin resultados',
        mensaje: 'Prueba con otra palabra o quita el filtro de categoría.',
        accion: TextButton(
          onPressed: _limpiarBusqueda,
          child: const Text('Limpiar búsqueda'),
        ),
      );
    }
    if (_movimientos.isEmpty) {
      return const EstadoVacio(
        icono: Icons.receipt_long_rounded,
        titulo: 'Sin movimientos este mes',
        mensaje: 'Toca Agregar para registrar tu primer ingreso o gasto.',
      );
    }
    final String tipo = _filtro == FiltroMovimientos.ingresos ? 'ingresos' : 'gastos';
    return EstadoVacio(
      icono: Icons.filter_list_rounded,
      titulo: 'No hay $tipo en este mes',
      mensaje: 'Cambia el filtro para ver los demás movimientos.',
    );
  }

  /// Agrupa los movimientos por día y arma un bloque por cada día.
  List<Widget> _grupos(AppColores c, List<Movimiento> lista) {
    final DateTime hoy = DateTime.now();
    final Map<String, List<Movimiento>> porDia = <String, List<Movimiento>>{};
    for (final Movimiento m in lista) {
      porDia.putIfAbsent(claveFecha(m.fecha), () => <Movimiento>[]).add(m);
    }

    final List<Widget> bloques = <Widget>[];
    porDia.forEach((String clave, List<Movimiento> movs) {
      final int neto = movs.fold<int>(0, (int s, Movimiento m) => s + m.efecto);

      bloques.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 18, 26, 8),
          child: Row(
            children: <Widget>[
              Text(
                Formato.etiquetaDia(movs.first.fecha, hoy),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.textoSuave,
                ),
              ),
              const Spacer(),
              Text(
                Formato.dinero(neto),
                style: Estilos.monto(13, peso: FontWeight.w600, color: c.textoSuave),
              ),
            ],
          ),
        ),
      );

      final List<Widget> filas = <Widget>[];
      for (int i = 0; i < movs.length; i++) {
        final Movimiento m = movs[i];
        if (i > 0) filas.add(const Divider(indent: 74));
        filas.add(
          Dismissible(
            key: ValueKey<int>(m.id!),
            direction: DismissDirection.endToStart,
            onDismissed: (DismissDirection _) => _eliminar(m),
            background: Container(
              color: c.gasto,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
            ),
            child: Material(
              color: c.superficie,
              child: FilaMovimiento(
                movimiento: m,
                alTocar: () => _abrirFormulario(editar: m),
              ),
            ),
          ),
        );
      }

      bloques.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.superficie,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.linea),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Column(children: filas),
            ),
          ),
        ),
      );
    });
    return bloques;
  }
}
