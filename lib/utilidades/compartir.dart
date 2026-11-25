// Guarda un archivo temporal y abre el menú de compartir del teléfono.
// Desde ahí la persona decide dónde guardarlo (Drive, Archivos, WhatsApp...).
// La app no envía nada por su cuenta: por eso no cuenta como "recopilar datos".
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class Compartir {
  static Future<void> archivo({
    required BuildContext context,
    required String nombre,
    required Uint8List bytes,
    required String mime,
    String? texto,
  }) async {
    final Directory carpeta = await getTemporaryDirectory();
    // En macOS esta carpeta puede no existir todavía: se crea antes de escribir.
    await carpeta.create(recursive: true);
    final File archivo = File('${carpeta.path}/$nombre');
    await archivo.writeAsBytes(bytes, flush: true);

    // En iPad el menú se ancla a un rectángulo de la pantalla.
    Rect? origen;
    if (context.mounted) {
      final RenderObject? caja = context.findRenderObject();
      if (caja is RenderBox && caja.hasSize) {
        origen = caja.localToGlobal(Offset.zero) & caja.size;
      }
    }

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(archivo.path, mimeType: mime)],
        text: texto,
        sharePositionOrigin: origen,
      ),
    );
  }
}
