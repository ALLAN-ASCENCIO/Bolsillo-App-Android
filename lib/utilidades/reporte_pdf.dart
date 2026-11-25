// Reporte en PDF con resumen, gastos por categoría y la lista de movimientos.
//
// Usa la fuente básica del PDF, que solo cubre letras latinas (con acentos y ñ).
// Por eso las notas se limpian: un emoji u otro alfabeto se cambia por "?".
// Los montos llevan el código de la moneda (MXN, EUR...) y no su símbolo.
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../modelos/categorias.dart';
import '../modelos/moneda.dart';
import '../modelos/movimiento.dart';

class ReportePdf {
  static const int _colorTinta = 0xFF0F3D3E;

  static Future<Uint8List> generar({
    required List<Movimiento> movimientos,
    required String nombre,
    required String periodo,
    required Moneda moneda,
    DateTime? ahora,
  }) async {
    final DateTime hoy = ahora ?? DateTime.now();
    final NumberFormat numero = NumberFormat('#,##0.00', 'es_MX');
    String monto(int centavos) => '${moneda.codigo} ${numero.format(centavos / 100)}';

    int ingresos = 0;
    int gastos = 0;
    final Map<String, int> porCategoria = <String, int>{};
    for (final Movimiento m in movimientos) {
      if (m.tipo == TipoMovimiento.ingreso) {
        ingresos += m.centavos;
      } else {
        gastos += m.centavos;
        porCategoria[m.categoria] = (porCategoria[m.categoria] ?? 0) + m.centavos;
      }
    }
    final List<MapEntry<String, int>> categorias = porCategoria.entries.toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value.compareTo(a.value));

    final pw.TextStyle encabezado = pw.TextStyle(
      fontSize: 9,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    );
    const pw.TextStyle celda = pw.TextStyle(fontSize: 9);
    final PdfColor tinta = PdfColor.fromInt(_colorTinta);

    pw.Widget cuadro(String titulo, String valor) {
      return pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.only(right: 8),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(titulo, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              pw.SizedBox(height: 4),
              pw.Text(valor, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
      );
    }

    final pw.Document doc = pw.Document(title: 'Reporte de Bolsillo', author: 'Bolsillo');
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        maxPages: 500,
        footer: (pw.Context ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ),
        build: (pw.Context ctx) => <pw.Widget>[
          pw.Text(
            'Bolsillo: reporte de movimientos',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: tinta),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _limpio('${nombre.isEmpty ? '' : '$nombre  |  '}Periodo: $periodo'),
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Text(
            'Creado el ${DateFormat('dd/MM/yyyy', 'es_MX').format(hoy)}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            children: <pw.Widget>[
              cuadro('Ingresos', monto(ingresos)),
              cuadro('Gastos', monto(gastos)),
              cuadro('Balance del periodo', '${ingresos - gastos < 0 ? '-' : ''}${monto((ingresos - gastos).abs())}'),
            ],
          ),
          if (categorias.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 16),
            pw.Text('Gastos por categoría', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              context: ctx,
              headers: <String>['Categoría', '% del gasto', 'Monto'],
              data: <List<String>>[
                for (final MapEntry<String, int> e in categorias)
                  <String>[
                    _limpio(Categorias.buscar(e.key).nombre),
                    '${(e.value * 100 / gastos).round()}%',
                    monto(e.value),
                  ],
              ],
              headerStyle: encabezado,
              cellStyle: celda,
              headerDecoration: pw.BoxDecoration(color: tinta),
              cellAlignments: <int, pw.Alignment>{
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
            ),
          ],
          pw.SizedBox(height: 16),
          pw.Text('Movimientos', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            context: ctx,
            headers: <String>['Fecha', 'Tipo', 'Categoría', 'Nota', 'Monto'],
            data: <List<String>>[
              for (final Movimiento m in movimientos)
                <String>[
                  DateFormat('dd/MM/yyyy').format(m.fecha),
                  m.tipo == TipoMovimiento.ingreso ? 'Ingreso' : 'Gasto',
                  _limpio(Categorias.buscar(m.categoria).nombre),
                  _limpio(m.nota),
                  '${m.tipo == TipoMovimiento.ingreso ? '+' : '-'} ${monto(m.centavos)}',
                ],
            ],
            headerStyle: encabezado,
            cellStyle: celda,
            headerDecoration: pw.BoxDecoration(color: tinta),
            columnWidths: <int, pw.TableColumnWidth>{
              0: const pw.FixedColumnWidth(58),
              1: const pw.FixedColumnWidth(48),
              2: const pw.FixedColumnWidth(86),
              3: const pw.FlexColumnWidth(),
              4: const pw.FixedColumnWidth(96),
            },
            cellAlignments: <int, pw.Alignment>{
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.centerLeft,
              4: pw.Alignment.centerRight,
            },
          ),
        ],
      ),
    );
    return doc.save();
  }

  /// La fuente básica del PDF solo dibuja caracteres hasta el código 255.
  static String _limpio(String texto) {
    return String.fromCharCodes(
      texto.runes.map((int r) => (r >= 32 && r <= 255) ? r : 63),
    );
  }
}
