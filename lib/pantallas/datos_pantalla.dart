// Exportar un reporte en PDF, y crear o restaurar un respaldo.
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../datos/base_datos.dart';
import '../estado/app_estado.dart';
import '../modelos/movimiento.dart';
import '../tema.dart';
import '../utilidades/compartir.dart';
import '../utilidades/formato.dart';
import '../utilidades/reporte_pdf.dart';
import '../utilidades/respaldo.dart';
import '../widgets/selector_mes.dart';

enum _Periodo { mes, todo }

class DatosPantalla extends StatefulWidget {
  const DatosPantalla({super.key, required this.estado, required this.mesInicial});

  final AppEstado estado;
  final DateTime mesInicial;

  @override
  State<DatosPantalla> createState() => _DatosPantallaState();
}

class _DatosPantallaState extends State<DatosPantalla> {
  static const int _maxBytes = 20 * 1024 * 1024; // un respaldo no debería pasar de 20 MB

  _Periodo _periodo = _Periodo.mes;
  late DateTime _mes = widget.mesInicial;
  bool _ocupado = false;

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  // ---------- PDF ----------

  Future<void> _exportarPdf() async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      final BaseDatos db = BaseDatos.instancia;
      final List<Movimiento> lista =
          _periodo == _Periodo.mes ? await db.listarMes(_mes) : await db.listarTodos();
      if (!mounted) return;
      if (lista.isEmpty) {
        _aviso('No hay movimientos en ese periodo.');
        return;
      }
      final String etiqueta = _periodo == _Periodo.mes ? Formato.mes(_mes) : 'Todo el historial';
      final Uint8List bytes = await ReportePdf.generar(
        movimientos: lista,
        nombre: widget.estado.nombre,
        periodo: etiqueta,
        moneda: widget.estado.moneda,
      );
      if (!mounted) return;
      await Compartir.archivo(
        context: context,
        nombre: 'bolsillo_reporte_${claveFecha(DateTime.now())}.pdf',
        bytes: bytes,
        mime: 'application/pdf',
      );
    } catch (error, pila) {
      // Se imprime el error real en la consola para poder encontrar la causa.
      debugPrint('Bolsillo | No se pudo crear el PDF\n$error\n$pila');
      _aviso('No se pudo crear el PDF. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  // ---------- Respaldo ----------

  Future<void> _crearRespaldo() async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      final List<Movimiento> lista = await BaseDatos.instancia.listarTodos();
      if (!mounted) return;
      final String json = Respaldo.generar(lista, moneda: widget.estado.moneda);
      await Compartir.archivo(
        context: context,
        nombre: Respaldo.nombreArchivo(DateTime.now()),
        bytes: Uint8List.fromList(utf8.encode(json)),
        mime: 'application/json',
      );
    } catch (error, pila) {
      // Se imprime el error real en la consola para poder encontrar la causa.
      debugPrint('Bolsillo | No se pudo crear el respaldo\n$error\n$pila');
      _aviso('No se pudo crear el respaldo. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _restaurar() async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      final PlatformFile? archivo = await FilePicker.pickFile();
      if (archivo == null || !mounted) return; // la persona canceló

      final Uint8List bytes = await archivo.readAsBytes();
      if (bytes.length > _maxBytes) {
        throw const RespaldoInvalido('El archivo es demasiado grande para ser un respaldo.');
      }
      final DatosRespaldo datos = Respaldo.leer(utf8.decode(bytes));
      if (!mounted) return;

      final int actuales = (await BaseDatos.instancia.listarTodos()).length;
      if (!mounted) return;
      final bool? confirmar = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Restaurar respaldo'),
          content: Text(
            'El respaldo tiene ${datos.movimientos.length} movimientos. '
            'Reemplazarán a los $actuales que tienes ahora. No se puede deshacer.',
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restaurar')),
          ],
        ),
      );
      if (confirmar != true || !mounted) return;

      await BaseDatos.instancia.reemplazarMovimientos(datos.movimientos);
      if (datos.moneda != null) await widget.estado.cambiarMoneda(datos.moneda!);
      _aviso('Listo: se restauraron ${datos.movimientos.length} movimientos.');
    } on RespaldoInvalido catch (e) {
      _aviso(e.mensaje);
    } on FormatException {
      _aviso('El archivo no es un respaldo de Bolsillo.');
    } catch (error, pila) {
      // Se imprime el error real en la consola para poder encontrar la causa.
      debugPrint('Bolsillo | No se pudo restaurar el respaldo\n$error\n$pila');
      _aviso('No se pudo restaurar el respaldo. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    return Scaffold(
      appBar: AppBar(title: const Text('Exportar y respaldo')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: <Widget>[
                if (_ocupado) const LinearProgressIndicator(),
                _Tarjeta(
                  icono: Icons.picture_as_pdf_rounded,
                  titulo: 'Reporte en PDF',
                  texto: 'Resumen, gastos por categoría y lista de movimientos.',
                  hijos: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<_Periodo>(
                        segments: const <ButtonSegment<_Periodo>>[
                          ButtonSegment<_Periodo>(value: _Periodo.mes, label: Text('Un mes')),
                          ButtonSegment<_Periodo>(value: _Periodo.todo, label: Text('Todo')),
                        ],
                        selected: <_Periodo>{_periodo},
                        showSelectedIcon: false,
                        onSelectionChanged: (Set<_Periodo> s) => setState(() => _periodo = s.first),
                      ),
                    ),
                    if (_periodo == _Periodo.mes)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SelectorMes(mes: _mes, alCambiar: (DateTime m) => setState(() => _mes = m)),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: _ocupado ? null : _exportarPdf,
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('Crear y compartir PDF'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _Tarjeta(
                  icono: Icons.backup_rounded,
                  titulo: 'Respaldo',
                  texto: 'Guarda una copia de tus movimientos o recupérala en otro teléfono. '
                      'El archivo no incluye tu PIN.',
                  hijos: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: _ocupado ? null : _crearRespaldo,
                        icon: const Icon(Icons.save_alt_rounded),
                        label: const Text('Guardar respaldo'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: _ocupado ? null : _restaurar,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('Restaurar desde un archivo'),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                  child: Text(
                    'Al compartir, tú eliges dónde se guarda el archivo. Bolsillo no envía nada por su cuenta.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, height: 1.4, color: c.textoSuave),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.hijos,
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.superficie,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.linea),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icono, color: c.tinta),
              const SizedBox(width: 10),
              Text(titulo, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          Text(texto, style: TextStyle(fontSize: 13, height: 1.4, color: c.textoSuave)),
          const SizedBox(height: 14),
          ...hijos,
        ],
      ),
    );
  }
}
