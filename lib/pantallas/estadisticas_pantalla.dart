// Pantalla de estadísticas: a qué categorías se va el dinero en un mes.
import 'package:flutter/material.dart';

import '../datos/base_datos.dart';
import '../modelos/categorias.dart';
import '../modelos/movimiento.dart';
import '../tema.dart';
import '../utilidades/formato.dart';
import '../widgets/dona_grafica.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/selector_mes.dart';

class EstadisticasPantalla extends StatefulWidget {
  const EstadisticasPantalla({super.key, required this.mesInicial});

  final DateTime mesInicial;

  @override
  State<EstadisticasPantalla> createState() => _EstadisticasPantallaState();
}

class _EstadisticasPantallaState extends State<EstadisticasPantalla> {
  late DateTime _mes;
  List<TotalCategoria> _totales = const <TotalCategoria>[];
  bool _cargando = true;
  bool _error = false;
  int _peticion = 0; // evita que una respuesta lenta pise a una más nueva

  @override
  void initState() {
    super.initState();
    _mes = widget.mesInicial;
    _cargar();
  }

  Future<void> _cargar() async {
    final int peticion = ++_peticion;
    try {
      final List<TotalCategoria> totales =
          await BaseDatos.instancia.gastosPorCategoria(_mes);
      if (!mounted || peticion != _peticion) return;
      setState(() {
        _totales = totales;
        _cargando = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted || peticion != _peticion) return;
      setState(() {
        _cargando = false;
        _error = true;
      });
    }
  }

  void _cambiarMes(DateTime nuevo) {
    setState(() {
      _mes = nuevo;
      _cargando = true;
    });
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estadísticas')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                SelectorMes(mes: _mes, alCambiar: _cambiarMes),
                Expanded(child: _contenido(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_error) {
      return const EstadoVacio(
        icono: Icons.error_outline_rounded,
        titulo: 'No se pudieron cargar los datos',
        mensaje: 'Cierra esta pantalla y vuelve a abrirla.',
      );
    }
    if (_totales.isEmpty) {
      return const EstadoVacio(
        icono: Icons.donut_large_rounded,
        titulo: 'Sin gastos este mes',
        mensaje: 'Cuando registres gastos verás aquí a dónde se va tu dinero.',
      );
    }

    final AppColores c = context.colores;
    final int total = _totales.fold<int>(0, (int s, TotalCategoria t) => s + t.centavos);
    final TotalCategoria mayor = _totales.first; // ya viene ordenado de mayor a menor
    final Categoria catMayor = Categorias.buscar(mayor.categoria);
    final int pctMayor = (mayor.centavos * 100 / total).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        Center(
          child: DonaGrafica(
            valores: <double>[for (final TotalCategoria t in _totales) t.centavos.toDouble()],
            colores: <Color>[
              for (final TotalCategoria t in _totales) Categorias.buscar(t.categoria).color,
            ],
            centro: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  'Gastaste',
                  style: TextStyle(fontSize: 13, color: c.textoSuave),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Formato.dinero(total), style: Estilos.monto(26)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Tu mayor gasto es ${catMayor.nombre}: el $pctMayor% de lo que gastaste este mes.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.4, color: c.textoSuave),
        ),
        const SizedBox(height: 24),
        Container(
          decoration: BoxDecoration(
            color: c.superficie,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: c.linea),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(
            children: <Widget>[
              for (final TotalCategoria t in _totales) _FilaCategoria(total: t, granTotal: total),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilaCategoria extends StatelessWidget {
  const _FilaCategoria({required this.total, required this.granTotal});

  final TotalCategoria total;
  final int granTotal;

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    final Categoria cat = Categorias.buscar(total.categoria);
    final double parte = total.centavos / granTotal;
    final String etiqueta = parte < 0.01 ? '<1%' : '${(parte * 100).round()}%';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: cat.color.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(cat.icono, size: 18, color: cat.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  cat.nombre,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                etiqueta,
                style: Estilos.monto(13, peso: FontWeight.w600, color: c.textoSuave),
              ),
              const SizedBox(width: 12),
              Text(Formato.dinero(total.centavos), style: Estilos.monto(15)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: <Widget>[
                  Container(color: c.linea),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: parte.clamp(0.0, 1.0).toDouble(),
                    child: Container(color: cat.color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
